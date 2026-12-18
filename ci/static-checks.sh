#!/usr/bin/env bash
# Static checks of the repository tree. Starts nothing; needs bash, git, awk and python3. Prints one PASS or FAIL line per check and
# exits 0 only when every check passes.
# These are the build branch's rules. The release tree, which carries the screen's build, the contract bundle and the release's steps list,
# is checked by ci/release-check.sh and ci/public-check.sh.
#   - every path of the spine's source tree exists, and release/steps is exactly the line 0;
#   - line endings are LF outside .claude/, and .gitattributes asks for it; no CSV file is tracked or left unignored under data/ (the install fetches
#     the supplied dataset from its pinned commit), except the files that a generated dataset's manifest lists (ci/dataset.py generated);
#   - .env, irislib, irissys and the generated outputs (web/dist, web/dist-gallery, web/.angular, web/src/generated, node_modules and
#     web/node_modules, the browser check's web/test-results and web/playwright-report, Python caches, release-tree, the contract
#     bundle) are ignored, and nothing under irislib/, irissys/, web/dist, web/dist-gallery, web/src/generated, web/node_modules or the browser
#     check's output is tracked;
#   - a .cls file's class name matches its path, and no class of ours is in a %, SC, Ens or EnsLib package;
#   - the compose file pins the image, the 127.0.0.1 bind, the restart policy and one volume; the vendored IPM file has its pinned size
#     and sha256;
#   - docs/readme/ and docs/details/ hold no absolute machine path, the install and reset files of docs/readme/ hold no tested-on
#     line, image size or download time, every fenced sh or objectscript block in docs/readme/ has a ci-run marker, docs/details/ holds
#     no ci-run marker and no fenced sh or objectscript block, and the install and IPM files each say that the install needs internet
#     access to github.com;
#   - the install file gives the command, the address, the account, the WSL 2 note and the no-bash path, the reset file
#     gives ./reset.sh and its five statements (the saved copy, the as-of date, what is cleared, 60 seconds, the failure
#     notice), the no-undo file its two statements (there is no Undo, an approved decision stands until a reset), and the API file
#     names the three sign-in calls, grant_type, the curl command, the status path and the contract file;
#   - the IPM file has its two marked objectscript blocks and its pinned statements (the after-load stop's own message, the figure
#     stop and the sign-in account included), and its quoted stop message equals the OtherStateMessage parameter of OcuDocket.Product.Dataset, read from the
#     class source;
#   - ci/readme.py check passes: each figure a README part states behind an expected marker equals the one in expected/, each
#     definition marker equals its catalog text, and no number equal to a loaded figure stands in a part or an entry unmarked;
#   - ci/dataset.py check passes on data/, and no file under src/ but the Dataset class names the product's data loader;
#   - the report of a workflow action's result (AD-8 as amended by owner ruling U-103, condition 3): the one class that names the
#     product's issue utility is src/OcuDocket/Product/Analysis.cls, it calls only WorkflowActionStatus and keeps the status of each
#     call in a variable (Set <variable> = ##class(...)) and returns it at once (the next line is Quit ..Checked(<variable>, ...)), no file outside src/OcuDocket/Test/ names an issue open or the impacted
#     object's call (so nothing in the post-decision path does), the analysis class opens an object (%OpenId, %Open) only inside its
#     OnRequest method, and outside src/OcuDocket/Test/ the task's class is named only by the analysis class and the workflow
#     operation's class only by the item that declares it, with no task answer, workflow engine or completeIssueWorkflow named at all
#     (a decision is taken only through the product's REST call, and no task is completed in code);
#   - the class doc of src/OcuDocket/Flow/Feed.cls (its /// lines before the Class line) names its prune call, PruneForecasts, the
#     failed-write rule and the kept feed events;
#   - no file but reset.sh writes `restore` into the flag, and no file under src/OcuDocket/ names the sibling's flag;
#   - ci/layers.py check passes (the layer rules of AD-1), ci/steps.py check passes (every step name, every plug-in's step, and every kinds and jobs plug-in paired with its
#     CandidateKpiDeclaration), and
#     ci/clock.py check passes (the clock is read in one place: no other clock read in ObjectScript, SQL or Python);
#   - ci/hermetic.py check passes (no test or CI path reaches the real weather service): the pins of the weather source are in ci/stack.sh,
#     ci/install-tier/lib.sh and ci/bare-compose.yml, no test or CI file sets it to a non-hermetic address, the real service's host name is in
#     the allowed files only, and no workflow starts an instance without ci/ scripts; it prints one PASS or FAIL line per rule, naming
#     file and line;
#   - ci/signature.py check passes: every seam that later lanes build on keeps the declaration lines, key orders and conventions that
#     ci/seams.txt holds, and a FAIL line names the seam and the file with the line expected and the line found;
#   - no script under ci/ (a *.sh or *.py file, tracked or left in the tree unignored) is longer than 1000 lines, and a FAIL line names
#     the file, its length and the limit;
#   - no path and no line of a text file (tracked, or untracked and not ignored) outside _bmad-output/, _bmad/ and .claude/ uses the
#     British spelling of license, in any case; a FAIL line names the path, or the path and the line number, and never the word's line.
set -u

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root" || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# 1. The source tree.
missing=""
for path in module.xml docker-compose.yml Dockerfile install.sh reset.sh .env.example docker \
  src/OcuDocket/Core src/OcuDocket/Rules src/OcuDocket/Product src/OcuDocket/Store src/OcuDocket/Flow src/OcuDocket/Api \
  src/OcuDocket/Text src/OcuDocket/BI src/OcuDocket/Ops src/OcuDocket/Test \
  python/ocudocket/engine python/ocudocket/kinds python/ocudocket/jobs python/ocudocket/warnings \
  python/ocudocket_io python/ocudocket_tools python/tests contract data expected release/steps web mcp demo docs/readme docs/details ci; do
  [ -e "$path" ] || missing="$missing $path"
