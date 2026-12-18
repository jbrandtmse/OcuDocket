#!/usr/bin/env bash
# Tier 1, hermetic: ci/layers.py check (the layer rules of AD-1) against the repository and against a temporary copy for each
# mutant. Pins that the repository passes every rule, and that each change below makes the check fail with the rule's label:
# (a) an import of os, io, time, requests, iris, ftplib or a package that is not in the standard library, and a call of open,
# getenv, get_data, .now, .today, .utcnow or .fromtimestamp, in python/ocudocket; (b) an import of ocudocket by a %SYS.Python
# Import, by a Python method and by a dynamic import, outside src/OcuDocket/Rules/; (c) a call of ##class(SC., $ClassMethod("SC.,
# a Python iris.cls("SC., Extends SC., the product's /api/SC/ path in any case and an SQL INSERT, UPDATE, DELETE (also without
# INTO or FROM, or with a %keyword), TRUNCATE or LOAD DATA into SC_, outside the Product layer; (d) a call of reload( in python/
# or src/; (e) a requirements file (also requirements-dev.txt), a wheel, and a command that runs the Python package installer
# (also as pip3.12 or irispip) or bootstraps it. It also pins what each rule allows: the same text inside src/OcuDocket/Product/
# and Test/Product/, a sourceClass of a BI cube and its DependsOn a product class, an import of ocudocket in
# src/OcuDocket/Rules/ and those words in docs/. The one exception to rule (e) is superset/Dockerfile (owner ruling U-64): its two
# pinned install lines pass, and a third install line there, a repeat of a pinned line, a pinned line with another version, and
# the same line in any other file fail. A setup command that fails is a FAIL. Needs bash, git, tar and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-layers.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- .gitignore src python release docs superset | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"
mkdir -p "$base/ci"
cp "$root/ci/layers.py" "$base/ci/"
(cd "$base" && git init -q && git add -A)

# run_layers <tree>: sets out and rc.
run_layers() {
  out=$(cd "$1" && python3 -I ci/layers.py check 2>&1)
  rc=$?
}

run_layers "$base"
if [ "$rc" -eq 0 ] && [ "$(echo "$out" | grep -c '^PASS')" = 5 ] && ! echo "$out" | grep -q '^FAIL'; then pass "the repository passes the five rules"; else fail "the repository: rc $rc: $(echo "$out" | grep '^FAIL')"; fi

n=0
# mutant <name> <rule label> <command run in the copy>: the check must exit 1 and print a FAIL line with the label.
mutant() {
  local name=$1 label=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  (cd "$dir" && eval "$@") >/dev/null 2>&1
  run_layers "$dir"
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
  run_layers "$dir"
  if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL'; then pass "$name: passes"; else fail "$name: rc $rc: $(echo "$out" | grep '^FAIL')"; fi
  rm -rf "$dir"
}

core=python/ocudocket/zz_mutant.py
# (a) The pure core.
mutant "the core imports os" "(a)" "printf 'import os\n' > $core"
mutant "the core imports io from another form" "(a)" "printf 'from io import StringIO\n' > $core"
mutant "the core imports time" "(a)" "printf 'import time\n' > $core"
mutant "the core imports requests" "(a)" "printf 'import requests\n' > $core"
mutant "the core imports iris" "(a)" "printf 'import iris\n' > $core"
mutant "the core imports a package that is not in the standard library" "(a)" "printf 'import numpy\n' > $core"
mutant "the core imports the clock's module from a package" "(a)" "printf 'import urllib.request\n' > $core"
mutant "the core calls open" "(a)" "printf 'def f():\n    return open(\"x\")\n' > $core"
mutant "the core calls getenv" "(a)" "printf 'import sys\ndef f(e):\n    return e.getenv(\"X\")\n' > $core"
mutant "the core reads the clock with now" "(a)" "printf 'from datetime import datetime\ndef f():\n    return datetime.now()\n' > $core"
mutant "the core reads the clock with today" "(a)" "printf 'import datetime\ndef f():\n    return datetime.date.today()\n' > $core"
mutant "the core reads the clock with utcnow" "(a)" "printf 'import datetime\ndef f():\n    return datetime.datetime.utcnow()\n' > $core"
mutant "the core reads the clock with fromtimestamp" "(a)" "printf 'import datetime\ndef f(t):\n    return datetime.datetime.fromtimestamp(t)\n' > $core"
mutant "the core imports a network module of the standard library" "(a)" "printf 'import ftplib\n' > $core"
mutant "the core reads a package data file" "(a)" "printf 'import pkgutil\ndef f():\n    return pkgutil.get_data(\"ocudocket\", \"x\")\n' > $core"
allowed "the core imports the standard library it needs and itself" "printf 'import json\nfrom decimal import Decimal\nfrom ocudocket import plain\nfrom . import plugins\n' > $core"
allowed "a reader outside the core opens a file and imports os" "printf 'import os\nopen(\"x\")\n' >> python/ocudocket_io/csv_files.py"

