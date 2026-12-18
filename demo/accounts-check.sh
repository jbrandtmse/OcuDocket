#!/usr/bin/env bash
# The demo's account check, on the host: no account of the instance has had its password changed since the install ended.
#
#   bash demo/accounts-check.sh
#
# It works in the folder that holds its demo/ folder (the repository root on the host, or a stack's folder), wherever it is started,
# and that folder's .env names the Compose project: the caller's COMPOSE_FILE, COMPOSE_PROJECT_NAME, DEMO_VOLUME and
# OCUDOCKET_WEB_PORT are dropped. It only reads, through `docker compose exec -T iris iris session IRIS -U <namespace>`, as the user
# that runs the demo (bash 3.2, no root, no sudo; it writes no file, sets no global and changes nothing in the instance):
#   - in SC, the instant the installer ended: ^OcuDocket.Config("installEnded"), ISO 8601 UTC;
#   - in %SYS, the name and PasswordChangedDateTime of every account of Security.Users ($H in UTC).
# The two are compared in whole seconds, and the host's clock decides nothing. Every account is checked: the nine the image ships, the
# shared account and the service account.
#
# Output, one line, or one line per account that failed:
#   PASS accounts <n> accounts, no password changed since <installEnded>
#   FAIL accounts <name> password changed after the install
#   FAIL accounts <name> its password time could not be read
#   FAIL accounts the install has not ended
#   FAIL accounts the instance could not be read
# Exit codes: 0 pass, 1 a failure, 2 a usage error. Run it before any restore that follows the release test: a restore brings back
# the install's passwords, so the check reads the instance as it is now. Epic 30's release procedure runs it against the new volume
# before the gate is turned off.
set -u
export LC_ALL=C

if [ $# -ne 0 ]; then
  echo "usage: bash demo/accounts-check.sh" >&2
  exit 2
fi
root=$(cd "$(dirname "$0")/.." && pwd) || exit 1
cd "$root" || exit 1
. "$root/demo/session.sh"

sc_text='Set e = $Get(^OcuDocket.Config("installEnded"))
If e = "" { Write !, "RES ended none" } Else { Set h = $ZDateTimeH($Translate($Extract(e, 1, 19), "T", " "), 3, 1, , , , , , , , "") If h = "" { Write !, "RES ended none" } Else { Write !, "RES ended ", e, " ", ($Piece(h, ",", 1) * 86400) + ($Piece(h, ",", 2) \ 1) } }
Halt'
sys_text='Set rs = ##class(%ResultSet).%New("Security.Users:List")
Set sc = rs.Execute("*")
While rs.Next() { Set n = rs.Get("Name") If ##class(Security.Users).Exists(n, .u), $Length(u.PasswordChangedDateTime) { Write !, "RES account ", n, " ", ($Piece(u.PasswordChangedDateTime, ",", 1) * 86400) + ($Piece(u.PasswordChangedDateTime, ",", 2) \ 1) } Else { Write !, "RES account ", n, " missing" } } Write !, "RES done"
Halt'

unreadable() {
  echo "FAIL accounts the instance could not be read"
  exit 1
}

ended_lines=$(session SC "$sc_text")
ended_line=$(printf '%s\n' "$ended_lines" | grep '^ended ' | head -n 1)
[ -n "$ended_line" ] || unreadable
if [ "$ended_line" = "ended none" ]; then
  echo "FAIL accounts the install has not ended"
  exit 1
fi
ended_at=$(printf '%s\n' "$ended_line" | cut -d' ' -f2)
ended_secs=$(printf '%s\n' "$ended_line" | cut -d' ' -f3)
case $ended_at in
  [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z) ;;
  *) unreadable ;;
esac
case $ended_secs in '' | *[!0-9]*) unreadable ;; esac

account_lines=$(session %SYS "$sys_text")
printf '%s\n' "$account_lines" | grep -qx 'done' || unreadable

failed=0
total=0
while IFS= read -r line; do
  case $line in
    'account '*) ;;
    *) continue ;;
  esac
  rest=${line#account }
  name=${rest% *}
  secs=${rest##* }
  total=$((total + 1))
  case $secs in
    '' | *[!0-9]*) echo "FAIL accounts $name its password time could not be read"; failed=$((failed + 1)); continue ;;
  esac
  if [ "$secs" -gt "$ended_secs" ]; then
    echo "FAIL accounts $name password changed after the install"
    failed=$((failed + 1))
  fi
done <<EOT
$account_lines
EOT

[ "$total" -gt 0 ] || unreadable
if [ "$failed" -eq 0 ]; then
  echo "PASS accounts $total accounts, no password changed since $ended_at"
  exit 0
fi
exit 1
