#!/usr/bin/env bash
# Tier 2: the shapes of OcuDocket.Flow.Shape against the contract, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT
# from ci/tier.sh). One session shapes the test warning four ways (open, listed, failed, and with a test soft goods provider) and the
# test decision and job of step 2a nine ways (OcuDocket.Test.Flow.ShapeTest.Samples()): an open, a failed and a settled decision,
# the decision list's row, the rows of the decision, and a job open, as a list (no plan), confirmed and failed. It prints one RES
# line for each. Each warning is validated against the Warning schema of contract/humidity.json, each decision against OpenDecision,
# FailedDecision or SettledDecision, the row against DecisionRow and the rows against Rows (contract/decisions.json), and each job
# against Job (contract/strip.json), all with ci/contract.py validate-schema. Eleven controls on the warning, each a sample changed
# one way (the open sample without its assumption, a figure value or a soft goods value that is a number, a time that is not an
# instant, a note that is not a text, a cause the contract does not know, a soft goods block without its groups or that is a
# text), and four on the items (a failed decision with a rows link, an open decision without its options, a job whose asksFirst is a
# text, a row whose cell is a number), must be refused with their path and keyword. Only the softGoods sample carries a soft goods
# block. A sample that is missing is a failure. The script prints warning_shape_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-warning-shape.XXXXXX") || exit 1

trap 'rm -rf -- "$scratch"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

