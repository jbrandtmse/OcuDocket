#!/usr/bin/env bash
# Tier 1, hermetic: the install-readme job of .github/workflows/ci.yml, the README install of the release's list of steps on an x64 and an
# arm64 runner (the install job of rehearsal.yml in this run). ci/tests/package-files.test.sh pins the workflow as a whole; this pins the
# job itself: its timeout by the Story 3.5 rule on the slower leg of hosted run 49778391326, its needs, its matrix of exactly the two
# runners, its env equal to the rehearsal workflow's list of steps, its single call of ci/install-tier.sh --rehearsal docker --down with
# the record under a name of the runner, the record uploaded always for 30 days, the setup steps in order (the artifact downloaded, the
# tree unpacked and TREE exported; Node, the screen's packages and Chromium; all before the install), and its comment's basis. The matrix,
# the timeout, the list of steps, the single call, the upload, the unpack, the packages, Chromium and the order each have a mutant of the
# workflow that the check fails; the needs, the record's path, the download and the comment are pinned without one. Needs bash, python3
# and ruby (YAML). Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-readmejob.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# readme_check [root]: the install-readme job of that tree's workflow (default: this repository); prints what is wrong.
readme_check() {
  ruby -ryaml -e '
text = File.read(File.join(ARGV[0], ".github/workflows/ci.yml"))
jobs = YAML.load(text)["jobs"] || {}
bad = []
rule = lambda { |slow| [slow * 35 / 24.5, slow + 10.5].max.ceil }
# install-readme: the README install of the release list on the two architectures (the install job of the rehearsal workflow, in this run). Hosted run
# 49778391326 took 7.1 min on x64 and 7.5 min on arm64: the rule on the slower leg and the slow Chromium mirror of Story 3.5.
readme = jobs["install-readme"] || {}
readme_cap = rule.call(7.5 + 8.25)
bad << "install-readme timeout: #{readme["timeout-minutes"].inspect} (the rule on 7.5 + 8.25 gives #{readme_cap})" unless readme["timeout-minutes"] == readme_cap
bad << "install-readme needs: #{readme["needs"].inspect}" unless readme["needs"] == "release-tree"
bad << "install-readme strategy: #{readme["strategy"].inspect}" unless readme["strategy"] == { "fail-fast" => false, "matrix" => { "runner" => ["ubuntu-24.04", "ubuntu-24.04-arm"] } }
rehearsal_steps = YAML.load_file(File.join(ARGV[1], ".github/workflows/rehearsal.yml")).dig("env", "OCD_REHEARSAL_STEPS")
bad << "install-readme env: #{readme["env"].inspect}, not the rehearsal'"'"'s OCD_REHEARSAL_STEPS #{rehearsal_steps.inspect}" unless readme["env"] == { "OCD_REHEARSAL_STEPS" => rehearsal_steps } && rehearsal_steps == "0 1 2a health-view 3 soft-goods back-test"
readme_run = (readme["steps"] || []).map { |step| step["run"].to_s }.join("\n")
readme_tiers = readme_run.scan(/install-tier\.sh [^\n]*/)
bad << "install-readme runs #{readme_tiers.inspect}, not the single call --rehearsal docker --down" unless readme_tiers == ["install-tier.sh --tree \"$TREE\" --rehearsal docker --down"]
readme_steps = readme["steps"] || []
readme_rehearse = readme_steps.find { |step| step["run"].to_s.include?("install-tier.sh") }
bad << "install-readme: its rehearsal step does not write the record under rehearsal/docker-${{ matrix.runner }}.json: #{(readme_rehearse || {}).inspect}" unless readme_rehearse && (readme_rehearse["env"] || {})["OCD_REHEARSAL_RECORD"] == "${{ runner.temp }}/rehearsal/docker-${{ matrix.runner }}.json"
readme_upload = readme_steps.last || {}
bad << "install-readme: its last step does not upload the record always, as rehearsal-docker-${{ matrix.runner }}, kept 30 days: #{readme_upload.inspect}" unless readme_upload["uses"] == "actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9" && readme_upload["if"] == "always()" && readme_upload["with"] == { "name" => "rehearsal-docker-${{ matrix.runner }}", "path" => "${{ runner.temp }}/rehearsal/", "if-no-files-found" => "warn", "retention-days" => 30 }
readme_download = readme_steps.find { |step| step["uses"].to_s.start_with?("actions/download-artifact@") } || {}
bad << "install-readme: it does not download the release-tree artifact to ${{ runner.temp }}/artifact: #{readme_download.inspect}" unless (readme_download["with"] || {})["name"] == "release-tree" && (readme_download["with"] || {})["path"] == "${{ runner.temp }}/artifact"
readme_unpack = readme_steps.find { |step| step["name"].to_s == "Unpack the release tree" } || {}
bad << "install-readme: its unpack step does not extract release-tree.tar and export TREE: #{readme_unpack.inspect}" unless readme_unpack["run"].to_s.include?("release-tree.tar") && readme_unpack["run"].to_s.include?("TREE=$tree\" >> \"$GITHUB_ENV\"")
bad << "install-readme: it does not install the packages with npm ci --ignore-scripts in web/" unless readme_steps.any? { |step| step["run"].to_s.include?("npm ci --ignore-scripts") && step["working-directory"] == "web" }
bad << "install-readme: it does not install Chromium" unless readme_steps.any? { |step| step["run"].to_s.include?("npx playwright install --with-deps chromium") && step["working-directory"] == "web" }
setup_at = {}
%w[download-artifact setup-node].each { |action| setup_at[action] = readme_steps.index { |step| step["uses"].to_s.start_with?("actions/#{action}@") } }
unpack_at = readme_steps.index(readme_unpack)
rehearse_at = readme_steps.index(readme_rehearse)
bad << "install-readme: its setup is not in the order download, unpack, then the rehearsal step (#{setup_at.inspect}, unpack #{unpack_at.inspect}, rehearsal #{rehearse_at.inspect})" unless setup_at["download-artifact"] && unpack_at && rehearse_at && setup_at["download-artifact"] < unpack_at && unpack_at < rehearse_at
npm_at = readme_steps.index { |step| step["run"].to_s.include?("npm ci --ignore-scripts") }
chromium_at = readme_steps.index { |step| step["run"].to_s.include?("npx playwright install --with-deps chromium") }
bad << "install-readme: Node, the packages and Chromium are not in that order before the rehearsal step (setup-node #{setup_at["setup-node"].inspect}, npm #{npm_at.inspect}, Chromium #{chromium_at.inspect}, rehearsal #{rehearse_at.inspect})" unless setup_at["setup-node"] && npm_at && chromium_at && rehearse_at && setup_at["setup-node"] < npm_at && npm_at < chromium_at && chromium_at < rehearse_at
readme_text = text[/^  install-readme:\n(.*?)^  install-probes:/m, 1].to_s
bad << "install-readme: its comment does not give its basis (run 49778391326, 7.5 min)" unless readme_text.include?("49778391326") && readme_text.include?("7.5")
puts bad.join("; ")
exit(bad.empty? ? 0 : 1)
' "${1:-$root}" "$root"
}
check() {
  local result
  if result=$(readme_check "$1" 2>&1); then pass "the install-readme job pins hold"; else fail "the install-readme job: $result"; fi
}
check "$root"

