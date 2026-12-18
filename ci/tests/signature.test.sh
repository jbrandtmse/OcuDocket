#!/usr/bin/env bash
# Tier 1, hermetic: ci/signature.py check against the repository and against a temporary copy for each mutant. Pins that the
# repository passes against ci/seams.txt, that `print` writes what ci/seams.txt holds, and that each change below makes the check
# fail with a FAIL line that names the seam and the file: a renamed Bridge.Call, a changed argument of Press.Run, the Rank of two
# type bases swapped, CarriesHead removed, InstallOrder renamed, Area.Resolve made an instance method, two status fields swapped in
# Status.Get, two required fields swapped in status.json, two sign-in.json keys swapped in WriteSignIn, detect dropped from the
# plug-in check, the argument list of expected.compare changed, pressStarted renamed, the return type of pause() changed, routes.ts
# renamed in the area generator, the area folder moved out of src/app in the area generator, --bare and --bi removed from the ci/stack.sh usage,
# the CHECK line parameter changed, Clock.Now renamed, expected.check, expected.owners, expected.compare_steps and
# agreement.differences renamed (seam plugin), stock.cutoff renamed and cutoff dropped from the
# answer of next_expiring_lot (seam engine), two required fields of SkippedLot swapped, Area.NotBuilt renamed, the prefix of the
# Lots area changed and a key of the Calls catalog renamed (seam step-1-calls), the press Deadline changed (seam press), two required
# fields of PressAnswer swapped (seam step-2a-calls), Shape.ItemOf renamed (seam shape), items.check_plan renamed (seam step-2a-items),
# plugins.plan renamed (seam plugin), ordering.supplier_choice renamed (seam step-3-engine), and one change for each of
# the 18 other seams (declaration, error, ready, context, data-api, cube-build, warehouse-cubes, subclasses, steps, state-version, state, press-records,
# service-account, demo-setting, after-install, dataset, lists, scans), so every one of the 39 seams has its own mutant; a seam with no line
# in ci/seams.txt, and a line in ci/seams.txt that the checker's table does not hold. It also pins what stays green: a changed doc
# comment, a local variable in a pinned method body outside the key list, and a new public method. Needs bash, git, tar and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-signature.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- src python contract web/src/app/shell web/tools ci/stack.sh ci/layers.py ci/steps.py ci/seams.txt ci/signature.py | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"

# run_signature <tree>: sets out and rc.
run_signature() {
  out=$(cd "$1" && python3 -I ci/signature.py check 2>&1)
  rc=$?
}

# edit <file> <old> <new>: replaces the one occurrence of old in the file; fails loudly when old is not there exactly once.
edit() {
  python3 - "$1" "$2" "$3" <<'PY'
import sys
path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
if text.count(old) != 1:
    sys.exit("edit: %r occurs %d times in %s" % (old, text.count(old), path))
open(path, "w", encoding="utf-8", newline="").write(text.replace(old, new))
PY
}

# swap <file> <line a> <line b>: exchanges two whole lines of the file, each found once.
swap() {
  python3 - "$1" "$2" "$3" <<'PY'
import sys
path, a, b = sys.argv[1:4]
lines = open(path, encoding="utf-8").read().split("\n")
ia = [i for i, line in enumerate(lines) if line.strip() == a.strip()]
ib = [i for i, line in enumerate(lines) if line.strip() == b.strip()]
if len(ia) != 1 or len(ib) != 1:
    sys.exit("swap: %r found %d times, %r found %d times in %s" % (a, len(ia), b, len(ib), path))
lines[ia[0]], lines[ib[0]] = lines[ib[0]], lines[ia[0]]
open(path, "w", encoding="utf-8", newline="").write("\n".join(lines))
PY
}

run_signature "$base"
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL' && echo "$out" | grep -q '^PASS signature: 39 seams'; then pass "the repository passes: $(echo "$out" | sed -n 's/^PASS signature: //p')"; else fail "the repository: rc $rc: $(echo "$out" | grep '^FAIL' | head -n 5)"; fi

