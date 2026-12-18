#!/bin/sh
# Before-start command, run by `iris-main --before` as the instance's user before IRIS starts, at every container start.
#
# The sibling folder $D/ocudocket/ holds: flag, saved/, capture-time, reset-number, restore-time, log, ready, failed, started.
# It removes the ready marker and any failure message first, then writes `started`, the identity of this run of the container:
# the kernel's boot id and process 1's start time in clock ticks (field 22 of /proc/1/stat), as "<boot id>:<ticks>", a part
# that cannot be read left empty. A `failed` file is of this run when `started` equals the identity read the same way later in
# the container (install.sh does that). Then it acts on the flag:
#   capture  copies $D/iris to saved/, writes capture-time (ISO 8601 UTC) and reset-number (the larger of that instant in
#            epoch seconds and the previous number plus 1), then removes the flag.
#   restore  copies saved/ over $D/iris, adds 1 to reset-number, writes restore-time, then removes the flag.
#   reload   copies saved/ over $D/iris and keeps the flag, reset-number and restore-time: the after-start command runs the
#            whole install on that copy and replaces the flag with `capture`.
#   no flag  copies nothing.
# A copy is made under a temporary name and renamed when complete; a temporary name that cannot be removed is a failed copy.
# The flag is removed only after its copy, so a copy that fails is done again at the next start, and the earlier folder stays.
# Every failure is logged and written to `failed` as one plain line. Everything else is logged too. It writes nothing to
# standard error and always exits 0. OCUDOCKET_DURABLE and OCUDOCKET_PROC (the /proc root) exist only so that a test can supply
# its own folder and its own process files.
D=${OCUDOCKET_DURABLE:-/durable}
S=$D/ocudocket
mkdir -p "$S" 2>/dev/null
rm -f "$S/ready" "$S/failed" 2>/dev/null

{
  {
    now() { date -u +%Y-%m-%dT%H:%M:%SZ; }
    # iso_of <epoch seconds>: the same instant as ISO 8601 UTC, by GNU date or by BSD date.
    iso_of() { date -u -d "@$1" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -r "$1" +%Y-%m-%dT%H:%M:%SZ; }
    # put <name> <text>: writes $S/<name> through a temporary file and a rename.
    put() { printf '%s\n' "$2" > "$S/$1.tmp" && mv -f "$S/$1.tmp" "$S/$1"; }
    # fail_with <line>: the plain failure line, to the log and to `failed`.
    fail_with() {
      echo "$(now) $1"
      put failed "$1"
    }
    # number_of <file>: the whole number on the file's first line, else 0.
    number_of() {
      local n=0
      read -r n < "$1" 2>/dev/null
      case $n in '' | *[!0-9]*) n=0 ;; esac
      echo "$n"
    }
    # clear_name <path>: removes a temporary name; fails when something is still there.
    clear_name() {
      rm -rf "$1" 2>/dev/null
      [ ! -e "$1" ] && [ ! -L "$1" ]
    }
    # swap <temporary> <final>: puts the finished copy in place of the earlier folder; the earlier folder comes back when
    # the rename fails.
    swap() {
      clear_name "$2.old" || return 1
      if [ -e "$2" ]; then mv "$2" "$2.old" || return 1; fi
      if mv "$1" "$2"; then
        rm -rf "$2.old" 2>/dev/null
        return 0
      fi
      if [ -e "$2.old" ]; then mv "$2.old" "$2"; fi
      return 1
    }
    # put_back <verb>: copies saved/ over $D/iris. Fails with a message that names the verb (restore or reload).
    put_back() {
      if [ ! -d "$S/saved" ]; then
        fail_with "OcuDocket was asked to $1 its saved copy, but there is none, so nothing was changed. Install on a new volume."
        return 1
      fi
      if clear_name "$D/iris.tmp" && cp -a "$S/saved" "$D/iris.tmp" && swap "$D/iris.tmp" "$D/iris"; then
        return 0
      fi
      fail_with "OcuDocket could not $1 its saved copy, and the instance was left as it was. Make sure the Docker volume has free space, then run  docker compose restart iris  to try again."
      return 1
    }

    # The identity of this run, after the removal above: a `failed` file that exists beside a `started` equal to the current
    # identity was written in this run.
    P=${OCUDOCKET_PROC:-/proc}
    boot=$(cat "$P/sys/kernel/random/boot_id" 2>/dev/null | tr -cd '0-9a-fA-F-')
    ticks=$(cat "$P/1/stat" 2>/dev/null | sed 's/^.*) //' | cut -d' ' -f20)
    case $ticks in '' | *[!0-9]*) ticks= ;; esac
    put started "$boot:$ticks"

    if [ ! -f "$S/flag" ]; then
      echo "$(now) before-start: no flag, nothing copied"
      exit 0
    fi
    verb=
    read -r verb < "$S/flag"
    case $verb in
      capture)
        echo "$(now) capture begins"
        epoch=$(date -u +%s)
        previous=$(number_of "$S/reset-number")
        number=$epoch
        if [ $((previous + 1)) -gt "$number" ]; then number=$((previous + 1)); fi
        if clear_name "$S/saved.tmp" && cp -a "$D/iris" "$S/saved.tmp" && swap "$S/saved.tmp" "$S/saved" \
          && put capture-time "$(iso_of "$epoch")" && put reset-number "$number"; then
          rm -f "$S/restore-time" "$S/flag"
          echo "$(now) capture done, reset number $number"
        else
          echo "$(now) capture FAILED, the flag is kept"
          fail_with "OcuDocket could not save its copy of the install, so it is not ready. Make sure the Docker volume has free space, then run  docker compose restart iris  to try again."
        fi
        ;;
      restore)
        echo "$(now) restore begins"
        n=$(($(number_of "$S/reset-number") + 1))
        if ! put_back restore; then
          echo "$(now) restore FAILED, the flag is kept"
        elif put reset-number "$n" && put restore-time "$(now)"; then
          rm -f "$S/flag"
          echo "$(now) restore done, reset number $n"
        else
          echo "$(now) restore FAILED, the flag is kept"
          fail_with "OcuDocket could not note its restore, so it is not ready. Run  docker compose restart iris  to try again."
        fi
        ;;
      reload)
        echo "$(now) reload begins"
        if put_back reload; then
          echo "$(now) reload: the saved copy is back, the flag is kept"
        else
          echo "$(now) reload FAILED, the flag is kept"
        fi
        ;;
      '')
        fail_with "The start flag is empty, so nothing was copied. Run ./reset.sh to return to the saved copy."
        ;;
      *)
        shown=$(printf '%s' "$verb" | tr -c 'A-Za-z0-9_.-' '?' | cut -c1-32)
        fail_with "The start flag says '$shown', which OcuDocket does not know, so nothing was copied. Run ./reset.sh to return to the saved copy."
        ;;
    esac
  } >>"$S/log" 2>&1
} 2>/dev/null
exit 0