swap='import sys; p = ".github/workflows/ci.yml"; s = open(p).read(); assert s.count(sys.argv[1]) == 1; open(p, "w").write(s.replace(sys.argv[1], sys.argv[2]))'
workflow_mutant() {
  local name=$1 expect=$2 dir out
  shift 2
  dir=$(mktemp -d "$tmp/workflow.XXXXXX")
  mkdir -p "$dir/.github/workflows"
  cp "$root/.github/workflows/ci.yml" "$dir/.github/workflows/ci.yml"
  if ! (cd "$dir" && python3 "$@") > "$tmp/workflow-edit.out" 2>&1; then
    fail "workflow mutant $name: the edit itself failed: $(cat "$tmp/workflow-edit.out")"
    return
  fi
  if out=$(readme_check "$dir" 2>&1); then fail "workflow mutant $name: the check still passes"; elif printf '%s\n' "$out" | grep -qF "$expect"; then pass "workflow mutant $name: '$expect'"; else fail "workflow mutant $name: wanted '$expect': $out"; fi
}
workflow_mutant "install-readme without the arm64 runner" "install-readme strategy:" -c "$swap" 'runner: [ubuntu-24.04, ubuntu-24.04-arm]
    runs-on: ${{ matrix.runner }}
    # 27' 'runner: [ubuntu-24.04]
    runs-on: ${{ matrix.runner }}
    # 27'
