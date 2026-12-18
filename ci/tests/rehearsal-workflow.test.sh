#!/usr/bin/env bash
# Tier 1, hermetic: .github/workflows/rehearsal.yml, the workflow that rehearses the README install on clean hosted runners (Story
# 30.15). The workflow is read with Ruby's YAML parser, as ci/tests/package-files.test.sh reads ci.yml, and each pin below has a mutant:
# a copy of the workflow with one edit, which must fail the check with that pin's text. Pins:
#   - the only trigger is a push to rehearsal/**: no pull_request, schedule or workflow_dispatch;
#   - permissions are contents: read; every checkout has persist-credentials: false;
#   - every `uses:` is owner/name@<40 hex>, and ci.yml uses the same action at the same sha;
#   - the jobs are release-tree, install, ipm and capacity; install is a matrix over ubuntu-24.04 and ubuntu-24.04-arm with fail-fast
#     false; ipm, capacity and release-tree run on ubuntu-24.04; every job has its timeout-minutes (10, 90, 60 and 45), with a comment
#     that names the basis as inference until the run;
#   - no `secrets.` reference, no printenv, no set -x and no .env read on a run line;
#   - the run lines hold `--rehearsal docker --down` (in install), `--rehearsal ipm --down` (in ipm) and
#     `demo/tests/capacity.test.sh busy` through tee into capacity.txt (in capacity, with shell: bash, so that pipefail gives the test's
#     exit code and not tee's); install and ipm set OCD_REHEARSAL_RECORD under the
#     runner's rehearsal folder; the workflow sets OCD_REHEARSAL_STEPS to exactly the demo's list, 0 1 2a health-view 3 soft-goods
#     back-test (the demo runs OCUDOCKET_STEPS=1,2a,health-view,3,soft-goods,back-test, written with the baseline 0 first; second-dataset
#     is left out because only the generator reads it);
#   - every upload of an artifact has `if: always()`;
#   - rule (d) of ci/hermetic.py: no workflow line runs install.sh, docker compose up|run|start|create or docker run|start|create;
#   - ci/hermetic.py check passes on the tree.
# Needs bash, ruby and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-rehearsal-wf.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

workflow=$root/.github/workflows/rehearsal.yml
ci=$root/.github/workflows/ci.yml

cat > "$tmp/check.rb" <<'RUBY'
require "yaml"
path, ci_path = ARGV
text = File.read(path)
wf = YAML.load(text)
ci = YAML.load(File.read(ci_path))
bad = []
on = wf["on"] || wf[true] || {}
bad << "triggers: #{on.keys.inspect}, not only push" unless on.is_a?(Hash) && on.keys == ["push"]
bad << "push: #{on["push"].inspect}, not branches rehearsal/**" unless on["push"] == { "branches" => ["rehearsal/**"] }
bad << "permissions: #{wf["permissions"].inspect}, not contents: read" unless wf["permissions"] == { "contents" => "read" }
steps_want = "0 1 2a health-view 3 soft-goods back-test"
steps_got = (wf["env"] || {})["OCD_REHEARSAL_STEPS"].to_s
bad << "no OCD_REHEARSAL_STEPS in the workflow's env" if steps_got.empty?
bad << "OCD_REHEARSAL_STEPS is #{steps_got.inspect}, not the demo's list #{steps_want.inspect}" unless steps_got.empty? || steps_got == steps_want
jobs = wf["jobs"] || {}
bad << "jobs: #{jobs.keys.sort.inspect}" unless jobs.keys.sort == %w[capacity install ipm release-tree]
jobs.each { |name, job| bad << "#{name}: its own permissions #{job["permissions"].inspect}" if job.key?("permissions") && job["permissions"] != { "contents" => "read" } }
ci_uses = (ci["jobs"] || {}).values.flat_map { |job| (job["steps"] || []).map { |step| step["uses"] } }.compact.uniq
steps = jobs.flat_map { |name, job| (job["steps"] || []).map { |step| [name, step] } }
steps.each do |name, step|
  used = step["uses"]
  next unless used
  bad << "#{name}: uses #{used} is not owner/name@<40 hex>" unless used =~ /\A[\w.-]+\/[\w.-]+@[0-9a-f]{40}\z/
  bad << "#{name}: uses #{used} is not an action that ci.yml uses at the same sha" unless ci_uses.include?(used)
  bad << "#{name}: a checkout without persist-credentials: false" if used.start_with?("actions/checkout@") && (step["with"] || {})["persist-credentials"] != false
  bad << "#{name}: an upload without if: always()" if used.start_with?("actions/upload-artifact@") && step["if"].to_s.strip != "always()"
