#!/usr/bin/env bash
# Tier 1, hermetic: the container's healthcheck, before-start and after-start commands, run against a temporary folder
# (OCUDOCKET_DURABLE) and, for after-start, a fake `iris` that prints the text of OCUDOCKET_SESSION_SCRIPT. Pins:
#   - healthy only when the ready marker exists;
#   - before-start removes the ready marker and a failure message first, copies nothing with no flag, captures (saved copy,
#     capture time, reset number = the larger of the epoch seconds and the previous number + 1, flag removed), restores (saved
#     copy back, reset number + 1, restore time, flag removed), reloads (saved copy back, flag, number and restore time kept),
#     and on a failed copy, a missing saved copy, an empty or an unknown verb keeps the flag and the earlier folder and writes
#     one plain line to `failed`; it writes nothing to standard error and exits 0;
#   - before-start writes `started` (the run identity: boot id and process 1's start ticks, from OCUDOCKET_PROC here) after it
#     removes `failed`, at every start whatever the flag, an unreadable part left empty, and nothing to standard error;
#   - install.sh's container-side command, run over before-start's record and the same process files, answers that record and
#     an equal current identity ("-" for a missing record or an unreadable current identity; a CRLF record reads the same);
#   - after-start does nothing while a flag is pending (a `failed` stays), runs the install for the flag `reload` and turns it
#     into `capture`, checks the installed version of a captured start before it writes the ready marker (last), refuses a
#     version that differs or cannot be read, and on a failed install session (or none) writes the plain reason to `failed`,
#     no flag and no marker, nothing to standard error, exit 0; the install session's CHECK lines (the passed dataset checks) go to the log
#     and standard output in order with its STEP lines and its SKIP lines (a check that did not run), and a failure reason has no `ERROR #<number>: ` prefix.
#   - DW-792, U-271: the worst-case RESULT text, built from the source templates with the state's real opening, comes through the cut
#     that docker/after-start.cos applies whole, ends with RemainsMessage's remedy, and its full length is printed.
# The first-install OK branch of after-start stops process 1 and runs only in the install tier; the reload OK case runs here
# only where this user cannot signal process 1 (not root, and not the owner of process 1), so the signal fails harmlessly.
# Each case builds its own folder. Needs bash and python3.
set -u
# The fake iris answers the version query from FAKE_VERSION, which only the cases set.
unset FAKE_VERSION

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-container.XXXXXX") || exit 1
trap 'chmod -R u+w "$tmp" 2>/dev/null; rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# fresh <name>: a new durable folder with an instance folder holding one file; sets D (the durable folder) and S (the sibling).
fresh() {
  D=$tmp/$1
  S=$D/ocudocket
  mkdir -p "$D/iris" "$S"
  printf 'one\n' > "$D/iris/data"
}

# run_script <script> [env...]: runs a container script under sh with OCUDOCKET_DURABLE=$D; sets rc, out and err.
run_script() {
  local script=$1
  shift
  out=$(env OCUDOCKET_DURABLE="$D" "$@" sh "$root/docker/$script" 2>"$tmp/stderr")
  rc=$?
  err=$(cat "$tmp/stderr")
}

# The healthcheck.
fresh health
run_script healthcheck.sh
if [ "$rc" -ne 0 ]; then pass "healthcheck: not healthy while there is no ready marker"; else fail "healthcheck: healthy with no ready marker"; fi
touch "$S/ready"
run_script healthcheck.sh
if [ "$rc" -eq 0 ]; then pass "healthcheck: healthy once the ready marker exists"; else fail "healthcheck: not healthy with the ready marker"; fi

# before-start with no flag: the marker and a failure message go, nothing is copied.
fresh noflag
touch "$S/ready"
printf 'old failure\n' > "$S/failed"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/ready" ] && [ ! -e "$S/failed" ] && [ ! -e "$S/saved" ] && [ ! -e "$S/capture-time" ]; then
  pass "before-start, no flag: ready and failed removed, nothing copied, no stderr, exit 0"
else
  fail "before-start, no flag: rc $rc, err '$err', files: $(ls "$S" | tr '\n' ' ')"
fi

# The run identity: a fake process folder stands for /proc (a boot id and process 1's stat line, whose command name itself
# holds ") ", so only the text after the last ") " counts: the start time is field 22).
mkproc() { # <dir> <boot id> <start ticks>
  mkdir -p "$1/sys/kernel/random" "$1/1"
  printf '%s\n' "$2" > "$1/sys/kernel/random/boot_id"
  printf '1 (iris) (main) S 0 1 1 0 -1 4194560 100 0 0 0 1 1 0 0 20 0 3 0 %s 12345678 500 18446744073709551615\n' "$3" > "$1/1/stat"
}
mkproc "$tmp/proc-a" 0123abcd-0000-4000-8000-00000000cafe 987654
mkproc "$tmp/proc-b" 0123abcd-0000-4000-8000-00000000cafe 987999
mkdir -p "$tmp/proc-none"
for flagcase in none capture restore reload unknown empty; do
  fresh "ident-$flagcase"
  mkdir -p "$S/saved"
  printf 'old:1\n' > "$S/started"
  case $flagcase in
    none) ;;
    unknown) printf 'bogus\n' > "$S/flag" ;;
    empty) : > "$S/flag" ;;
    *) printf '%s\n' "$flagcase" > "$S/flag" ;;
  esac
  run_script before-start.sh OCUDOCKET_PROC="$tmp/proc-a"
  if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/started" 2>/dev/null)" = "0123abcd-0000-4000-8000-00000000cafe:987654" ]; then
    pass "before-start, flag $flagcase: started holds the boot id and process 1's start ticks, no stderr, exit 0"
  else
    fail "before-start, flag $flagcase: rc $rc, err '$err', started '$(cat "$S/started" 2>/dev/null)'"
  fi
