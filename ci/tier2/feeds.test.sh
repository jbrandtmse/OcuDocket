#!/usr/bin/env bash
# Tier 2: the health view of the weather feed over HTTP (GET /ocudocket/api/v1/feeds), on the tier's stack (OCD_TIER_STACK,
# OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
#   1. health-view off, step 1 on (^OcuDocket.Config("steps") = "0 1"): with no credentials the path answers 401 with an empty body (the
#      platform's bare 401); signed in with HTTP Basic it answers 404 not-found, byte for byte the answer of a path no area serves,
#      and the status call's features lack feeds.
#   2. health-view on ("0 1 health-view", after the declarations ran, as Test.Api.FeedsTest prepares them, with the weather item
#      stopped so that no attempt is stored while the script counts): the status call's features hold feeds; with no credentials
#      the path still answers a bare 401.
#   3. no attempt stored (the script removes every stored feed event first, whoever wrote it, and checks that none is left): 200,
#      and the whole body is one JSON document starting with { that validates against the 200 response of getFeeds
#      (ci/contract.py validate); attempts and errors are 0, the types are empty and the line is the catalog's no-attempt sentence.
#   4. two good feed commands sent through the gate: 200, the same checks; the attempts are the number of stored events (2), the
#      errors 0, no type and the line is the catalog's no-error sentence.
#   5. one good and one no-answer feed command sent through the gate (after the events of step 4 are removed): 200, the same checks;
#      the attempts are the number of stored events, the errors 1, the one type no-answer with count 1 and the line is null.
#   6. countingSince is the status call's restoredAt when it is not null, else the install's instant (Config.InstallEnded).
# At the end, also on a failure, every stored feed event is removed with the messages and records the script wrote, the cubes are
# built again, the reconciler (which ReadingsFixture.StepOne pauses) and the weather item run again when they ran before, and the
# install's step list is put back as it was. The script prints feeds_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# The step list as the stack holds it now, as <$Data>|<value>.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
if [ -z "$original" ]; then
  echo "FAIL feeds: the stack's step list could not be read"
  echo "feeds_fails=1"
  exit 1
fi
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-feeds.XXXXXX") || exit 1

# set_steps <list>: the install's step list.
set_steps() { session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "$1"
LINES
}

marks=""
running=""
cleanup() {
  local rc=$?
  if [ -n "$marks" ]; then
    IFS='|' read -r event reading period header <<< "$marks"
    session > /dev/null <<LINES
Do ##class(OcuDocket.Test.Api.FeedsTest).CleanAfter($event, $reading, $period, $header)
LINES
  fi
  # ReadingsFixture.Restore() cannot resume here the reconciler that StepOne paused: the pause lived in the preparing session.
  if [ -n "$running" ]; then
    IFS='|' read -r reconciler_ran weather_ran <<< "$running"
    now=$(session <<LINES | sed -n 's/^RES running //p'
Do ##class(OcuDocket.Test.Api.FeedsTest).StartAgain($weather_ran, $reconciler_ran)
Write !,"RES running ",##class(OcuDocket.Test.Api.FeedsTest).Running()
LINES
)
    if [ "$now" != "$running" ]; then
      echo "FAIL feeds: the reconciler and the weather item ran as $running (1 runs) before the script and as '$now' after it"
      rc=1
    fi
  fi
  if [ "${original%%|*}" = 0 ]; then
    session > /dev/null <<'LINES'
Kill ^OcuDocket.Config("steps")
LINES
  else
    session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "${original#*|}"
LINES
  fi
  rm -rf "$scratch"
  exit "$rc"
}
trap cleanup EXIT

# call <auth: basic|none> <path> <out file>: prints the HTTP status.
call() {
  if [ "$1" = basic ]; then
    curl -s -m 30 -o "$3" -w '%{http_code}' -u sam:ocudocket "$url$2" 2> /dev/null
  else
    curl -s -m 30 -o "$3" -w '%{http_code}' "$url$2" 2> /dev/null
  fi
}