printed=$(cd "$base" && python3 -I ci/signature.py print 2>&1)
if [ "$printed" = "$(cat "$base/ci/seams.txt")" ]; then pass "print writes exactly what ci/seams.txt holds"; else fail "print differs from ci/seams.txt"; fi

n=0
# mutant <name> <expected FAIL text> <command run in the copy>: the check must exit 1 and print a FAIL line with the text.
mutant() {
  local name=$1 expect=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >"$tmp/edit.out" 2>&1; then
    fail "$name: the edit itself failed: $(cat "$tmp/edit.out")"
    return
  fi
  run_signature "$dir"
  if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -qF "$expect"; then pass "$name: FAIL '$expect'"; else fail "$name: rc $rc, wanted a FAIL line with '$expect': $out"; fi
  rm -rf "$dir"
}
# allowed <name> <command run in the copy>: the check must still pass.
allowed() {
  local name=$1 dir
  shift
  n=$((n + 1))
  dir=$tmp/allowed-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >"$tmp/edit.out" 2>&1; then
    fail "$name: the edit itself failed: $(cat "$tmp/edit.out")"
    return
  fi
  run_signature "$dir"
  if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL'; then pass "$name: passes"; else fail "$name: rc $rc: $(echo "$out" | grep '^FAIL' | head -n 3)"; fi
  rm -rf "$dir"
}