session > "$scratch/samples.txt" <<'LINES'
Set samples = ##class(OcuDocket.Test.Flow.ShapeTest).Samples()
Set iterator = samples.%GetIterator() While iterator.%GetNext(.key, .value) { Write !, "RES sample ", key, " ", ##class(OcuDocket.Test.Flow.ShapeTest).Ascii($Select($IsObject(value): value.%ToJSON(), 1: value)) }
LINES

for name in open listed failed softGoods; do
  line=$(sed -n "s/^RES sample $name //p" "$scratch/samples.txt")
  if [ -z "$line" ]; then
    fail "sample $name: the session printed none"
    continue
  fi
  printf '%s\n' "$line" > "$scratch/$name.json"
  if out=$(python3 -I "$root/ci/contract.py" validate-schema contract/humidity.json Warning "$scratch/$name.json" "$root" 2>&1); then
    pass "sample $name validates against Warning"
  else
    fail "sample $name does not validate against Warning: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
  fi
done
# The items of step 2a: sample name, contract file and schema.
for entry in decisionOpen:decisions:OpenDecision decisionFailed:decisions:FailedDecision decisionSettled:decisions:SettledDecision decisionRow:decisions:DecisionRow rows:decisions:Rows jobOpen:strip:Job jobList:strip:Job jobConfirmed:strip:Job jobFailed:strip:Job; do
  name=${entry%%:*}
  rest=${entry#*:}
  file=${rest%%:*}
  schema=${rest#*:}
  line=$(sed -n "s/^RES sample $name //p" "$scratch/samples.txt")
  if [ -z "$line" ]; then
    fail "sample $name: the session printed none"
    continue
  fi
  printf '%s\n' "$line" > "$scratch/$name.json"
  if out=$(python3 -I "$root/ci/contract.py" validate-schema "contract/$file.json" "$schema" "$scratch/$name.json" "$root" 2>&1); then
    pass "sample $name validates against $schema"
  else
    fail "sample $name does not validate against $schema: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
  fi
done
error=$(sed -n 's/^RES sample error //p' "$scratch/samples.txt")
if [ -n "$error" ]; then fail "the samples reported an error: $error"; fi

# The control: the open sample without its assumption is refused.
if [ -s "$scratch/open.json" ]; then
  python3 -I -c '
import json, sys
value = json.load(open(sys.argv[1]))
value.pop("assumption", None)
print(json.dumps(value))
' "$scratch/open.json" > "$scratch/control.json"
  out=$(python3 -I "$root/ci/contract.py" validate-schema contract/humidity.json Warning "$scratch/control.json" "$root" 2>&1)
  if [ $? -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL ' | grep -qF '$.assumption: required'; then
    pass "control: the open sample without its assumption is refused"
  else
    fail "control: the open sample without its assumption was not refused: $out"
  fi
else
  fail "control: there is no open sample to change"
fi

# More controls: a value of the wrong type or a block that is not the contract's is refused, with its path and keyword. They show
# that this validation would catch the shape serving a figure's value as a number (the contract's Figure holds two strings, AD-15),
# an instant that is not one, and a provider's block that is not the contract's SoftGoods (the shape itself does not check it).
# control <name> <sample> <python statement on value> <expected path: keyword>
control() {
  local name=$1 sample=$2 statement=$3 expected=$4
  if [ ! -s "$scratch/$sample.json" ]; then
    fail "control $name: there is no $sample sample to change"
    return
  fi
  python3 -I -c '
import json, sys
value = json.load(open(sys.argv[1]))
exec(sys.argv[2])
print(json.dumps(value))
' "$scratch/$sample.json" "$statement" > "$scratch/control-$sample.json"
  local out
  out=$(python3 -I "$root/ci/contract.py" validate-schema contract/humidity.json Warning "$scratch/control-$sample.json" "$root" 2>&1)
  if [ $? -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL ' | grep -qF "$expected"; then
    pass "control: $name is refused"
  else
    fail "control: $name was not refused with $expected: $out"
  fi
}
control "a figure value that is a number" open 'value["facts"][1]["figure"]["value"] = 12' '$.facts[1].figure.value: type'
control "a highest value that is a number" open 'value["facts"][2]["figure"]["value"] = 93.0' '$.facts[2].figure.value: type'
control "a start that is not an instant" open 'value["facts"][0]["at"] = "2026-12-11 09:00:00"' '$.facts[0].at: pattern'
control "a data time that is not an instant" open 'value["dataTime"] = "2026-12-11T05:30:00"' '$.dataTime: pattern'
control "a listed time that is not an instant" listed 'value["listedAt"] = "yesterday"' '$.listedAt: oneOf'
control "a note that is not a text" open 'value["facts"][2]["notes"] = [1]' '$.facts[2].notes[0]: type'
control "a cause the contract does not know" failed 'value["cause"] = "weather"' '$.cause: oneOf'
control "a soft goods figure value that is a number" softGoods 'value["softGoods"]["units"]["value"] = 40' '$.softGoods.units.value: type'
control "a soft goods block without its groups" softGoods 'del value["softGoods"]["groups"]' '$.softGoods.groups: required'
control "a soft goods block that is a text" softGoods 'value["softGoods"] = "none"' '$.softGoods: type'

# item_control <name> <sample> <contract file> <schema> <python statement on value> <expected path: keyword>: as control, for an item.
item_control() {
  local name=$1 sample=$2 file=$3 schema=$4 statement=$5 expected=$6
  if [ ! -s "$scratch/$sample.json" ] || [ ! -s "$scratch/decisionOpen.json" ]; then
    fail "control $name: there is no $sample sample to change"
    return
  fi
  python3 -I -c '
import json, sys
value = json.load(open(sys.argv[1]))
opened = json.load(open(sys.argv[3]))
exec(sys.argv[2])
print(json.dumps(value))
' "$scratch/$sample.json" "$statement" "$scratch/decisionOpen.json" > "$scratch/control-$sample.json"
  local out
  out=$(python3 -I "$root/ci/contract.py" validate-schema "contract/$file.json" "$schema" "$scratch/control-$sample.json" "$root" 2>&1)
  if [ $? -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL ' | grep -qF "$expected"; then
    pass "control: $name is refused"
  else
    fail "control: $name was not refused with $expected: $out"
  fi
}
item_control "a failed decision with a rows link" decisionFailed decisions FailedDecision 'value["rows"] = opened["rows"]' '$.rows'
item_control "an open decision without its options" decisionOpen decisions OpenDecision 'del value["options"]' '$.options: required'
item_control "a job whose asksFirst is a text" jobOpen strip Job 'value["asksFirst"] = "yes"' '$.asksFirst: type'
item_control "a row whose cell is a number" rows decisions Rows 'value["rows"][0]["cells"][1] = 5' '$.rows[0].cells[1]'

# The soft goods block: only the sample made with a provider loaded carries one.
for name in open listed failed softGoods; do
  [ -s "$scratch/$name.json" ] || continue
  has=$(python3 -I -c 'import json, sys; print("softGoods" in json.load(open(sys.argv[1])))' "$scratch/$name.json")
  want=False
  [ "$name" = softGoods ] && want=True
  if [ "$has" = "$want" ]; then
    pass "sample $name: softGoods present is $want"
  else
    fail "sample $name: softGoods present is $has, expected $want"
  fi
done

echo "warning_shape_fails=$fails"
[ "$fails" -eq 0 ]