# code_of <file>: the code of an error body, else nothing.
code_of() { python3 -I -c '
import json, sys
try:
    body = json.load(open(sys.argv[1]))
    print(body["code"] if sorted(body) == ["code", "message"] else "")
except (OSError, ValueError, KeyError, TypeError):
    print("")
' "$1"; }

# features_of <out file>: the status call's features, one per line.
features_of() {
  curl -s -m 30 -u sam:ocudocket "$url/v1/status" > "$1" 2> /dev/null
  python3 -I -c '
import json, sys
try:
    for feature in json.load(open(sys.argv[1]))["data"]["features"]:
        print(feature)
except (OSError, ValueError, KeyError, TypeError):
    sys.exit(1)
' "$1"
}

# bare_401 <label>: the path with no credentials answers 401 with an empty body.
bare_401() {
  local code
  code=$(call none /v1/feeds "$scratch/bare.out")
  if [ "$code" = 401 ] && [ ! -s "$scratch/bare.out" ]; then pass "$1: getFeeds with no credentials answers a bare 401"; else fail "$1: getFeeds with no credentials answered $code with $(head -c 120 "$scratch/bare.out")"; fi
}

# content_type <path>: the content type of the signed-in answer.
content_type() { curl -s -m 30 -o /dev/null -D - -u sam:ocudocket "$url$1" 2> /dev/null | tr -d '\r' | sed -n 's/^[Cc]ontent-[Tt]ype: *//p' | head -n 1; }

# validate <file>: whether the body validates against the 200 response of getFeeds.
validate() { python3 -I "$root/ci/contract.py" validate contract/feeds.json getFeeds 200 "$1" "$root" 2>&1; }

# check_body <file> <attempts> <errors> <types as type=count,...> <line, or - for null>: ok, or what differs. The whole body must
# start with { and be one JSON document, with nothing before or after it.
check_body() {
  python3 -I -c '
import json, sys
raw = open(sys.argv[1], "rb").read()
if raw[:1] != b"{":
    print("the body does not start with {: " + repr(raw[:40]))
    sys.exit(1)
try:
    data = json.loads(raw)["data"]
except (ValueError, KeyError, TypeError) as error:
    print("the body is not one JSON document with data: %s" % error)
    sys.exit(1)
attempts, errors, types, line = sys.argv[2:6]
problems = []
if data["attempts"]["value"] != attempts:
    problems.append("attempts %s" % data["attempts"])
if data["errors"]["value"] != errors:
    problems.append("errors %s" % data["errors"])
got = ",".join("%s=%s" % (kind["type"], kind["count"]["value"]) for kind in data["types"])
if got != types:
    problems.append("types %s" % got)
if line == "-":
    if data["emptyLine"] is not None:
        problems.append("emptyLine %r" % data["emptyLine"])
elif data["emptyLine"] != line:
    problems.append("emptyLine %r" % data["emptyLine"])
print("ok" if not problems else "; ".join(problems))
' "$@"
}

# The area is off while health-view is off, with step 1 on.
set_steps "0 1"
bare_401 "health-view off"
code=$(call basic /v1/feeds "$scratch/off.json")
if [ "$code" = 404 ] && [ "$(code_of "$scratch/off.json")" = not-found ]; then pass "health-view off: getFeeds answers 404 not-found"; else fail "health-view off: getFeeds answered $code with $(head -c 120 "$scratch/off.json")"; fi
if features=$(features_of "$scratch/off-status.json"); then
  if printf '%s\n' "$features" | grep -qx feeds; then fail "health-view off: the status call's features hold feeds"; else pass "health-view off: the status call's features lack feeds"; fi
else
  fail "health-view off: the status call's features could not be read"
fi
# The answer of the path is the answer of any path that no area serves.
unknown=$(call basic /v1/zz-no-such-area "$scratch/unknown.json")
if [ "$unknown" = 404 ] && cmp -s "$scratch/off.json" "$scratch/unknown.json"; then pass "health-view off: getFeeds answers as an unknown path does"; else fail "health-view off: an unknown path answered $unknown with $(head -c 120 "$scratch/unknown.json"), getFeeds with $(head -c 120 "$scratch/off.json")"; fi

# health-view on, with the declarations run (what the install does for the step) and the weather item stopped, as the unit tests
# prepare it. Which of the reconciler and the weather item ran is read first, for the clean-up.
preparing=$(session <<'LINES'
Write !,"RES running ",##class(OcuDocket.Test.Api.FeedsTest).Running()
Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
If $System.Status.IsOK(sc) {
    Set ^OcuDocket.Config("steps") = "0 1 health-view"
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
}
If $System.Status.IsOK(sc) Set sc = ##class(OcuDocket.Test.Api.FeedsTest).StopWeather()
Write !,"RES prepared ",$Select($System.Status.IsOK(sc): "ok", 1: $System.Status.GetErrorText(sc))
LINES
)
running=$(printf '%s\n' "$preparing" | sed -n 's/^RES running //p')
prepared=$(printf '%s\n' "$preparing" | sed -n 's/^RES prepared //p')
if [ "$prepared" != ok ]; then
  fail "health-view on: the stack could not be prepared: $prepared"
  echo "feeds_fails=$fails"
  exit 1
fi
marks=$(session <<'LINES' | sed -n 's/^RES marks //p'
Write !,"RES marks ",##class(OcuDocket.Test.Api.FeedsTest).Marks()
LINES
)
if [ -z "$marks" ]; then
  fail "health-view on: the marks could not be read"
  echo "feeds_fails=$fails"
  exit 1
fi
if features=$(features_of "$scratch/on-status.json"); then
  if printf '%s\n' "$features" | grep -qx feeds; then pass "health-view on: the status call's features hold feeds"; else fail "health-view on: the status call's features lack feeds"; fi
else
  fail "health-view on: the status call's features could not be read"
fi
bare_401 "health-view on"

# The sentence of the no-attempt line and the number of stored events, read from the stack.
line=$(session <<'LINES' | sed -n 's/^RES line //p'
Write !,"RES line ",##class(OcuDocket.Text.Renderer).Render("feeds.line.no-attempt")
LINES
)
quiet_line=$(session <<'LINES' | sed -n 's/^RES line //p'
Write !,"RES line ",##class(OcuDocket.Text.Renderer).Render("feeds.line.no-error")
LINES
)
events() { session <<'LINES' | sed -n 's/^RES events //p'
Write !,"RES events ",##class(OcuDocket.Test.BI.FeedHealthTest).Events()
LINES
}

# clear_events: removes every stored feed event (the marks hold 0 for the events), the readings and records the script wrote and
# the feed messages after the header mark, then builds the cubes again.
clear_events() {
  IFS='|' read -r event reading period header <<< "$marks"
  session > /dev/null <<LINES
Do ##class(OcuDocket.Test.Api.FeedsTest).CleanAfter($event, $reading, $period, $header)
LINES
}

# send_feed <outcome...>: one feed command through the gate for each outcome, a second apart; prints the replies' outcomes.
send_feed() {
  local lines="Set base = ##class(OcuDocket.Core.Clock).Now(), all = \"\"" i=0 outcome
  for outcome in "$@"; do
    lines="$lines
Set command = ##class(OcuDocket.Test.Flow.WeatherTest).Feed(##class(OcuDocket.Test.BI.FeedHealthTest).Shift(base, -$i), \"$outcome\", [])
Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .reply, 120)
Set all = all _ \$Select(\$System.Status.IsOK(sc) && \$IsObject(\$Get(reply)): reply.Outcome, 1: \"none\") _ \",\"
Kill reply"
    i=$((i + 1))
  done
  session <<LINES | sed -n 's/^RES sent //p'
$lines
Write !,"RES sent ",all
LINES
}

# NO_ATTEMPT.
clear_events
stored=$(events)
if [ "$stored" = 0 ]; then
  pass "no attempt: no feed event is stored"
  code=$(call basic /v1/feeds "$scratch/none.json")
  out=$(validate "$scratch/none.json")
  if [ "$code" = 200 ] && [ "$out" = PASS ]; then pass "no attempt: getFeeds answers 200 and the body validates against its 200 response"; else fail "no attempt: getFeeds answered $code, validation: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ') $(head -c 120 "$scratch/none.json")"; fi
  kind=$(content_type /v1/feeds)
  case "$kind" in application/json*) pass "no attempt: the content type is JSON";; *) fail "no attempt: the content type is '$kind'";; esac
  found=$(check_body "$scratch/none.json" 0 0 "" "$line")
  if [ "$found" = ok ]; then pass "no attempt: the body is one JSON document with no attempt, no error, no type and the no-attempt line"; else fail "no attempt: $found"; fi
