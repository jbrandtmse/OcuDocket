#!/usr/bin/env bash
# Whether a change touches instance code, so that tier 2 has to run.
#
#   ci/instance-changed.sh <base> <head>
#
# Exits 0 and prints the first path of `git diff <base> <head>` that is instance code: src/, python/, contract/, data/, expected/,
# release/, docker/, module.xml, Dockerfile, docker-compose.yml, install.sh, reset.sh, ci/stack.sh, ci/release-tree.sh,
# ci/release-check.sh, ci/public-check.sh, ci/bare-compose.yml, ci/tier.sh, ci/tier2/, ci/contract.py, .dockerignore (what the image takes from the tree),
# .gitattributes (the bytes a checkout writes) or this script. A rename is read as a removal and an
# addition, and a path is printed as it is, never quoted. Exits 0 and prints "unknown base" when the base is empty, all zeros or not a commit of this
# repository (the change cannot be told, so tier 2 runs). Otherwise it prints "no instance code changed" and exits 1. A wrong
# call exits 2. Docs, the screen (web/), the workflow, the tier 3 folder and the tier 1 tests are not instance code.
set -u

[ $# -eq 2 ] || { echo "usage: ci/instance-changed.sh <base> <head>" >&2; exit 2; }
base=$1
head=$2

case $base in
  "" | *[!0-9a-fA-F]* | *[!0]*) ;;
  *) echo "unknown base"; exit 0 ;;
esac
if [ -z "$base" ] || ! git cat-file -e "$base^{commit}" 2>/dev/null; then
  echo "unknown base"
  exit 0
fi
git cat-file -e "$head^{commit}" 2>/dev/null || { echo "unknown base"; exit 0; }

paths=$(git -c core.quotePath=false diff --no-renames --name-only "$base" "$head" 2>/dev/null) || { echo "unknown base"; exit 0; }
while IFS= read -r path; do
  case $path in
    src/* | python/* | contract/* | data/* | expected/* | release/* | docker/* | ci/tier2/*) echo "$path"; exit 0 ;;
    module.xml | Dockerfile | docker-compose.yml | install.sh | reset.sh | ci/stack.sh | ci/tier.sh | ci/contract.py | ci/instance-changed.sh | ci/release-tree.sh | ci/release-check.sh | ci/public-check.sh | ci/bare-compose.yml | .dockerignore | .gitattributes) echo "$path"; exit 0 ;;
  esac
done <<EOT
$paths
EOT
echo "no instance code changed"
exit 1