end
install = jobs["install"] || {}
strategy = install["strategy"] || {}
bad << "install: fail-fast is #{strategy["fail-fast"].inspect}, not false" unless strategy["fail-fast"] == false
bad << "install: the matrix runners are #{((strategy["matrix"] || {})["runner"] || []).inspect}, not ubuntu-24.04 and ubuntu-24.04-arm" unless ((strategy["matrix"] || {})["runner"] || []).sort == %w[ubuntu-24.04 ubuntu-24.04-arm]
bad << "install: runs-on is #{install["runs-on"].inspect}, not the matrix runner" unless install["runs-on"] == "${{ matrix.runner }}"
%w[release-tree ipm capacity].each { |name| bad << "#{name}: runs-on is #{(jobs[name] || {})["runs-on"].inspect}, not ubuntu-24.04" unless (jobs[name] || {})["runs-on"] == "ubuntu-24.04" }
{ "release-tree" => 10, "install" => 90, "ipm" => 60, "capacity" => 45 }.each do |name, minutes|
  got = (jobs[name] || {})["timeout-minutes"]
  bad << "#{name}: timeout-minutes is #{got.inspect}, not #{minutes}" unless got == minutes
  head = text[/^  #{Regexp.escape(name)}:\n(.*?)timeout-minutes:/m, 1].to_s
  bad << "#{name}: no comment that says the basis of its timeout is inference until the run" unless head =~ /^\s*#.*inference/
end
runs = steps.flat_map { |name, step| step["run"] ? step["run"].split("\n").map { |line| [name, line] } : [] }
runs.each { |name, line| bad << "#{name}: a run line reads or prints a secret: #{line.strip[0, 50]}" if line =~ /secrets\.|printenv|set -x|bash -x|(^|[^\w])\.env\b/ }
bad << "a secrets. reference" if text.lines.reject { |line| line.strip.start_with?("#") }.join.include?("secrets.")
want = {
  "install" => 'bash ci/install-tier.sh --tree "$TREE" --rehearsal docker --down',
  "ipm" => 'bash ci/install-tier.sh --tree "$TREE" --rehearsal ipm --down',
  "capacity" => 'bash demo/tests/capacity.test.sh busy 2>&1 | tee "$RUNNER_TEMP/rehearsal/capacity.txt"',
}
want.each { |name, line| bad << "#{name}: no run line #{line}" unless runs.any? { |job, text_line| job == name && text_line.strip == line } }
capacity_step = (jobs["capacity"] || {})["steps"].to_a.find { |step| step["run"].to_s.strip == want["capacity"] }
bad << "capacity: the step that runs the capacity test has shell #{(capacity_step || {})["shell"].inspect}, not bash (pipefail)" unless capacity_step && capacity_step["shell"] == "bash"
%w[install ipm].each do |name|
  record = (jobs[name] || {})["steps"].to_a.map { |step| (step["env"] || {})["OCD_REHEARSAL_RECORD"] }.compact
  bad << "#{name}: no step sets OCD_REHEARSAL_RECORD under the runner's rehearsal folder" unless record.any? { |value| value.start_with?("${{ runner.temp }}/rehearsal/") }
end
%w[install ipm].each do |name|
  job = jobs[name] || {}
  bad << "#{name}: needs is #{job["needs"].inspect}, not release-tree" unless Array(job["needs"]) == ["release-tree"]
  downloads = job["steps"].to_a.select { |step| step["uses"].to_s.start_with?("actions/download-artifact@") }.map { |step| (step["with"] || {})["name"] }
  bad << "#{name}: the artifact it downloads is #{downloads.inspect}, not release-tree" unless downloads == ["release-tree"]
end
uploads = (jobs["release-tree"] || {})["steps"].to_a.select { |step| step["uses"].to_s.start_with?("actions/upload-artifact@") }.map { |step| (step["with"] || {})["name"] }
bad << "release-tree: the artifact it uploads is #{uploads.inspect}, not release-tree" unless uploads == ["release-tree"]
puts bad.join("\n")
exit(bad.empty? ? 0 : 1)
RUBY

# wf_check <workflow file>: the problems of the workflow, one per line; exit 0 when there are none.
wf_check() { ruby "$tmp/check.rb" "$1" "$ci"; }

if [ ! -f "$workflow" ]; then
  fail "the workflow .github/workflows/rehearsal.yml is missing"
  exit 1
fi
if out=$(wf_check "$workflow" 2>&1); then pass "rehearsal.yml: the trigger, permissions, pins, runners, timeouts, run lines and uploads hold"; else fail "rehearsal.yml: $out"; fi
if python3 "$root/ci/hermetic.py" check "$root" > "$tmp/hermetic.out" 2>&1; then pass "ci/hermetic.py check passes on the tree, so no workflow line starts an instance"; else fail "ci/hermetic.py check: $(grep FAIL "$tmp/hermetic.out" | head -n 2)"; fi

# mutant <name> <expected text> <python edit>: a copy of the workflow with the edit must fail the check with the text. The edit is
# python that gets the copy's text as `s` and sets `s`; it asserts that its target is there.
mutant() {
  local name=$1 expect=$2 edit=$3 copy=$tmp/mutant.yml out
  cp "$workflow" "$copy"
  if ! python3 - "$copy" "$edit" > "$tmp/edit.out" 2>&1 <<'PY'
import sys
path, edit = sys.argv[1:3]
s = open(path).read()
before = s
exec(edit)
assert s != before, "the edit changed nothing"
open(path, "w").write(s)
PY
  then
    fail "mutant $name: the edit itself failed: $(cat "$tmp/edit.out")"
    return
  fi
  if out=$(wf_check "$copy" 2>&1); then
    fail "mutant $name: the check still passes"
  elif printf '%s\n' "$out" | grep -qF -- "$expect"; then
    pass "mutant $name: '$expect'"
  else
    fail "mutant $name: wanted '$expect': $out"
  fi
}
mutant "an unpinned action" "is not owner/name@<40 hex>" 'import re; s = re.sub(r"actions/checkout@[0-9a-f]{40}", "actions/checkout@v4", s, count=1)'
mutant "a pinned action that ci.yml does not use" "is not an action that ci.yml uses at the same sha" 'import re; s = re.sub(r"(actions/setup-node@)[0-9a-f]{40}", r"\g<1>" + "0" * 40, s, count=1)'
mutant "the arm runner removed" "the matrix runners are" 's = s.replace("[ubuntu-24.04, ubuntu-24.04-arm]", "[ubuntu-24.04]")'
mutant "fail-fast left on" "fail-fast is" 's = s.replace("fail-fast: false", "fail-fast: true")'
mutant "a pull_request trigger" "triggers:" 's = s.replace("on:\n  push:", "on:\n  pull_request:\n    branches: [main]\n  push:", 1)'
mutant "a schedule trigger" "triggers:" 's = s.replace("on:\n  push:", "on:\n  schedule:\n    - cron: \"0 3 * * *\"\n  push:", 1)'
mutant "a workflow_dispatch trigger" "triggers:" 's = s.replace("on:\n  push:", "on:\n  workflow_dispatch:\n  push:", 1)'
mutant "another branch pattern" "not branches rehearsal/**" 's = s.replace("rehearsal/**", "main")'
mutant "write permission" "not contents: read" 's = s.replace("contents: read", "contents: write", 1)'
mutant "a secrets reference" "a secrets. reference" 's = s.replace("\nenv:\n", "\nenv:\n  TOKEN_FOR_X: ${{ secrets.TOKEN }}\n", 1)'
mutant "printenv on a run line" "reads or prints a secret" 's = s.replace("run: bash ci/install-tier.sh", "run: printenv && bash ci/install-tier.sh", 1)'
mutant "set -x on a run line" "reads or prints a secret" 's = s.replace("run: bash ci/install-tier.sh", "run: set -x; bash ci/install-tier.sh", 1)'
mutant "an .env read on a run line" "reads or prints a secret" 's = s.replace("run: bash ci/install-tier.sh", "run: cat \"$TREE/.env\"; bash ci/install-tier.sh", 1)'
mutant "an upload with no if: always()" "an upload without if: always()" 'i = s.index("name: Upload the record"); j = s.index("if: always()", i); s = s[:j] + "if: success()" + s[j + len("if: always()"):]'
mutant "a checkout that keeps its credentials" "a checkout without persist-credentials: false" 's = s.replace("persist-credentials: false", "persist-credentials: true", 1)'
mutant "a job with no timeout" "timeout-minutes is nil" 'i = s.index("  ipm:"); j = s.index("    timeout-minutes:", i); k = s.index("\n", j); s = s[:j] + s[k + 1:]'
mutant "capacity on the arm runner" "capacity: runs-on is" 'i = s.index("  capacity:"); j = s.index("runs-on: ubuntu-24.04", i); s = s[:j] + "runs-on: ubuntu-24.04-arm" + s[j + len("runs-on: ubuntu-24.04"):]'
mutant "ipm on the arm runner" "ipm: runs-on is" 'i = s.index("  ipm:"); j = s.index("runs-on: ubuntu-24.04", i); s = s[:j] + "runs-on: ubuntu-24.04-arm" + s[j + len("runs-on: ubuntu-24.04"):]'
mutant "the docker rehearsal line without --down" "install: no run line" 's = s.replace("--rehearsal docker --down", "--rehearsal docker")'
mutant "the ipm rehearsal line removed" "ipm: no run line" 's = s.replace("--rehearsal ipm --down", "--stack")'
mutant "the capacity step without shell: bash" "not bash (pipefail)" 'i = s.index("name: The capacity test alone"); j = s.index("        shell: bash\n", i); s = s[:j] + s[j + len("        shell: bash\n"):]'
mutant "the capacity line without tee" "capacity: no run line" 's = s.replace(" 2>&1 | tee \"$RUNNER_TEMP/rehearsal/capacity.txt\"", "")'
mutant "no record path" "no step sets OCD_REHEARSAL_RECORD" 's = s.replace("OCD_REHEARSAL_RECORD:", "OCD_REHEARSAL_RECORD_X:", 1)'
mutant "no step list" "no OCD_REHEARSAL_STEPS" 's = s.replace("OCD_REHEARSAL_STEPS:", "OCD_REHEARSAL_STEPS_X:", 1)'
mutant "second-dataset back in the step list" "not the demo's list" 's = s.replace("health-view 3", "health-view second-dataset 3", 1)'
mutant "a step dropped from the step list" "not the demo's list" 's = s.replace(" soft-goods", "", 1)'
mutant "ipm without its needs" "ipm: needs is" 'i = s.index("  ipm:"); j = s.index("    needs: release-tree\n", i); s = s[:j] + s[j + len("    needs: release-tree\n"):]'
mutant "an artifact downloaded under another name" "the artifact it downloads is" 'i = s.index("  ipm:"); j = s.index("name: release-tree", i); s = s[:j] + "name: release-tree-x" + s[j + len("name: release-tree"):]'
mutant "the release tree uploaded under another name" "the artifact it uploads is" 'i = s.index("  release-tree:"); j = s.index("name: release-tree", i); s = s[:j] + "name: release-tree-x" + s[j + len("name: release-tree"):]'
mutant "a timeout comment that claims a measurement" "the basis of its timeout is inference" 'import re; s = re.sub(r"inference", "measurement", s)'

# Rule (d) of ci/hermetic.py on the workflow, and on a copy with a line that starts an instance.
rule_d() { python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1] + "/ci"); import hermetic; print("\n".join(hermetic.rule_d(sys.argv[2], [sys.argv[3]])))' "$root" "$1" "$2"; }
mkdir -p "$tmp/d/.github/workflows"
cp "$workflow" "$tmp/d/.github/workflows/rehearsal.yml"
if [ -z "$(rule_d "$tmp/d" .github/workflows/rehearsal.yml)" ]; then pass "rule (d): the workflow holds no line that starts an instance"; else fail "rule (d): $(rule_d "$tmp/d" .github/workflows/rehearsal.yml)"; fi
printf '      - run: docker compose up -d\n' >> "$tmp/d/.github/workflows/rehearsal.yml"
if [ -n "$(rule_d "$tmp/d" .github/workflows/rehearsal.yml)" ]; then pass "rule (d) mutant: a docker compose up line is found"; else fail "rule (d) mutant: a docker compose up line is not found"; fi

[ "$fails" -eq 0 ]
