# The license-unit helpers of the install tier (the sampler, the settle, the rise and verdict of a row, the positive control and its
# account). ci/install-tier/lib.sh sources this file and no case file does; it is never run alone. It uses pass, fail, iris_script, env_value
# and the scratch folder, which lib.sh and ci/install-tier.sh define.

# lu_sample <dir>: one session of that stack folder prints "RES lu <units>" ($SYSTEM.License.LUConsumed(), every unit the instance
# holds, a signed-out session's unit in Grace among them), one "RES holder <UserId> <LU> <Type>" for each row of the license user list
# (%SYSTEM.License:UserList; Type is User, CSP or Grace) and one "RES detail" line with the same row's connects and grace seconds.
lu_sample() {
  iris_script "$1" SC <<'EOF' | tr -d '\r'
Write !,"RES lu ",$SYSTEM.License.LUConsumed()
Set r=##class(%ResultSet).%New("%SYSTEM.License:UserList") If $SYSTEM.Status.IsOK(r.Execute()) { While r.Next() { Write !,"RES holder ",r.Get("UserId")," ",r.Get("LU")," ",$Select(r.Get("Type")="":"-",1:r.Get("Type")) Write !,"RES detail ",r.Get("UserId")," type=",r.Get("Type")," connects=",r.Get("Connects")," grace=",r.Get("Grace") } }
Halt
EOF
}

# lu_active <sample file | ->: the active license units of a sample: the sum of LU over the holders whose Type is not Grace (a
# signed-out session keeps its unit in Grace for about 300 s and gives it back on its own clock, so the total, "RES lu", rises and
# falls with no sign-in of the test). It prints nothing when the sample holds no "RES lu <number>" line, or a total above 0 with no
# holder row (the user list did not answer). "-" reads stdin.
lu_active() {
  awk '$1 == "RES" && $2 == "lu" && $3 ~ /^[0-9]+$/ { ok = 1; total = $3 + 0 }
    $1 == "RES" && $2 == "holder" { rows++ }
    $1 == "RES" && $2 == "holder" && $5 != "Grace" { sum += $4 }
    END { if (ok && (rows > 0 || total == 0)) print sum + 0 }' "${1:--}" 2>/dev/null
}

# lu_read <dir>: the active license units of the instance of that stack folder now (lu_active of one sample).
lu_read() { lu_sample "$1" | lu_active -; }

# lu_sample_into <dir> <file>: lu_sample's lines in the file; prints the active units (lu_active).
lu_sample_into() {
  lu_sample "$1" > "$2"
  lu_active "$2"
}

# lu_baseline <dir> <settled units> <file>: takes the baseline sample of a row into the file and prints the larger of the settled units
# and that sample's active units (nothing when either is not a number: a baseline sample that was not read holds no holders to
# attribute a rise against, so the row fails as not read). The sampler's own session, "_SYSTEM@127.0.0.1" of type User, is a holder
# that shows in some samples and not in others, so a settle may not have seen the unit that the baseline sample did; a rise is judged
# against what the baseline sample holds, whose holders the rise is attributed against.
lu_baseline() {
  local v
  v=$(lu_sample_into "$1" "$3")
  case $2 in '' | *[!0-9]*) return 0 ;; esac
  case $v in '' | *[!0-9]*) return 0 ;; esac
  if [ "$v" -gt "$2" ]; then printf '%s' "$v"; else printf '%s' "$2"; fi
}

# lu_holders <dir>: who holds the license units now, one "<UserId> <LU> <Type>" line each.
lu_holders() { lu_sample "$1" | sed -n 's/^RES holder //p'; }

# lu_details <dir>: the same holders with their type (User, CSP or Grace) and the seconds of grace left, as one line.
lu_details() { lu_sample "$1" | sed -n 's/^RES detail //p' | tr '\n' ';'; }

