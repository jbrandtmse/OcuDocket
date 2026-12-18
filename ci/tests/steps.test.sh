#!/usr/bin/env bash
# Tier 1, hermetic: ci/steps.py check (the step switch) against the repository and against a temporary copy for each mutant.
# Pins that the repository passes every rule, and that each change below makes the check fail with the rule's label: a name that
# is not a step in release/steps, in a Python plug-in's STEP and in a class's Parameter Step; a release/steps that lists health-view
# without step 1; a Python plug-in with no STEP and
# one whose STEP is not a literal; a class that extends Area, Catalog, Declaration, one of the eight declaration type bases,
# CandidateKpiDeclaration or Command with no Parameter Step, or with an empty one, unless its Class line says [ Abstract; and a StepNames of
# Config that lost a name, gained one or changed the order; and, in the plug-in pairing rule, a kinds plug-in or a jobs plug-in with no
# CandidateKpiDeclaration, one whose declaration has another KindId or another Step, one that two declarations claim, and one whose only
# declaration is abstract (each a FAIL with the rule's label, the plug-in id and the reason). It also pins what passes: a plug-in of each
# step with its declaration, a kind and a job each with its declaration, a declaration with no plug-in, an abstract base with no Step, a
# class Step written without quotes, a release/steps that lists health-view with step 1 (in either order), and a fixture written in an indented XData block. A setup command of an allowed or a pairing case
# that fails is a FAIL. ci/steps.py reads the source files with ci/layers.py's helpers, so the copy holds both. Needs bash, git, tar and
# python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-steps.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- .gitignore src python release | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"
mkdir -p "$base/ci"
cp "$root/ci/steps.py" "$root/ci/layers.py" "$base/ci/"
(cd "$base" && git init -q && git add -A)

# run_steps <tree>: sets out and rc.
run_steps() {
  out=$(cd "$1" && python3 -I ci/steps.py check 2>&1)
  rc=$?
}

run_steps "$base"
if [ "$rc" -eq 0 ] && [ "$(echo "$out" | grep -c '^PASS')" = 6 ] && ! echo "$out" | grep -q '^FAIL'; then pass "the repository passes the six rules"; else fail "the repository: rc $rc: $(echo "$out" | grep '^FAIL')"; fi

n=0
# mutant <name> <rule label> <command run in the copy>: the check must exit 1 and print a FAIL line with the label.
mutant() {
  local name=$1 label=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  (cd "$dir" && eval "$@") >/dev/null 2>&1
  run_steps "$dir"
  if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -qF "$label"; then pass "$name: FAIL '$label'"; else fail "$name: rc $rc, wanted a FAIL line with '$label': $out"; fi
  rm -rf "$dir"
}
# allowed <name> <command run in the copy>: the check must still pass.
allowed() {
  local name=$1 dir
  shift
  n=$((n + 1))
  dir=$tmp/allowed-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >/dev/null 2>&1; then
    fail "$name: the setup command failed"
    rm -rf "$dir"
    return
  fi
  run_steps "$dir"
  if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL'; then pass "$name: passes"; else fail "$name: rc $rc: $(echo "$out" | grep '^FAIL')"; fi
  rm -rf "$dir"
}

# release/steps.
mutant "release/steps names a step that does not exist" "(release/steps)" "printf '0\nbogus\n' > release/steps"
mutant "release/steps names a step in another case" "(release/steps)" "printf '0\nBack-Test\n' > release/steps"
allowed "release/steps names steps that exist" "printf '0\nback-test\n3\n' > release/steps"
mutant "release/steps switches on health-view without step 1" "health-view without step 1" "printf '0\nhealth-view\n' > release/steps"
allowed "release/steps lists step 1, then health-view" "printf '0\n1\nhealth-view\n' > release/steps"
allowed "release/steps lists health-view, then step 1" "printf '0\nhealth-view\n1\n' > release/steps"