done
# Another run of the container (other start ticks) replaces the record.
fresh ident-later
printf '0123abcd-0000-4000-8000-00000000cafe:987654\n' > "$S/started"
run_script before-start.sh OCUDOCKET_PROC="$tmp/proc-b"
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/started")" = "0123abcd-0000-4000-8000-00000000cafe:987999" ] && [ ! -e "$S/started.tmp" ]; then
  pass "before-start, a later start: started is replaced by the new run's identity, no temporary file left"
else
  fail "before-start, a later start: rc $rc, err '$err', started '$(cat "$S/started" 2>/dev/null)'"
fi
# A boot id keeps only hex digits and hyphens, and a start time that is not a whole number is written empty.
mkproc "$tmp/proc-garbage" '0a1b!!--x' '12x'
fresh ident-garbage
run_script before-start.sh OCUDOCKET_PROC="$tmp/proc-garbage"
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/started" 2>/dev/null)" = "0a1b--:" ]; then
  pass "before-start, odd process files: the boot id is cleaned to hex and hyphens, a non-numeric start time is written empty"
else
  fail "before-start, odd process files: rc $rc, err '$err', started '$(cat "$S/started" 2>/dev/null)'"
fi
# An unreadable part is written empty (here both), and nothing reaches standard error.
fresh ident-unreadable
run_script before-start.sh OCUDOCKET_PROC="$tmp/proc-none"
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/started" 2>/dev/null)" = ":" ]; then
  pass "before-start, no readable process files: started is ':' (both parts empty), no stderr, exit 0"
else
  fail "before-start, no readable process files: rc $rc, err '$err', started '$(cat "$S/started" 2>/dev/null)'"
fi
# The order: when `failed` is removed, `started` still holds the earlier record (a copy of rm in front of the real one traces it).
real_rm=$(command -v rm)
mkdir -p "$tmp/rmbin"
cat > "$tmp/rmbin/rm" <<'EOS'
#!/bin/sh
for a in "$@"; do
  case $a in
    */failed) echo "rm-failed started=$(cat "$OCD_SDIR/started" 2>/dev/null || echo none)" >> "$OCD_TRACE" ;;
  esac
done
exec "$OCD_REAL_RM" "$@"
EOS
chmod +x "$tmp/rmbin/rm"
fresh ident-order
printf 'old:1\n' > "$S/started"
printf 'old failure\n' > "$S/failed"
: > "$tmp/rm-trace"
run_script before-start.sh OCUDOCKET_PROC="$tmp/proc-a" PATH="$tmp/rmbin:$PATH" OCD_SDIR="$S" OCD_TRACE="$tmp/rm-trace" OCD_REAL_RM="$real_rm"
if [ "$rc" -eq 0 ] && [ "$(head -n 1 "$tmp/rm-trace")" = "rm-failed started=old:1" ] && [ ! -e "$S/failed" ] \
  && [ "$(cat "$S/started" 2>/dev/null)" = "0123abcd-0000-4000-8000-00000000cafe:987654" ]; then
  pass "before-start, order: failed is removed while started still holds the earlier record, then started is written"
else
  fail "before-start, order: rc $rc, trace '$(cat "$tmp/rm-trace")', failed '$(cat "$S/failed" 2>/dev/null)', started '$(cat "$S/started" 2>/dev/null)'"
fi

