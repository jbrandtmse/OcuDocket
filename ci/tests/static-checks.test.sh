#!/usr/bin/env bash
# Tier 1, hermetic: ci/static-checks.sh against copies of the tree. The copy is the tracked and untracked, not ignored files
# of this tree, in a temporary git repository. Pins that the unchanged copy passes, and that each change below makes the
# named check fail: a wrong release/steps (a name that is no step, health-view without step 1), a missing path, a CRLF, no LF rule, .env not ignored, a tracked reference file,
# a class in the SC, Ens or a % package or under the wrong name, node_modules or web/src/generated not ignored, a tracked file under
# web/dist or web/src/generated, a compose bind on every interface, another image tag, a changed IPM
# file, a machine path, a tested-on line, an unmarked sh block, a lost README part, the contract bundle not ignored, and an API
# part that lost a sign-in call, grant_type, the curl command, the status path or the contract file, a reset part that lost one of
# its statements, another file that writes the flag restore, and a class that names the sibling folder's flag; the IPM part that
# lost a block, a statement or the stop message of the Dataset class (or whose quote differs from it), an unmarked objectscript
# block, a dataset that fails ci/dataset.py, a second file that names the product's data loader, a call of another loader method
# (alone or on the line of an allowed call), a CRLF in a file of the dataset folder, a CSV file under data/ (tracked, or left in the
# tree unignored; the CSV files that a generated dataset's manifest lists pass, while an unlisted one in its folder or a subfolder, a CSV file at data/x.csv
# (also one whose name holds a non-ASCII byte) and the listed files of a manifest that also has a source fail; (QA) a ci/dataset.py that cannot answer `generated` is its own FAIL line), an install or IPM part that lost its statement that the install needs internet access to github.com, the after-load stop's own message, the figure stop and the sign-in account lost from the IPM part, a machine path, a fenced sh or objectscript block and a ci-run marker in a docs/details doc (Story 30.19), a README marker that names no plug-in, a layer rule broken (an import of os in the pure core), a step name that does not exist, a clock read outside the clock, a CI file that points an instance at the real weather service, a seam renamed (Clock.Now, which the signature check names), the report of a workflow action's result (owner ruling U-103: a second class that names the product's issue utility, another method of it called, its report call made with Do and no variable, its report call not followed at once by Quit through the check of the status (the check called with Do and then Quit OK, no check, or a second report call just before the first), its report called by name with no ##class call left, an issue open or an impacted object's call added to the response, an issue opened by its class in another class, an object opened outside OnRequest, and the task's class, the workflow operation's class, the task's answer class, the workflow engine or the completion call named where only one file may name it; a file under src/OcuDocket/Test/ that names the impacted object's call passes), a no-undo part that lost one of its two statements, a feed class doc that lost its prune call, PruneForecasts, its failed-write rule or its feed-event rule (or holds PruneForecasts only in a method's doc), a script under ci/ of 1001 lines, at its top or in a subfolder (a script of exactly 1000 lines passes), and the British spelling of license in a key or in a path (the same word in a name or a line under _bmad-output/, _bmad/ and .claude/ passes, and a line that holds it is named by file and line, never printed). Needs bash, git, tar, awk, seq and python3.
# Every run points OCD_DATASET_CACHE at an empty folder of its own, so ci/dataset.py never reads the host cache here: the checks of
# the fetched files belong to ci/tests/dataset.test.sh.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-static.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# The British spelling is built from two parts, so that this file does not hold the word.
w=licen
w=${w}ce

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z | tar -c --null -T - -f -) | tar -x -C "$base"
(cd "$base" && git init -q && git add -A)

# run_static <tree>: sets out and rc.
run_static() {
  out=$(cd "$1" && OCD_DATASET_CACHE="$tmp/no-dataset-cache" bash ci/static-checks.sh 2>&1)
  rc=$?
}

run_static "$base"
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL'; then pass "unchanged copy: every check passes"; else fail "unchanged copy: rc $rc: $(echo "$out" | grep '^FAIL')"; fi

n=0
# mutant <name> <expected FAIL text> <command run in the copy>: the check must exit non-zero and print a FAIL line with the text.
mutant() {
  local name=$1 expect=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  (cd "$dir" && eval "$@") >/dev/null 2>&1
  run_static "$dir"
  if [ "$rc" -ne 0 ] && echo "$out" | grep '^FAIL' | grep -qF "$expect"; then
    pass "$name: FAIL '$expect'"
  else
    fail "$name: rc $rc, wanted a FAIL line with '$expect': $(echo "$out" | grep '^FAIL')"
  fi
  rm -rf "$dir"
}

