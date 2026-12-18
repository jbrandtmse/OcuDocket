#!/bin/sh
# After-start command, run by `iris-main --after` once IRIS is up, as the instance's user.
#   flag present      a capture or restore is pending, or its copy failed: nothing is done, and a `failed` written by the
#                     before-start command stays. The one exception is the flag `reload` with its saved copy back in place:
#                     it runs the install session below, and on RESULT OK the flag `capture` replaces `reload`.
#   saved/ present    the instance is captured: the version of the installed package must equal the image's. Then it writes
#                     the ready marker, last, and stops. A version that differs or cannot be read writes `failed`, no marker.
#   otherwise         the first install: it runs after-start.cos (IPM, then the package). On RESULT OK it writes the
#                     flag `capture` and sends TERM to process 1; the restart then captures. On RESULT FAILED it writes
#                     the plain reason to `failed` and to standard output, and writes no flag and no marker. The session's
#                     STEP, CHECK (one per passed dataset check), SKIP (a check that did not run) and RESULT lines go to
#                     the log and standard output in the order the session printed them; the reason of a failure has no `ERROR #<number>: ` prefix.
# Output goes to the log and standard output, never standard error. It always exits 0: any other exit code makes iris-main
# stop IRIS. OCUDOCKET_DURABLE, OCUDOCKET_SESSION_SCRIPT and OCUDOCKET_PKG_DIR exist only so that a test can supply its own files.
exec 2>/dev/null
D=${OCUDOCKET_DURABLE:-/durable}
S=$D/ocudocket
session_script=${OCUDOCKET_SESSION_SCRIPT:-/opt/ocudocket/docker/after-start.cos}
pkg_dir=${OCUDOCKET_PKG_DIR:-/opt/ocudocket/pkg}
mkdir -p "$S" 2>/dev/null

stamp() { date -u +%Y-%m-%dT%H:%M:%SZ; }
say() { printf '%s\n' "$*"; { printf '%s\n' "$*" >> "$S/log"; } 2>/dev/null; }
# put <name> <text>: writes $S/<name> through a temporary file and a rename.
put() { { printf '%s\n' "$2" > "$S/$1.tmp" && mv -f "$S/$1.tmp" "$S/$1"; } 2>/dev/null; }
# refuse <line>: the plain failure line, to `failed` and the log. No marker is written.
refuse() {
  put failed "$1"
  say "$1"
}

verb=
if [ -f "$S/flag" ]; then
  read -r verb < "$S/flag"
  if [ "$verb" != reload ] || [ -f "$S/failed" ] || [ ! -d "$S/saved" ]; then
    say "$(stamp) after-start: a flag is pending, nothing done"
    exit 0
  fi
fi

if [ -z "$verb" ] && [ -d "$S/saved" ]; then
  # A captured start: the installed package must be the image's package.
  want=$(sed -n 's/.*<Version>\([^<]*\)<\/Version>.*/\1/p' "$pkg_dir/module.xml" 2>/dev/null | head -n 1 | tr -d '\r ')
  have=$(iris session IRIS -U SC 2>/dev/null <<'COS' | tr -d '\r' | sed -n 's/^VERSION //p' | tail -n 1 | tr -d ' '
Zn "SC"
Set v="" Try { Set v=##class(%IPM.Storage.Module).NameOpen("ocudocket").VersionString } Catch e { }
Write !,"VERSION ",v,!
Halt
COS
)
  if [ -z "$want" ] || [ -z "$have" ]; then
    refuse "OcuDocket could not read the version of its installed package, so it is not ready. Run  docker compose restart iris  to try again, or install on a new volume."
  elif [ "$want" != "$have" ]; then
    refuse "This OcuDocket is version $want, but the saved copy on this volume holds version $have. Install on a new volume (docker compose down -v, then ./install.sh); on a test stack, run ci/stack.sh reload."
  elif put ready "$(stamp)"; then
    say "$(stamp) after-start: ready"
  else
    say "$(stamp) after-start: the ready marker could not be written"
  fi
  exit 0
fi

rm -f "$S/failed" 2>/dev/null
if [ "$verb" = reload ]; then
  say "$(stamp) after-start: reload install begins"
else
  say "$(stamp) after-start: first install begins"
fi
transcript=$(mktemp "${TMPDIR:-/tmp}/ocudocket-after-start.XXXXXX" 2>/dev/null) || transcript=/tmp/ocudocket-after-start.$$
iris session IRIS -U '%SYS' < "$session_script" > "$transcript" 2>&1
tr -d '\r' < "$transcript" | grep -E '^(STEP|CHECK|SKIP|RESULT) ' | while IFS= read -r line; do say "$line"; done
result=$(tr -d '\r' < "$transcript" | grep '^RESULT ' | tail -n 1)
rm -f "$transcript"

case $result in
  'RESULT OK'*)
    if put flag capture; then
      say "$(stamp) after-start: installed, capture requested, process 1 is stopped"
      kill -TERM 1 2>/dev/null
    else
      refuse "OcuDocket installed, but the capture flag could not be written."
    fi
    ;;
  'RESULT FAILED'*)
    reason=$(printf '%s' "${result#RESULT FAILED }" | sed 's/ERROR #[0-9][0-9]*: //g')
    refuse "OcuDocket could not be installed: $reason"
    ;;
  *)
    refuse "OcuDocket could not be installed: the install session ended without a result."
    ;;
esac
exit 0
