#!/usr/bin/env bash
# Tier 1, hermetic: ci/clock.py check (the clock is read in one place, AD-3) against the repository and against a temporary copy
# for each mutant. Pins that the repository passes the three rules, and that each change below makes the check fail naming the
# file and its line: (a) $ZTimeStamp in an Api class, $H in a Core class, and CURRENT_TIMESTAMP in a dynamic SQL string in a
# Product class, every other scanned token, $H in an XData attribute, and a clock read after a /* that a Python method or an
# XData body holds; (b) time.time() and datetime.now() in python/ocudocket, a method written in Python that calls datetime.now,
# every other scanned call, an IRIS clock class called from Python and an SQL clock word in a Python string; (c) a call of
# OcuDocket.Core.Clock in OcuDocket.Rules and in OcuDocket.BI, by its full name and by the short name an Import allows. It also
# pins what the check allows: a call of Clock from Api, $HALT, $Horolog in a comment and in a string, a clock word in a comment
# and in a Python docstring, UNIX_TIMESTAMP of a column, ClockTest's own reads and the Clock class.
# A setup command that fails is a FAIL. Needs bash, git, tar and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-clock.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- .gitignore src python docker release docs | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"
mkdir -p "$base/ci"
cp "$root/ci/layers.py" "$root/ci/clock.py" "$base/ci/"
(cd "$base" && git init -q && git add -A)

# run_clock <tree>: sets out and rc.
run_clock() {
  out=$(cd "$1" && python3 -I ci/clock.py check 2>&1)
  rc=$?
}

run_clock "$base"
if [ "$rc" -eq 0 ] && [ "$(echo "$out" | grep -c '^PASS')" = 3 ] && ! echo "$out" | grep -q '^FAIL'; then pass "the repository passes the three rules"; else fail "the repository: rc $rc: $(echo "$out" | grep '^FAIL')"; fi

n=0
# mutant <name> <rule label> <file:line the failure must name> <command run in the copy>
mutant() {
  local name=$1 label=$2 where=$3 dir
  shift 3
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  (cd "$dir" && eval "$@") >/dev/null 2>&1
  run_clock "$dir"
  if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -F "$label" | grep -qF "$where"; then pass "$name: FAIL '$label' naming $where"; else fail "$name: rc $rc, wanted a FAIL line with '$label' and '$where': $out"; fi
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
  run_clock "$dir"
  if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL'; then pass "$name: passes"; else fail "$name: rc $rc: $(echo "$out" | grep '^FAIL')"; fi
  rm -rf "$dir"
}


# (a) ObjectScript and SQL clock reads.
mutant "a clock read in an Api class" "(a)" "src/OcuDocket/Api/Zz.cls:6" "printf 'Class OcuDocket.Api.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \$ZTimeStamp\n}\n\n}\n' > src/OcuDocket/Api/Zz.cls"
mutant "the short form of the clock in a Core class" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \$H\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "the long form of the clock in a Core class" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \$Horolog\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "the performance counter in a Core class" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \$ZHorolog\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "the UTC class in a Core class" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit ##class(%%Library.UTC).NowUTC()\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "the posix time class in a Core class" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit ##class(%%PosixTime).CurrentTimeStamp()\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "the system time stamp in a Core class" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \$SYSTEM.SYS.TimeStamp()\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "a clock word in a dynamic SQL string in a Product class" "(a)" "src/OcuDocket/Product/Zz.cls:6" "printf 'Class OcuDocket.Product.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \"SELECT CURRENT_TIMESTAMP\"\n}\n\n}\n' > src/OcuDocket/Product/Zz.cls"
mutant "NOW( in a dynamic SQL string" "(a)" "src/OcuDocket/Product/Zz.cls:6" "printf 'Class OcuDocket.Product.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \"SELECT now() FROM t\"\n}\n\n}\n' > src/OcuDocket/Product/Zz.cls"
mutant "a clock read in a test class" "(a)" "src/OcuDocket/Test/Core/ZzTest.cls:6" "printf 'Class OcuDocket.Test.Core.ZzTest Extends %%UnitTest.TestCase\n{\n\nMethod TestA()\n{\n    Set x = \$ZTS\n}\n\n}\n' > src/OcuDocket/Test/Core/ZzTest.cls"
mutant "a clock read in a container routine" "(a)" "docker/zz.cos:2" "printf 'Write 1\nSet t = \$NOW()\n' > docker/zz.cos"