done
if [ -z "$missing" ]; then pass "the source tree holds every path of the spine"; else fail "missing paths:$missing"; fi
if [ -f release/steps ] && [ "$(od -An -c release/steps | tr -d ' ')" = '0\n' ]; then
  pass "release/steps is the single line 0"
else
  fail "release/steps is not exactly the line 0"
fi

# 2. Line endings.
if grep -qxF '* text=auto eol=lf' .gitattributes 2>/dev/null; then pass ".gitattributes has * text=auto eol=lf"; else fail ".gitattributes lacks the line * text=auto eol=lf"; fi
# The only CSV files allowed under data/ are those that a generated dataset's manifest lists, in its own folder (ci/dataset.py decides).
# The paths are read with -z, so git does not quote a name that holds a non-ASCII byte, a quote or a backslash.
csv_listed=$(python3 -I ci/dataset.py generated data) || fail "ci/dataset.py generated failed on data"
csv_allowed=$(printf '%s\n' "$csv_listed" | sed '/^$/d; s#^#data/#')
csv_tracked=$(git ls-files -z --cached --others --exclude-standard -- data | tr '\000' '\n' | grep -i '\.csv$' | ALLOWED="$csv_allowed" awk 'BEGIN { n = split(ENVIRON["ALLOWED"], a, "\n"); for (i = 1; i <= n; i++) ok[a[i]] = 1 } !($0 in ok)' | head -n 3)
if [ -z "$csv_tracked" ]; then pass "git tracks and keeps no CSV file under data/ except the listed files of a generated dataset"; else fail "CSV file under data/: $(echo $csv_tracked)"; fi
crlf=$(git ls-files --eol --cached --others --exclude-standard | awk '($1 == "i/crlf" || $1 == "i/mixed" || $2 == "w/crlf" || $2 == "w/mixed") { sub(/^[^\t]*\t/, ""); print }' | grep -v '^\.claude/' | head -n 5)
if [ -z "$crlf" ]; then pass "no CRLF outside .claude/"; else fail "CRLF in: $(echo $crlf)"; fi