# The reader agrees with the writer: install.sh's own container-side command (taken from its text, evaluated only when it ends
# with its closing cat line), its /durable and /proc paths pointed at this case's folders, answers "<recorded> <current>" and
# the text. Over before-start's record and the same process files the two are equal; a missing record is "-", a record with
# Windows line endings reads the same, and a current identity it cannot read (an empty process folder) is "-".
marker_text=$(sed -n "/^marker_command='/,/^cat \"\$f\"'/p" "$root/install.sh")
marker_command=
case $marker_text in *"cat \"\$f\"'") eval "$marker_text" ;; esac
reader() { # <process folder>: sets got
  got=$(sh -c "$(printf '%s\n' "$marker_command" | sed "s#/proc/#@P@/#g; s#/durable/#@D@/#g; s#@P@#$1#g; s#@D@#$D#g")" 2>/dev/null)
}
fresh ident-reader
run_script before-start.sh OCUDOCKET_PROC="$tmp/proc-a"
printf 'this run failed\n' > "$S/failed"
id=0123abcd-0000-4000-8000-00000000cafe:987654
nl=$'\n'
reader "$tmp/proc-a"; same=$got
mv "$S/started" "$S/started.keep"; reader "$tmp/proc-a"; norecord=$got
printf '%s\r\n' "$id" > "$S/started"; reader "$tmp/proc-a"; crlf=$got
mv -f "$S/started.keep" "$S/started"; reader "$tmp/proc-none"; nocurrent=$got
if [ "$same" = "$id $id${nl}this run failed" ] && [ "$norecord" = "- $id${nl}this run failed" ] && [ "$crlf" = "$id $id${nl}this run failed" ] \
  && [ "$nocurrent" = "$id -${nl}this run failed" ]; then
  pass "install.sh's container-side read, over before-start's record: equal identities, '-' for no record or no readable current identity"
else
  fail "install.sh's container-side read: same '$same', no record '$norecord', crlf '$crlf', no current '$nocurrent'"
fi

# Capture.
fresh capture
printf 'capture\n' > "$S/flag"
touch "$S/ready"
run_script before-start.sh
cap=$(cat "$S/capture-time" 2>/dev/null)
num=$(cat "$S/reset-number" 2>/dev/null)
epoch_ok=$(python3 - "$cap" "$num" <<'PY'
import calendar, re, sys, time
cap, num = sys.argv[1:3]
ok = bool(re.match(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$", cap)) and num.isdigit() and str(calendar.timegm(time.strptime(cap, "%Y-%m-%dT%H:%M:%SZ"))) == num
print("yes" if ok else "no")
PY
)
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/saved/data" 2>/dev/null)" = one ] && [ "$epoch_ok" = yes ] && [ ! -e "$S/flag" ] && [ ! -e "$S/ready" ] && [ ! -e "$S/saved.tmp" ]; then
  pass "before-start, capture: saved copy, capture time, reset number = its epoch seconds, flag removed"
else
  fail "before-start, capture: rc $rc, err '$err', capture-time '$cap', reset-number '$num', files: $(ls "$S" | tr '\n' ' ')"
fi

# Restore, from a fixture of its own: the saved copy comes back, the reset number goes up by one, the capture time stays,
# the restore time is set.
fresh restore
mkdir -p "$S/saved"
printf 'one\n' > "$S/saved/data"
printf 'two\n' > "$D/iris/data"
printf '2026-12-01T10:00:00Z\n' > "$S/capture-time"
printf '1796119200\n' > "$S/reset-number"
printf 'restore\n' > "$S/flag"
run_script before-start.sh
cap2=$(cat "$S/capture-time" 2>/dev/null)
num2=$(cat "$S/reset-number" 2>/dev/null)
rest=$(cat "$S/restore-time" 2>/dev/null)
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$D/iris/data" 2>/dev/null)" = one ] && [ "$num2" = 1796119201 ] && [ "$cap2" = 2026-12-01T10:00:00Z ] \
  && printf '%s' "$rest" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z$' && [ ! -e "$S/flag" ] && [ ! -e "$D/iris.tmp" ]; then
  pass "before-start, restore: data back, reset number plus 1, restore time set, flag removed"
else
  fail "before-start, restore: rc $rc, err '$err', data '$(cat "$D/iris/data" 2>/dev/null)', reset-number '$num2' (was 1796119200), restore-time '$rest'"
fi

# A restore with no saved copy keeps the flag and the data.
fresh nosaved
printf 'restore\n' > "$S/flag"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ -e "$S/flag" ] && [ "$(cat "$D/iris/data")" = one ] && [ ! -e "$D/iris.tmp" ]; then
  pass "before-start, restore with no saved copy: the flag is kept, the data is untouched, no stderr, exit 0"
else
  fail "before-start, restore with no saved copy: rc $rc, err '$err', files: $(ls "$S" | tr '\n' ' ')"
fi

# An unknown verb changes nothing.
fresh unknown
printf 'bogus\n' > "$S/flag"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ -e "$S/flag" ] && [ ! -e "$S/saved" ] && [ "$(cat "$D/iris/data")" = one ]; then
  pass "before-start, unknown flag: nothing copied, no stderr, exit 0"
else
  fail "before-start, unknown flag: rc $rc, err '$err', files: $(ls "$S" | tr '\n' ' ')"
fi

# failed_ok <flag verb>: `failed` is one plain line that holds no path of this folder and no password-like text.
failed_ok() {
  [ -f "$S/failed" ] && [ "$(wc -l < "$S/failed" | tr -d ' ')" = 1 ] && ! grep -qF "$D" "$S/failed" && ! grep -qF '/durable' "$S/failed" \
    && ! grep -qiE 'password|error #|<[A-Z]+>' "$S/failed"
}

# A root-owned obstacle cannot be made here; a folder that holds a file and cannot be written stands for it. As root it cannot
# stop anything, so those cases are skipped.
obstacle() { # obstacle <folder>
  mkdir -p "$1" && printf 'x\n' > "$1/file" && chmod 555 "$1"
}
is_root=0
if [ "$(id -u)" -eq 0 ]; then is_root=1; fi