# lu_settle <dir>: reads the active units every 2 s until three readings in a row are equal, for up to 60 s; prints that value. When they
# do not settle (or are not numbers) it prints the holders on stderr and fails.
lu_settle() {
  local d=$1 last="" equal=0 tries=0 v
  while [ "$tries" -lt 30 ]; do
    v=$(lu_read "$d")
    case $v in
      '' | *[!0-9]*) equal=0; last="" ;;
      *)
        if [ "$v" = "$last" ]; then equal=$((equal + 1)); else equal=1; last=$v; fi
        ;;
    esac
    if [ "$equal" -ge 3 ]; then printf '%s' "$v"; return 0; fi
    tries=$((tries + 1))
    sleep 2
  done
  echo "license units did not settle in 60 s; last reading '${last:-none}'; holders: $(lu_holders "$d" | tr '\n' ';')" >&2
  return 1
}

# lu_base <dir>: the web address of that stack folder's instance (the port pinned in its .env).
lu_base() { printf 'http://127.0.0.1:%s' "$(env_value "$1" OCUDOCKET_WEB_PORT)"; }

# portal_sign_in <jar> <base> <account> <password>: signs in at the portal's own page of /csp/sc with the three form fields and the
# login button, the cookies in <jar>. portal_token holds the page's session token afterwards, empty when the page showed none.
portal_sign_in() {
  local jar=$1 base=$2 account=$3 password=$4 page=/csp/sc/_DeepSee.UserPortal.Home.zen
  : > "$jar"
  curl -s -o "$scratch/portal-login.html" -m 30 -c "$jar" "$base$page"
  portal_token=$(grep -a -o 'name="IRISSessionToken" value="[^"]*"' "$scratch/portal-login.html" | sed 's/.*value="//; s/"$//')
  curl -s -o /dev/null -m 30 -b "$jar" -c "$jar" -X POST --data-urlencode "IRISSessionToken=$portal_token" --data-urlencode "IRISUsername=$account" \
    --data-urlencode "IRISPassword=$password" --data-urlencode "IRISLogin=Login" "$base$page"
}

# portal_page <jar> <base> <path>: the HTTP status of a portal page, with the cookies of that jar.
portal_page() { curl -s -o /dev/null -m 30 -w '%{http_code}' -b "$1" -c "$1" "$2$3"; }

# portal_asks <jar> <base>: succeeds when the user portal's home page, opened with that jar, asks for the account again.
# portal_asks_code holds the page's HTTP status afterwards.
portal_asks() {
  portal_asks_code=$(curl -s -o "$scratch/portal-asks.html" -m 30 -w '%{http_code}' -b "$1" -c "$1" "$2/csp/sc/_DeepSee.UserPortal.Home.zen")
  grep -qa 'name="IRISPassword"' "$scratch/portal-asks.html"
}

# lu_rise <dir> <baseline sample file> <sample file> <rise file>: appends to the rise file the holders of the sample that the baseline
# did not hold, as "<UserId> <LU> <Type>": a holder is the pair of its user id and units, whatever its type, so a baseline holder that
# only changed from User to Grace, or the other way round inside Grace, is not new; one that was in Grace and is active again is.
lu_rise() {
  awk 'FILENAME == ARGV[1] { if ($1 == "RES" && $2 == "holder") grace[$3 " " $4] = ($5 == "Grace"); next }
    $1 == "RES" && $2 == "holder" && (!(($3 " " $4) in grace) || (grace[$3 " " $4] && $5 != "Grace")) { $1 = ""; $2 = ""; sub(/^ +/, ""); print }' "$2" "$3" >> "$4"
}

# lu_note <dir> <baseline sample file> <sample file> <rise file>: takes one sample into the sample file, appends to the rise file the
# holders it shows that the baseline sample did not, whatever the count, and prints the active units read (nothing when they are not a
# number).
lu_note() {
  local v
  v=$(lu_sample_into "$1" "$3")
  case $v in '' | *[!0-9]*) return 0 ;; esac
  lu_rise "$1" "$2" "$3" "$4"
  printf '%s' "$v"
}

