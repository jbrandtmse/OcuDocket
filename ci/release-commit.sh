#!/usr/bin/env bash
# Builds the commit for main from a release tree (ci/release-tree.sh output). It adds objects to this repository's object store and
# writes one local ref, refs/release/candidate; it never pushes, tags or changes a remote, the index, the work tree or any other ref.
#
#   ci/release-commit.sh <tree> [--onto <rev> | --orphan]
#
# --onto <rev> makes <rev> the commit's only parent (for example origin/main: main then shows the release commit on its present
# history); --orphan (the default) makes a commit with no parent. The commit's tree is the release tree, every file of it, the files that
# .gitignore ignores (web/dist/ and contract/ocudocket-api.json) included. The files go into a temporary index as they are: no ignore
# rule, attribute or line-ending conversion applies. A file that is executable in the tree is executable in the commit.
# It refuses, with a message, and writes no commit and no ref, when:
#   - the tree has no web/dist/index.html (the screen's build, which ci/release-tree.sh makes);
#   - the tree's contract/ocudocket-api.json is missing or is not byte for byte the output of `ci/contract.py bundle` of the tree;
#   - `ci/steps.py check <tree>` fails (a release/steps list that names an unknown step, or health-view without 1);
#   - `ci/public-check.sh tree <tree>` fails (its FAIL lines are printed);
#   - the commit's tree does not hold exactly the tree's files, each under its path with the object that `git hash-object
#     --no-filters` wrote from its bytes (the bytes themselves are kept by --no-filters).
# Then it prints the commit, runs `ci/public-check.sh history` on it and prints the result: a history finding is the owner's decision
# (the owner may publish onto the present history, publish a history of one commit, or delete the findings first), so it does not
# refuse. A history check that cannot run to the end is not a clean history: it prints that and exits 1 without the push command.
# Last it prints the command with which the owner pushes the candidate.
set -u
set -o pipefail

usage() {
  echo "usage: ci/release-commit.sh <tree> [--onto <rev> | --orphan]" >&2
  exit 2
}

tree=""
onto=""
orphan=0
while [ $# -gt 0 ]; do
  case $1 in
    --onto)
      [ $# -ge 2 ] || usage
      [ "$orphan" -eq 0 ] && [ -z "$onto" ] || usage
      onto=$2
      shift 2
      ;;
    --orphan)
      [ -z "$onto" ] && [ "$orphan" -eq 0 ] || usage
      orphan=1
      shift
      ;;
    -*) usage ;;
    *)
      [ -z "$tree" ] || usage
      tree=$1
      shift
      ;;
  esac
done
[ -n "$tree" ] || usage
[ -d "$tree" ] || usage
tree=$(cd "$tree" && pwd)

root=$(cd "$(dirname "$0")/.." && pwd)
refuse() {
  echo "release-commit: $1" >&2
  exit 1
}

parent=""
if [ -n "$onto" ]; then
  parent=$(git -C "$root" rev-parse --verify --quiet "$onto^{commit}") || refuse "$onto is not a revision of this repository"
fi

# The screen's build, and the bundle, which is the contract's, byte for byte.
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-relcommit.XXXXXX") || exit 1
trap 'rm -rf "$scratch"' EXIT
if [ ! -f "$tree/web/dist/index.html" ]; then
  refuse "the tree has no web/dist/index.html: build the release tree with ci/release-tree.sh"
fi
if [ ! -f "$tree/contract/ocudocket-api.json" ]; then
  refuse "the bundle contract/ocudocket-api.json is missing from the tree"
fi
if ! python3 -I "$root/ci/contract.py" bundle "$scratch/bundle.json" "$tree" > "$scratch/bundle.out" 2>&1; then
  refuse "ci/contract.py bundle fails on the tree: $(head -n 3 "$scratch/bundle.out" | tr '\n' ' ')"
fi
if ! cmp -s "$scratch/bundle.json" "$tree/contract/ocudocket-api.json"; then
  refuse "the bundle contract/ocudocket-api.json is not what ci/contract.py bundle writes for the tree"
fi

# The steps list, and the public check of the tree.
if ! found=$(python3 -I "$root/ci/steps.py" check "$tree" 2>&1); then
  printf '%s\n' "$found" | grep '^FAIL' >&2
  refuse "ci/steps.py check fails on the tree"
fi
if ! found=$(bash "$root/ci/public-check.sh" tree "$tree" 2>&1); then
  printf '%s\n' "$found" | grep '^FAIL' >&2
  refuse "ci/public-check.sh tree fails on the tree"