# A capture whose copy fails (the source is gone): the flag and the earlier saved copy stay, the log and failed say so.
fresh capfail
rm -rf "$D/iris"
mkdir -p "$S/saved"
printf 'earlier\n' > "$S/saved/data"
printf '5\n' > "$S/reset-number"
printf 'capture\n' > "$S/flag"
printf 'earlier\n' > "$S/ready"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/flag")" = capture ] && [ "$(cat "$S/saved/data")" = earlier ] && [ "$(cat "$S/reset-number")" = 5 ] \
  && failed_ok && grep -q 'capture FAILED' "$S/log" && [ ! -e "$S/ready" ]; then
  pass "before-start, capture copy fails: flag and earlier saved copy kept, failed holds one plain line, log says FAILED"
else
  fail "before-start, capture copy fails: rc $rc, err '$err', failed '$(cat "$S/failed" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
fi

# A capture whose temporary name cannot be removed counts as a failed copy; once the obstacle is gone the capture completes.
if [ "$is_root" -eq 1 ]; then
  echo "SKIP before-start, capture with an obstacle: this test runs as root, which no folder permission stops"
else
  fresh capobstacle
  obstacle "$S/saved.tmp"
  printf 'capture\n' > "$S/flag"
  run_script before-start.sh
  if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/flag")" = capture ] && [ ! -e "$S/saved" ] && failed_ok && grep -q 'capture FAILED' "$S/log"; then
    pass "before-start, capture with an unremovable temporary name: flag kept, no saved copy, failed written"
  else
    fail "before-start, capture with an obstacle: rc $rc, err '$err', files: $(ls "$S" | tr '\n' ' ')"
  fi
  chmod -R u+w "$S/saved.tmp"
  rm -rf "$S/saved.tmp"
  run_script before-start.sh
  if [ "$rc" -eq 0 ] && [ ! -e "$S/flag" ] && [ ! -e "$S/failed" ] && [ "$(cat "$S/saved/data" 2>/dev/null)" = one ]; then
    pass "before-start, capture after the obstacle is removed: the copy completes, the flag and failed are gone"
  else
    fail "before-start, capture after the obstacle: rc $rc, files: $(ls "$S" | tr '\n' ' ')"
  fi
fi

# A restore whose copy fails (the temporary name cannot be removed): the live folder, the flag and the number stay.
if [ "$is_root" -eq 1 ]; then
  echo "SKIP before-start, restore with an obstacle: this test runs as root, which no folder permission stops"
else
  fresh resfail
  mkdir -p "$S/saved"
  printf 'saved\n' > "$S/saved/data"
  printf 'live\n' > "$D/iris/data"
  printf '7\n' > "$S/reset-number"
  printf 'restore\n' > "$S/flag"
  obstacle "$D/iris.tmp"
  run_script before-start.sh
  if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/flag")" = restore ] && [ "$(cat "$D/iris/data")" = live ] && [ "$(cat "$S/reset-number")" = 7 ] \
    && [ ! -e "$S/restore-time" ] && failed_ok && grep -q 'restore FAILED' "$S/log"; then
    pass "before-start, restore copy fails: live folder, flag and reset number kept, failed written"
  else
    fail "before-start, restore copy fails: rc $rc, err '$err', data '$(cat "$D/iris/data" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
  fi
  chmod -R u+w "$D/iris.tmp"
  rm -rf "$D/iris.tmp"
  run_script before-start.sh
  if [ "$rc" -eq 0 ] && [ ! -e "$S/flag" ] && [ ! -e "$S/failed" ] && [ "$(cat "$D/iris/data")" = saved ] && [ "$(cat "$S/reset-number")" = 8 ]; then
    pass "before-start, restore after the obstacle is removed: the copy completes, reset number plus 1"
  else
    fail "before-start, restore after the obstacle: rc $rc, data '$(cat "$D/iris/data" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
  fi
fi

# Restore, reload and an unknown or empty verb leave a plain line in failed and the flag in place.
fresh nosaved2
printf 'restore\n' > "$S/flag"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/flag")" = restore ] && failed_ok && grep -q 'no saved copy\|there is none' "$S/failed"; then
  pass "before-start, restore with no saved copy: failed names the cause, flag kept"
else
  fail "before-start, restore with no saved copy: failed '$(cat "$S/failed" 2>/dev/null)'"
fi
fresh reloadnosaved
printf 'reload\n' > "$S/flag"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$S/flag")" = reload ] && failed_ok && grep -q 'reload' "$S/failed"; then
  pass "before-start, reload with no saved copy: failed names the cause, flag kept"
else
  fail "before-start, reload with no saved copy: failed '$(cat "$S/failed" 2>/dev/null)'"
fi
fresh bogus2
printf 'bogus\n' > "$S/flag"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ "$(cat "$S/flag")" = bogus ] && failed_ok && grep -q "'bogus'" "$S/failed"; then
  pass "before-start, unknown flag: failed quotes the verb, flag kept"
