#!/usr/bin/env bash
# Tier 1, hermetic: ci/instance-changed.sh in a temporary git repository. Pins one case for each rule: a change under src/, python/,
# contract/, data/, expected/, release/, docker/ or ci/tier2/, and a change of module.xml, Dockerfile, docker-compose.yml,
# install.sh, reset.sh, ci/stack.sh, ci/tier.sh, ci/contract.py, ci/instance-changed.sh, ci/release-tree.sh, ci/release-check.sh,
# ci/public-check.sh (the three scripts that assemble and check the tree the hosted install jobs install), .dockerignore or .gitattributes, each exits 0
# and prints its path; a change
# of docs/, web/, README.md, the workflow, ci/tier3/, ci/tests/ or ci/seams.txt exits 1 with "no instance code changed"; a diff of
# both kinds prints the instance path; an empty base, an all-zero base, a commit the repository does not have and a base that is
# not a hash all exit 0 with "unknown base"; and a wrong number of arguments exits 2. Every commit is checked to have landed with the
# change it was given, and git reads no global or system configuration (no signing, no hooks). Needs bash and git.
set -u
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-instance.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

repo=$tmp/repo
mkdir -p "$repo"
git -C "$repo" init -q
git -C "$repo" config user.email test@example.invalid
git -C "$repo" config user.name test
printf 'start\n' > "$repo/README.md"
# commit <message>: commits what is staged, with no signing and no hooks.
commit() { git -C "$repo" -c commit.gpgsign=false commit -q --no-verify -m "$1"; }
git -C "$repo" add -A
commit start
start=$(git -C "$repo" rev-parse HEAD)

# changed <path...>: commits a change of those paths on top of start; prints nothing. Leaves HEAD at the change, and stops the test
# when the commit did not land with exactly those paths.
changed() {
  git -C "$repo" checkout -q --detach "$start"
  for path in "$@"; do
    mkdir -p "$repo/$(dirname "$path")"
    printf 'change %s\n' "$RANDOM" >> "$repo/$path"
  done
  git -C "$repo" add -A
  commit change
  if [ "$(git -C "$repo" -c core.quotePath=false diff --no-renames --name-only "$start" HEAD | sort)" != "$(printf '%s\n' "$@" | sort)" ]; then
    echo "FAIL changed: the commit of $* did not land"
    exit 1
  fi
}

# run_script <base> <head>: sets out and rc.
run_script() {
  out=$(cd "$repo" && bash "$root/ci/instance-changed.sh" "$@" 2>&1)
  rc=$?
}

for path in src/OcuDocket/Core/X.cls python/ocudocket/x.py contract/x.json data/x.json expected/x.json release/x docker/x.sh ci/tier2/x.test.sh \
  module.xml Dockerfile docker-compose.yml install.sh reset.sh ci/stack.sh ci/tier.sh ci/contract.py ci/instance-changed.sh ci/release-tree.sh ci/release-check.sh ci/public-check.sh ci/bare-compose.yml \
  .dockerignore .gitattributes; do
  changed "$path"
  run_script "$start" HEAD
  if [ "$rc" -eq 0 ] && [ "$out" = "$path" ]; then pass "a change of $path is instance code"; else fail "a change of $path: rc $rc: $out"; fi
done

for path in docs/a.md web/src/a.ts README.md .github/workflows/ci.yml ci/tier3/x.test.sh ci/tests/x.test.sh ci/seams.txt ci/static-checks.sh; do
  changed "$path"
  run_script "$start" HEAD
  if [ "$rc" -eq 1 ] && [ "$out" = "no instance code changed" ]; then pass "a change of $path is not instance code"; else fail "a change of $path: rc $rc: $out"; fi
done

changed docs/a.md web/src/a.ts src/OcuDocket/Core/Y.cls
run_script "$start" HEAD
if [ "$rc" -eq 0 ] && [ "$out" = src/OcuDocket/Core/Y.cls ]; then pass "a change of docs, web and src prints the instance path"; else fail "a mixed change: rc $rc: $out"; fi

# A file moved out of src/ is a change of instance code, and so is a path that git would print quoted.
changed src/OcuDocket/Core/Z.cls
for_rename=$(git -C "$repo" rev-parse HEAD)
mkdir -p "$repo/docs"
git -C "$repo" mv src/OcuDocket/Core/Z.cls docs/Z.cls
commit move
run_script "$for_rename" HEAD
if [ "$rc" -eq 0 ] && [ "$out" = src/OcuDocket/Core/Z.cls ]; then pass "a file moved from src/ to docs/ is instance code"; else fail "a moved file: rc $rc: $out"; fi
changed "src/OcuDocket/Core/Caf$(printf '\303\251').cls"
run_script "$start" HEAD
if [ "$rc" -eq 0 ] && [ "$out" = "src/OcuDocket/Core/Caf$(printf '\303\251').cls" ]; then pass "a path with a non-ASCII character is instance code and is printed unquoted"; else fail "a non-ASCII path: rc $rc: $out"; fi

changed docs/a.md
for base in "" 0000000000000000000000000000000000000000 0 1111111111111111111111111111111111111111 not-a-hash; do
  run_script "$base" HEAD
  if [ "$rc" -eq 0 ] && [ "$out" = "unknown base" ]; then pass "the base '$base' is unknown, so tier 2 runs"; else fail "the base '$base': rc $rc: $out"; fi
done

run_script "$start"
if [ "$rc" -eq 2 ]; then pass "one argument exits 2"; else fail "one argument: rc $rc: $out"; fi
run_script
if [ "$rc" -eq 2 ]; then pass "no argument exits 2"; else fail "no argument: rc $rc: $out"; fi

[ "$fails" -eq 0 ]