# Python plug-ins.
plugin=python/ocudocket/warnings/zz_plugin.py
mutant "a plug-in names a step that does not exist" "(python plug-ins)" "printf 'STEP = \"bogus\"\nKIND = \"zz-plugin\"\ndef detect(tables, context, readings):\n    pass\n' > $plugin"
mutant "a plug-in has no STEP" "(python plug-ins)" "printf 'KIND = \"zz-plugin\"\ndef detect(tables, context, readings):\n    pass\n' > $plugin"
mutant "a plug-in's STEP is not a literal" "(python plug-ins)" "printf 'STEP = \"0\".strip()\nKIND = \"zz-plugin\"\ndef detect(tables, context, readings):\n    pass\n' > $plugin"
mutant "a plug-in of the jobs group names a step that does not exist" "(python plug-ins)" "printf 'STEP = \"4\"\n' > python/ocudocket/jobs/zz_job.py"
mutant "a plug-in of the kinds group has no STEP" "(python plug-ins)" "printf 'KIND = \"zz-kind\"\n' > python/ocudocket/kinds/zz_kind.py"
allowed "a plug-in of every step" "n=0; for s in 0 1 2a health-view second-dataset 3 soft-goods back-test; do n=\$((n + 1)); printf 'STEP = \"%s\"\nKIND = \"zz-p%s\"\ndef detect(tables, context, readings):\n    pass\n' \"\$s\" \"\$n\" > python/ocudocket/kinds/zz_p\$n.py; printf 'Class OcuDocket.Ops.ZzP%s Extends OcuDocket.Ops.CandidateKpiDeclaration\n{\n\nParameter Step = \"%s\";\n\nParameter KindId = \"zz-p%s\";\n\n}\n' \"\$n\" \"\$s\" \"\$n\" > src/OcuDocket/Ops/ZzP\$n.cls; done"

# Class parameters.
cls=src/OcuDocket/Core/Zz.cls
mutant "a class names a step that does not exist" "(class parameters)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Step = \"later\";\n\n}\n' > $cls"
mutant "a class names a step with a different case" "(class parameters)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Step = \"Back-Test\";\n\n}\n' > $cls"
mutant "a class names a step that does not exist, without quotes" "(class parameters)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Step = 4;\n\n}\n' > $cls"
allowed "an area names its step without quotes" "printf 'Class OcuDocket.Api.Zz Extends OcuDocket.Api.Area\n{\n\nParameter Prefix = \"zz\";\n\nParameter Step = 3;\n\n}\n' > src/OcuDocket/Api/Zz.cls"