else
  fail "before-start, unknown flag: failed '$(cat "$S/failed" 2>/dev/null)'"
fi
fresh emptyflag
: > "$S/flag"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -f "$S/flag" ] && failed_ok && grep -q 'empty' "$S/failed"; then
  pass "before-start, empty flag: failed says it is empty, flag kept"
else
  fail "before-start, empty flag: failed '$(cat "$S/failed" 2>/dev/null)'"
fi
fresh oddflag
printf 'a/b;$(x)\n' > "$S/flag"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -z "$err" ] && failed_ok && ! grep -qF '$(' "$S/failed"; then
  pass "before-start, a flag with odd characters: they are not echoed raw"
else
  fail "before-start, a flag with odd characters: failed '$(cat "$S/failed" 2>/dev/null)'"
fi

# Reload: the saved copy comes back, and the flag, the reset number and the restore time stay.
fresh reload
mkdir -p "$S/saved"
printf 'one\n' > "$S/saved/data"
printf 'two\n' > "$D/iris/data"
printf '2026-12-01T10:00:00Z\n' > "$S/capture-time"
printf '1796119200\n' > "$S/reset-number"
printf '2026-12-01T10:30:00Z\n' > "$S/restore-time"
printf 'reload\n' > "$S/flag"
touch "$S/ready"
printf 'old failure\n' > "$S/failed"
run_script before-start.sh
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ "$(cat "$D/iris/data")" = one ] && [ "$(cat "$S/flag")" = reload ] && [ "$(cat "$S/reset-number")" = 1796119200 ] \
  && [ "$(cat "$S/restore-time")" = 2026-12-01T10:30:00Z ] && [ ! -e "$S/ready" ] && [ ! -e "$S/failed" ] && [ ! -e "$D/iris.tmp" ] && [ ! -e "$D/iris.old" ]; then
  pass "before-start, reload: data back, flag, reset number and restore time kept, ready and failed removed"
else
  fail "before-start, reload: rc $rc, err '$err', data '$(cat "$D/iris/data" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
fi

# The capture's number is the larger of its epoch seconds and the previous number + 1.
fresh maxrule
printf '99999999999\n' > "$S/reset-number"
printf 'capture\n' > "$S/flag"
run_script before-start.sh
if [ "$(cat "$S/reset-number")" = 100000000000 ] && [ ! -e "$S/flag" ]; then
  pass "before-start, capture after a larger number: previous plus 1"
else
  fail "before-start, capture max rule: reset-number '$(cat "$S/reset-number" 2>/dev/null)'"
fi
fresh maxrule2
printf '5\n' > "$S/reset-number"
printf 'capture\n' > "$S/flag"
run_script before-start.sh
now_epoch=$(date -u +%s)
num=$(cat "$S/reset-number")
if [ "$num" -le "$now_epoch" ] && [ "$num" -ge $((now_epoch - 30)) ]; then
  pass "before-start, capture after a small number: its epoch seconds"
else
  fail "before-start, capture after a small number: reset-number '$num'"
fi

# Five restores, then a new capture on the same volume: the numbers only go up, each restore by exactly 1.
fresh sequence
printf 'capture\n' > "$S/flag"
run_script before-start.sh
seq_numbers=$(cat "$S/reset-number")
prev=$seq_numbers
seq_ok=yes
i=0
while [ "$i" -lt 5 ]; do
  printf 'restore\n' > "$S/flag"
  run_script before-start.sh
  cur=$(cat "$S/reset-number")
  if [ "$cur" != "$((prev + 1))" ]; then seq_ok=no; fi
  prev=$cur
  i=$((i + 1))
done
printf 'capture\n' > "$S/flag"
run_script before-start.sh
last=$(cat "$S/reset-number")
if [ "$seq_ok" = yes ] && [ "$last" -gt "$prev" ] && [ ! -e "$S/restore-time" ]; then
  pass "before-start, five restores then a capture: plus 1 each, then higher still, never repeated"
else
  fail "before-start, restore sequence: ok $seq_ok, restores ended at $prev, capture wrote $last"
fi

# after-start: a fake `iris` that prints its standard input, so a session script file stands for the install session's output.
# For the version query (a script that opens the package record) it prints `VERSION $FAKE_VERSION`, or nothing when that is
# unset. Where an install must not run, the session prints no result, so a regression shows up as a `failed` file.
mkdir -p "$tmp/bin" "$tmp/pkg"
cat > "$tmp/bin/iris" <<'EOS'
#!/bin/sh
in=$(cat)
case $in in
  *'NameOpen("ocudocket")'*)
    if [ -n "${FAKE_VERSION-}" ]; then printf 'VERSION %s\n' "$FAKE_VERSION"; fi
    ;;
  *) printf '%s\n' "$in" ;;
esac
EOS
chmod +x "$tmp/bin/iris"
printf '<Module>\n  <Version>0.2.0</Version>\n</Module>\n' > "$tmp/pkg/module.xml"
printf 'no result line here\n' > "$tmp/none.txt"
printf 'STEP package FAILED\nRESULT FAILED the package did not load: a reason\n' > "$tmp/failed.txt"