# 3. Ignored and tracked.
notignored=""
for path in .env irislib irissys web/dist/x web/dist-gallery/x web/.angular/x web/src/generated/x node_modules/x web/node_modules/x web/test-results/x web/playwright-report/x python/x/__pycache__/y.pyc python/x/y.pyc release-tree/x contract/ocudocket-api.json; do
  git check-ignore -q "$path" || notignored="$notignored $path"
done
if [ -z "$notignored" ]; then pass ".env, irislib, irissys and the generated outputs are ignored"; else fail "not ignored:$notignored"; fi
built=$(git ls-files -- web/dist web/dist-gallery web/src/generated web/node_modules web/test-results web/playwright-report | head -n 3)
if [ -z "$built" ]; then pass "nothing under web/dist, web/dist-gallery, web/src/generated, web/node_modules or the browser check's output is tracked"; else fail "tracked build output: $(echo $built)"; fi
tracked=$(git ls-files -- irislib irissys | head -n 3)
if [ -z "$tracked" ]; then pass "nothing under irislib/ or irissys/ is tracked"; else fail "tracked reference files: $(echo $tracked)"; fi

# 4. Classes: the name matches the path, and every class is in the OcuDocket package (so none is in a package of the reference source).
bad=""
while IFS= read -r file; do
  rel=${file#src/}
  expected=$(printf '%s' "${rel%.cls}" | tr '/' '.')
  actual=$(sed -n 's/^Class \([^ ]*\).*/\1/p' "$file" | head -n 1)
  top=${expected%%.*}
  if [ "$actual" != "$expected" ]; then bad="$bad $file(name '$actual')"; fi
  for pkg in "$top" "${actual%%.*}"; do
    if [ "$pkg" != OcuDocket ]; then bad="$bad $file(package $pkg)"; fi
  done
done <<EOT
$(find src -name '*.cls' | LC_ALL=C sort)
EOT
if [ -z "$bad" ]; then pass "every class matches its path and is in the OcuDocket package"; else fail "classes:$bad"; fi

# 4b. The compose file, the Dockerfile and the vendored IPM file.
image=containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3
compose_bad=""
grep -qxF "FROM $image" Dockerfile || compose_bad="$compose_bad image"
grep -qF '"127.0.0.1:${OCUDOCKET_WEB_PORT:-52773}:52773"' docker-compose.yml || compose_bad="$compose_bad bind"
grep -qE '^    restart: unless-stopped$' docker-compose.yml || compose_bad="$compose_bad restart"
[ "$(grep -c 'durable:/durable' docker-compose.yml)" = 1 ] || compose_bad="$compose_bad volume"
grep -qE '^ENV ISC_DATA_DIRECTORY=/durable/iris$' Dockerfile || compose_bad="$compose_bad data-directory"
if grep -qE '^[[:space:]]*(image|container_name):' docker-compose.yml; then compose_bad="$compose_bad image-or-container-name"; fi
if [ -z "$compose_bad" ]; then pass "the compose file and Dockerfile pin the image, the 127.0.0.1 bind, the restart policy and the volume"; else fail "compose or Dockerfile:$compose_bad"; fi
ipm=docker/ipm/zpm-0.10.10.xml
ipm_size=$(wc -c < "$ipm" 2>/dev/null | tr -d ' ')
if command -v sha256sum >/dev/null 2>&1; then ipm_sha=$(sha256sum "$ipm" 2>/dev/null | cut -d' ' -f1); else ipm_sha=$(shasum -a 256 "$ipm" 2>/dev/null | cut -d' ' -f1); fi
if [ "$ipm_size" = 1593780 ] && [ "$ipm_sha" = daa2adabd66b488f57187d29712e54b0c25bbe000794fbf2a35a882c458b788a ]; then
  pass "the vendored IPM file has its pinned size and sha256"
else
  fail "the vendored IPM file is not the pinned file (size $ipm_size)"
fi

# 5. docs/readme/.
if grep -rnE '(/Users/|/home/|[A-Za-z]:\\)' docs/readme >/dev/null 2>&1; then fail "docs/readme/ holds an absolute machine path"; else pass "docs/readme/ holds no absolute machine path"; fi
if grep -rnE '(/Users/|/home/|[A-Za-z]:\\)' docs/details >/dev/null 2>&1; then fail "docs/details/ holds an absolute machine path"; else pass "docs/details/ holds no absolute machine path"; fi
if grep -nEi '(tested on|download time|[0-9] ?(GB|MB)\b)' docs/readme/10-install.md docs/readme/20-reset.md >/dev/null 2>&1; then
  fail "the install or reset file holds a tested-on line, an image size or a download time"
else
  pass "the install and reset files hold no tested-on line, image size or download time"
fi
unmarked=$(for f in docs/readme/*.md; do
  [ -f "$f" ] || continue
  awk -v f="$f" '
    /^[ \t]*$/ { next }
    { if ($0 ~ /^```(sh|bash|shell|console|zsh|objectscript)$/ && prev !~ /^<!-- ci-run: [a-z0-9-]+ -->$/) print f ":" NR; prev = $0 }
  ' "$f"
done)
if [ -z "$unmarked" ]; then pass "every fenced sh or objectscript block in docs/readme/ has a ci-run marker"; else fail "fenced block without a ci-run marker: $(echo $unmarked)"; fi
# A detail doc is never run by CI: it holds no ci-run marker and no fenced block of a language CI runs.
runnable=$(for f in docs/details/*.md; do
  [ -f "$f" ] || continue
  grep -lE '^(<!-- ci-run: |```(sh|bash|shell|console|zsh|objectscript)$)' "$f"
done)
if [ -z "$runnable" ]; then pass "docs/details/ holds no ci-run marker and no fenced sh or objectscript block"; else fail "docs/details/ holds a fenced shell or objectscript block or a ci-run marker: $(echo $runnable)"; fi

readme_bad=""
grep -qF 'Windows through WSL 2 is not tested' docs/readme/10-install.md || readme_bad="$readme_bad wsl-note"
grep -qF '`sam`' docs/readme/10-install.md && grep -qF '`ocudocket`' docs/readme/10-install.md || readme_bad="$readme_bad account"
grep -qF 'http://localhost:52773/ocudocket/' docs/readme/10-install.md || readme_bad="$readme_bad address"
grep -qxF './install.sh' docs/readme/10-install.md || readme_bad="$readme_bad install-command"
grep -qxF 'docker compose up -d' docs/readme/10-install.md || readme_bad="$readme_bad no-bash-command"
grep -qxF './reset.sh' docs/readme/20-reset.md || readme_bad="$readme_bad reset-command"
for phrase in 'puts back the copy saved at the end of the install' 'It keeps the as-of date' 'clears everything done since' 'usable again within 60 seconds' 'the failure notice with "Try again"'; do
  grep -qF "$phrase" docs/readme/20-reset.md || readme_bad="$readme_bad reset-statement($phrase)"
done
api_bad=""
grep -qF 'POST /ocudocket/api/login' docs/readme/30-api.md || api_bad="$api_bad login"
grep -qF 'POST /ocudocket/api/refresh' docs/readme/30-api.md || api_bad="$api_bad refresh"
grep -qF 'POST /ocudocket/api/logout' docs/readme/30-api.md || api_bad="$api_bad logout"
grep -qF 'grant_type' docs/readme/30-api.md || api_bad="$api_bad grant_type"
grep -qF 'curl -s -u sam:ocudocket' docs/readme/30-api.md || api_bad="$api_bad curl"
grep -qF '/ocudocket/api/v1/status' docs/readme/30-api.md || api_bad="$api_bad status-path"
grep -qF 'contract/ocudocket-api.json' docs/readme/30-api.md || api_bad="$api_bad contract-file"
if [ -z "$api_bad" ]; then pass "the API file names the three sign-in calls, grant_type, the curl command, the status path and the contract file"; else fail "docs/readme/30-api.md lacks:$api_bad"; fi
for phrase in 'There is no Undo.' 'An approved decision stands until a reset.'; do
  grep -qF "$phrase" docs/readme/36-no-undo.md 2>/dev/null || readme_bad="$readme_bad no-undo-statement($phrase)"
done
for part in docs/readme/10-install.md docs/readme/11-ipm.md; do
  grep -qF 'internet access to github.com' "$part" || readme_bad="$readme_bad internet-access($part)"
done
if [ -z "$readme_bad" ]; then pass "the install file gives the command, the address, the account, the WSL 2 note, the no-bash path and the need for internet access to github.com; the reset file gives ./reset.sh and its statements; the no-undo file gives its two statements; the IPM file names the same need"; else fail "docs/readme content missing:$readme_bad"; fi

# 5b. The IPM part and the dataset.
ipm_file=docs/readme/11-ipm.md
ipm_bad=""
stop_message=$(sed -n 's/^Parameter OtherStateMessage = "\(.*\)";$/\1/p' src/OcuDocket/Product/Dataset.cls 2>/dev/null | head -n 1)
[ -n "$stop_message" ] || ipm_bad="$ipm_bad stop-message-parameter"
# fenced_after <file> <marker name> <language>: the fenced block that follows the marker line, with nothing but blank lines between.
fenced_after() {
  awk -v want="$2" -v lang="$3" '
    state == 0 && $0 == "<!-- ci-run: " want " -->" { state = 1; next }
    state == 1 && $0 ~ /^[ \t]*$/ { next }
    state == 1 && $0 == "```" lang { state = 2; next }
    state == 1 { exit 1 }
    state == 2 && $0 == "```" { found = 1; exit 0 }
    state == 2 { print }
    END { if (!found) exit 1 }
  ' "$1"
}
manager_block=$(fenced_after "$ipm_file" ipm-manager objectscript 2>/dev/null) || manager_block=""
package_block=$(fenced_after "$ipm_file" ipm-package objectscript 2>/dev/null) || package_block=""
printf '%s\n' "$manager_block" | grep -qF 'zpm-0.10.10.xml' || ipm_bad="$ipm_bad ipm-manager-block"
printf '%s\n' "$manager_block" | grep -qF 'enable -map -ns SC' || ipm_bad="$ipm_bad ipm-manager-map"
[ "$package_block" = 'zpm "load /tmp/ocudocket"' ] || ipm_bad="$ipm_bad ipm-package-block"
grep -qF 'containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3' "$ipm_file" 2>/dev/null || ipm_bad="$ipm_bad required-image"
grep -qF '`/tmp/ocudocket`' "$ipm_file" 2>/dev/null || ipm_bad="$ipm_bad copy-folder"
if [ -n "$stop_message" ]; then grep -qxF "> $stop_message" "$ipm_file" 2>/dev/null || ipm_bad="$ipm_bad stop-message"; fi
for phrase in 'loads the supplied dataset and the bill of materials, and checks every row count' 'it loads only what is missing and replaces or deletes nothing' 'Any other state stops the install with this message, and nothing is installed' 'also stops the install, with a message that names the table, its file and both row counts' 'It compares the reference figures' 'stops the install with a message that names the first figure that differs and says to install on a clean instance of the required image' 'sign in with the account `sam` and the password `ocudocket`' 'has no saved copy and no reset. To start again, install on a clean instance' 'The MCP server is a separate, optional piece that this package does not install'; do
  grep -qF "$phrase" "$ipm_file" 2>/dev/null || ipm_bad="$ipm_bad statement($phrase)"
done
if grep -qwi 'exactly' "$ipm_file" 2>/dev/null; then ipm_bad="$ipm_bad word(exactly)"; fi
if [ -z "$ipm_bad" ]; then pass "the IPM part has its two marked blocks, its statements, and the stop message of OcuDocket.Product.Dataset"; else fail "$ipm_file lacks:$ipm_bad"; fi
if readme_out=$(python3 -I ci/readme.py check 2>&1); then pass "ci/readme.py check passes: $(echo "$readme_out" | sed -n 's/^PASS readme: //p' | head -n 1)"; else fail "ci/readme.py check fails: $(echo "$readme_out" | grep '^FAIL' | head -n 3 | tr '\n' ' ')"; fi
if python3 -I ci/dataset.py check data >/dev/null 2>&1; then pass "ci/dataset.py check passes on data/"; else fail "ci/dataset.py check fails on data/: $(python3 -I ci/dataset.py check data 2>&1 | grep '^FAIL' | head -n 3 | tr '\n' ' ')"; fi
loader_users=$(grep -rlE 'DataLoader' src 2>/dev/null | LC_ALL=C sort | tr '\n' ' ')
if [ "$loader_users" = "src/OcuDocket/Product/Dataset.cls " ]; then pass "only OcuDocket.Product.Dataset names the product's data loader"; else fail "files under src/ that name the data loader: ${loader_users:-none}"; fi
if grep -qE 'DataLoader\)\.(Load[A-Za-z]*)' src/OcuDocket/Product/Dataset.cls 2>/dev/null && ! grep -oE 'DataLoader\)\.[A-Za-z0-9%]*\(?' src/OcuDocket/Product/Dataset.cls | grep -vqxE 'DataLoader\)\.(LoadData|LoadBOM)\('; then
  pass "the Dataset class calls only LoadData and LoadBOM"
else
  fail "the Dataset class calls a loader method other than LoadData and LoadBOM"
fi

# 5c. The report of a workflow action's result (AD-8 as amended by owner ruling U-103) and the task of a decision.
analysis_file=src/OcuDocket/Product/Analysis.cls
util_users=$(grep -rlE 'IssueUtil' src 2>/dev/null | LC_ALL=C sort | tr '\n' ' ')
if [ "$util_users" = "$analysis_file " ]; then pass "only OcuDocket.Product.Analysis names the product's issue utility"; else fail "files under src/ that name the product's issue utility: ${util_users:-none}"; fi
util_other=$(grep -oE 'IssueUtil\)\.[A-Za-z0-9%]*\(?' "$analysis_file" 2>/dev/null | grep -vxE 'IssueUtil\)\.WorkflowActionStatus\(')
util_loose=$(grep -E 'IssueUtil\)\.WorkflowActionStatus\(' "$analysis_file" 2>/dev/null | grep -vE '^[[:space:]]*Set[[:space:]]+[A-Za-z][A-Za-z0-9]*[[:space:]]*=[[:space:]]*##class\(SC\.Core\.Util\.IssueUtil\)\.WorkflowActionStatus\(')
util_calls=$(grep -cE 'IssueUtil\)\.WorkflowActionStatus\(' "$analysis_file" 2>/dev/null)
if [ -n "$util_other" ]; then
  fail "the analysis class calls a method of the issue utility other than WorkflowActionStatus: $(echo "$util_other" | head -n 1)"
elif [ -n "$util_loose" ]; then
  fail "the analysis class does not keep the status of a WorkflowActionStatus call in a variable: $(echo "$util_loose" | head -n 1 | sed 's/^[[:space:]]*//')"
elif [ "${util_calls:-0}" -lt 1 ]; then
  fail "the analysis class makes no WorkflowActionStatus call"
else
  pass "the analysis class calls only WorkflowActionStatus, and keeps its status in a variable each time"
fi
quit_loose=$(awk '/IssueUtil\)\.WorkflowActionStatus\(/ { if (pending) print pending; name = $0; sub(/^[ \t]*Set[ \t]+/, "", name); sub(/[ \t]*=.*/, "", name); want = "Quit ..Checked(" name ","; pending = FNR; next } pending { line = $0; sub(/^[ \t]+/, "", line); if (index(line, want) != 1) print pending; pending = 0 } END { if (pending) print pending }' "$analysis_file" 2>/dev/null | tr '\n' ' ')
if [ -z "$quit_loose" ]; then pass "the analysis class quits through Checked on the line after each WorkflowActionStatus call"; else fail "the line after the WorkflowActionStatus call at lines $quit_loose of the analysis class is not Quit ..Checked(<variable>,"; fi
opens=$(grep -rlE 'getImpactedObject|uidIndexOpen|##class\(SC\.Data\.Issue\)' src 2>/dev/null | grep -v '^src/OcuDocket/Test/' | LC_ALL=C sort | tr '\n' ' ')
if [ -z "$opens" ]; then pass "no class outside src/OcuDocket/Test/ opens a product issue or asks for its impacted object"; else fail "files outside src/OcuDocket/Test/ that open a product issue or ask for its impacted object: $opens"; fi
open_lines=$(awk '/^(Class)?Method /{ in_request = ($0 ~ /^Method OnRequest\(/) } /%OpenId|%Open\(/ && !in_request { print FNR }' "$analysis_file" 2>/dev/null | tr '\n' ' ')
if [ -z "$open_lines" ]; then pass "the analysis class opens an object only inside OnRequest"; else fail "the analysis class opens an object outside OnRequest, at lines: $open_lines"; fi
# named_only <name> <only file or empty>: the files outside src/OcuDocket/Test/ that name the text must be that file alone.
named_only() {
  local named
  named=$(grep -rlF "$1" src 2>/dev/null | grep -v '^src/OcuDocket/Test/' | LC_ALL=C sort | tr '\n' ' ')
  if [ "$named" = "${2:+$2 }" ]; then pass "outside src/OcuDocket/Test/, $1 is named $(if [ -n "$2" ]; then echo "only by $2"; else echo "by no file"; fi)"; else fail "files outside src/OcuDocket/Test/ that name $1: ${named:-none}"; fi
}
named_only 'EnsLib.Workflow.TaskRequest' "$analysis_file"
named_only 'EnsLib.Workflow.Operation' src/OcuDocket/Ops/WorkflowItem.cls
named_only 'EnsLib.Workflow.TaskResponse' ""
named_only 'EnsLib.Workflow.Engine' ""
named_only 'completeIssueWorkflow' ""

# 5d. The class doc of the feed command (DW-406): its prune step names the prune call, the forecast prune (Story 20.5) and the
# rule that a failed write prunes nothing and that no feed event is removed. Only the /// lines before the Class line are read, so a
# method's doc comment does not stand in for the class doc.
feed_bad=""
for phrase in 'OcuDocket.Product.FeedRetention.Prune' 'PruneForecasts' 'A failed write prunes nothing' 'no feed event is ever removed'; do
  sed '/^Class /q' src/OcuDocket/Flow/Feed.cls 2>/dev/null | grep '^///' | sed 's|^///||' | tr '\n' ' ' | sed 's/  */ /g' | grep -qF "$phrase" || feed_bad="$feed_bad feed-doc($phrase)"
done
if [ -z "$feed_bad" ]; then pass "the class doc of Flow/Feed.cls says what its prune removes, that a failed write prunes nothing and that no feed event is removed"; else fail "src/OcuDocket/Flow/Feed.cls class doc lacks:$feed_bad"; fi

# 6. The flag: only reset.sh writes `restore` into it, and no class of ours names the sibling's flag file.
scanned=$(git ls-files --cached --others --exclude-standard | grep -E '^(install\.sh|Dockerfile|docker-compose\.yml|docker/|ci/|src/|python/|web/|mcp/|demo/)' | grep -v -E '^(ci/tests/|ci/static-checks\.sh$)')
writers=""
while IFS= read -r file; do
  [ -f "$file" ] || continue
  if grep -qE 'put[[:space:]]+flag[[:space:]]+restore|(printf|echo)[^>|;]*restore[^>|;]*>>?[[:space:]]*[^[:space:]]*flag' "$file" 2>/dev/null; then writers="$writers $file"; fi
done <<EOT
$scanned
EOT
if [ -z "$writers" ]; then pass "no file but reset.sh writes the flag restore"; else fail "the flag restore is written by:$writers"; fi
flag_named=$(grep -rniE '("/?flag")|(ocudocket/flag)' src/OcuDocket 2>/dev/null | head -n 3)
if [ -z "$flag_named" ]; then pass "no file under src/OcuDocket/ names the sibling folder's flag"; else fail "src/OcuDocket/ names the sibling's flag: $(echo "$flag_named" | cut -d: -f1 | sort -u | tr '\n' ' ')"; fi

# 7. The layers, the step switch, the clock and the seams.
if layers_out=$(python3 -I ci/layers.py check 2>&1); then pass "ci/layers.py check passes: the five rules of AD-1 hold"; else fail "ci/layers.py check fails: $(echo "$layers_out" | grep '^FAIL' | head -n 3 | tr '\n' ' ')"; fi
if steps_out=$(python3 -I ci/steps.py check 2>&1); then pass "ci/steps.py check passes: every step name and every plug-in's step is valid, and every kinds and jobs plug-in has its declaration"; else fail "ci/steps.py check fails: $(echo "$steps_out" | grep '^FAIL' | head -n 3 | tr '\n' ' ')"; fi
if clock_out=$(python3 -I ci/clock.py check 2>&1); then pass "ci/clock.py check passes: the clock is read in one place"; else fail "ci/clock.py check fails: $(echo "$clock_out" | grep '^FAIL' | head -n 3 | tr '\n' ' ')"; fi
if hermetic_out=$(python3 -I ci/hermetic.py check 2>&1); then echo "$hermetic_out" | sed 's/^PASS /PASS ci\/hermetic.py check: /'; pass "ci/hermetic.py check passes: no test or CI path reaches the real weather service"; else echo "$hermetic_out" | grep '^FAIL' | sed 's/^FAIL /FAIL ci\/hermetic.py check: /'; fail "ci/hermetic.py check fails: $(echo "$hermetic_out" | grep '^FAIL' | head -n 3 | tr '\n' ' ')"; fi
if signature_out=$(python3 -I ci/signature.py check 2>&1); then pass "ci/signature.py check passes: $(echo "$signature_out" | sed -n 's/^PASS signature: //p' | head -n 1) match ci/seams.txt"; else fail "ci/signature.py check fails: $(echo "$signature_out" | grep '^FAIL' | head -n 3 | tr '\n' ' ')"; fi

# 8. The size of the scripts under ci/: a long script is split into files that a person can read and review.
script_limit=1000
long_scripts=0
while IFS= read -r file; do
  [ -f "$file" ] || continue
  lines=$(wc -l < "$file" | tr -d ' ')
  if [ "$lines" -gt "$script_limit" ]; then
    fail "$file has $lines lines, over the limit of $script_limit lines for a script under ci/"
    long_scripts=$((long_scripts + 1))
  fi
done <<EOT
$(git ls-files --cached --others --exclude-standard -- ci | grep -E '\.(sh|py)$' | LC_ALL=C sort)
EOT
if [ "$long_scripts" -eq 0 ]; then pass "no script under ci/ has more than $script_limit lines"; fi

# 9. The spelling of license: the owner fixed the US spelling for every committed name and text. The pattern is written with a bracket
# so that this file does not hold the word. _bmad-output/, _bmad/ and .claude/ are left out (planning records and agent instructions).
spelling_pattern='licen[c]e'
spelling_hits=0
while IFS= read -r file; do
  [ -n "$file" ] || continue
  fail "$file: its name uses the British spelling of license"
  spelling_hits=$((spelling_hits + 1))
done <<EOT
$(git -c core.quotePath=false ls-files --cached --others --exclude-standard | grep -v -E '^(_bmad-output|_bmad|\.claude)/' | grep -i -E "$spelling_pattern" | LC_ALL=C sort)
EOT
while IFS=: read -r file line _; do
  [ -n "$file" ] || continue
  fail "$file: line $line uses the British spelling of license"
  spelling_hits=$((spelling_hits + 1))
done <<EOT
$(git grep --untracked -I -n -i -E "$spelling_pattern" -- . ':(exclude)_bmad-output' ':(exclude)_bmad' ':(exclude).claude' 2>/dev/null | LC_ALL=C sort -t: -k1,1 -k2,2n)
EOT
if [ "$spelling_hits" -eq 0 ]; then pass "no path or text outside _bmad-output/, _bmad/ and .claude/ uses the British spelling of license"; fi

[ "$fails" -eq 0 ]
