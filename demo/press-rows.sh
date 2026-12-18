#!/usr/bin/env bash
# The demo's purchase order lines by status, on the host or in a stack's folder: the read that demo/presses.py takes before and after
# its presses (DEMO_PRESSES_ROWS="bash demo/press-rows.sh"), so that it can show the rows are all before or all after.
#
#   bash demo/press-rows.sh
#
# It works in the folder that holds its demo/ folder (the repository root on the host, or a stack's folder), wherever it is started
# (demo/session.sh drops the caller's Compose variables). It runs as the user that runs the demo (bash 3.2, no root, no sudo). Its
# only way into the instance is docker compose exec -T iris iris session IRIS -U SC, with one read of SC_Data.PurchaseOrderLine
# (its status column): it sets, kills and saves nothing and writes no file.
#
# It prints one line for each status, `ROWS <status> <n>` (an empty status is `-`, a space in a status is `_`), and nothing else, and
# exits 0. When the instance cannot be read it prints `FAIL rows the instance could not be read` and exits 1. Any argument is a
# usage error (exit 2).
set -u
export LC_ALL=C

[ $# -eq 0 ] || { echo "usage: bash demo/press-rows.sh" >&2; exit 2; }

root=$(cd "$(dirname "$0")/.." && pwd) || exit 1
cd "$root" || exit 1
. "$root/demo/session.sh"

text='Set r = ##class(%SQL.Statement).%ExecDirect(, "SELECT status, COUNT(*) FROM SC_Data.PurchaseOrderLine GROUP BY status")
If r.%SQLCODE < 0 { Write !, "RES failed" Halt }
While r.%Next() { Set s = $Translate(r.%GetData(1), " ", "_") Write !, "RES ROWS ", $Select(s = "": "-", 1: s), " ", r.%GetData(2) }
Write !, "RES done"
Halt'

out=$(session SC "$text")
if ! printf '%s\n' "$out" | grep -qx 'done' || printf '%s\n' "$out" | grep -qx 'failed'; then
  echo "FAIL rows the instance could not be read"
  exit 1
fi
printf '%s\n' "$out" | grep '^ROWS '
exit 0