fresh pending
printf 'capture\n' > "$S/flag"
run_script after-start.sh PATH="$tmp/bin:$PATH" OCUDOCKET_SESSION_SCRIPT="$tmp/none.txt"
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/ready" ] && [ ! -e "$S/failed" ] && [ "$(cat "$S/flag")" = capture ]; then
  pass "after-start, flag pending: nothing done"
else
  fail "after-start, flag pending: rc $rc, err '$err', files: $(ls "$S" | tr '\n' ' ')"
fi

# run_after <session script> [env...]: after-start with the fake iris, the fake package folder and that session script.
run_after() {
  local script=$1
  shift
  run_script after-start.sh PATH="$tmp/bin:$PATH" OCUDOCKET_SESSION_SCRIPT="$script" OCUDOCKET_PKG_DIR="$tmp/pkg" "$@"
}

# A captured start, same version: nothing is loaded, the ready marker is written last.
fresh saved
mkdir -p "$S/saved"
run_after "$tmp/none.txt" FAKE_VERSION=0.2.0
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ -f "$S/ready" ] && [ ! -e "$S/flag" ] && [ ! -e "$S/failed" ] && ! grep -q 'install begins' "$S/log"; then
  pass "after-start, saved copy of the same version: the ready marker is written, no install is run"
else
  fail "after-start, saved copy of the same version: rc $rc, err '$err', files: $(ls "$S" | tr '\n' ' ')"
fi

# A captured start of another version: no marker, a plain line naming both versions, the installed version untouched.
fresh otherversion
mkdir -p "$S/saved"
run_after "$tmp/none.txt" FAKE_VERSION=0.1.0
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/ready" ] && [ "$(wc -l < "$S/failed" | tr -d ' ')" = 1 ] \
  && grep -qF '0.2.0' "$S/failed" && grep -qF '0.1.0' "$S/failed" && grep -q 'new volume' "$S/failed" && grep -q 'ci/stack.sh reload' "$S/failed" \
  && ! grep -q "$D" "$S/failed" && ! grep -q 'install begins' "$S/log"; then
  pass "after-start, saved copy of another version: no marker, failed names both versions, no install is run"
else
  fail "after-start, saved copy of another version: rc $rc, err '$err', failed '$(cat "$S/failed" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
fi

# The installed version cannot be read, or the image's version cannot.
fresh unreadable
mkdir -p "$S/saved"
run_after "$tmp/none.txt"
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/ready" ] && grep -q 'could not read the version' "$S/failed"; then
  pass "after-start, the installed version cannot be read: no marker, failed holds a plain line"
else
  fail "after-start, the installed version cannot be read: rc $rc, err '$err', files: $(ls "$S" | tr '\n' ' ')"
fi
fresh nomodule
mkdir -p "$S/saved"
run_after "$tmp/none.txt" FAKE_VERSION=0.2.0 OCUDOCKET_PKG_DIR="$tmp/no-such-pkg"
if [ "$rc" -eq 0 ] && [ ! -e "$S/ready" ] && grep -q 'could not read the version' "$S/failed"; then
  pass "after-start, the image's version cannot be read: no marker, failed holds a plain line"
else
  fail "after-start, the image's version cannot be read: rc $rc, files: $(ls "$S" | tr '\n' ' ')"
fi

# A flag left behind (its copy failed): nothing is installed, no marker, and the `failed` of before-start stays.
for verb in capture restore reload; do
  fresh "left-$verb"
  mkdir -p "$S/saved"
  printf '%s\n' "$verb" > "$S/flag"
  printf 'the copy failed\n' > "$S/failed"
  run_after "$tmp/none.txt" FAKE_VERSION=0.2.0
  if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/ready" ] && [ "$(cat "$S/flag")" = "$verb" ] && [ "$(cat "$S/failed")" = 'the copy failed' ] && ! grep -q 'install begins' "$S/log"; then
    pass "after-start, flag $verb left with a failed: nothing done, the failed stays, no marker"
  else
    fail "after-start, flag $verb left with a failed: rc $rc, err '$err', failed '$(cat "$S/failed" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
  fi
done

# (QA) Nothing reaches standard error, even when the system answers with an error: a flag that cannot be read (no file
# permission stops root, so as root the case is skipped). Both commands exit 0 and print nothing on standard error.
if [ "$is_root" -eq 1 ]; then
  echo "SKIP stderr with an unreadable flag: this test runs as root, which no file permission stops"
else
  for cmd in before-start after-start; do
    fresh "unreadable-$cmd"
    mkdir -p "$S/saved"
    printf 'restore\n' > "$S/flag"
    chmod 000 "$S/flag"
    if [ "$cmd" = after-start ]; then run_after "$tmp/none.txt" FAKE_VERSION=0.2.0; else run_script before-start.sh; fi
    chmod 600 "$S/flag"
    if [ "$rc" -eq 0 ] && [ -z "$err" ]; then
      pass "$cmd, a flag that cannot be read: exit 0 and nothing on standard error"
    else
      fail "$cmd, a flag that cannot be read: rc $rc, err '$err'"
    fi
  done
