#!/usr/bin/env bash
# Tier 3: the job chase-overdue-shipments, its Confirm and its chased marks over HTTP, as Sam's screen presses them (Story 26.2). It starts its
# own stack, because a restore must not hit the tier stack (the saved copy is taken once for each install), and it needs only OCD_TIER_ROOT:
# the stack is installed from a release tree that this script assembles from the working tree (the files git tracks and the ones it does not
# ignore), or copies without its .env when OCD_TIER_ROOT is already an assembled tree (ci/tier.sh --from). Step 3 is switched on through the
# stack's configuration (--env OCUDOCKET_STEPS='1 2a 3', AD-23); the tree's release/steps is not edited. The tree is made in a folder of its
# own (<scratch>/ocd-e262-chase.XXXXXX/e262tree) and the stack has a name of its own (chase<pid>); the stack and its volume are taken down at
# the end, also on a failure. Every figure is read from the tree's expected/ files of the install's date and formatted here (grouped digits);
# none is written in this script. Every press is over HTTP as sam with the header X-OcuDocket-Channel: screen, and every answer validates
# against the contract (getStrip, getJobRows, confirmJob, listLogEntries, getDecisionRows, getDecision). The checks, in order:
#   1. install: ci/stack.sh up exits 0 on its first attempt; the job record is open, has an issue and is listed;
#   2. strip: the job serves confirm true, list false, asksFirst false and amount null, its progress line reads "Marking <n> shipments as
#      chased" and an ellipsis with the file's n, and its rows are the total row and one row for each listed shipment;
#   3. confirm: Confirm with no amount answers 200 applied and validates against confirmJob; the sentence is the catalog's job.result with
#      the file's count, and "Done. " and the sentence are the notice of the story ("Done. You confirmed "Chase overdue shipments". <n>
#      shipments are marked as chased.");
#   4. log: the log holds one entry, with the choice "Confirmed: <n> shipments", done, on Sam's screen;
#   5. marks: the shipments of the file's listed.order, and only they, hold the log entry's instant, through SQL and through the data API;
#   6. gone: the strip no longer serves the job, and a second Confirm answers 404 not-found (a confirmed job that is not returned is
#      withdrawn, AD-27, so it is no longer listed); the log, read again after it, still holds the one entry;
#   7. short today's rows: GET /v1/decisions/short-today__<part>/rows serves chasedAt, the entry's instant, on the overdue shipments of the
#      part and on no other row;
#   8. chase first: Approve of short-today oldest-first after the Confirm leaves every shipment's mark at the entry's instant (the marks of
#      check 5, unchanged), and its answer's sentence counts only the shipments it marks (the overdue rows that carry no chasedAt: none);
#   9. reset: ci/stack.sh restore, and once GET /v1/status answers 200 (at most 300 s) no shipment holds a chased time and the job is open
#      again with the figures the strip served after the install (which the install compared with expected/);
#  10. short today first: Approve of short-today by-revenue chases one shipment; the job then lists one shipment fewer, its first row no
#      longer names the part short today, and that shipment's mark is the approval time of the settled short today decision.
# It prints chase_overdue_seconds= (the whole run, install and restore included) and chase_overdue_fails=<n>; it exits non-zero when n > 0.
set -u

root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-e262-chase.XXXXXX") || exit 1
sname="chase$$"
tree="$scratch/e262tree"
kind=chase-overdue-shipments
uid="${kind}__all"
dataset=supplied
as_of=2026-12-11
cd "$root" || exit 1
t_start=$SECONDS

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cleanup() {
  local rc=$?
  bash "$stack" down --name "$sname" > /dev/null 2>&1
  exit "$rc"
}
trap cleanup EXIT

finish() {
  echo "chase_overdue_seconds=$((SECONDS - t_start))"
  echo "chase_overdue_fails=$fails"
  [ "$fails" = 0 ]
  exit $?
}