ops=src/OcuDocket/Ops
mutant "a renamed Bridge.Call" "seam bridge: src/OcuDocket/Rules/Bridge.cls: expected ClassMethod Call(" "edit src/OcuDocket/Rules/Bridge.cls 'ClassMethod Call(target' 'ClassMethod Invoke2(target'"
mutant "a changed argument of Press.Run" "seam press: src/OcuDocket/Flow/Press.cls: expected ClassMethod Run(command As OcuDocket.Flow.Command, restsOn As %DynamicAbstractObject" "edit src/OcuDocket/Flow/Press.cls 'ClassMethod Run(command As OcuDocket.Flow.Command, restsOn As %DynamicAbstractObject,' 'ClassMethod Run(command As OcuDocket.Flow.Command, restsOn As %String,'"
mutant "the Rank of two type bases swapped" "seam declaration-types: $ops/RoleDeclaration.cls: expected Parameter Rank = 1;, found Parameter Rank = 3;" "edit $ops/RoleDeclaration.cls 'Parameter Rank = 1;' 'Parameter Rank = 3;' && edit $ops/SeedDeclaration.cls 'Parameter Rank = 3;' 'Parameter Rank = 1;'"
mutant "CarriesHead removed" "seam declaration-types: $ops/CustomObjectDeclaration.cls: expected Parameter CarriesHead As BOOLEAN = 0;, found missing" "edit $ops/CustomObjectDeclaration.cls 'Parameter CarriesHead As BOOLEAN = 0;' ''"
mutant "InstallOrder renamed" "seam command: src/OcuDocket/Flow/Command.cls: expected Parameter InstallOrder As INTEGER = 0;" "edit src/OcuDocket/Flow/Command.cls 'Parameter InstallOrder As INTEGER = 0;' 'Parameter InstallSequence As INTEGER = 0;'"
mutant "Area.Resolve made an instance method" "seam area: src/OcuDocket/Api/Area.cls: expected ClassMethod Resolve(path As %String, Output remainder As %String) As %String, found Method Resolve(" "edit src/OcuDocket/Api/Area.cls 'ClassMethod Resolve(' 'Method Resolve('"
mutant "two status fields swapped in Status.Get" "seam status: src/OcuDocket/Api/Status.cls: expected key capturedAt, found key resetNumber" "swap src/OcuDocket/Api/Status.cls 'Do ..SetOrNull(data, \"capturedAt\", ##class(OcuDocket.Core.SavedCopy).CapturedAt())' 'Set data.resetNumber = ##class(OcuDocket.Core.SavedCopy).ResetNumber()'"
mutant "two required fields swapped in status.json" "seam status: contract/status.json: expected required stateVersion, found required capturedAt" "edit contract/status.json '\"required\": [\"stateVersion\", \"capturedAt\",' '\"required\": [\"capturedAt\", \"stateVersion\",'"
mutant "two envelope keys swapped in Envelope.Wrap" "seam envelope: src/OcuDocket/Api/Envelope.cls: expected key asOf, found key dataset" "swap src/OcuDocket/Api/Envelope.cls 'Set envelope.asOf = context.AsOf' 'Set envelope.dataset = context.Dataset'"
mutant "two sign-in.json keys swapped" "seam sign-in: $ops/Installer.cls: expected key name, found key password" "swap $ops/Installer.cls 'Do object.%Set(\"name\", name, \"string\")' 'Do object.%Set(\"password\", password, \"string\")'"
mutant "detect dropped from the plug-in check" "seam plugin: python/ocudocket/plugins.py: expected _check reads detect" "edit python/ocudocket/plugins.py 'if not callable(getattr(module, \"detect\", None)):' 'if False:'"
mutant "the argument list of expected.compare changed" "seam plugin: python/ocudocket_io/expected.py: expected def compare(folder, dataset_folder, dataset, as_of, listed, context, query=None" "edit python/ocudocket_io/expected.py 'def compare(folder, dataset_folder,' 'def compare(folder, dataset_folder, extra,'"
mutant "pressStarted renamed" "seam shell-hooks: web/src/app/shell/frame.ts: expected pressStarted(): void {, found missing" "edit web/src/app/shell/frame.ts 'pressStarted(): void {' 'pressBegan(): void {'"
mutant "the return type of pause() changed" "seam shell-hooks: web/src/app/shell/frame.ts: expected pause(): () => void {, found pause(): void {" "edit web/src/app/shell/frame.ts 'pause(): () => void {' 'pause(): void {'"
mutant "routes.ts renamed in the area generator" "seam area-folders: web/tools/gen-areas.mjs: expected areas.push({ folder, routes: has('routes'), guide: has('guide') });" "sed -i.bak \"s/has('routes')/has('route')/g\" web/tools/gen-areas.mjs && rm web/tools/gen-areas.mjs.bak"
mutant "--bare and --bi removed from the ci/stack.sh usage" "seam stack: ci/stack.sh: expected ci/stack.sh up [--bare | --bi]" "edit ci/stack.sh '       ci/stack.sh up [--bare | --bi] [--env NAME=VALUE ...]' '       ci/stack.sh up [--env NAME=VALUE ...]'"
mutant "the CHECK line parameter changed" "seam check-lines: src/OcuDocket/Product/Dataset.cls: expected Parameter CheckLine = \"CHECK {table} holds" "edit src/OcuDocket/Product/Dataset.cls 'Parameter CheckLine = \"CHECK {table}' 'Parameter CheckLine = \"CHECKED {table}'"
mutant "a public method removed from the Formatter" "seam catalog: src/OcuDocket/Text/Formatter.cls: expected ClassMethod Share(" "sed -i.bak 's/^ClassMethod Share(/ClassMethod Part(/' src/OcuDocket/Text/Formatter.cls && rm src/OcuDocket/Text/Formatter.cls.bak"
mutant "the area folder moved out of src/app in the area generator" "seam area-folders: web/tools/gen-areas.mjs: expected const base = path.join(webDir, 'src', 'app');" "sed -i.bak \"s/'src', 'app')/'src', 'areas')/g\" web/tools/gen-areas.mjs && rm web/tools/gen-areas.mjs.bak"
mutant "Clock.Now renamed" "seam clock: src/OcuDocket/Core/Clock.cls: expected ClassMethod Now() As %String, found missing" "sed -i.bak 's/^ClassMethod Now()/ClassMethod Current()/' src/OcuDocket/Core/Clock.cls && rm src/OcuDocket/Core/Clock.cls.bak"
mutant "expected.check renamed" "seam plugin: python/ocudocket_io/expected.py: expected def check(found, worked), found missing" "edit python/ocudocket_io/expected.py 'def check(found, worked)' 'def verify(found, worked)'"
mutant "expected.owners renamed" "seam plugin: python/ocudocket_io/expected.py: expected def owners(listed, steps), found missing" "edit python/ocudocket_io/expected.py 'def owners(listed, steps)' 'def owners_of(listed, steps)'"
mutant "expected.compare_steps renamed" "seam plugin: python/ocudocket_io/expected.py: expected def compare_steps(folder, dataset_folder, dataset, as_of, listed, steps, context, query=None, groups=plugins.GROUPS), found missing" "edit python/ocudocket_io/expected.py 'def compare_steps(' 'def compare_every_step('"
mutant "agreement.differences renamed" "seam plugin: python/ocudocket_io/agreement.py: expected def differences(dataset_folder, files_folder, expected_folder, dataset, query=None), found missing" "edit python/ocudocket_io/agreement.py 'def differences(' 'def disagreements('"
mutant "the press Deadline changed" "seam press: src/OcuDocket/Flow/Press.cls: expected Parameter Deadline = 50;" "edit src/OcuDocket/Flow/Press.cls 'Parameter Deadline = 50;' 'Parameter Deadline = 55;'"
mutant "two required fields of PressAnswer swapped" "seam step-2a-calls: contract/decisions.json: expected required sentence, found required effect" "edit contract/decisions.json '\"required\": [\"outcome\", \"sentence\", \"effect\", \"moved\", \"remaining\", \"logEntry\", \"stateVersion\"]' '\"required\": [\"outcome\", \"effect\", \"sentence\", \"moved\", \"remaining\", \"logEntry\", \"stateVersion\"]'"
mutant "Shape.ItemOf renamed" "seam shape: src/OcuDocket/Flow/Shape.cls: expected ClassMethod ItemOf(row As %DynamicObject, context As OcuDocket.Core.Context = \"\", settled As %DynamicObject = \"\") As %DynamicObject, found missing" "edit src/OcuDocket/Flow/Shape.cls 'ClassMethod ItemOf(' 'ClassMethod ItemFrom('"
mutant "items.check_plan renamed" "seam step-2a-items: python/ocudocket/items.py: expected def check_plan(uid, plan), found missing" "edit python/ocudocket/items.py 'def check_plan(uid, plan)' 'def verify_plan(uid, plan)'"
mutant "plugins.plan renamed" "seam plugin: python/ocudocket/plugins.py: expected def plan(item, tables, context, candidate, option=None, groups=GROUPS), found missing" "edit python/ocudocket/plugins.py 'def plan(item, tables, context, candidate, option=None, groups=GROUPS)' 'def planned(item, tables, context, candidate, option=None, groups=GROUPS)'"
mutant "ordering.supplier_choice renamed" "seam step-3-engine: python/ocudocket/engine/ordering.py: expected def supplier_choice(shares), found missing" "edit python/ocudocket/engine/ordering.py 'def supplier_choice(shares)' 'def pick_supplier(shares)'"
mutant "stock.cutoff renamed" "seam engine: python/ocudocket/engine/stock.py: expected def cutoff(day, minimum_days), found missing" "edit python/ocudocket/engine/stock.py 'def cutoff(day, minimum_days)' 'def limit_day(day, minimum_days)'"
mutant "the answer of next_expiring_lot loses cutoff" "seam engine: python/ocudocket/engine/stock.py: expected return {\"lot\": found, \"asOf\": as_of, \"minimumDays\": minimum, \"cutoff\": limit," "edit python/ocudocket/engine/stock.py '\"cutoff\": limit, \"skipped\"' '\"skipped\"'"
mutant "two required fields of SkippedLot swapped" "seam step-1-calls: contract/lots.json: expected required uid, found required units" "edit contract/lots.json '\"required\": [\"uid\", \"units\", \"expiry\", \"reason\"]' '\"required\": [\"units\", \"uid\", \"expiry\", \"reason\"]'"
mutant "Area.NotBuilt renamed" "seam step-1-calls: src/OcuDocket/Api/Area.cls: expected ClassMethod NotBuilt() As %Status, found missing" "edit src/OcuDocket/Api/Area.cls 'ClassMethod NotBuilt() As %Status' 'ClassMethod Unbuilt() As %Status'"
mutant "the prefix of the Lots area changed" "seam step-1-calls: src/OcuDocket/Api/Lots.cls: expected Parameter Prefix = \"lots/next-expiring\";" "edit src/OcuDocket/Api/Lots.cls 'Parameter Prefix = \"lots/next-expiring\";' 'Parameter Prefix = \"lots\";'"
mutant "a key of the Calls catalog renamed" "seam step-1-calls: src/OcuDocket/Text/Calls.cls: expected key calls.next-expiring.as-of" "edit src/OcuDocket/Text/Calls.cls '\"calls.next-expiring.as-of\"' '\"calls.next-expiring.date\"'"
mutant "a seam with no line in ci/seams.txt" "seam clock: src/OcuDocket/Core/Clock.cls: no line in ci/seams.txt" "grep -v '^clock	' ci/seams.txt > ci/seams.new && mv ci/seams.new ci/seams.txt"
mutant "a file of a seam with no line in ci/seams.txt" "seam press: src/OcuDocket/Flow/Gate.cls: no line in ci/seams.txt" "grep -v '^press	src/OcuDocket/Flow/Gate.cls	' ci/seams.txt > ci/seams.new && mv ci/seams.new ci/seams.txt"
mutant "a line in ci/seams.txt for a seam the table does not hold" "seam zz: src/OcuDocket/Core/Clock.cls: ci/seams.txt names a seam" "printf 'zz\tsrc/OcuDocket/Core/Clock.cls\tClassMethod Now()\n' >> ci/seams.txt"
mutant "no ci/seams.txt" "FAIL signature: ci/seams.txt is not there" "rm ci/seams.txt"
# The other 16 seams, one mutant each (a renamed member, a changed argument or return type, a changed parameter value or usage line).
src=src/OcuDocket
mutant "an argument of Declaration.Ordered renamed" "seam declaration: $src/Core/Declaration.cls: expected ClassMethod Ordered(first As %Integer, last As %Integer) As %DynamicArray" "edit $src/Core/Declaration.cls 'ClassMethod Ordered(first As %Integer, last As %Integer)' 'ClassMethod Ordered(first As %Integer, until As %Integer)'"
mutant "the default code of ErrorWriter.Write changed" "seam error: $src/Api/ErrorWriter.cls: expected ClassMethod Write(code As %String = \"internal\") As %Status" "edit $src/Api/ErrorWriter.cls 'ClassMethod Write(code As %String = \"internal\")' 'ClassMethod Write(code As %String = \"unknown\")'"
mutant "the return type of SavedCopy.IsReady changed" "seam ready: $src/Core/SavedCopy.cls: expected ClassMethod IsReady() As %Boolean" "edit $src/Core/SavedCopy.cls 'ClassMethod IsReady() As %Boolean' 'ClassMethod IsReady() As %Integer'"
mutant "Context.Reload renamed" "seam context: $src/Core/Context.cls: expected Method Reload() As %Status, found missing" "edit $src/Core/Context.cls 'Method Reload() As %Status' 'Method Refresh() As %Status'"
mutant "DataApi.PathOf renamed" "seam data-api: $src/Product/DataApi.cls: expected ClassMethod PathOf(objectName As %String) As %String, found missing" "edit $src/Product/DataApi.cls 'ClassMethod PathOf(' 'ClassMethod PathFor('"
mutant "the argument of Cubes.Build renamed" "seam cube-build: $src/Product/Cubes.cls: expected ClassMethod Build(cubeName As %String) As %Status" "edit $src/Product/Cubes.cls 'ClassMethod Build(cubeName As %String)' 'ClassMethod Build(cube As %String)'"
mutant "a warehouse cube declaration's OverCandidates set to 1" "seam warehouse-cubes: $ops/SalesOrdersCube.cls: expected Parameter OverCandidates As BOOLEAN = 0;, found Parameter OverCandidates As BOOLEAN = 1;" "edit $ops/SalesOrdersCube.cls 'Parameter OverCandidates As BOOLEAN = 0;' 'Parameter OverCandidates As BOOLEAN = 1;'"
mutant "the return type of Subclasses.Loaded changed" "seam subclasses: $src/Core/Subclasses.cls: expected ClassMethod Loaded(base As %String) As %DynamicArray" "edit $src/Core/Subclasses.cls 'ClassMethod Loaded(base As %String) As %DynamicArray' 'ClassMethod Loaded(base As %String) As %DynamicObject'"
mutant "a step name dropped from Config StepNames" "seam steps: $src/Core/Config.cls: expected Parameter StepNames = \"0 1 2a health-view second-dataset 3 soft-goods back-test\";" "edit $src/Core/Config.cls 'second-dataset 3 soft-goods back-test\"' 'second-dataset 3 soft-goods\"'"
mutant "the return type of StateVersion.Current changed" "seam state-version: $src/Core/StateVersion.cls: expected ClassMethod Current() As %String" "edit $src/Core/StateVersion.cls 'ClassMethod Current() As %String' 'ClassMethod Current() As %Integer'"
mutant "State.Moved renamed" "seam state: $src/Store/State.cls: expected ClassMethod Moved() As %Integer, found missing" "edit $src/Store/State.cls 'ClassMethod Moved() As %Integer' 'ClassMethod Shifted() As %Integer'"
mutant "an argument of Store.Press.SetWho renamed" "seam press-records: $src/Store/Press.cls: expected ClassMethod SetWho(id As %String, who As %String) As %Status" "edit $src/Store/Press.cls 'ClassMethod SetWho(id As %String, who As %String)' 'ClassMethod SetWho(id As %String, name As %String)'"
mutant "the service account name changed" "seam service-account: $ops/ServiceAccount.cls: expected Parameter Name = \"ocudocket_service\";" "edit $ops/ServiceAccount.cls 'Parameter Name = \"ocudocket_service\";' 'Parameter Name = \"ocudocket_svc\";'"
mutant "DemoSetting.Secure renamed" "seam demo-setting: $ops/DemoSetting.cls: expected ClassMethod Secure() As %Status, found missing" "edit $ops/DemoSetting.cls 'ClassMethod Secure() As %Status' 'ClassMethod Harden() As %Status'"
mutant "Installer.AfterInstall given an argument" "seam after-install: $ops/Installer.cls: expected ClassMethod AfterInstall() As %Status" "edit $ops/Installer.cls 'ClassMethod AfterInstall() As %Status' 'ClassMethod AfterInstall(force As %Boolean = 0) As %Status'"
mutant "Dataset.Fetch renamed" "seam dataset: $src/Product/Dataset.cls: expected ClassMethod Fetch(id As %String) As %Status, found missing" "edit $src/Product/Dataset.cls 'ClassMethod Fetch(id As %String) As %Status' 'ClassMethod Download(id As %String) As %Status'"
mutant "Lists.Rows renamed" "seam lists: $src/Flow/Lists.cls: expected ClassMethod Rows(uid As %String, group As %String, context As OcuDocket.Core.Context, Output rows As %DynamicObject) As %Status, found missing" "edit $src/Flow/Lists.cls 'ClassMethod Rows(uid As %String, group As %String, context As OcuDocket.Core.Context, Output rows As %DynamicObject) As %Status' 'ClassMethod Read(uid As %String, group As %String, context As OcuDocket.Core.Context, Output rows As %DynamicObject) As %Status'"
mutant "the ci/layers.py usage line changed" "seam scans: ci/layers.py: expected sys.stderr.write(\"usage: ci/layers.py check [root]\\n\")" "edit ci/layers.py 'usage: ci/layers.py check [root]' 'usage: ci/layers.py verify [root]'"
allowed "a changed doc comment" "sed -i.bak '1s/^\/\/\/ /\/\/\/ Changed. /' src/OcuDocket/Core/Clock.cls && rm src/OcuDocket/Core/Clock.cls.bak && head -n 1 src/OcuDocket/Core/Clock.cls | grep -q '^/// Changed. '"
allowed "a local variable in a pinned method body outside the key list" "edit src/OcuDocket/Api/Envelope.cls '    Set envelope = {}' '    Set envelope = {}
    Set spare = 1'"
allowed "a public method added to the Formatter" "python3 - <<'PY'
p = 'src/OcuDocket/Text/Formatter.cls'
t = open(p).read()
i = t.rindex('}')
open(p, 'w').write(t[:i] + 'ClassMethod Added() As %String\n{\n    Quit \"\"\n}\n\n' + t[i:])
PY"

[ "$fails" -eq 0 ]