# Plug-in classes.
mutant "an area declares no Step" "(plug-in classes)" "printf 'Class OcuDocket.Api.Zz Extends OcuDocket.Api.Area\n{\n\nParameter Prefix = \"zz\";\n\n}\n' > src/OcuDocket/Api/Zz.cls"
mutant "a catalog declares no Step" "(plug-in classes)" "printf 'Class OcuDocket.Text.Zz Extends OcuDocket.Text.Catalog\n{\n\nParameter Prefix = \"zz\";\n\n}\n' > src/OcuDocket/Text/Zz.cls"
mutant "a declaration declares no Step" "(plug-in classes)" "printf 'Class OcuDocket.Core.Zz Extends (OcuDocket.Core.Declaration, %%RegisteredObject)\n{\n}\n' > $cls"
mutant "a concrete setting declaration declares no Step" "class OcuDocket.Ops.Zz has no Parameter Step" "printf 'Class OcuDocket.Ops.Zz Extends OcuDocket.Ops.SettingDeclaration\n{\n\nParameter Key = \"zz\";\n\n}\n' > src/OcuDocket/Ops/Zz.cls"
mutant "a concrete issue KPI declaration declares no Step" "class OcuDocket.Ops.Zz has no Parameter Step" "printf 'Class OcuDocket.Ops.Zz Extends OcuDocket.Ops.IssueKpiDeclaration\n{\n\nParameter KindId = \"zz\";\n\n}\n' > src/OcuDocket/Ops/Zz.cls"
mutant "a concrete candidate declaration declares no Step" "class OcuDocket.Ops.Zz has no Parameter Step" "printf 'Class OcuDocket.Ops.Zz Extends OcuDocket.Ops.CandidateKpiDeclaration\n{\n\nParameter KindId = \"zz\";\n\n}\n' > src/OcuDocket/Ops/Zz.cls"
mutant "a concrete role declaration declares an empty Step" "class OcuDocket.Ops.Zz has an empty Step" "printf 'Class OcuDocket.Ops.Zz Extends OcuDocket.Ops.RoleDeclaration\n{\n\nParameter Step As STRING;\n\n}\n' > src/OcuDocket/Ops/Zz.cls"
mutant "a declaration type base that is not abstract declares no Step" "(plug-in classes)" "printf 'Class OcuDocket.Ops.Zz Extends OcuDocket.Core.Declaration\n{\n}\n' > src/OcuDocket/Ops/Zz.cls"
mutant "a command declares no Step" "(plug-in classes)" "printf 'Class OcuDocket.Flow.Zz Extends OcuDocket.Flow.Command\n{\n}\n' > src/OcuDocket/Flow/Zz.cls"
mutant "an area declares an empty Step" "(plug-in classes)" "printf 'Class OcuDocket.Api.Zz Extends OcuDocket.Api.Area\n{\n\nParameter Step As STRING;\n\n}\n' > src/OcuDocket/Api/Zz.cls"
allowed "an abstract declaration type base declares no Step" "printf 'Class OcuDocket.Ops.Zz Extends OcuDocket.Core.Declaration [ Abstract ]\n{\n\nParameter Rank = 9;\n\n}\n' > src/OcuDocket/Ops/Zz.cls"
allowed "an abstract setting declaration base and a concrete one that sets its Step" "printf 'Class OcuDocket.Ops.Zz Extends OcuDocket.Ops.SettingDeclaration [ Abstract ]\n{\n}\n' > src/OcuDocket/Ops/Zz.cls; printf 'Class OcuDocket.Ops.Zy Extends OcuDocket.Ops.SettingDeclaration\n{\n\nParameter Step = \"0\";\n\n}\n' > src/OcuDocket/Ops/Zy.cls"
allowed "an area, a catalog and a command declare a Step" "printf 'Class OcuDocket.Api.Zz Extends OcuDocket.Api.Area\n{\n\nParameter Step = \"back-test\";\n\n}\n' > src/OcuDocket/Api/Zz.cls; printf 'Class OcuDocket.Flow.Zz Extends OcuDocket.Flow.Command\n{\n\nParameter Step = \"3\";\n\n}\n' > src/OcuDocket/Flow/Zz.cls"
allowed "a test fixture in an indented XData block" "printf 'Class OcuDocket.Test.Zz Extends %%UnitTest.TestCase\n{\n\nXData Source [ MimeType = text/plain ]\n{\n    Class @NAME@ Extends OcuDocket.Api.Area\n    {\n    Parameter Step = \"@STEP@\";\n    }\n}\n\n}\n' > src/OcuDocket/Test/Zz.cls"