# lu_verdict <label> <account> <before> <peak> <rise file> <what ran>: the row's verdict after its samples. A unit held by <account>@...
# fails the row; a rise held by another identity passes with the holder printed.
lu_verdict() {
  local label=$1 account=$2 before=$3 peak=$4 rise=$5 what=$6 held
  case "$before$peak" in
    '' | *[!0-9]*) fail "$label: the units were not read ($before, $peak)"; return ;;
  esac
  held=$(sort -u "$rise" 2>/dev/null | tr '\n' ';')
  if grep -q "^$account@" "$rise" 2>/dev/null; then
    fail "$label: a unit is held by $account@... ($held): before $before, peak $peak after $what"
  elif [ "$peak" -le "$before" ]; then
    pass "$label: $what, never above $before (peak $peak)"
  elif [ -z "$held" ]; then
    fail "$label: the units rose above $before (peak $peak) after $what, and no new holder was seen"
  else
    pass "$label: $what; the peak $peak is above $before, held by another identity, not $account ($held)"
  fi
}

# lu_control_seen <baseline sample file> <sample file> <account> <before> <units read>: succeeds when the sample holds a holder
# <account>@... that is not in Grace, with at least one unit, whose id the baseline did not hold, and the active units read are at least
# <before> plus 1. Holders are compared by id, not by their units. It prints the other holders that are new since the baseline (for
# example "_SYSTEM 1;"), which never fail it, and "no baseline sample;" (a failure) when the baseline file holds no reading.
lu_control_seen() {
  local new others
  if ! grep -q '^RES lu [0-9]' "$1" 2>/dev/null; then
    printf 'no baseline sample;'
    return 1
  fi
  new=$(awk 'FILENAME == ARGV[1] { if ($1 == "RES" && $2 == "holder") seen[$3] = 1; next }
    $1 == "RES" && $2 == "holder" && !($3 in seen) { print $3, $4, $5 }' "$1" "$2")
  others=$(printf '%s\n' "$new" | grep -v "^$3@" | grep -v '^$' | awk '{ print $1, $2 }' | tr '\n' ';' || true)
  printf '%s' "$others"
  case $5 in '' | *[!0-9]*) return 1 ;; esac
  [ "$5" -ge "$(($4 + 1))" ] && printf '%s\n' "$new" | awk -v a="$3@" 'index($1, a) == 1 && $2 + 0 >= 1 && $3 != "Grace" { f = 1 } END { exit !f }'
}

# lu_holds <sample file> <account>: succeeds when the sample holds a holder <account>@... with at least one unit that is not in Grace.
lu_holds() {
  awk -v a="$2@" '$1 == "RES" && $2 == "holder" && index($3, a) == 1 && $4 + 0 >= 1 && $5 != "Grace" { f = 1 } END { exit !f }' "$1"
}

# lu_anon_verdict <label> <before> <peak> <after> <rise file> <what ran>: the verdict of a row that makes anonymous requests, which take
# no unit. The rise file holds the new holders as "<UserId> <LU> <Type>" lines (lu_rise). A new holder of type CSP, or a new holder in
# Grace, is a session that the requests made: it fails the row, named. Any other new holder (the sampler's own session, for example
# "_SYSTEM@127.0.0.1" of type User) is named on a pass. Active units that rose with no new holder fail it.
lu_anon_verdict() {
  local label=$1 before=$2 peak=$3 after=$4 rise=$5 what=$6 held sessions
  case "$before$peak$after" in
    '' | *[!0-9]*) fail "$label: the units were not read ($before, $peak, $after)"; return ;;
  esac
  held=$(sort -u "$rise" 2>/dev/null | tr '\n' ';')
  sessions=$(awk '$3 == "CSP" || $3 == "Grace"' "$rise" 2>/dev/null | sort -u | tr '\n' ';')
  if [ -n "$sessions" ]; then
    fail "$label: $what made a session that holds a unit: $sessions (before $before, peak $peak, after $after)"
  elif [ -z "$held" ] && { [ "$peak" -gt "$before" ] || [ "$after" -gt "$before" ]; }; then
    fail "$label: the units rose above $before (peak $peak, after $after) during $what, and no new holder was seen"
  elif [ -z "$held" ]; then
    pass "$label: $what, never above $before (peak $peak, after $after)"
  else
    pass "$label: $what; no session of theirs holds a unit (before $before, peak $peak, after $after); other holders: $held"
  fi
}