else
  fail "no attempt: the stack holds $stored feed events before the script sent any"
fi

# NO_ERROR: two good feed commands through the gate.
clear_events
sent=$(send_feed good good)
if [ "$sent" = "applied,applied," ]; then
  pass "no error: the change item applied both good feed commands"
  stored=$(events)
  code=$(call basic /v1/feeds "$scratch/quiet.json")
  out=$(validate "$scratch/quiet.json")
  if [ "$code" = 200 ] && [ "$out" = PASS ]; then pass "no error: getFeeds answers 200 and the body validates against its 200 response"; else fail "no error: getFeeds answered $code, validation: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ') $(head -c 120 "$scratch/quiet.json")"; fi
  found=$(check_body "$scratch/quiet.json" "$stored" 0 "" "$quiet_line")
  if [ "$found" = ok ] && [ "$stored" = 2 ]; then pass "no error: the body is one JSON document with $stored attempts, no error, no type and the no-error line"; else fail "no error: $found (events stored: $stored)"; fi
else
  fail "no error: the feed commands were not applied: $sent"
fi

# WITH_ERRORS: one good and one no-answer feed command through the gate.
clear_events
sent=$(send_feed good no-answer)
if [ "$sent" = "applied,applied," ]; then
  pass "with errors: the change item applied the good and the no-answer feed command"
  stored=$(events)
  code=$(call basic /v1/feeds "$scratch/errors.json")
  out=$(validate "$scratch/errors.json")
  if [ "$code" = 200 ] && [ "$out" = PASS ]; then pass "with errors: getFeeds answers 200 and the body validates against its 200 response"; else fail "with errors: getFeeds answered $code, validation: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ') $(head -c 120 "$scratch/errors.json")"; fi
  found=$(check_body "$scratch/errors.json" "$stored" 1 "no-answer=1" -)
  if [ "$found" = ok ] && [ "$stored" = 2 ]; then pass "with errors: the body is one JSON document with $stored attempts, 1 error, the type no-answer once and no line"; else fail "with errors: $found (events stored: $stored)"; fi