# (b) Only the Rules classes import ocudocket.
mutant "a class outside Rules imports ocudocket in a Python method" "(b)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String [ Language = python ]\n{\n    import json\n    from ocudocket import plain\n    return \"x\"\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "a class outside Rules imports ocudocket_io in a Python method" "(b)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String [ Language = python ]\n{\n    import ocudocket_io.manifest\n    return \"x\"\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "a class outside Rules imports with a dynamic import" "(b)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String [ Language = python ]\n{\n    import importlib\n    return importlib.import_module(\"ocudocket.plain\")\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "a class outside Rules imports ocudocket with %SYS.Python" "(b)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run()\n{\n    Set m = ##class(%%SYS.Python).Import(\"ocudocket.plugins\")\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
allowed "a Python method outside Rules that imports only the standard library" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String [ Language = python ]\n{\n    import json\n    return json.dumps(1)\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
allowed "the Rules classes import ocudocket" "printf 'Class OcuDocket.Rules.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String [ Language = python ]\n{\n    from ocudocket import plain\n    return \"x\"\n}\n\nClassMethod Two()\n{\n    Set m = ##class(%%SYS.Python).Import(\"ocudocket.plugins\")\n}\n\n}\n' > src/OcuDocket/Rules/Zz.cls"

# (c) Only the Product layer reaches the product.
cls=src/OcuDocket/Core/Zz.cls
mutant "a class outside Product calls a product class" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run()\n{\n    Do ##class(SC.Core.Util.Foo).Bar()\n}\n\n}\n' > $cls"
mutant "a class outside Product calls a product class with ClassMethod" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run()\n{\n    Do \$ClassMethod(\"SC.Core.Util.Foo\", \"Bar\")\n}\n\n}\n' > $cls"
mutant "a class outside Product extends a product class" "(c)" "printf 'Class OcuDocket.Core.Zz Extends SC.Core.Foo\n{\n}\n' > $cls"
mutant "a class outside Product names the product's REST path" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Path = \"/api/SC/data\";\n\n}\n' > $cls"
mutant "a class outside Product names the product's REST path in lower case" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Path = \"/API/sc/data\";\n\n}\n' > $cls"
mutant "a class outside Product inserts into a product table" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"INSERT INTO SC_Data.Item (Id) VALUES (1)\";\n\n}\n' > $cls"
mutant "a class outside Product updates a product table" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"update SC_Data.Item set Id = 1\";\n\n}\n' > $cls"
mutant "a class outside Product deletes from a product table" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"DELETE FROM SC_Data.Item\";\n\n}\n' > $cls"
mutant "a class outside Product truncates a product table" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"TRUNCATE TABLE SC_Data.Item\";\n\n}\n' > $cls"
mutant "a class outside Product loads data into a product table" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"LOAD DATA FROM FILE x INTO SC_Data.Item\";\n\n}\n' > $cls"
mutant "a class outside BI names a product class as a cube source" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nXData Cube\n{\n<cube sourceClass=\"SC.Data.Item\"/>\n}\n\n}\n' > $cls"
allowed "a class in BI names a product class as a cube source" "mkdir -p src/OcuDocket/BI && printf 'Class OcuDocket.BI.Zz Extends %%RegisteredObject\n{\n\nXData Cube\n{\n<cube sourceClass=\"SC.Data.Item\"/>\n}\n\n}\n' > src/OcuDocket/BI/Zz.cls"
mutant "a Python file writes a product table" "(c)" "printf 'SQL = \"UPDATE SC_Data.Item SET a = 1\"\n' > python/ocudocket_io/zz_write.py"
mutant "a Python file calls a product class" "(c)" "printf 'import iris\ndef f():\n    return iris.cls(\"SC.Core.Util.Foo\").Bar()\n' > python/ocudocket_io/zz_call.py"
mutant "a class outside Product deletes from a product table without FROM" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"DELETE SC_Data.Item WHERE Id = 1\";\n\n}\n' > $cls"
mutant "a class outside Product inserts into a product table without INTO" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"INSERT SC_Data.Item (Id) VALUES (1)\";\n\n}\n' > $cls"
mutant "a class outside Product updates a product table with a keyword" "(c)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"UPDATE %%NOLOCK SC_Data.Item SET Id = 1\";\n\n}\n' > $cls"
allowed "a class in Product does all of it" "mkdir -p src/OcuDocket/Product && printf 'Class OcuDocket.Product.Zz Extends SC.Core.Foo\n{\n\nClassMethod Run()\n{\n    Do ##class(SC.Core.Util.Foo).Bar()\n    Do \$ClassMethod(\"SC.Core.Util.Foo\", \"Bar\")\n    Set p = \"/api/SC/data\", q = \"INSERT INTO SC_Data.Item (Id) VALUES (1)\"\n}\n\n}\n' > src/OcuDocket/Product/Zz.cls"
allowed "a test class in Test/Product does the same" "mkdir -p src/OcuDocket/Test/Product && printf 'Class OcuDocket.Test.Product.Zz Extends %%UnitTest.TestCase\n{\n\nMethod TestA()\n{\n    Do ##class(SC.Core.Util.Foo).Bar()\n}\n\n}\n' > src/OcuDocket/Test/Product/Zz.cls"
allowed "a BI cube names a product class as its source" "mkdir -p src/OcuDocket/BI && printf 'Class OcuDocket.BI.Zz Extends %%DeepSee.CubeDefinition\n{\n\nXData Cube [ XMLNamespace = \"http://www.intersystems.com/deepsee\" ]\n{\n<cube name=\"X\" sourceClass=\"SC.Data.Issue\"/>\n}\n\n}\n' > src/OcuDocket/BI/Zz.cls"
allowed "a BI cube depends on its product source class" "mkdir -p src/OcuDocket/BI && printf 'Class OcuDocket.BI.Zz Extends %%DeepSee.CubeDefinition [ DependsOn = SC.Data.Issue, ProcedureBlock ]\n{\n\nXData Cube [ XMLNamespace = \"http://www.intersystems.com/deepsee\" ]\n{\n<cube name=\"X\" sourceClass=\"SC.Data.Issue\"/>\n}\n\n}\n' > src/OcuDocket/BI/Zz.cls"
allowed "a class outside Product reads a product table" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nParameter Q = \"SELECT * FROM SC_Data.Item\";\n\n}\n' > $cls"

# (d) No reload.
mutant "Python reloads a module" "(d)" "printf 'import importlib\ndef f(m):\n    importlib.reload(m)\n' > python/ocudocket_io/zz_reload.py"
mutant "a class reloads a module" "(d)" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String [ Language = python ]\n{\n    import importlib\n    importlib.reload(importlib)\n}\n\n}\n' > $cls"
allowed "the word reload without a call" "printf '# the stack reload command\n' > python/ocudocket_io/zz_word.py"

# (e) No pip.
pipword="pip"" install"
mutant "a requirements file" "(e)" "printf 'requests\n' > python/requirements.txt"
mutant "the package installer run in a script" "(e)" "printf '%s requests\n' '$pipword' > ci/zz.sh"
mutant "the installer's bootstrap in a Dockerfile" "(e)" "printf 'RUN python3 -m ensure%s\n' 'pip' >> Dockerfile"
mutant "the IRIS build of the package installer in a Dockerfile" "(e)" "printf 'RUN /usr/irissys/bin/iris%s --target /usr/irissys/mgr/python requests\n' '$pipword' >> Dockerfile"
mutant "a versioned package installer run in a script" "(e)" "printf '%s3.12 install requests\n' 'pip' > ci/zz.sh"
mutant "a requirements file with a suffix" "(e)" "printf 'requests\n' > python/requirements-dev.txt"
mutant "a wheel in the tree" "(e)" "printf 'x' > python/zz-1.0-py3-none-any.whl"
uvline="RUN uv $pipword --python /app/.venv/bin/python --no-cache --no-deps"
mutant "a third install line in the Superset Dockerfile" "(e)" "printf '%s requests\n' '$uvline' >> superset/Dockerfile"
mutant "a repeat of a pinned install line in the Superset Dockerfile" "(e)" "printf '%s sqlalchemy-iris==0.18.1\n' '$uvline' >> superset/Dockerfile"
mutant "a pinned install line with another version in the Superset Dockerfile" "(e)" "sed 's/0\.18\.1/0.19.1/' superset/Dockerfile > superset/Dockerfile.new && mv superset/Dockerfile.new superset/Dockerfile"
mutant "a pinned install line without --no-deps in the Superset Dockerfile" "(e)" "sed 's/ --no-deps//' superset/Dockerfile > superset/Dockerfile.new && mv superset/Dockerfile.new superset/Dockerfile"
mutant "the Superset Dockerfile's pinned line in another file" "(e)" "printf '%s sqlalchemy-iris==0.18.1\n' '$uvline' > superset/start-zz.sh"
mutant "the installer in another Dockerfile of the tree" "(e)" "mkdir -p zz && printf '%s requests\n' '$uvline' > zz/Dockerfile"
allowed "those commands written in docs" "mkdir -p docs/x && printf '%s --target x\n' '$pipword' > docs/x/y.md"

[ "$fails" -eq 0 ]
