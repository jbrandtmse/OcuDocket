#!/usr/bin/env bash
# Tier 1, hermetic: the MCP server is not part of the install or of the IPM package (AD-25, Story 29.1). It runs on a person's machine
# from the repository; the image and the package carry none of mcp/. Reads module.xml, the Dockerfile, docker-compose.yml, the files
# of docker/, install.sh and reset.sh as data and starts nothing. Pins:
#   - module.xml: no Resource, FileCopy or Invoke names mcp, and no FileCopy Name is the tree root or a prefix of mcp/ (which would
#     carry mcp/ with it);
#   - the Dockerfile: no COPY or ADD source is . or ./, mcp or a path under mcp/, and no line that is not a comment names mcp;
#   - docker-compose.yml, the files of docker/, install.sh and reset.sh: no line that is not a comment names mcp (so nothing starts
#     the server);
#   - the paths mcp/generated/ and mcp/node_modules/ are ignored by git, and no file under them is tracked;
#   - on scratch copies, each of ten planted mutants goes red and names its file: a FileCopy of mcp/, a FileCopy of ./, an Invoke of
#     a class named Mcp, a Dockerfile COPY of mcp/, a Dockerfile COPY of ., a Dockerfile RUN that starts the server, a compose command
#     that starts it, an after-start line that starts it, an install.sh line and a reset.sh line that start it; and the unmutated copy,
#     and one with only a comment that names mcp, stay green.
# Needs bash, python3 and git. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-mcp-package.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# scan <dir>: reads the files of the install from <dir>; prints one line for each problem, naming the file; exits 1 on any.
scan() {
  python3 -I - "$1" << 'PY'
import json, os, re, shlex, sys
import xml.etree.ElementTree as ET

root = sys.argv[1]
problems = []
word = re.compile(r"(^|[^A-Za-z0-9])mcp([^A-Za-z0-9]|$)", re.IGNORECASE)

def lines_of(name):
    path = os.path.join(root, name)
    if not os.path.isfile(path):
        problems.append(f"{name}: the file is missing")
        return []
    with open(path, encoding="utf-8", errors="replace") as handle:
        return handle.read().splitlines()

def names_mcp(name, comment_prefix="#"):
    for number, line in enumerate(lines_of(name), 1):
        text = line.strip()
        if text == "" or text.startswith(comment_prefix):
            continue
        if word.search(text):
            problems.append(f"{name}:{number}: names mcp: {text[:100]}")

# module.xml
try:
    tree = ET.parse(os.path.join(root, "module.xml"))
except (OSError, ET.ParseError) as error:
    problems.append(f"module.xml: not readable: {error}")
    tree = None
if tree is not None:
    for node in tree.iter():
        if node.tag not in ("Resource", "FileCopy", "Invoke"):
            continue
        for key, value in node.attrib.items():
            if word.search(value):
                problems.append(f"module.xml: {node.tag} {key}=\"{value}\" names mcp")
        if node.tag == "FileCopy":
            name = node.attrib.get("Name", "")
            if name.strip("./") == "" or "mcp/".startswith(name):
                problems.append(f"module.xml: FileCopy Name=\"{name}\" is the tree root or a prefix of mcp/")

# Dockerfile
joined = []
pending = ""
for line in lines_of("Dockerfile"):
    if pending == "" and (line.strip() == "" or line.strip().startswith("#")):
        continue
    if line.rstrip().endswith("\\"):
        pending += line.rstrip()[:-1] + " "
        continue
    joined.append(pending + line)
    pending = ""
for instruction in joined:
    words = instruction.split(None, 1)
    if len(words) < 2 or words[0].upper() not in ("COPY", "ADD"):
        continue
    rest = words[1].strip()
    try:
        parts = json.loads(rest) if rest.startswith("[") else shlex.split(rest)
    except ValueError:
        parts = rest.split()
    parts = [part for part in parts if not part.startswith("--")]
    for source in parts[:-1]:
        clean = source[2:] if source.startswith("./") else source
        if clean in (".", "", "mcp") or clean.startswith("mcp/"):
            problems.append(f"Dockerfile: {words[0].upper()} source \"{source}\" is the tree root or mcp")
names_mcp("Dockerfile")

names_mcp("docker-compose.yml")
docker = os.path.join(root, "docker")
if os.path.isdir(docker):
    for entry in sorted(os.listdir(docker)):
        if os.path.isfile(os.path.join(docker, entry)):
            names_mcp(os.path.join("docker", entry))
names_mcp("install.sh")
names_mcp("reset.sh")

for problem in problems:
    print(problem)
sys.exit(1 if problems else 0)
PY
}