fi

# A reload whose install session fails: failed written, the flag stays, no marker.
fresh reloadfailed
mkdir -p "$S/saved"
printf 'reload\n' > "$S/flag"
run_after "$tmp/failed.txt" FAKE_VERSION=0.2.0
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/ready" ] && [ "$(cat "$S/flag")" = reload ] && grep -q 'the package did not load: a reason' "$S/failed" && grep -q 'reload install begins' "$S/log"; then
  pass "after-start, reload FAILED: the plain reason in failed, the flag reload kept, no marker"
else
  fail "after-start, reload FAILED: rc $rc, err '$err', flag '$(cat "$S/flag" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
fi

# A reload whose install session is OK: the flag becomes capture and no marker is written. It stops process 1, so it runs only
# where that signal cannot arrive: this user is neither root nor the owner of process 1.
printf 'RESULT OK 0.2.0\n' > "$tmp/ok.txt"
if kill -0 1 2>/dev/null; then
  echo "SKIP after-start, reload OK: this user can signal process 1, which the case would stop"
else
  fresh reloadok
  mkdir -p "$S/saved"
  printf 'reload\n' > "$S/flag"
  run_after "$tmp/ok.txt" FAKE_VERSION=0.2.0
  if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/ready" ] && [ ! -e "$S/failed" ] && [ "$(cat "$S/flag")" = capture ] && ! grep -q 'after-start: ready' "$S/log"; then
    pass "after-start, reload OK: the flag reload becomes capture, no marker"
  else
    fail "after-start, reload OK: rc $rc, err '$err', flag '$(cat "$S/flag" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
  fi
fi

fresh failed
run_script after-start.sh PATH="$tmp/bin:$PATH" OCUDOCKET_SESSION_SCRIPT="$tmp/failed.txt"
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/ready" ] && [ ! -e "$S/flag" ] \
  && grep -qx 'OcuDocket could not be installed: the package did not load: a reason' "$S/failed" \
  && printf '%s\n' "$out" | grep -q 'the package did not load: a reason'; then
  pass "after-start, install failed: the plain reason in failed and on stdout, no flag, no marker, no stderr, exit 0"
else
  fail "after-start, install failed: rc $rc, err '$err', failed '$(cat "$S/failed" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
fi

# The session's CHECK lines reach the log and standard output with the STEP lines, in the order printed, and a failure text with an
# ERROR #<number>: prefix gives a failed line without it.
fresh checks
printf 'STEP package loaded\nCHECK SC_Data.Carrier holds 3 rows, as carriers.csv says\nCHECK SC_Data.Customer holds 10 rows, as customers.csv says\nnoise that is not a protocol line\nRESULT FAILED the package did not load: ERROR #5001: OcuDocket was not installed: ERROR #5001: SC_Data.Product (products.csv) holds 23 rows after the load.\n' > "$tmp/checks.txt"
run_script after-start.sh PATH="$tmp/bin:$PATH" OCUDOCKET_SESSION_SCRIPT="$tmp/checks.txt"
step_line=$(grep -n '^STEP package loaded$' "$S/log" | head -n 1 | cut -d: -f1)
first_line=$(grep -n '^CHECK SC_Data.Carrier ' "$S/log" | head -n 1 | cut -d: -f1)
second_line=$(grep -n '^CHECK SC_Data.Customer ' "$S/log" | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ -n "$step_line" ] && [ -n "$first_line" ] && [ -n "$second_line" ] && [ "$step_line" -lt "$first_line" ] && [ "$first_line" -lt "$second_line" ] \
  && ! grep -q 'noise that is not' "$S/log" && printf '%s\n' "$out" | grep -q '^CHECK SC_Data.Carrier holds 3 rows'; then
  pass "after-start: the CHECK lines of the install session are in the log and on stdout, in order, with the STEP lines"
else
  fail "after-start, CHECK lines: rc $rc, err '$err', log: $(cat "$S/log" 2>/dev/null | tr '\n' '|')"
fi
if grep -qx 'OcuDocket could not be installed: the package did not load: OcuDocket was not installed: SC_Data.Product (products.csv) holds 23 rows after the load.' "$S/failed" \
  && ! grep -q 'ERROR #' "$S/failed"; then
  pass "after-start: the failed line has no ERROR #<number>: prefix"
else
  fail "after-start, failed line: '$(cat "$S/failed" 2>/dev/null)'"
fi