workflow_mutant "install-readme with another timeout" "install-readme timeout: 30" -c "$swap" "    timeout-minutes: 27
    env:" "    timeout-minutes: 30
    env:"
workflow_mutant "install-readme with another list of steps" "install-readme env:" -c "$swap" 'OCD_REHEARSAL_STEPS: "0 1 2a health-view 3 soft-goods back-test"
    steps:' 'OCD_REHEARSAL_STEPS: "0"
    steps:'
workflow_mutant "install-readme running another mode as well" "install-readme runs" -c "$swap" 'run: bash ci/install-tier.sh --tree "$TREE" --rehearsal docker --down' 'run: bash ci/install-tier.sh --tree "$TREE" --rehearsal docker --down && bash ci/install-tier.sh --tree "$TREE" --stack'
# Each cut removes the step from the install-readme block alone (the other jobs carry the same text).
cut_readme_step() { # <name> <text of the step, from its "- name:" or "- uses:" line to its end>
  printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\ni = s.index("\\n  install-readme:\\n")\nj = s.index("\\n  install-probes:\\n")\nblock = s[i:j]\nold = %s\nassert block.count(old) == 1\nopen(p, "w").write(s[:i] + block.replace(old, "") + s[j:])\n' "$2"
}
cut_readme_step unpack '"      - name: Unpack the release tree\n        run: |\n          tree=\"$RUNNER_TEMP/ocd-rh-${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT}\"\n          mkdir -p \"$tree\" \"$RUNNER_TEMP/rehearsal\"\n          tar -C \"$tree\" -xf \"$RUNNER_TEMP/artifact/release-tree.tar\"\n          echo \"TREE=$tree\" >> \"$GITHUB_ENV\"\n"' > "$tmp/cut-rd-unpack.py"
workflow_mutant "install-readme without the unpack step" "install-readme: its unpack step" "$tmp/cut-rd-unpack.py"
cut_readme_step chromium '"      - name: Install Chromium for the browser check\n        working-directory: web\n        run: npx playwright install --with-deps chromium\n"' > "$tmp/cut-rd-chromium.py"
workflow_mutant "install-readme without Chromium" "install-readme: it does not install Chromium" "$tmp/cut-rd-chromium.py"
cut_readme_step npm '"      - name: Install the screen'"'"'s packages for the browser check\n        working-directory: web\n        run: npm ci --ignore-scripts --no-audit --no-fund\n"' > "$tmp/cut-rd-npm.py"
workflow_mutant "install-readme without npm ci" "install-readme: it does not install the packages" "$tmp/cut-rd-npm.py"
# The packages moved after the install step: the browser check of the install would find no Playwright.
printf 'p = ".github/workflows/ci.yml"\ns = open(p).read()\ni = s.index("\\n  install-readme:\\n")\nj = s.index("\\n  install-probes:\\n")\nblock = s[i:j]\nnpm = "      - name: Install the screen'"'"'s packages for the browser check\\n        working-directory: web\\n        run: npm ci --ignore-scripts --no-audit --no-fund\\n"\nrun = "        run: bash ci/install-tier.sh --tree \\"$TREE\\" --rehearsal docker --down\\n"\nassert block.count(npm) == 1 and block.count(run) == 1\nblock = block.replace(npm, "").replace(run, run + npm)\nopen(p, "w").write(s[:i] + block + s[j:])\n' > "$tmp/move-rd-npm.py"
workflow_mutant "install-readme with npm ci after the install step" "install-readme: Node, the packages and Chromium are not in that order" "$tmp/move-rd-npm.py"
workflow_mutant "install-readme with a record upload that skips a failed job" "install-readme: its last step does not upload the record always" -c "$swap" "        if: always()
        uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
        with:
          name: rehearsal-docker" "        uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
        with:
          name: rehearsal-docker"

[ "$fails" -eq 0 ]
