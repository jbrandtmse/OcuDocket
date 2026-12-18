#!/usr/bin/env bash
# Assembles the release tree: the repository's tracked files in <out>, and in <out>/README.md the files of docs/readme/*.md
# joined in name order, separated by a blank line (the detail docs of docs/details/ are not assembled: the README links them).
# When the tree holds contract/common.json, <out>/contract/ocudocket-api.json is the bundle of the contract (ci/contract.py
# bundle); a contract that fails its check fails the script. When the tree holds
# web/package.json, the screen is built in <out>/web (npm ci --ignore-scripts, then npm run build: the five generators, then
# ng build), what the build leaves that is not shipped (node_modules, .angular, src/generated) is removed, a tree without
# web/dist/index.html fails, and ci/release-check.sh must pass on the tree (it runs ci/public-check.sh).
# --steps "<names>" writes the release's step list into <out>/release/steps, one name per line, 0 first, each name once; the list
# must pass `ci/steps.py check <out>` (an unknown name, or health-view without 1, fails the script with the FAIL line, or with all that
# ci/steps.py printed when it failed without one). Without it the
# file is the repository's own. The repository's release/steps is never written.
# <out>/_bmad-output/implementation-artifacts/unattended-inbox-snapshot.md is removed when the archive holds it.
# In <out>/_bmad-output/ and <out>/docs/handoff/ (the build's records) an absolute machine path is rewritten: /Users/<name> and
# /home/<name> (not runner) become ~, the scratch folders of macOS (/private/tmp, /private/var, /var/folders) become <tmp>/, and a
# checkout path written with dashes inside such a path (/-Users-<name>-...) becomes /-~-.... Other folders and files that hold a NUL
# byte are left alone.
#
#   ci/release-tree.sh <out> [--ref <tree-ish>] [--steps "<names>"]     (the tree-ish defaults to HEAD; <out> must not exist or must be empty)
set -eu
set -o pipefail

usage() {
  echo "usage: ci/release-tree.sh <out> [--ref <tree-ish>] [--steps \"<names>\"]" >&2
  exit 2
}

out=""
ref=HEAD
steps=""
steps_given=0
while [ $# -gt 0 ]; do
  case $1 in
    --ref)
      [ $# -ge 2 ] || usage
      ref=$2
      shift 2
      ;;
    --steps)
      [ $# -ge 2 ] || usage
      steps=$2
      steps_given=1
      shift 2
      ;;
    -*) usage ;;
    *)
      [ -z "$out" ] || usage
      out=$1
      shift
      ;;
  esac
done
[ -n "$out" ] || usage

root=$(cd "$(dirname "$0")/.." && pwd)
if [ -e "$out" ] && [ -n "$(ls -A "$out" 2>/dev/null)" ]; then
  echo "release-tree: $out exists and is not empty" >&2
  exit 1
fi
mkdir -p "$out"
git -C "$root" archive "$ref" | tar -x -C "$out"

if [ "$steps_given" -eq 1 ]; then
  set -f
  list=$(printf '0\n'; for name in $steps; do [ "$name" = 0 ] || printf '%s\n' "$name"; done)
  set +f
  list=$(printf '%s\n' "$list" | awk '!seen[$0]++')
  if [ "$list" = 0 ]; then
    echo "FAIL --steps names no step" >&2
    exit 1
  fi
  mkdir -p "$out/release"
  printf '%s\n' "$list" > "$out/release/steps"
  if ! checked=$(python3 -I "$root/ci/steps.py" check "$out" 2>&1); then
    printf '%s\n' "$checked" | grep '^FAIL' >&2 || printf 'FAIL ci/steps.py check failed: %s\n' "$checked" >&2
    exit 1
  fi
fi

# The copy of the owner's inbox that a merge record may leave in the build's records is not part of the release.
rm -f "$out/_bmad-output/implementation-artifacts/unattended-inbox-snapshot.md"

# The redaction of the build's records.
python3 -I - "$out" <<'PY'
import os
import re
import sys

edge = rb"(?<![A-Za-z0-9._~-])"
pattern = re.compile(
    edge + rb"(?:(?P<user>/Users/[A-Za-z0-9._-]+)|(?P<home>/home/(?!runner(?![A-Za-z0-9._-]))[A-Za-z0-9._-]+)|(?P<scratch>/private/(?:tmp|var)/|/var/fol[d]ers/))"
    + rb"|(?P<dashed>/-Users-[A-Za-z0-9._]+(?=-))"
)
replace = lambda m: b"<tmp>/" if m.group("scratch") else b"/-~" if m.group("dashed") else b"~"
for folder in ("_bmad-output", "docs/handoff"):
    for top, _dirs, files in os.walk(os.path.join(sys.argv[1], folder)):
        for name in files:
            path = os.path.join(top, name)
            if os.path.islink(path):
                continue
            with open(path, "rb") as handle:
                data = handle.read()
            if b"\0" in data[:8192]:
                continue
            changed = pattern.sub(replace, data)
            if changed != data:
                with open(path, "wb") as handle:
                    handle.write(changed)
PY

# The README: docs/readme/*.md in name order (C locale), each one followed by a blank line except the last.
export LC_ALL=C
readme="$out/README.md"
: > "$readme"
first=1
for part in "$out"/docs/readme/*.md; do
  [ -f "$part" ] || continue
  if [ "$first" -eq 0 ]; then printf '\n' >> "$readme"; fi
  first=0
  cat "$part" >> "$readme"
  if [ -n "$(tail -c 1 "$part")" ]; then printf '\n' >> "$readme"; fi
done
if [ "$first" -eq 1 ]; then
  echo "release-tree: docs/readme/ holds no .md file" >&2
  exit 1
fi
if [ -f "$out/contract/common.json" ]; then
  python3 "$root/ci/contract.py" bundle "$out/contract/ocudocket-api.json" "$out"
fi
if [ -f "$out/web/package.json" ]; then
  # The generators read the tree they are in, never a root named by the caller's environment.
  unset OCD_ROOT
  if ! command -v npm >/dev/null 2>&1; then
    echo "release-tree: the tree holds web/package.json and npm is not on the PATH" >&2
    exit 1
  fi
  (cd "$out/web" && npm ci --ignore-scripts --no-audit --no-fund && npm run build) >&2
  rm -rf "$out/web/node_modules" "$out/web/.angular" "$out/web/src/generated"
  if [ ! -f "$out/web/dist/index.html" ]; then
    echo "release-tree: the screen's build left no web/dist/index.html" >&2
    exit 1
  fi
  bash "$root/ci/release-check.sh" "$out" >&2
fi
echo "release-tree: $out"