# lu_control <dir> <account> <password>: the positive control of every license row. The baseline settles and is sampled, a portal page
# session on /csp/sc of that account is opened, and the sampler must read at least the baseline plus 1 with a holder named <account>@...
# that the baseline sample did not hold (lu_control_seen; other new holders are printed on the line and never fail it); then the session
# is ended (IRISLogout=end) and the instance is sampled every 2 s for up to 20 s until the control's holder is in Grace or gone (its
# unit then stays in Grace for about 300 s, which no active count includes). It prints lu_control_released_seconds= (0 when the first
# sample after the sign-out shows it released, -1 when it never does, with the holders as a note, not a failure) and sets
# lu_control_ok.
lu_control() {
  local d=$1 account=$2 password=$3 base jar before v returned others
  lu_control_ok=0
  base=$(lu_base "$d")
  jar=$(mktemp "$scratch/lu-control-jar.XXXXXX")
  before=$(lu_settle "$d") || { fail "license control: the baseline did not settle"; return 0; }
  lu_sample_into "$d" "$scratch/lu-control-base.txt" >/dev/null
  portal_token=""
  portal_sign_in "$jar" "$base" "$account" "$password"
  portal_page "$jar" "$base" /csp/sc/_DeepSee.UserPortal.Home.zen >/dev/null
  v=$(lu_sample_into "$d" "$scratch/lu-control.txt")
  if [ -n "$portal_token" ] && others=$(lu_control_seen "$scratch/lu-control-base.txt" "$scratch/lu-control.txt" "$account" "$before" "$v"); then
    lu_control_ok=1
    pass "license control: a portal page session of $account was seen as the baseline $before and a rise to $v, held by $(grep -o "^RES holder $account@[^ ]*" "$scratch/lu-control.txt" | head -n 1 | sed 's/^RES holder //')${others:+; other new holders: $others} ($(lu_details "$d"))"
  else
    fail "license control: the sampler did not see the control's unit (baseline $before, read '$v', page token $([ -n "$portal_token" ] && echo shown || echo missing), holders: $(sed -n 's/^RES holder //p' "$scratch/lu-control.txt" | tr '\n' ';'); $(lu_details "$d"))"
  fi
  curl -s -o /dev/null -m 30 -b "$jar" -c "$jar" "$base/csp/sc/_DeepSee.UserPortal.Home.zen?IRISLogout=end"
  returned=-1
  t0_control=$SECONDS
  while [ $((SECONDS - t0_control)) -lt 20 ]; do
    lu_sample_into "$d" "$scratch/lu-control-out.txt" >/dev/null
    if grep -q '^RES lu [0-9]' "$scratch/lu-control-out.txt" && ! lu_holds "$scratch/lu-control-out.txt" "$account"; then returned=$((SECONDS - t0_control)); break; fi
    sleep 2
  done
  echo "lu_control_released_seconds=$returned"
  if [ "$returned" -lt 0 ]; then
    echo "license control: the control's unit was not released (in Grace or gone) 20 s after the sign-out: $(lu_details "$d")"
  fi
  return 0
}

# lu_control_account <dir>: makes the control's own account on that instance (only the role OcuDocket_User, a password only this run
# knows), so that its unit is told apart from the account under test. lu_control_pw holds the password afterwards.
lu_control_account() {
  lu_control_pw="Ocd-$(date +%s)-$$"
  iris_script "$1" %SYS <<EOF | tr -d '\r' | grep -qx 'RES control 1'
Write !,"RES control ",\$SYSTEM.Status.IsOK(##class(Security.Users).Create("ocdcontrol","OcuDocket_User","$lu_control_pw","Control","SC",,,0,1))
Halt
EOF
}