else
  fail "with errors: the feed commands were not applied: $sent"
fi

# COUNTING_SINCE: the latest restore, else the install.
since=$(python3 -I -c '
import json, sys
try:
    print(json.load(open(sys.argv[1]))["data"]["countingSince"])
except (OSError, ValueError, KeyError, TypeError):
    print("")
' "$scratch/errors.json")
restored=$(python3 -I -c '
import json, sys
try:
    value = json.load(open(sys.argv[1]))["data"]["restoredAt"]
    print("" if value is None else value)
except (OSError, ValueError, KeyError, TypeError):
    print("?")
' "$scratch/on-status.json")
installed=$(session <<'LINES' | sed -n 's/^RES installed //p'
Write !,"RES installed ",##class(OcuDocket.Core.Config).InstallEnded()
LINES
)
if [ "$restored" = "?" ]; then
  fail "counting since: the status call's restoredAt could not be read"
elif [ -n "$restored" ]; then
  if [ "$since" = "$restored" ]; then pass "counting since: countingSince is the status call's restoredAt ($restored)"; else fail "counting since: countingSince is '$since', the status call's restoredAt is '$restored'"; fi
else
  if [ -n "$installed" ] && [ "$since" = "$installed" ]; then pass "counting since: with no restore countingSince is the install's instant ($installed)"; else fail "counting since: countingSince is '$since', the install's instant is '$installed'"; fi
fi

echo "feeds_fails=$fails"
[ "$fails" -eq 0 ]
