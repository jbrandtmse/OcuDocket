#!/usr/bin/env bash
# The one list of the tier 1 shell tests of .github/workflows/ci.yml: prints the ci/tests/*.test.sh files that one job runs, one per
# line, sorted, as paths relative to the repository root.
#
#   ci/tier1-files.sh static    every ci/tests/*.test.sh file except the demo ones and the checks one (the `static` job)
#   ci/tier1-files.sh demo      the ci/tests/demo-*.test.sh files (the `demo-tier1` job)
#   ci/tier1-files.sh checks    ci/tests/static-checks.test.sh alone (the `static-checks` job)
#
# Any other argument, or none, prints a usage line to stderr and exits 2. Every test file is in exactly one of the three lists.
set -u

root=$(cd "$(dirname "$0")/.." && pwd)
case ${1:-} in
  static | demo | checks) kind=$1 ;;
  *)
    echo "usage: ci/tier1-files.sh static|demo|checks" >&2
    exit 2
    ;;
esac
[ $# -eq 1 ] || { echo "usage: ci/tier1-files.sh static|demo|checks" >&2; exit 2; }

for path in "$root"/ci/tests/*.test.sh; do
  [ -e "$path" ] || continue
  name=${path##*/}
  case $name in
    demo-*) [ "$kind" = demo ] || continue ;;
    static-checks.test.sh) [ "$kind" = checks ] || continue ;;
    *) [ "$kind" = static ] || continue ;;
  esac
  printf 'ci/tests/%s\n' "$name"
done | LC_ALL=C sort