# Plug-in pairing: a pairing failure names the rule, the plug-in id and the reason.
# pairing <name> <text of the FAIL line, from the plug-in id on> <command run in the copy>
pairing() {
  local name=$1 reason=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/pairing-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >/dev/null 2>&1; then
    fail "$name: the setup command failed"
    rm -rf "$dir"
    return
  fi
  run_steps "$dir"
  if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -F "(plug-in pairing)" | grep -qF "$reason"; then pass "$name: FAIL '(plug-in pairing)' with $reason"; else fail "$name: rc $rc, wanted a FAIL line '(plug-in pairing)' with $reason: $out"; fi
  rm -rf "$dir"
}
declaration() { printf 'Class OcuDocket.Ops.%s Extends OcuDocket.Ops.CandidateKpiDeclaration\n{\n\nParameter Step = \"%s\";\n\nParameter KindId = \"%s\";\n\n}\n' "$1" "$2" "$3"; }
export -f declaration
pairing "a kind has no declaration" "zz-kind (python/ocudocket/kinds/zz_kind.py) has no class" "printf 'STEP = \"0\"\nKIND = \"zz-kind\"\n' > python/ocudocket/kinds/zz_kind.py"
pairing "a job has no declaration" "zz-job (python/ocudocket/jobs/zz_job.py) has no class" "printf 'STEP = \"0\"\nKIND = \"zz-job\"\n' > python/ocudocket/jobs/zz_job.py"
pairing "a declaration has another KindId" "zz-kind (python/ocudocket/kinds/zz_kind.py) has no class" "printf 'STEP = \"0\"\nKIND = \"zz-kind\"\n' > python/ocudocket/kinds/zz_kind.py; declaration ZzKindKpi 0 zz-other > src/OcuDocket/Ops/ZzKindKpi.cls"
pairing "a declaration has another Step" "zz-kind (python/ocudocket/kinds/zz_kind.py): its declaration OcuDocket.Ops.ZzKindKpi has Step '1', and the plug-in's STEP is '0'" "printf 'STEP = \"0\"\nKIND = \"zz-kind\"\n' > python/ocudocket/kinds/zz_kind.py; declaration ZzKindKpi 1 zz-kind > src/OcuDocket/Ops/ZzKindKpi.cls"
pairing "two declarations of one kind" "zz-kind (python/ocudocket/kinds/zz_kind.py) has 2 declarations" "printf 'STEP = \"0\"\nKIND = \"zz-kind\"\n' > python/ocudocket/kinds/zz_kind.py; declaration ZzKindKpi 0 zz-kind > src/OcuDocket/Ops/ZzKindKpi.cls; declaration ZzKindTwoKpi 0 zz-kind > src/OcuDocket/Ops/ZzKindTwoKpi.cls"
pairing "two declarations of one kind name both classes" "ZzKindKpi and OcuDocket.Ops.ZzKindTwoKpi" "printf 'STEP = \"0\"\nKIND = \"zz-kind\"\n' > python/ocudocket/kinds/zz_kind.py; declaration ZzKindKpi 0 zz-kind > src/OcuDocket/Ops/ZzKindKpi.cls; declaration ZzKindTwoKpi 0 zz-kind > src/OcuDocket/Ops/ZzKindTwoKpi.cls"
pairing "an abstract declaration of the kind is no pairing" "zz-kind (python/ocudocket/kinds/zz_kind.py) has no class" "printf 'STEP = \"0\"\nKIND = \"zz-kind\"\n' > python/ocudocket/kinds/zz_kind.py; printf 'Class OcuDocket.Ops.ZzKindKpi Extends OcuDocket.Ops.CandidateKpiDeclaration [ Abstract ]\n{\n\nParameter Step = \"0\";\n\nParameter KindId = \"zz-kind\";\n\n}\n' > src/OcuDocket/Ops/ZzKindKpi.cls"
allowed "a kind and a job each with its declaration" "printf 'STEP = \"0\"\nKIND = \"zz-kind\"\n' > python/ocudocket/kinds/zz_kind.py; printf 'STEP = \"2a\"\nKIND = \"zz-job\"\n' > python/ocudocket/jobs/zz_job.py; declaration ZzKindKpi 0 zz-kind > src/OcuDocket/Ops/ZzKindKpi.cls; declaration ZzJobKpi 2a zz-job > src/OcuDocket/Ops/ZzJobKpi.cls"
allowed "a declaration with no plug-in, and a plug-in whose name starts with an underscore" "declaration ZzOnlyKpi 0 zz-only > src/OcuDocket/Ops/ZzOnlyKpi.cls; printf 'STEP = \"0\"\n' > python/ocudocket/kinds/_helper.py"

# StepNames.
mutant "StepNames lost a name" "(StepNames)" "sed -i.bak 's/ back-test\";/\";/' src/OcuDocket/Core/Config.cls && rm src/OcuDocket/Core/Config.cls.bak"
mutant "StepNames gained a name" "(StepNames)" "sed -i.bak 's/ back-test\";/ back-test later\";/' src/OcuDocket/Core/Config.cls && rm src/OcuDocket/Core/Config.cls.bak"
mutant "StepNames changed its order" "(StepNames)" "sed -i.bak 's/\"0 1 2a/\"1 0 2a/' src/OcuDocket/Core/Config.cls && rm src/OcuDocket/Core/Config.cls.bak"

[ "$fails" -eq 0 ]