# A SKIP line (a check that did not run) between CHECK lines reaches the log and standard output in the order printed.
fresh skiplines
printf 'STEP package loaded\nCHECK SC_Data.Carrier holds 3 rows, as carriers.csv says\nSKIP The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.\nCHECK SC_Data.Customer holds 10 rows, as customers.csv says\nRESULT FAILED the package did not load: a reason\n' > "$tmp/skips.txt"
run_script after-start.sh PATH="$tmp/bin:$PATH" OCUDOCKET_SESSION_SCRIPT="$tmp/skips.txt"
first_line=$(grep -n '^CHECK SC_Data.Carrier ' "$S/log" | head -n 1 | cut -d: -f1)
skip_line=$(grep -n '^SKIP The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.$' "$S/log" | head -n 1 | cut -d: -f1)
second_line=$(grep -n '^CHECK SC_Data.Customer ' "$S/log" | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ -n "$first_line" ] && [ -n "$skip_line" ] && [ -n "$second_line" ] && [ "$first_line" -lt "$skip_line" ] && [ "$skip_line" -lt "$second_line" ] \
  && printf '%s\n' "$out" | grep -q '^SKIP The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.$'; then
  pass "after-start: a SKIP line between CHECK lines is in the log and on stdout, in order"
else
  fail "after-start, SKIP line: rc $rc, err '$err', log: $(cat "$S/log" 2>/dev/null | tr '\n' '|')"
fi

fresh noresult
run_script after-start.sh PATH="$tmp/bin:$PATH" OCUDOCKET_SESSION_SCRIPT="$tmp/none.txt"
if [ "$rc" -eq 0 ] && [ -z "$err" ] && [ ! -e "$S/flag" ] && [ ! -e "$S/ready" ] && grep -q 'ended without a result' "$S/failed"; then
  pass "after-start, no result from the install session: a failure message, no flag, no marker, exit 0"
else
  fail "after-start, no result: rc $rc, err '$err', files: $(ls "$S" | tr '\n' ' ')"
fi

# DW-792, U-271: the RESULT line keeps the whole stop. The worst-case text of the Docker path is built from the source templates, never
# from a typed copy: the prefix the install session writes before the package manager's error text (26 + 13 characters), the External
# Language Server's NotStartedMessage with a 54-character cause (the measured last answer), a 4-digit second count (above the
# budget's worst case of about 211 s) and a state at the cap that State applies (its opening read from LanguageServer.cls, padded to
# the cap), one space, then RemainsMessage naming every custom object whose name starts with Ocu. The cut is applied as
# after-start.cos applies it, and the cut text must equal the whole text and end with the remedy.
worst=$(python3 -I - "$root" <<'PY'
import glob, re, sys
root = sys.argv[1]
def read(path):
    return open(root + "/" + path, encoding="utf-8").read()
def parameter(text, name):
    found = re.search(r'^Parameter ' + name + r' = "(.*)";$', text, re.M)
    if found is None:
        sys.exit("no Parameter " + name)
    return found.group(1)
cos = read("docker/after-start.cos")
cut = re.search(r"\$Extract\(why,1,([0-9]+)\)", cos)
cap = re.search(r"If \$Length\(text\) > ([0-9]+) Set text", read("src/OcuDocket/Ops/LanguageServer.cls"))
opening = re.search(r'Set text = "(When [^"]+, )its Java process ', read("src/OcuDocket/Ops/LanguageServer.cls"))
if cut is None or cap is None or opening is None:
    sys.exit("the cut, the state cap or the state's opening is not in the source")
opening = opening.group(1)
account = parameter(read("src/OcuDocket/Ops/ServiceAccount.cls"), "Name")
names = []
for path in sorted(glob.glob(root + "/src/OcuDocket/Ops/*.cls")):
    source = open(path, encoding="utf-8").read()
    found = re.search(r'^Parameter ObjectName = "(Ocu[A-Za-z]*)";$', source, re.M)
    if found and "Extends OcuDocket.Ops.CustomObjectDeclaration" in source:
        names.append(found.group(1))
objects = "the custom object " + names[0] + " with its records" if len(names) == 1 else "the custom objects " + ", ".join(names[:-1]) + " and " + names[-1] + " with their records"
remains = parameter(read("src/OcuDocket/Ops/Installer.cls"), "RemainsMessage").replace("{account}", account).replace("{objects}", objects)
stop = parameter(read("src/OcuDocket/Ops/LanguageServer.cls"), "NotStartedMessage")
for key, value in (("{server}", "%Java Server"), ("{tries}", "3"), ("{seconds}", "1000"), ("{cause}", "c" * 54), ("{state}", opening + "s" * (int(cap.group(1)) - len(opening)))):
    stop = stop.replace(key, value)
text = "the package did not load: ERROR #5001: " + stop + " " + remains
kept = text[:int(cut.group(1))]
whole = kept == text and kept.endswith("(docker compose down -v, then ./install.sh).") and opening == "When the installer stopped waiting, "
print(len(text), cut.group(1), len(names), cap.group(1), 1 if whole else 0)
PY
)
set -- $worst
if [ "$#" -eq 5 ] && [ "$5" -eq 1 ]; then
  pass "after-start: the worst-case RESULT text (the stop with a $4-character state, then the remains sentence naming $3 custom objects) is $1 characters; the cut of $2 keeps all of it, with its remedy"
else
  fail "after-start: the cut does not keep the worst-case RESULT text whole with its remedy (length, cut, objects, state cap, whole: ${worst:-none})"
fi

[ "$fails" -eq 0 ]