# The release tree: the working tree assembled when the root is a git checkout, else a copy of the root, which ci/tier.sh --from gives as an
# assembled tree.
if [ -e "$root/.git" ]; then
  index="$scratch/index"
  tree_id=$(GIT_INDEX_FILE="$index" sh -c 'git read-tree HEAD && git add -A && git write-tree') || tree_id=""
  if [ -z "$tree_id" ] || ! bash "$root/ci/release-tree.sh" "$tree" --ref "$tree_id" > "$scratch/tree.log" 2>&1; then
    echo "FAIL tree: the release tree of the working tree could not be assembled"
    tail -n 5 "$scratch/tree.log" 2> /dev/null
    fails=1
    finish
  fi
elif ! { mkdir -p "$tree" && (cd "$root" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -); }; then
  echo "FAIL tree: the assembled tree $root could not be copied"
  fails=1
  finish
fi

# session: the lines on stdin in an SC session of this script's stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$sname" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }

# get <path> <file>: GET as sam on the screen channel; prints the HTTP status.
get() { curl -s -m 30 -o "$2" -w '%{http_code}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url$1" 2> /dev/null; }

# post <path> <body> <file>: POST as sam on the screen channel; prints the HTTP status.
post() { curl -s -m 70 -o "$3" -w '%{http_code}' -u sam:ocudocket -X POST -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d "$2" "$url$1" 2> /dev/null; }

# validate <contract file> <operation> <file>: succeeds, or prints the first lines of the contract check.
validate() {
  local out
  if out=$(python3 -I "$root/ci/contract.py" validate "contract/$1" "$2" 200 "$3" "$root" 2>&1); then return 0; fi
  printf '%s\n' "$out" | head -n 2 | tr '\n' ' '
  return 1
}

# jq <file> <python expression of d>: prints the value of the expression over the JSON of the file.
jq() { python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$1" "$2" 2> /dev/null; }

# expected <owner> <name>: a figure of expected/<dataset>/<as-of>/<owner>.json, read from the tree's file.
expected() { python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["figures"][sys.argv[2]])' "$tree/expected/$dataset/$as_of/$1.json" "$2"; }

listed=$(expected "$kind" listed.shipments)
order=$(expected "$kind" listed.order)
part=$(expected "$kind" first.parts | awk '{ print $1 }')
short_uid="short-today__$part"
python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null

# snapshot: "<state>|<cause>|<issueUid>|<listedAt>|<records of the kind>" of the job's record.
snapshot() {
  session << LINES | sed -n 's/^RES rec //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT state, cause, issueUid, listedAt FROM SC_Data.OcuCandidate WHERE uid = ?","$uid") Set f=r.%Next() Set k=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuCandidate WHERE kind = ?","$kind") Do k.%Next() Write !,"RES rec ",\$Select(f:r.%Get("state")_"|"_r.%Get("cause")_"|"_r.%Get("issueUid")_"|"_r.%Get("listedAt"),1:"missing|||"),"|",k.%Get("n")
LINES
}

# marks: one line "<uid> <ocuChasedTime through SQL> <through the data API>" for each shipment that holds a chased time, uid-sorted.
marks() {
  session << 'LINES' | sed -n 's/^RES mark //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, ocuChasedTime FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL ORDER BY uid") While r.%Next() { Set u=r.%Get("uid") Set sc=##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"),u,.rec) Write !,"RES mark ",u," ",r.%Get("ocuChasedTime")," ",$Select($System.Status.IsOK(sc):rec.%Get("ocuChasedTime"),1:"(no row)") }
LINES
}

# field <snapshot> <n>: the nth field.
field() { printf '%s\n' "$1" | awk -F'|' -v n="$2" '{ print $n }'; }

# job_of <strip file> <out file>: writes the strip's job of the uid to the out file; prints how many there are.
job_of() {
  python3 -I -c '
import json, sys
found = [job for job in json.load(open(sys.argv[1]))["data"]["jobs"] if job["uid"] == sys.argv[3]]
json.dump(found[0] if found else None, open(sys.argv[2], "w"))
print(len(found))
' "$1" "$2" "$uid"
}

# 1: the install, with step 3 on through the stack's configuration.
t0=$SECONDS
bash "$stack" up --name "$sname" --from "$tree" --env 'OCUDOCKET_STEPS=1 2a 3' > "$scratch/up.log" 2>&1
up_rc=$?
install_seconds=$((SECONDS - t0))
echo "chase_overdue_install_seconds=$install_seconds"
if [ "$up_rc" = 0 ]; then
  pass "install: ci/stack.sh up exited 0 with step 3 on through the configuration, after $install_seconds s"
  attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
  if [ "$attempt" != 1 ]; then fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"; fi
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  finish
fi
url=$(bash "$stack" info --name "$sname" | sed -n 's/^url=//p')

first=$(snapshot)
if [ "$(field "$first" 1)" = open ] && [ -n "$(field "$first" 3)" ] && [ -n "$(field "$first" 4)" ] && [ "$(field "$first" 5)" = 1 ]; then
  pass "listed: the job $uid is open, holds an issueUid and a listedAt, and is the kind's one record"
else
  fail "listed: the record reads: $first"
  finish
fi
if [ -z "$(marks)" ]; then pass "before: no shipment holds a chased time"; else fail "before: a shipment holds a chased time: $(marks)"; fi

# 2: the strip serves the job with a Confirm, no amount and nothing asked first.
out=""
code=$(get /v1/strip "$scratch/strip-0.json")
rcode=$(get "/v1/strip/$uid/rows" "$scratch/rows-0.json")
if [ "$code" = 200 ] && [ "$rcode" = 200 ] && validate strip.json getStrip "$scratch/strip-0.json" > /dev/null && validate strip.json getJobRows "$scratch/rows-0.json" > /dev/null \
  && [ "$(job_of "$scratch/strip-0.json" "$scratch/job-0.json")" = 1 ] && out=$(python3 -I - "$scratch/job-0.json" "$scratch/rows-0.json" "$scratch/catalog.json" "$listed" << 'PY'
import json
import sys

job = json.load(open(sys.argv[1]))
rows = json.load(open(sys.argv[2]))["data"]
catalog = json.load(open(sys.argv[3]))
count = int(sys.argv[4])
words = "{:,} {}".format(count, "shipment" if count == 1 else "shipments")
bad = []
for name, value in (("confirm", True), ("list", False), ("asksFirst", False), ("amount", None), ("state", "open"), ("title", "Chase overdue shipments")):
    if job.get(name) != value:
        bad.append("%s is %r, not %r" % (name, job.get(name), value))
if job.get("progressText") != "Marking %s as chased\u2026" % words:
    bad.append("the progress line is %r" % (job.get("progressText"),))
if len(rows["rows"]) != count + 1 or rows["rows"][0]["kind"] != "total":
    bad.append("the rows are %d, not the total row and %d shipments" % (len(rows["rows"]), count))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "strip: the job serves a Confirm (no list), no amount, asksFirst false and the progress line of the story, with a row for each listed shipment"
else
  fail "strip: GET /v1/strip answered $code and the rows $rcode: $out"
fi

# 3: Confirm with no amount, and the notice the screen joins from the answer.
code=$(post "/v1/strip/$uid/confirm" '{"amountShown":null}' "$scratch/confirm-1.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/confirm-1.json" 'd["data"]["outcome"]')" = applied ] && validate strip.json confirmJob "$scratch/confirm-1.json" > /dev/null && out=$(python3 -I - "$scratch/confirm-1.json" "$scratch/catalog.json" "$listed" << 'PY'
import json
import sys

answer = json.load(open(sys.argv[1]))["data"]
catalog = json.load(open(sys.argv[2]))
count = int(sys.argv[3])
chased = "{:,} {}".format(count, catalog["chase-overdue-shipments.chased.one" if count == 1 else "chase-overdue-shipments.chased.many"])
sentence = catalog["chase-overdue-shipments.job.result"].replace("{chased}", chased)
bad = []
if answer["sentence"] != sentence:
    bad.append("the sentence is %r, not the rendered job.result %r" % (answer["sentence"], sentence))
story = 'Done. You confirmed "Chase overdue shipments". %s are marked as chased.' % "{:,} shipments".format(count)
joined = " ".join([catalog["press.notice.done"], answer["sentence"]])
if joined != story:
    bad.append("the notice is %r, not %r" % (joined, story))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
) && [ "$out" = ok ]; then
  pass "confirm: Confirm with no amount answers 200 applied, validates against confirmJob, and the notice reads: Done. $(jq "$scratch/confirm-1.json" 'd["data"]["sentence"]')"
else
  fail "confirm: Confirm answered $code: $out $(head -c 300 "$scratch/confirm-1.json")"
fi

# 4: the log entry.
code=$(get /v1/log "$scratch/log-1.json")
entry_at=$(python3 -I -c '
import json, sys
mine = [entry for entry in json.load(open(sys.argv[1]))["data"] if entry["choice"] == sys.argv[2]]
print(mine[0]["at"] if len(mine) == 1 and mine[0]["result"] == "done" and "Sam" in mine[0]["byLine"] else "")
' "$scratch/log-1.json" "Confirmed: $listed shipments")
entries=$(jq "$scratch/log-1.json" 'len(d["data"])')
if [ "$code" = 200 ] && [ "$entries" = 1 ] && [ -n "$entry_at" ] && validate log.json listLogEntries "$scratch/log-1.json" > /dev/null; then
  pass "log: the log holds the one entry \"Confirmed: $listed shipments\", done, on Sam's screen, at $entry_at"
else
  fail "log: GET /v1/log answered $code with '$entries' entries; the entry's instant reads '$entry_at'"
fi

# 5: the marks, by SQL and by the data API.
found=$(marks | LC_ALL=C sort)
want=$(printf '%s\n' $order | LC_ALL=C sort | awk -v at="$entry_at" '{ print $1 " " at " " at }')
if [ -n "$entry_at" ] && [ "$found" = "$want" ] && [ "$(printf '%s' "$found" | grep -c . || true)" = "$listed" ]; then
  pass "marks: the $listed listed shipments, and only they, hold the log entry's instant, through SQL and through the data API"
else
  fail "marks: the shipments that hold a chased time read: $(printf '%s\n' "$found" | head -n 3 | tr '\n' ';') (want $listed of the file's listed.order at '$entry_at')"
fi

# 6: the job has left the strip, and a second Confirm is refused.
code=$(get /v1/strip "$scratch/strip-1.json")
code2=$(post "/v1/strip/$uid/confirm" '{"amountShown":null}' "$scratch/confirm-2.json")
lcode=$(get /v1/log "$scratch/log-2.json")
entries=$(jq "$scratch/log-2.json" 'len(d["data"])')
if [ "$code" = 200 ] && validate strip.json getStrip "$scratch/strip-1.json" > /dev/null && [ "$(job_of "$scratch/strip-1.json" "$scratch/job-1.json")" = 0 ] && [ "$code2" = 404 ] && [ "$(jq "$scratch/confirm-2.json" 'd.get("code")')" = not-found ] \
  && [ "$lcode" = 200 ] && [ "$entries" = 1 ] && validate log.json listLogEntries "$scratch/log-2.json" > /dev/null; then
  pass "gone: the strip no longer serves the job, and a second Confirm answers 404 not-found (the confirmed job is withdrawn) and adds no log entry"
else
  fail "gone: GET /v1/strip answered $code, a second Confirm $code2 ($(head -c 300 "$scratch/confirm-2.json")), and GET /v1/log after it $lcode with '$entries' entries"
fi

# 7: short today's rows serve the chased time.
rcode=$(get "/v1/decisions/$short_uid/rows" "$scratch/short-rows.json")
if [ "$rcode" = 200 ] && validate decisions.json getDecisionRows "$scratch/short-rows.json" > /dev/null && out=$(python3 -I - "$scratch/short-rows.json" "$entry_at" << 'PY'
import json
import sys

rows = json.load(open(sys.argv[1]))["data"]["rows"]
at = sys.argv[2]
bad = []
chased = [row for row in rows if "chasedAt" in row]
overdue = [row for row in rows[1:] if row["cells"][-1]["text"] == "At least as long as the longest delivery on record"]
if not chased:
    bad.append("no row carries chasedAt")
if any(row["chasedAt"] != at for row in chased):
    bad.append("a chasedAt is not %s" % at)
if [row["kind"] for row in chased if row["kind"] == "total"]:
    bad.append("the total row carries chasedAt")
if len(chased) != len(overdue) or any("chasedAt" not in row for row in overdue):
    bad.append("%d rows carry chasedAt and %d are overdue" % (len(chased), len(overdue)))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
) && [ "$out" = ok ]; then
  pass "short today's rows: every overdue shipment of the part serves chasedAt, the entry's instant, and no other row does"
else
  fail "short today's rows: GET answered $rcode: $out"
fi

# 8: chase first: short today approved after the job's Confirm marks no shipment again, keeps the Confirm's instants and counts only the
# shipments it marks (the overdue rows of short today's rows that carry no chasedAt: none here).
code=$(post "/v1/decisions/$short_uid/approve" '{"optionId":"oldest-first","amountShown":null}' "$scratch/p-first.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/p-first.json" 'd["data"]["outcome"]')" = applied ]; then
  settled=0
  for tries in $(seq 1 20); do
    code_d=$(get "/v1/decisions/$short_uid" "$scratch/first-settled.json")
    if [ "$code_d" = 200 ] && [ "$(jq "$scratch/first-settled.json" 'd["data"]["state"]')" = settled ]; then
      settled=1
      break
    fi
    sleep 2
  done
  again_marks=$(marks | LC_ALL=C sort)
  out=""
  if [ "$settled" = 1 ] && validate decisions.json getDecision "$scratch/first-settled.json" > /dev/null && [ "$again_marks" = "$found" ] \
    && out=$(python3 -I - "$scratch/p-first.json" "$scratch/short-rows.json" "$scratch/catalog.json" << 'PY'
import json
import sys

answer = json.load(open(sys.argv[1]))["data"]
rows = json.load(open(sys.argv[2]))["data"]["rows"]
catalog = json.load(open(sys.argv[3]))
count = len([row for row in rows[1:] if row["cells"][-1]["text"] == "At least as long as the longest delivery on record" and "chasedAt" not in row])
words = "{:,} {} marked as chased.".format(count, catalog["short-today.chased.one" if count == 1 else "short-today.chased.many"])
bad = []
if not answer["sentence"].endswith(words):
    bad.append("the sentence is %r, which does not end with %r" % (answer["sentence"], words))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
) && [ "$out" = ok ]; then
    pass "chase first: Approve of short-today oldest-first after the Confirm leaves every mark at the Confirm's instant ($entry_at) and its sentence counts only the shipments it marks"
  else
    fail "chase first: the settled decision read '$settled', the marks read: $(printf '%s\n' "$again_marks" | head -n 2 | tr '\n' ';') (want those of check 5); $out"
  fi
else
  fail "chase first: Approve of oldest-first answered $code: $(head -c 300 "$scratch/p-first.json")"
fi

# 9: the reset removes the marks and brings the job back with the file's figures.
r0=$SECONDS
if bash "$stack" restore --name "$sname" > "$scratch/restore.out" 2>&1; then
  ready=0
  while [ $((SECONDS - r0)) -lt 300 ]; do
    if [ "$(curl -s -m 20 -o /dev/null -w '%{http_code}' -u sam:ocudocket "$url/v1/status" 2> /dev/null)" = 200 ]; then
      ready=1
      break
    fi
    sleep 1
  done
  echo "chase_overdue_reset_seconds=$((SECONDS - r0))"
  if [ "$ready" = 1 ]; then
    again=$(snapshot)
    code=$(get /v1/strip "$scratch/strip-2.json")
    if [ -z "$(marks)" ] && [ "$(field "$again" 1)" = open ] && [ "$code" = 200 ] && validate strip.json getStrip "$scratch/strip-2.json" > /dev/null && [ "$(job_of "$scratch/strip-2.json" "$scratch/job-2.json")" = 1 ] \
      && [ "$(jq "$scratch/job-2.json" 'd["figures"]')" = "$(jq "$scratch/job-0.json" 'd["figures"]')" ]; then
      pass "reset: no shipment holds a chased time, and the job is open again with its figures of the install"
    else
      fail "reset: the record reads $again, the strip answered $code, the marks read: $(marks | head -n 2 | tr '\n' ';')"
    fi
  else
    fail "reset: the instance did not answer the status call within 300 s after the restore"
    finish
  fi
else
  fail "reset: ci/stack.sh restore did not exit 0: $(tail -n 4 "$scratch/restore.out" | tr '\n' ' ')"
  finish
fi

# 10: short today approved first chases one shipment; the job lists one fewer and the mark is the decision's approval time.
code=$(post "/v1/decisions/$short_uid/approve" '{"optionId":"by-revenue","amountShown":null}' "$scratch/p-pack.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/p-pack.json" 'd["data"]["outcome"]')" = applied ]; then
  settled=0
  for tries in $(seq 1 20); do
    code_d=$(get "/v1/decisions/$short_uid" "$scratch/short-settled.json")
    if [ "$code_d" = 200 ] && [ "$(jq "$scratch/short-settled.json" 'd["data"]["state"]')" = settled ]; then
      settled=1
      break
    fi
    sleep 2
  done
  approved_at=$(jq "$scratch/short-settled.json" 'd["data"]["approvedAt"]')
  found=$(marks)
  code=$(get /v1/strip "$scratch/strip-3.json")
  rcode=$(get "/v1/strip/$uid/rows" "$scratch/rows-3.json")
  out=""
  if [ "$settled" = 1 ] && validate decisions.json getDecision "$scratch/short-settled.json" > /dev/null && [ "$code" = 200 ] && [ "$rcode" = 200 ] && validate strip.json getStrip "$scratch/strip-3.json" > /dev/null && validate strip.json getJobRows "$scratch/rows-3.json" > /dev/null \
    && [ "$(job_of "$scratch/strip-3.json" "$scratch/job-3.json")" = 1 ] && [ "$(printf '%s' "$found" | grep -c . || true)" = 1 ] && out=$(python3 -I - "$scratch/rows-0.json" "$scratch/rows-3.json" "$scratch/job-3.json" "$listed" "$order" "$approved_at" "$found" << 'PY'
import json
import sys

before = json.load(open(sys.argv[1]))["data"]["rows"]
after = json.load(open(sys.argv[2]))["data"]["rows"]
job = json.load(open(sys.argv[3]))
count, order, approved, found = int(sys.argv[4]), sys.argv[5].split(), sys.argv[6], sys.argv[7].split()
bad = []
if found[0] != order[0] or found[1] != approved or found[2] != approved:
    bad.append("the marked shipment reads %r, not the first listed shipment %s at the approval time %s" % (found, order[0], approved))
if len(after) != count or str(after[0]["cells"][0]["value"]) != str(count - 1):
    bad.append("the job lists %d rows and counts %r, not %d shipments" % (len(after) - 1, after[0]["cells"][0]["value"], count - 1))
if after[1]["cells"][1]["text"] == before[1]["cells"][1]["text"] or after[1]["cells"][1]["text"] != before[2]["cells"][1]["text"]:
    bad.append("the first row names %r, which the chased shipment's row named" % (after[1]["cells"][1]["text"],))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
) && [ "$out" = ok ]; then
    pass "short today first: the job lists $((listed - 1)) shipments, not the one short today chased, and that shipment's mark is the decision's approval time ($approved_at)"
  else
    fail "short today first: the settled decision read '$settled', the strip answered $code and the rows $rcode: $out; marks: $(printf '%s\n' "$found" | head -n 2 | tr '\n' ';')"
  fi
else
  fail "short today first: Approve of by-revenue answered $code: $(head -c 300 "$scratch/p-pack.json")"
fi

bash "$stack" down --name "$sname" > /dev/null 2>&1
if listing=$(bash "$stack" ls 2> /dev/null) && printf '%s\n' "$listing" | grep -q '^NAME' && ! printf '%s\n' "$listing" | grep -qw "$sname"; then pass "down: the stack $sname is gone"; else fail "down: the stack $sname is still listed, or the listing failed"; fi

finish