mutant "the short form of the performance counter in a Core class" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \$ZH\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
for word in CURRENT_DATE CURRENT_TIME GETDATE GETUTCDATE SYSDATE 'CURDATE()' 'CURTIME()' 'UNIX_TIMESTAMP()'; do
  mutant "the SQL word $word in a dynamic SQL string" "(a)" "src/OcuDocket/Product/Zz.cls:6" "printf 'Class OcuDocket.Product.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \"SELECT $word\"\n}\n\n}\n' > src/OcuDocket/Product/Zz.cls"
done
for read in '$SYSTEM.SYS.Horolog()' '##class(%%SYSTEM.SYS).Horolog()' '$ZU(188)' '$$$timeUTC' '$$$timeUTCH' '$$$timeLocal' '##class(%%SYS.Python).Import("time")'; do
  mutant "the clock read $read in a Core class" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit $read\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
done
mutant "a clock read in an XData attribute (a cube's source expression)" "(a)" "src/OcuDocket/Core/Zz.cls:6" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nXData Cube\n{\n<cube name=\"Zz\"><measure name=\"Age\" sourceExpression=\"\$H-%%source.Day\"/></cube>\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "a clock read after a /* in a method written in Python" "(a)" "src/OcuDocket/Core/Zz.cls:12" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Files() [ Language = python ]\n{\n    x = 1  # the files /data/*.csv\n    return x\n}\n\nClassMethod Run() As %%String\n{\n    Quit \$ZTimeStamp\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
mutant "a clock read after a /* in an XData body" "(a)" "src/OcuDocket/Core/Zz.cls:11" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nXData Notes [ MimeType = text/plain ]\n{\nsee src/*.cls\n}\n\nClassMethod Run() As %%String\n{\n    Quit \$ZTimeStamp\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"

# (b) Python clock reads.
mutant "the core calls time.time" "(b)" "python/ocudocket/zz_mutant.py:3" "printf 'import time\ndef f():\n    return time.time()\n' > python/ocudocket/zz_mutant.py"
mutant "the core calls datetime.now" "(b)" "python/ocudocket/zz_mutant.py:3" "printf 'from datetime import datetime\ndef f():\n    return datetime.now()\n' > python/ocudocket/zz_mutant.py"
mutant "a reader calls time.time after a from import" "(b)" "python/ocudocket_io/zz_mutant.py:3" "printf 'from time import time as clock\ndef f():\n    return clock()\n' > python/ocudocket_io/zz_mutant.py"
mutant "a reader calls date.today" "(b)" "python/ocudocket_io/zz_mutant.py:3" "printf 'import datetime\ndef f():\n    return datetime.date.today()\n' > python/ocudocket_io/zz_mutant.py"
mutant "a method written in Python calls datetime.now" "(b)" "src/OcuDocket/Core/Zz.cls:8" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String [ Language = python ]\n{\n    import datetime\n    x = 1\n    return str(datetime.datetime.now())\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"

for call in time_ns monotonic monotonic_ns perf_counter perf_counter_ns process_time process_time_ns clock_gettime clock_gettime_ns localtime gmtime ctime; do
  mutant "the core calls time.$call" "(b)" "python/ocudocket/zz_mutant.py:3" "printf 'import time\ndef f():\n    return time.$call()\n' > python/ocudocket/zz_mutant.py"
done
mutant "the core calls datetime.utcnow" "(b)" "python/ocudocket/zz_mutant.py:3" "printf 'import datetime\ndef f():\n    return datetime.datetime.utcnow()\n' > python/ocudocket/zz_mutant.py"
mutant "a reader calls time after a star import" "(b)" "python/ocudocket_io/zz_mutant.py:3" "printf 'from time import *\ndef f():\n    return time()\n' > python/ocudocket_io/zz_mutant.py"
mutant "a reader calls an IRIS clock class" "(b)" "python/ocudocket_io/zz_mutant.py:3" "printf 'import iris\ndef f():\n    return iris.cls(\"%%Library.UTC\").NowUTC()\n' > python/ocudocket_io/zz_mutant.py"
mutant "a reader runs SQL with a clock word" "(b)" "python/ocudocket_io/zz_mutant.py:3" "printf 'import iris\ndef f():\n    return iris.sql.exec(\"SELECT GETDATE()\")\n' > python/ocudocket_io/zz_mutant.py"
mutant "a method written in Python runs SQL with a clock word" "(b)" "src/OcuDocket/Core/Zz.cls:7" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() [ Language = python ]\n{\n    import iris\n    return iris.sql.exec(\"SELECT CURRENT_TIMESTAMP\")\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"

# (c) A call of the clock class from a layer that never reads it.
mutant "a Rules class calls the clock" "(c)" "src/OcuDocket/Rules/Zz.cls:6" "printf 'Class OcuDocket.Rules.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit ##class(OcuDocket.Core.Clock).Now()\n}\n\n}\n' > src/OcuDocket/Rules/Zz.cls"
mutant "a BI class calls the clock" "(c)" "src/OcuDocket/BI/Zz.cls:6" "mkdir -p src/OcuDocket/BI && printf 'Class OcuDocket.BI.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit ##class(OcuDocket.Core.Clock).Now()\n}\n\n}\n' > src/OcuDocket/BI/Zz.cls"
mutant "a Rules class calls the clock by the short name an Import allows" "(c)" "src/OcuDocket/Rules/Zz.cls:8" "printf 'Import OcuDocket.Core\n\nClass OcuDocket.Rules.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit ##class(Clock).Now()\n}\n\n}\n' > src/OcuDocket/Rules/Zz.cls"
mutant "the core calls the clock class from Python" "(c)" "python/ocudocket/zz_mutant.py:3" "printf 'import iris\ndef f():\n    return iris.cls(\"OcuDocket.Core.Clock\").Now()\n' > python/ocudocket/zz_mutant.py"

# What the check allows.
allowed "an Api class calls the clock class" "printf 'Class OcuDocket.Api.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit ##class(OcuDocket.Core.Clock).Now()\n}\n\n}\n' > src/OcuDocket/Api/Zz.cls"
allowed "the word \$HALT is not the clock" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run()\n{\n    Do \$HALT\n    Set x = \$HALT\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
allowed "\$Horolog in a comment" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run()\n{\n    // not \$Horolog\n    /// \$ZTimeStamp\n    ; \$H\n    /* \$ZHorolog\n       \$NOW */\n    Set x = 1\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
allowed "\$Horolog inside a string" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \"read \$Horolog or \$H\"\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
allowed "a clock word in a comment" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\n/// CURRENT_TIMESTAMP and now() are words here\nClassMethod Run()\n{\n    // GETDATE()\n    Set x = 1\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
allowed "the local time zone is not a clock read" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \$ZTimeZone\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
allowed "Python that only formats a date" "printf 'import datetime\ndef f(text):\n    return datetime.date.fromisoformat(text)\n' > python/ocudocket/zz_ok.py"
allowed "a method named Now that is not SQL" "printf 'Class OcuDocket.Core.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit ##class(OcuDocket.Core.Other).Now()\n}\n\n}\n' > src/OcuDocket/Core/Zz.cls"
allowed "a clock word in a Python docstring" "printf 'def f():\n    \"\"\"Compares with CURRENT_DATE in prose, now (sometimes).\"\"\"\n    return 1\n' > python/ocudocket/zz_ok.py"
allowed "UNIX_TIMESTAMP of a column is a conversion" "printf 'Class OcuDocket.Product.Zz Extends %%RegisteredObject\n{\n\nClassMethod Run() As %%String\n{\n    Quit \"SELECT UNIX_TIMESTAMP(d) FROM t\"\n}\n\n}\n' > src/OcuDocket/Product/Zz.cls"
allowed "the clock class and its test read the clock" "grep -qF ZTimeStamp src/OcuDocket/Core/Clock.cls && grep -qF ZTimeStamp src/OcuDocket/Test/Core/ClockTest.cls"

[ "$fails" -eq 0 ]