# copy_files <dir>: the files scan reads, in a folder of its own.
copy_files() {
  mkdir -p "$1/docker" || return 1
  cp "$root/module.xml" "$root/Dockerfile" "$root/docker-compose.yml" "$root/install.sh" "$root/reset.sh" "$1/" || return 1
  local f
  for f in "$root"/docker/*; do
    [ -f "$f" ] && cp "$f" "$1/docker/"
  done
  return 0
}

# mutate <file> <python statement on text>: rewrites the file.
mutate() {
  python3 -I - "$1" "$2" << 'PY'
import sys
path, statement = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as handle:
    text = handle.read()
scope = {"text": text}
exec(statement, scope)
if scope["text"] == text:
    sys.exit("the mutation changed nothing")
with open(path, "w", encoding="utf-8") as handle:
    handle.write(scope["text"])
PY
}

# 1: the real files.
out=$(scan "$root" 2>&1) && pass "the install and the package files name nothing of mcp, and take none of it" || fail "the install and the package files: $out"

# 2: the ignored paths.
if [ -e "$root/.git" ] || git -C "$root" rev-parse --git-dir > /dev/null 2>&1; then
  ignored=""
  for p in mcp/generated/x mcp/node_modules/x; do
    git -C "$root" check-ignore -q "$p" || ignored="$ignored $p"
  done
  if [ -z "$ignored" ]; then pass "mcp/generated/ and mcp/node_modules/ are ignored by git"; else fail "not ignored:$ignored"; fi
  tracked=$(git -C "$root" ls-files mcp/generated mcp/node_modules | head -n 3)
  if [ -z "$tracked" ]; then pass "nothing under mcp/generated/ or mcp/node_modules/ is tracked"; else fail "tracked: $tracked"; fi
else
  fail "the folder is not a git repository, so the ignored paths cannot be checked"
fi

# 3: the unmutated copy and a comment are green.
dir=$tmp/base
copy_files "$dir" || { echo "FAIL the copy of the files could not be made"; exit 1; }
out=$(scan "$dir" 2>&1) && pass "mutant control: the unmutated copy is green" || fail "mutant control: the unmutated copy: $out"
mutate "$dir/Dockerfile" 'text = text + "\n# mcp/ is not packaged\n"' || fail "comment control: the mutation failed"
out=$(scan "$dir" 2>&1) && pass "mutant control: a comment that names mcp is no setting" || fail "mutant control: a comment: $out"

# 4: the seven mutants.
# mutant <name> <file> <statement>: a fresh copy, one change; the scan must fail and name the file.
mutant() {
  local name=$1 file=$2 statement=$3 d
  d=$tmp/mutant-$((++mutants))
  copy_files "$d" || { fail "$name: the copy could not be made"; return; }
  if ! m=$(mutate "$d/$file" "$statement" 2>&1); then
    fail "$name: the mutation did not apply: $m"
    return
  fi
  if out=$(scan "$d" 2>&1); then
    fail "$name: the scan stayed green"
  elif printf '%s\n' "$out" | grep -q "^$file"; then
    pass "$name: red, and it names $file"
  else
    fail "$name: red, but it does not name $file: $out"
  fi
}
mutants=0
mutant "module.xml FileCopy of mcp/" module.xml 'text = text.replace("</Module>", "<FileCopy Name=\"mcp/\" Target=\"${mgrdir}ocudocket/mcp/\"/>\n</Module>")'
mutant "module.xml FileCopy of ./" module.xml 'text = text.replace("</Module>", "<FileCopy Name=\"./\" Target=\"${mgrdir}ocudocket/all/\"/>\n</Module>")'
mutant "Dockerfile COPY mcp/" Dockerfile 'text = text + "\nCOPY --chown=irisowner:irisowner mcp/ /opt/ocudocket/pkg/mcp/\n"'
mutant "Dockerfile COPY ." Dockerfile 'text = text + "\nCOPY . /opt/ocudocket/pkg/\n"'
mutant "module.xml Invoke of a class named Mcp" module.xml 'text = text.replace("</Module>", "<Invoke Class=\"OcuDocket.Mcp.Server\" Method=\"Start\"/>\n</Module>")'
mutant "Dockerfile RUN starts the server" Dockerfile 'text = text + "\nRUN node /opt/ocudocket/pkg/mcp/src/server.ts\n"'
mutant "compose command starts the server" docker-compose.yml 'text = text + "\n# (mutant)\n    command: node mcp/src/server.ts\n"'
mutant "after-start line starts the server" docker/after-start.sh 'text = text + "\nnode /opt/ocudocket/pkg/mcp/src/server.ts &\n"'
mutant "install.sh line starts the server" install.sh 'text = text + "\nnode mcp/src/server.ts &\n"'
mutant "reset.sh line starts the server" reset.sh 'text = text + "\nnode mcp/src/server.ts &\n"'

echo "mcp-package: $fails failed"
[ "$fails" -eq 0 ]