mutant "release/steps set to 1" "release/steps is not exactly the line 0" "printf '1\n' > release/steps"
mutant "release/steps with a second line" "release/steps is not exactly the line 0" "printf '0\n0\n' > release/steps"
mutant "a path of the source tree removed" "missing paths: contract" "rm -rf contract"
mutant "a CRLF file outside .claude" "CRLF in: ci/crlf.txt" "printf 'a\r\nb\r\n' > ci/crlf.txt"
mutant "the LF rule removed from .gitattributes" ".gitattributes lacks" "grep -vxF '* text=auto eol=lf' .gitattributes > a.tmp; mv a.tmp .gitattributes"
mutant ".env no longer ignored" "not ignored: .env" "grep -v '^\.env' .gitignore > a.tmp; mv a.tmp .gitignore"
mutant "node_modules no longer ignored" "not ignored: node_modules/x" "grep -v '^node_modules/' .gitignore > a.tmp; mv a.tmp .gitignore"
mutant "web/src/generated no longer ignored" "not ignored: web/src/generated/x" "grep -v '^web/src/generated/' .gitignore > a.tmp; mv a.tmp .gitignore"
mutant "a tracked file under web/dist" "tracked build output: web/dist/index.html" "mkdir -p web/dist && echo x > web/dist/index.html && git add -f web/dist/index.html"
mutant "a tracked file under web/src/generated" "tracked build output: web/src/generated/api.ts" "mkdir -p web/src/generated && echo x > web/src/generated/api.ts && git add -f web/src/generated/api.ts"
mutant "a tracked file under irislib" "tracked reference files: irislib/x.cls" "mkdir irislib && echo x > irislib/x.cls && git add -f irislib/x.cls"
mutant "a class in the SC package, its name matching its path" "src/SC/Core/X.cls(package SC)" "mkdir -p src/SC/Core && printf 'Class SC.Core.X\n{\n}\n' > src/SC/Core/X.cls"
mutant "a class whose name does not match its path" "src/OcuDocket/Core/Wrong.cls(name 'OcuDocket.Core.Other')" "printf 'Class OcuDocket.Core.Other Extends %%RegisteredObject\n{\n}\n' > src/OcuDocket/Core/Wrong.cls"
mutant "a class of ours in the Ens package" "src/Ens/Core/X.cls(package Ens)" "mkdir -p src/Ens/Core && printf 'Class Ens.Core.X\n{\n}\n' > src/Ens/Core/X.cls"
mutant "a class of ours in a % package" "src/%Ocd/X.cls(package %Ocd)" "mkdir -p src/%Ocd && printf 'Class %%Ocd.X\n{\n}\n' > src/%Ocd/X.cls"
mutant "the compose bind on every interface" "compose or Dockerfile: bind" "sed -i.bak 's/\"127.0.0.1:/\"0.0.0.0:/' docker-compose.yml && rm docker-compose.yml.bak"
mutant "a container name in the compose file" "image-or-container-name" "sed -i.bak 's/^  iris:/  iris:\n    container_name: fixed/' docker-compose.yml && rm docker-compose.yml.bak"
mutant "another image tag in the Dockerfile" "compose or Dockerfile: image" "sed -i.bak 's/2026.1-1.7.3/2026.1-1.7.4/' Dockerfile && rm Dockerfile.bak"
mutant "the vendored IPM file changed" "the vendored IPM file is not the pinned file" "printf ' ' >> docker/ipm/zpm-0.10.10.xml"
mutant "an absolute machine path in the README parts" "docs/readme/ holds an absolute machine path" "printf '\nSee /Users/someone/x.\n' >> docs/readme/20-reset.md"
mutant "a tested-on line in the install part" "tested-on line, an image size or a download time" "printf '\nTested on a laptop.\n' >> docs/readme/10-install.md"
mutant "an unmarked objectscript block in the IPM part" "fenced block without a ci-run marker" "printf '\n\`\`\`objectscript\nWrite 1\n\`\`\`\n' >> docs/readme/11-ipm.md"
mutant "the IPM part without its package block" "docs/readme/11-ipm.md lacks: ipm-package-block" "sed -i.bak 's#zpm \"load /tmp/ocudocket\"#zpm \"load /tmp/other\"#' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the IPM part without the map line" "ipm-manager-map" "sed -i.bak '/enable -map/d' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the IPM part with another stop message" "stop-message" "sed -i.bak 's/^> This instance already holds/> This instance holds/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the stop message of the Dataset class changed" "stop-message" "sed -i.bak 's/so OcuDocket was not installed\. Install/so nothing was installed. Install/' src/OcuDocket/Product/Dataset.cls && rm src/OcuDocket/Product/Dataset.cls.bak"
mutant "the IPM part without the reference figures statement" "statement(It compares the reference figures)" "sed -i.bak 's/It compares the reference figures/It looks at them/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the IPM part without the figure stop statement" "statement(stops the install with a message that names the first figure that differs" "sed -i.bak 's/names the first figure that differs/names a figure/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the IPM part without the sign-in account" 'statement(sign in with the account `sam`' "sed -i.bak 's/the account \`sam\`/an account/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "a README marker whose owner is no plug-in" "names the owner zz-figures, which is no plug-in" "printf '\nThe carriers: <!-- expected: supplied/2026-12-11/zz-figures/carrier-rows -->3.\n' >> docs/readme/11-ipm.md"
mutant "the IPM part says the after-load stop is the same message again" "statement(also stops the install, with a message that names the table" "sed -i.bak 's/also stops the install, with a message that names the table, its file and both row counts/stops the install in the same way, and names that table/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the IPM part without the no-reset statement" "statement(has no saved copy and no reset" "sed -i.bak 's/has no saved copy and no reset/has no reset/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the IPM part without the MCP statement" "statement(The MCP server is a separate" "sed -i.bak 's/The MCP server is a separate, optional piece/The MCP server is a piece/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the IPM part claims an instance that holds exactly the dataset" "word(exactly)" "sed -i.bak 's/already holds the supplied dataset, or its main tables without the bill of materials/already holds exactly the dataset/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "the IPM part without the replaces-nothing statement" "statement(it loads only what is missing" "sed -i.bak 's/replaces or deletes nothing/is careful/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "a dataset with a row count off by one" "ci/dataset.py check fails on data/" "sed -i.bak 's/\"rows\": 3,/\"rows\": 4,/' data/supplied/manifest.json && rm data/supplied/manifest.json.bak"
mutant "a second class that names the product's data loader" "files under src/ that name the data loader: src/OcuDocket/Core/Config.cls" "echo '// SC.Core.Util.DataLoader' >> src/OcuDocket/Core/Config.cls"
mutant "the Dataset class calls another loader method" "the Dataset class calls a loader method other than LoadData and LoadBOM" "sed -i.bak 's/DataLoader).LoadBOM(/DataLoader).PurgeData(/' src/OcuDocket/Product/Dataset.cls && rm src/OcuDocket/Product/Dataset.cls.bak"
mutant "another loader method on the line of an allowed call" "the Dataset class calls a loader method other than LoadData and LoadBOM" "sed -i.bak 's/Set sc = ##class(SC.Core.Util.DataLoader).LoadBOM(/Do ##class(SC.Core.Util.DataLoader).PurgeData() Set sc = ##class(SC.Core.Util.DataLoader).LoadBOM(/' src/OcuDocket/Product/Dataset.cls && rm src/OcuDocket/Product/Dataset.cls.bak"
mutant "a CRLF in a file of the dataset folder that is not a CSV file" "CRLF in: data/supplied/notes.txt" "printf 'a\r\nb\r\n' > data/supplied/notes.txt"
mutant "a tracked CSV file under data/" "CSV file under data/: data/supplied/extra.csv" "printf 'a\n1\n' > data/supplied/extra.csv && git add data/supplied/extra.csv"
mutant "an untracked CSV file left under data/" "CSV file under data/: data/supplied/Extra.CSV" "printf 'a\n1\n' > data/supplied/Extra.CSV"
mutant "a tracked CSV file in the generated dataset's folder that its manifest does not list" "CSV file under data/: data/second/extra.csv" "printf 'a\n1\n' > data/second/extra.csv && git add data/second/extra.csv"
mutant "a generated dataset's manifest with a source added makes its CSV files fail" "CSV file under data/: data/second/" "sed -i.bak 's/\"generator\": {/\"source\": {}, \"generator\": {/' data/second/manifest.json && rm data/second/manifest.json.bak"
mutant "a generated dataset's manifest with a source added fails ci/dataset.py check" "ci/dataset.py check fails on data/" "sed -i.bak 's/\"generator\": {/\"source\": {}, \"generator\": {/' data/second/manifest.json && rm data/second/manifest.json.bak"
mutant "a CSV file at data/x.csv" "CSV file under data/: data/x.csv" "printf 'a\n1\n' > data/x.csv"
mutant "an untracked CSV file whose name holds a non-ASCII byte" "CSV file under data/: data/supplied/caf" "printf 'a\n1\n' > \"data/supplied/caf\$(printf '\\303\\251').csv\""
mutant "a CSV file in a subfolder of the generated dataset's folder" "CSV file under data/: data/second/sub/a.csv" "mkdir data/second/sub && printf 'a\n1\n' > data/second/sub/a.csv"
mutant "a ci/dataset.py that cannot answer generated" "ci/dataset.py generated failed on data" "printf 'import sys\nsys.exit(3)\n' > ci/dataset.py"
mutant "the install part without the internet access statement" "internet-access(docs/readme/10-install.md)" "sed -i.bak 's/internet access to github.com/a connection/' docs/readme/10-install.md && rm docs/readme/10-install.md.bak"
mutant "the IPM part without the internet access statement" "internet-access(docs/readme/11-ipm.md)" "sed -i.bak 's/internet access to github.com/a connection/' docs/readme/11-ipm.md && rm docs/readme/11-ipm.md.bak"
mutant "an absolute machine path in a docs/details doc" "docs/details/ holds an absolute machine path" "printf '\nSee /Users/someone/x.\n' >> docs/details/51-on-time.md"
mutant "a fenced sh block in a docs/details doc" "docs/details/ holds a fenced shell or objectscript block or a ci-run marker: docs/details/16-tableau.md" "printf '\n\`\`\`sh\nls\n\`\`\`\n' >> docs/details/16-tableau.md"
mutant "a ci-run marker in a docs/details doc" "docs/details/ holds a fenced shell or objectscript block or a ci-run marker: docs/details/41-tested-on.md" "printf '\n<!-- ci-run: x -->\n' >> docs/details/41-tested-on.md"
mutant "an unmarked sh block in the reset part" "fenced block without a ci-run marker" "printf '\n\`\`\`sh\nls\n\`\`\`\n' >> docs/readme/20-reset.md"
mutant "the contract bundle no longer ignored" "not ignored: contract/ocudocket-api.json" "grep -v 'contract/ocudocket-api.json' .gitignore > a.tmp; mv a.tmp .gitignore"
mutant "the API part without grant_type" "docs/readme/30-api.md lacks: grant_type" "sed -i.bak 's/grant_type/granttype/g' docs/readme/30-api.md && rm docs/readme/30-api.md.bak"
mutant "the API part without the logout call" "docs/readme/30-api.md lacks: logout" "sed -i.bak 's#POST /ocudocket/api/logout#POST /ocudocket/api/signout#' docs/readme/30-api.md && rm docs/readme/30-api.md.bak"
# The path stands twice on one line (named and linked), so the substitution is global: no occurrence may survive.
mutant "the API part without the contract file" "docs/readme/30-api.md lacks: contract-file" "sed -i.bak 's#contract/ocudocket-api.json#contract/api.json#g' docs/readme/30-api.md && rm docs/readme/30-api.md.bak"
mutant "the WSL 2 note removed" "docs/readme content missing: wsl-note" "grep -vF 'Windows through WSL 2 is not tested' docs/readme/10-install.md > a.tmp; mv a.tmp docs/readme/10-install.md"
mutant "the reset part without the failure notice statement" 'docs/readme content missing: reset-statement(the failure notice with "Try again")' "sed -i.bak 's/the failure notice with/an error with/' docs/readme/20-reset.md && rm docs/readme/20-reset.md.bak"
mutant "the reset part without the 60 seconds" "reset-statement(usable again within 60 seconds)" "sed -i.bak 's/within 60 seconds/soon/' docs/readme/20-reset.md && rm docs/readme/20-reset.md.bak"
mutant "the no-undo part without its first sentence" "no-undo-statement(There is no Undo.)" "sed -i.bak 's/There is no Undo\\./There is a way back./' docs/readme/36-no-undo.md && rm docs/readme/36-no-undo.md.bak"
mutant "the no-undo part without its second sentence" "no-undo-statement(An approved decision stands until a reset.)" "sed -i.bak 's/An approved decision stands until a reset\\./An approved decision stands./' docs/readme/36-no-undo.md && rm docs/readme/36-no-undo.md.bak"
mutant "the feed class doc without PruneForecasts" "feed-doc(PruneForecasts)" "sed -i.bak 's/PruneForecasts/the forecast prune/' src/OcuDocket/Flow/Feed.cls && rm src/OcuDocket/Flow/Feed.cls.bak"
mutant "the feed class doc without the failed-write rule" "feed-doc(A failed write prunes nothing)" "sed -i.bak 's/A failed write prunes nothing/A failed write is pruned/' src/OcuDocket/Flow/Feed.cls && rm src/OcuDocket/Flow/Feed.cls.bak"
mutant "the feed class doc without the feed-event rule" "feed-doc(no feed event is ever removed)" "sed -i.bak 's/no feed event is ever removed/feed events are removed/' src/OcuDocket/Flow/Feed.cls && rm src/OcuDocket/Flow/Feed.cls.bak"
mutant "the feed class doc without the prune call" "feed-doc(OcuDocket.Product.FeedRetention.Prune)" "sed -i.bak 's/prunes through OcuDocket.Product.FeedRetention.Prune:/prunes:/' src/OcuDocket/Flow/Feed.cls && rm src/OcuDocket/Flow/Feed.cls.bak"
mutant "PruneForecasts only in a method's doc, not in the feed class doc" "feed-doc(PruneForecasts)" "sed -i.bak 's/the forecast rows PruneForecasts no longer needs/the forecast rows no longer needed/' src/OcuDocket/Flow/Feed.cls && rm src/OcuDocket/Flow/Feed.cls.bak && awk '/^Method Run\\(/ { print \"/// Prunes through PruneForecasts too.\" } { print }' src/OcuDocket/Flow/Feed.cls > f.tmp && mv f.tmp src/OcuDocket/Flow/Feed.cls"
mutant "the reset part without the as-of date" "reset-statement(It keeps the as-of date)" "sed -i.bak 's/It keeps the as-of date/It keeps the date/' docs/readme/20-reset.md && rm docs/readme/20-reset.md.bak"
mutant "another file writes the flag restore" "the flag restore is written by: docker/after-start.sh" "echo 'put flag restore' >> docker/after-start.sh"
mutant "a shell file redirects restore into the flag" "the flag restore is written by: ci/extra.sh" "printf '%s\\n' 'printf \"restore\\\\n\" > /durable/ocudocket/flag' > ci/extra.sh"
mutant "a class names the sibling folder's flag" "src/OcuDocket/ names the sibling's flag: src/OcuDocket/Core/Config.cls" "echo '// Read(\"flag\")' >> src/OcuDocket/Core/Config.cls"

mutant "the pure core imports os" "ci/layers.py check fails" "printf 'import os\n' > python/ocudocket/zz_mutant.py"
mutant "a step name that does not exist" "ci/steps.py check fails" "printf '0\nbogus\n' > release/steps"
mutant "health-view switched on without step 1" "health-view without step 1" "printf '0\nhealth-view\n' > release/steps"
mutant "a clock read outside the clock" "ci/clock.py check fails" "printf 'Class OcuDocket.Api.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \$ZTimeStamp\n}\n\n}\n' > src/OcuDocket/Api/Zz.cls"
mutant "a CI file points an instance at the real weather service" "ci/hermetic.py check fails" "printf 'OCUDOCKET_WEATHER''_SOURCE=https://example.com\n' > ci/zz-weather.sh"
mutant "a seam renamed (Clock.Now)" "seam clock: src/OcuDocket/Core/Clock.cls: expected ClassMethod Now() As %String, found missing" "sed -i.bak 's/^ClassMethod Now()/ClassMethod Current()/' src/OcuDocket/Core/Clock.cls && rm src/OcuDocket/Core/Clock.cls.bak"
# The report of a workflow action's result (check 5c, owner ruling U-103). A line is added to the response method with awk.
analysis=src/OcuDocket/Product/Analysis.cls
into_response() { awk -v line="$1" '{ print } /^Method OnResponse/ { found = 1 } found && /^\{$/ { print line; found = 0 }' "$analysis" > a.tmp && mv a.tmp "$analysis"; }
mutant "a second class names the product's issue utility" "files under src/ that name the product's issue utility: src/OcuDocket/Core/Config.cls" "echo '// SC.Core.Util.IssueUtil' >> src/OcuDocket/Core/Config.cls"
mutant "the completion call of the issue utility is called" "the analysis class calls a method of the issue utility other than WorkflowActionStatus" "echo '    Set zz = ##class(SC.Core.Util.IssueUtil).completeIssueWorkflow(uid)' >> $analysis"
mutant "the report call is made with Do, its status discarded" "does not keep the status of a WorkflowActionStatus call in a variable" "echo '    Do ##class(SC.Core.Util.IssueUtil).WorkflowActionStatus(uid, 1)' >> $analysis"
after_report() { awk -v a="$1" -v b="$2" '/^    Quit \.\.Checked\(sc,/ { if (a != "") print a; if (b != "") print b; next } { print }' "$analysis" > a.tmp && mv a.tmp "$analysis"; }
mutant "the report's status is checked but not returned" "the line after the WorkflowActionStatus call at lines" "after_report '    Do ..Checked(sc, ..IssueUid)' '    Quit \$\$\$OK'"
mutant "the report's status is not checked at all" "the line after the WorkflowActionStatus call at lines" "after_report '    Quit \$\$\$OK' ''"
report_twice() { awk '/^    Set sc = ##class\(SC\.Core\.Util\.IssueUtil\)\.WorkflowActionStatus\(/ { print "    Set zz = ##class(SC.Core.Util.IssueUtil).WorkflowActionStatus(..IssueUid, runStatus)" } { print }' "$analysis" > a.tmp && mv a.tmp "$analysis"; }
report_by_name() { awk '{ sub(/##class\(SC\.Core\.Util\.IssueUtil\)\.WorkflowActionStatus\(/, "$ClassMethod(\"SC.Core.Util.IssueUtil\", \"WorkflowActionStatus\", "); print }' "$analysis" > a.tmp && mv a.tmp "$analysis"; }
mutant "a second report call right before the first, its status not checked" "the line after the WorkflowActionStatus call at lines" "report_twice"
mutant "the report called by name, not through ##class" "the analysis class makes no WorkflowActionStatus call" "report_by_name"
mutant "another class opens a product issue by its class" "files outside src/OcuDocket/Test/ that open a product issue or ask for its impacted object: src/OcuDocket/Product/Issues.cls" "echo '    Set zz = ##class(SC.Data.Issue).%OpenId(1)' >> src/OcuDocket/Product/Issues.cls"
mutant "the response opens the issue" "files outside src/OcuDocket/Test/ that open a product issue or ask for its impacted object: src/OcuDocket/Product/Analysis.cls" "into_response '    Set zz = ##class(SC.Data.Issue).uidIndexOpen(..IssueUid)'"
mutant "the analysis asks for the impacted object" "files outside src/OcuDocket/Test/ that open a product issue or ask for its impacted object: src/OcuDocket/Product/Analysis.cls" "echo '    Set zz = context.getImpactedObject()' >> $analysis"
mutant "the response opens an object" "the analysis class opens an object outside OnRequest" "into_response '    Set zz = ##class(OcuDocket.Product.Issues).%OpenId(1)'"
mutant "another class names the task's class" "files outside src/OcuDocket/Test/ that name EnsLib.Workflow.TaskRequest: src/OcuDocket/Flow/Approve.cls src/OcuDocket/Product/Analysis.cls" "echo '// EnsLib.Workflow.TaskRequest' >> src/OcuDocket/Flow/Approve.cls"
mutant "another class names the workflow operation's class" "files outside src/OcuDocket/Test/ that name EnsLib.Workflow.Operation: src/OcuDocket/Flow/Approve.cls src/OcuDocket/Ops/WorkflowItem.cls" "echo '// EnsLib.Workflow.Operation' >> src/OcuDocket/Flow/Approve.cls"
mutant "a class names the task's answer class" "files outside src/OcuDocket/Test/ that name EnsLib.Workflow.TaskResponse: src/OcuDocket/Flow/Approve.cls" "echo '// EnsLib.Workflow.TaskResponse' >> src/OcuDocket/Flow/Approve.cls"
mutant "a class names the workflow engine" "files outside src/OcuDocket/Test/ that name EnsLib.Workflow.Engine: src/OcuDocket/Flow/Approve.cls" "echo '// EnsLib.Workflow.Engine' >> src/OcuDocket/Flow/Approve.cls"
mutant "a class names the completion call" "files outside src/OcuDocket/Test/ that name completeIssueWorkflow: src/OcuDocket/Flow/Approve.cls" "echo '// completeIssueWorkflow' >> src/OcuDocket/Flow/Approve.cls"

# A comment-free test class that names the impacted object's call passes, and nothing else fails.
tolerated=$tmp/tolerated
cp -R "$base" "$tolerated"
(cd "$tolerated" && printf 'Class OcuDocket.Test.Product.ZzOpen Extends %%RegisteredObject\n{\n\nMethod Run()\n{\n    Set zz = context.getImpactedObject()\n}\n\n}\n' > src/OcuDocket/Test/Product/ZzOpen.cls)
run_static "$tolerated"
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL' && echo "$out" | grep -qF 'PASS no class outside src/OcuDocket/Test/ opens a product issue'; then
  pass "a test class that names the impacted object's call passes check 5c, and nothing else fails"
else
  fail "a test class that names the impacted object's call: rc $rc: $(echo "$out" | grep '^FAIL')"
fi
rm -rf "$tolerated"

mutant "a ci script over the line limit" "ci/zz-long.sh has 1001 lines, over the limit of 1000" "seq 1001 | sed 's/^/# /' > ci/zz-long.sh"
mutant "a ci python script over the line limit" "ci/zz-long.py has 1001 lines, over the limit of 1000" "seq 1001 | sed 's/^/# /' > ci/zz-long.py"
mutant "a nested ci script over the line limit" "ci/install-tier/zz-long.sh has 1001 lines, over the limit of 1000" "seq 1001 | sed 's/^/# /' > ci/install-tier/zz-long.sh"
mutant "a British spelling in a key" "web/license-exceptions.json: line" "sed -i.bak '1,/\"license\"/s/\"license\"/\"$w\"/' web/license-exceptions.json && rm web/license-exceptions.json.bak"
mutant "a British spelling in a path" "its name uses the British spelling of license" "echo x > web/tools/zz-$w.mjs"

# A line of text that holds the word is named by file and line number only: no output line prints the word.
echoed=$tmp/echoed
cp -R "$base" "$echoed"
(cd "$echoed" && echo "A $w line." > web/zz-note.txt)
run_static "$echoed"
if [ "$rc" -ne 0 ] && echo "$out" | grep -qF 'web/zz-note.txt: line 1 uses the British spelling of license' && ! echo "$out" | grep -q -i -F "$w"; then
  pass "a line holding the British spelling is named by file and line, and no output line prints the word"
else
  fail "a line holding the British spelling: rc $rc, wanted the file and line named and no line with the word: $(echo "$out" | grep '^FAIL')"
fi
rm -rf "$echoed"

# The same word under _bmad-output/, _bmad/ and .claude/, in a file's text and in a file's name, passes check 9, and nothing else fails.
spell=$tmp/spell
cp -R "$base" "$spell"
(cd "$spell" && mkdir -p _bmad-output _bmad .claude && echo "The $w note." | tee _bmad-output/zz-spelling.md _bmad/zz-spelling.md .claude/zz-spelling.md _bmad-output/zz-$w.md _bmad/zz-$w.md .claude/zz-$w.md >/dev/null)
run_static "$spell"
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL' && echo "$out" | grep -qF 'PASS no path or text outside _bmad-output/'; then
  pass "the British spelling under _bmad-output/, _bmad/ and .claude/ passes check 9"
else
  fail "the British spelling under the excluded folders: rc $rc: $(echo "$out" | grep '^FAIL')"
fi
rm -rf "$spell"

# A script of exactly the limit passes the size check, and nothing else fails.
edge=$tmp/edge
cp -R "$base" "$edge"
(cd "$edge" && seq 1000 | sed 's/^/# /' > ci/zz-edge.sh)
run_static "$edge"
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q 'over the limit' && echo "$out" | grep -qF 'PASS no script under ci/ has more than 1000 lines'; then
  pass "a ci script of exactly 1000 lines passes the size check"
else
  fail "a ci script of exactly 1000 lines: rc $rc: $(echo "$out" | grep '^FAIL')"
fi
rm -rf "$edge"

[ "$fails" -eq 0 ]