fi

# The commit: every file of the tree goes into a temporary index as it is, with no ignore rule, attribute or line-ending conversion
# applied (the tree's .gitignore would leave out web/dist/ and the bundle; its .gitattributes would change a CRLF).
gitdir=$(git -C "$root" rev-parse --absolute-git-dir)
(cd "$tree" && find . -type f | sed 's|^\./||' | grep -v '^\.git/' | LC_ALL=C sort) > "$scratch/files.txt"
(cd "$tree" && find . -type f -perm -u+x | sed 's|^\./||' | grep -v '^\.git/' | LC_ALL=C sort) > "$scratch/exec.txt"
if ! (cd "$tree" && git --git-dir="$gitdir" hash-object -w --no-filters --stdin-paths < "$scratch/files.txt") > "$scratch/hashes.txt"; then
  refuse "git hash-object failed"
fi
python3 -I - "$scratch" > "$scratch/index-info" << 'PY' || refuse "the index could not be prepared"
import sys

read = lambda name: open(sys.argv[1] + "/" + name, "rb").read().split(b"\n")[:-1]
files, hashes, execs = read("files.txt"), read("hashes.txt"), set(read("exec.txt"))
assert files and len(files) == len(hashes)
sys.stdout.buffer.write(b"".join(b"%s %s\t%s\0" % (b"100755" if f in execs else b"100644", h, f) for f, h in zip(files, hashes)))
PY
export GIT_INDEX_FILE=$scratch/index
if ! git --git-dir="$gitdir" update-index --add -z --index-info < "$scratch/index-info"; then
  refuse "git update-index failed"
fi
newtree=$(git --git-dir="$gitdir" write-tree) || refuse "git write-tree failed"
unset GIT_INDEX_FILE

# The commit holds exactly the tree's files, each with the object written for it.
git --git-dir="$gitdir" -c core.quotepath=false ls-tree -r "$newtree" | awk -F'\t' '{ split($1, f, " "); print f[3] "\t" $2 }' | LC_ALL=C sort -t "$(printf '\t')" -k2 > "$scratch/committed.txt"
paste "$scratch/hashes.txt" "$scratch/files.txt" | LC_ALL=C sort -t "$(printf '\t')" -k2 > "$scratch/actual.txt"
if ! cmp -s "$scratch/committed.txt" "$scratch/actual.txt"; then
  refuse "a file of the commit differs from the tree's file: $(diff "$scratch/committed.txt" "$scratch/actual.txt" | grep '^>' | head -n 3 | cut -f2 | tr '\n' ' ')"
fi

message="Release: the checked release tree"
if [ -n "$parent" ]; then
  sha=$(git --git-dir="$gitdir" commit-tree "$newtree" -p "$parent" -m "$message") || refuse "git commit-tree failed"
else
  sha=$(git --git-dir="$gitdir" commit-tree "$newtree" -m "$message") || refuse "git commit-tree failed"
fi
git --git-dir="$gitdir" update-ref refs/release/candidate "$sha" || refuse "git update-ref failed, so refs/release/candidate does not name $sha"

echo "release-commit: candidate $sha (refs/release/candidate)"
if [ "$(grep -vxc 0 "$tree/release/steps")" -eq 0 ]; then
  echo "release-commit: note: release/steps lists only step 0, so this tree switches no later step on"
fi
history=$(bash "$root/ci/public-check.sh" history "$root" "$sha" 2>&1)
history_rc=$?
if grep -q '^FAIL' <<< "$history"; then
  grep '^FAIL' <<< "$history"
  echo "release-commit: the history check found the lines above. It is the owner's decision (publish onto the present history, publish a history of one commit, or remove the findings first); it does not stop the candidate."
elif [ "$history_rc" -ne 0 ]; then
  echo "release-commit: the history check did not run to the end (exit $history_rc): $(printf '%s\n' "$history" | tail -n 1)"
  echo "release-commit: the candidate stands, but its history is not checked: run ci/public-check.sh history before anything is pushed."
  exit 1
else
  echo "release-commit: public check of the history: ok"
fi
if [ -n "$parent" ]; then
  echo "release-commit: to publish, the owner runs: git push origin refs/release/candidate:refs/heads/main"
else
  echo "release-commit: to publish, the owner runs: git push --force-with-lease origin refs/release/candidate:refs/heads/main (the commit has no parent, so main's history is replaced)"
fi
