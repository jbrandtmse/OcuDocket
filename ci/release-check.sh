#!/usr/bin/env bash
# The release check of a release tree that carries the screen (owner ruling U-6). One FAIL line per finding; exit 1 on any.
#   - web/dist/3rdpartylicenses.txt exists;
#   - a font file in web/dist/ has an OFL*.txt in its folder;
#   - no path of the tree has a node_modules segment, and the screen's build left no web/.angular or web/src/generated;
#   - no path segment is caniuse-lite, lightningcss* or lru-cache (build-only packages, never shipped);
#   - web/dist/3rdpartylicenses.txt names none of those three packages;
#   - no CSV file is under the tree's data/ (the install fetches the supplied dataset from its pinned commit), except the files that a
#     generated dataset's manifest lists in its own folder (ci/dataset.py generated);
#   - the README's three screenshots, docs/images/decision-list.png, decision-options.png and decision-log.png, are in the tree and
#     start with the PNG signature (a missing file or a file that is no PNG fails, naming the path);
#   - contract/ocudocket-api.json, the bundle that the README's absolute main-branch link opens, is in the tree and is a JSON object
#     whose `openapi` starts "3.1" and whose `paths` is not empty (a missing file, or one that is no such document, fails);
#   - ci/public-check.sh tree finds nothing: no machine path, secret, or reference source or path. Each of its FAIL lines is one of this
#     script's, as it prints it; a ci/public-check.sh that is missing beside this script, or that fails without a FAIL line, is one FAIL line.
#
#   ci/release-check.sh <tree>
set -u

if [ $# -ne 1 ] || [ ! -d "$1" ]; then
  echo "usage: ci/release-check.sh <tree>" >&2
  exit 2
fi
tree=$(cd "$1" && pwd)
fails=0
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

licenses=$tree/web/dist/3rdpartylicenses.txt
if [ ! -f "$licenses" ]; then fail "web/dist/3rdpartylicenses.txt is missing"; fi

export LC_ALL=C
while IFS= read -r font; do
  [ -n "$font" ] || continue
  folder=$(dirname "$font")
  if ! ls "$folder"/[Oo][Ff][Ll]*.[Tt][Xx][Tt] >/dev/null 2>&1; then fail "${font#"$tree"/} has no OFL*.txt beside it"; fi
done <<EOT
$(find "$tree/web/dist" -type f \( -iname '*.woff2' -o -iname '*.woff' -o -iname '*.ttf' -o -iname '*.otf' \) 2>/dev/null | sort)
EOT

while IFS= read -r path; do
  [ -n "$path" ] || continue
  fail "${path#"$tree"/} is a node_modules path"
done <<EOT
$(find "$tree" -name node_modules -prune | sort)
EOT
for left in web/.angular web/src/generated; do
  if [ -e "$tree/$left" ]; then fail "$left is left by the screen's build"; fi
done

while IFS= read -r path; do
  [ -n "$path" ] || continue
  fail "${path#"$tree"/} is a file or folder of a build-only package"
done <<EOT
$(find "$tree" \( -name caniuse-lite -o -name 'lightningcss*' -o -name lru-cache \) | sort)
EOT

if [ -f "$licenses" ]; then
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    fail "web/dist/3rdpartylicenses.txt names a build-only package: $line"
  done <<EOT
$(grep -E '^Package: (caniuse-lite|lightningcss[^ ]*|lru-cache)[[:space:]]*$' "$licenses" | sort -u)
EOT
fi

listed=$(python3 -I "$(dirname "$0")/dataset.py" generated "$tree/data") || fail "ci/dataset.py generated failed on $tree/data"
allowed=$(printf '%s\n' "$listed" | PREFIX="$tree/data/" awk 'NF { print ENVIRON["PREFIX"] $0 }')
while IFS= read -r path; do
  [ -n "$path" ] || continue
  fail "${path#"$tree"/} is a CSV file under data/"
done <<EOT
$(find "$tree/data" -type f -iname '*.csv' 2>/dev/null | sort | ALLOWED="$allowed" awk 'BEGIN { n = split(ENVIRON["ALLOWED"], a, "\n"); for (i = 1; i <= n; i++) ok[a[i]] = 1 } !($0 in ok)')
EOT

for image in decision-list decision-options decision-log; do
  file=$tree/docs/images/$image.png
  if [ ! -f "$file" ]; then
    fail "docs/images/$image.png is missing"
  elif [ "$(head -c 8 "$file" | od -An -tx1 | tr -d ' \n')" != "89504e470d0a1a0a" ]; then
    fail "docs/images/$image.png is not a PNG"
  fi
done

bundle=$tree/contract/ocudocket-api.json
if [ ! -f "$bundle" ]; then
  fail "contract/ocudocket-api.json is missing"
elif ! python3 -I -c 'import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit(0 if isinstance(d, dict) and str(d.get("openapi", "")).startswith("3.1") and isinstance(d.get("paths"), dict) and d["paths"] else 1)' "$bundle" >/dev/null 2>&1; then
  fail "contract/ocudocket-api.json is not an OpenAPI 3.1 document"
fi

public=$(dirname "$0")/public-check.sh
if [ ! -f "$public" ]; then
  fail "ci/public-check.sh failed on $tree: it is missing"
elif found=$(bash "$public" tree "$tree" 2>&1); then
  :
else
  listed=0
  while IFS= read -r line; do
    case $line in
      "FAIL "*)
        fail "${line#FAIL }"
        listed=1
        ;;
    esac
  done <<EOT
$found
EOT
  if [ "$listed" -eq 0 ]; then fail "ci/public-check.sh failed on $tree"; fi
fi

if [ "$fails" -eq 0 ]; then echo "release-check: ok"; fi
[ "$fails" -eq 0 ]
