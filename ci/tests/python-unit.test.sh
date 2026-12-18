#!/usr/bin/env bash
# Tier 1: the unit tests of python/ (the plug-in scan, the boundary conversion, the dataset fetch, the two dataset readers) with
# unittest on Python 3.12, the version the instance and the CI runner use. It picks python3.12, else python3, and fails unless the
# one it found is 3.12. Starts nothing and needs no instance. It first runs `python3 -I ci/dataset.py fetch`, which fills the host
# cache of the supplied dataset (a cached file whose bytes match is reused; the first run needs internet access to github.com), and
# the reader tests read the cache's files. Prints one PASS or FAIL line.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)

py=""
for candidate in python3.12 python3; do
  if command -v "$candidate" >/dev/null 2>&1 && [ "$("$candidate" -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null)" = 3.12 ]; then
    py=$candidate
    break
  fi
done
if [ -z "$py" ]; then
  echo "FAIL python/ unit tests: no Python 3.12 found (python3.12 or python3 must be version 3.12)"
  exit 1
fi

if ! fetched=$(python3 -I "$root/ci/dataset.py" fetch 2>&1); then
  echo "FAIL python/ unit tests: the dataset fetch failed: $(printf '%s\n' "$fetched" | grep '^FAIL' | head -n 3)"
  exit 1
fi

out=$(cd "$root/python" && PYTHONDONTWRITEBYTECODE=1 "$py" -I -B -m unittest discover -s tests -t . 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then
  echo "PASS python/ unit tests pass on Python 3.12 ($(printf '%s\n' "$out" | sed -n 's/^Ran \([0-9]*\) tests.*/\1/p') tests)"
else
  echo "FAIL python/ unit tests: $(printf '%s\n' "$out" | tail -n 25)"
  exit 1
fi
