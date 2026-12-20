#!/usr/bin/env bash
# Tier 1, hermetic (Story 30.6): the wording of the public texts that state what the product does, pinned in one place.
#   1. docs/readme/09-online-demo.md is the owner's paragraph word for word, then, as its own paragraph, "On the online demo, the
#      list starts fresh N minutes after the last change; the header shows when." with N the value of Config.cls DefaultFreshAfter,
#      and nothing more: the owner's paragraph names the controls the online demo switches off (BI portal search, a pivot's sorting
#      and paging, Superset's Refresh dashboard with "reload the page") and says that a local install has all of them; the one
#      digit of the part is that N; no "only", no "second". docs/architecture.md and demo/presses.py say "N minutes after the last
#      change" with the same N (a check of its own, so that a change of the parameter names every text left behind).
#   2. docs/details/50-what-the-data-supports.md holds the four points (humidity: no reading from inside the warehouse) and no digit,
#      and the figures behind two of them hold in expected/supplied/2026-12-11/: the value of the stock that expires unused is at
#      least twice the money at risk of moving suppliers and of ordering short parts, and the worst lateness on record makes no new
#      short part.
#   3. docs/architecture.md: the paragraph that says a failed change puts every row back also says "commits late", and that the
#      screen and the API accept no further change when OcuDocket cannot put every row back or cannot tell whether the failed row
#      changed; no paragraph of it or of any README part says "all or nothing" or "guarantee" without "commits late", and none says
#      "every KPI"; it holds no "undo"; step 6 says OcuDocket waits until the issue has left the workflow status; the paragraph on
#      calls with no REST call says what goes through REST (the changes and the KPI values) and names the loader, the analysis
#      record and the result of the workflow action; the decision diagram has no ';' or '#' in a message, shows the wait for the
#      issue to leave the workflow status, and shows the report of the workflow action's result once the issue reads "workflow
#      action triggered", and the raise arrow, which goes from OcuDocket to the product; the page has the line "This page describes
#      OcuDocket <version>. It is updated at each release to match what shipped." with <version> the one in module.xml, does not
#      say "released yet", and says "Inside the instance, OcuDocket reads the current time in one place, and a build check fails on
#      any other read."; the parts table has a header, a rule and seven rows, each of two columns; the version line, the table's
#      data model, cubes, KPI framework and IRIS BI rows, step 2 and the as-of and adapter bullets hold none of only, first, undo,
#      guarantee, every KPI and all or nothing.
#   4. 10-install.md and 11-ipm.md name the US National Weather Service, OCUDOCKET_WEATHER_SOURCE and "every N minutes by default"
#      with N = Config.cls DefaultWeatherMinutes, and say that with the source empty the feed makes no call (10-install.md gives the
#      line OCUDOCKET_WEATHER_SOURCE= in .env; 11-ipm.md says the variable set to an empty value).
#   5. 11-ipm.md says the install ends before OcuDocket is ready, with one last step in the background after zpm returns; names
#      IsReady() (it prints 1 once the step has passed) and ^OcuDocket.Config("afterInstall") (it shows passed or failed); says every
#      press is refused until the step has passed, and to install again on a clean instance after a failed step and when
#      IsReady() keeps printing 0 (If it keeps printing 0, the install did not finish: install again on a clean instance of the image).
#   6. 45-mcp.md holds neither "returns the API's answer as served" nor "exactly as the API serves it", and names get_on_time_share's
#      behavior (the on-time share tool keeps only the on-time share by supplier), says what Approve takes (null for an option with
#      no amount) and returns when the decision is no longer open (the current decision list), and holds the reworded run notes;
#      line G of mcp/src/lines.ts says that the message below it says why.
#   7. 15-superset.md names the case of a delivery with no requested delivery date, which the report's dataset SQL counts, and says
#      the report ranks at most N suppliers, N in words being the row limit of the chart that ranks them.
# Each check also runs against mutated copies of the files and must fail there; a mutant whose sed program fails or changes nothing
# is a FAIL. No request is made; no container is started.
# Needs bash, awk, sed, grep, cmp and cut.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-wording-readme.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# has <file> <fixed text>: the file holds the text, case-sensitive.
has() { grep -qF -- "$2" "$1"; }

# paragraphs <file>: the file's paragraphs, each on one line, followed by a marker line; a blank line, a numbered item or a bullet
# starts a new paragraph.
paragraphs() {
  awk 'function flush() { if (buf != "") print buf "\n@@"; buf = "" }
    /^[ \t]*$/ { flush(); next }
    /^([0-9]+\.|-) / { flush() }
    { buf = (buf == "" ? $0 : buf " " $0) }
    END { flush() }' "$1"
}

# loose_claims <file>: paragraphs that say "all or nothing" (or hyphenated), "all together or not at all" or "guarantee" without "commits late".
loose_claims() {
  paragraphs "$1" | awk 'BEGIN { RS = "\n@@\n" } { l = tolower($0) } (l ~ /all[ -]or[ -]nothing/ || l ~ /all together or not at all/ || l ~ /guarantee/) && index($0, "commits late") == 0 { n++ } END { print n + 0 }'
}

# The owner's paragraph of the online demo, word for word (U-235).
IFS= read -r demo_text <<'EOF'
On the online demo, `https://demo.ocudocket.com/`, some controls are switched off. In the IRIS BI portal, search is off, and so are a pivot's sorting and paging. In Superset, Refresh dashboard is off: reload the page instead. A local install has all of them.
EOF

# fresh_after <root>: the value of Config.cls DefaultFreshAfter, or nothing.
fresh_after() { sed -n 's/^Parameter DefaultFreshAfter = \([0-9][0-9]*\);$/\1/p' "$1/src/OcuDocket/Core/Config.cls"; }

# check_demo <root>
check_demo() {
  local f=$1/docs/readme/09-online-demo.md t n sentence
  why=""
  [ -f "$f" ] || { why="09-online-demo.md is missing"; return 1; }
  n=$(fresh_after "$1")
  [ -n "$n" ] || { why="Config.cls has no DefaultFreshAfter parameter line"; return 1; }
  sentence="On the online demo, the list starts fresh $n minutes after the last change; the header shows when."
  for t in "BI portal" "search is off" "sorting and paging" "Superset" "Refresh dashboard" "reload the page" "A local install has all of them"; do
    has "$f" "$t" || { why="09-online-demo.md lacks: $t"; return 1; }
  done
  has "$f" "$sentence" || { why="09-online-demo.md lacks: $sentence"; return 1; }
  [ "$(grep -v -F -- "$sentence" "$f" | grep -c '[0-9]')" = 0 ] || { why="09-online-demo.md holds a digit outside the restore sentence"; return 1; }
  grep -qiw 'only' "$f" && { why="09-online-demo.md says only"; return 1; }
  grep -qiw 'second' "$f" && { why="09-online-demo.md says second"; return 1; }
  [ "$(paragraphs "$f" | grep -v -e '^## ' -e '^@@$')" = "$demo_text
$sentence" ] || { why="09-online-demo.md says more or less than the owner's paragraph and the restore sentence, each as its own paragraph"; return 1; }
  return 0
}

# check_fresh <root>: docs/architecture.md and demo/presses.py state the restore interval of Config.cls DefaultFreshAfter.
check_fresh() {
  local n f
  why=""
  n=$(fresh_after "$1")
  [ -n "$n" ] || { why="Config.cls has no DefaultFreshAfter parameter line"; return 1; }
  for f in docs/architecture.md demo/presses.py; do
    [ -f "$1/$f" ] || { why="$why${why:+; }$f is missing"; continue; }
    has "$1/$f" "$n minutes after the last change" || why="$why${why:+; }$f lacks: $n minutes after the last change"
  done
  [ -z "$why" ]
}

# check_data <root>
check_data() {
  local f=$1/docs/details/50-what-the-data-supports.md t
  local e=$1/expected/supplied/2026-12-11 unused moves short newshort
  why=""
  [ -f "$f" ] || { why="50-what-the-data-supports.md is missing"; return 1; }
  for t in "Expiring stock is the main problem" "Late suppliers are real as a measurement and small as a cause" "exists only against the demand forecast" "Humidity has no data behind it" "no humidity reading from inside the warehouse"; do
    has "$f" "$t" || { why="50-what-the-data-supports.md lacks: $t"; return 1; }
  done
  grep -q '[0-9]' "$f" && { why="50-what-the-data-supports.md holds a digit"; return 1; }
  unused=$(sed -n 's/^ *"supply\.expires-unused\.0\.value": "\([0-9.]*\)",*$/\1/p' "$e/step-2a-engine.json")
  moves=$(sed -n 's/^ *"move-suppliers\.money-at-risk": "\([0-9.]*\)",*$/\1/p' "$e/move-suppliers.json")
  short=$(sed -n 's/^ *"order-short-parts\.money-at-risk": "\([0-9.]*\)",*$/\1/p' "$e/order-short-parts.json")
  newshort=$(sed -n 's/^ *"move-suppliers\.lateness\.new-short": \([0-9][0-9]*\),*$/\1/p' "$e/move-suppliers.json")
  [ -n "$unused" ] && [ -n "$moves" ] && [ -n "$short" ] && [ -n "$newshort" ] || { why="expected/supplied/2026-12-11 lacks a figure that the points rest on"; return 1; }
  awk -v u="$unused" -v m="$moves" -v s="$short" 'BEGIN { exit !(u >= 2 * m && u >= 2 * s) }' || { why="the stock that expires unused is not at least twice the money at risk of moving suppliers and of ordering short parts"; return 1; }
  [ "$newshort" = 0 ] || { why="the worst lateness on record makes a new short part"; return 1; }
  return 0
}

# check_architecture <root>
check_architecture() {
  local a=$1/docs/architecture.md p n f t v
  why=""
  [ -f "$a" ] || { why="architecture.md is missing"; return 1; }
  v=$(sed -n 's/^.*<Version>\([^<]*\)<\/Version>.*$/\1/p' "$1/module.xml" | head -n 1)
  [ -n "$v" ] || { why="module.xml has no Version line"; return 1; }
  grep -qi 'released yet' "$a" && { why="architecture.md says released yet"; return 1; }
  t="This page describes OcuDocket $v. It is updated at each release to match what shipped."
  grep -qxF -- "$t" "$a" || { why="architecture.md lacks the line: $t"; return 1; }
  t="Inside the instance, OcuDocket reads the current time in one place, and a build check fails on any other read."
  has "$a" "$t" || { why="architecture.md lacks: $t"; return 1; }
  p=$(paragraphs "$a" | awk 'BEGIN { RS = "\n@@\n" } index($0, "puts back every row") { print; exit }')
  [ -n "$p" ] || { why="no paragraph says a failed change puts every row back"; return 1; }
  case $p in *"commits late"*) ;; *) why="the paragraph that puts every row back lacks: commits late"; return 1 ;; esac
  t="If OcuDocket cannot put every row back, or cannot tell whether the failed row changed, the screen and the API accept no further change"
  case $p in *"$t"*) ;; *) why="the paragraph that puts every row back lacks: $t"; return 1 ;; esac
  n=$(loose_claims "$a")
  [ "$n" = 0 ] || { why="architecture.md has $n paragraph(s) with all or nothing or guarantee and no commits late"; return 1; }
  for f in "$1"/docs/readme/*.md "$1"/docs/details/*.md; do
    n=$(loose_claims "$f")
    [ "$n" = 0 ] || { why="${f##*/} has $n paragraph(s) with all or nothing or guarantee and no commits late"; return 1; }
  done
  for f in "$a" "$1"/docs/readme/*.md "$1"/docs/details/*.md; do
    grep -qi 'every KPI' "$f" && { why="${f##*/} says every KPI"; return 1; }
  done
  grep -qi 'undo' "$a" && { why="architecture.md says undo"; return 1; }
  p=$(paragraphs "$a" | awk 'BEGIN { RS = "\n@@\n" } /^6\. \*\*The list updates/ { print; exit }')
  case $p in *"It waits until the issue has left the workflow status"*) ;; *) why="step 6 lacks: It waits until the issue has left the workflow status"; return 1 ;; esac
  p=$(paragraphs "$a" | awk 'BEGIN { RS = "\n@@\n" } index($0, "no REST call") { print; exit }')
  [ -n "$p" ] || { why="no paragraph names what has no REST call"; return 1; }
  for t in "changes the product's data, KPIs, and issues, and reads its KPI values, through the product's documented REST calls" "loader" "analysis record" "the result of the workflow action"; do
    case $p in *"$t"*) ;; *) why="the paragraph on calls with no REST call lacks: $t"; return 1 ;; esac
  done
  awk '/^```mermaid/ { m = 1; next } /^```/ { m = 0 } m' "$a" | grep -E -- '-{1,2}(>>|>|x|\))' | sed 's/^[^:]*://' | grep -q '[;#]' && { why="a diagram message holds ; or #"; return 1; }
  awk '/^```mermaid/ { m = 1; next } /^```/ { m = 0 } m' "$a" | grep -qxF "  O->>P: Raise the KPI's issues (one for each record) and start their analysis" || { why="the diagram lacks the arrow from OcuDocket to the product: Raise the KPI's issues (one for each record) and start their analysis"; return 1; }
  for t in "Wait until the issue has left the workflow status" "Once the issue reads workflow action triggered, report the result of the workflow action"; do
    awk '/^```mermaid/ { m = 1; next } /^```/ { m = 0 } m' "$a" | grep -qF "$t" || { why="the diagram lacks: $t"; return 1; }
  done
  n=$(awk '/^\| The product.s part \|/ { t = 1 } t && /^\| / { c++ } t && !/^\| / { t = 0 } END { print c + 0 }' "$a")
  [ "$n" = 9 ] || { why="the parts table does not hold a header, a rule and seven rows ($n table lines)"; return 1; }
  awk '/^\| The product.s part \|/ { t = 1 } t && /^\| / { print } t && !/^\| / { t = 0 }' "$a" | awk -F'|' 'NF != 4 { bad = 1 } END { exit bad }' || { why="a parts table line does not have two columns"; return 1; }
  for t in "This page describes OcuDocket" "| Data model and data API |" "| Analytics cubes |" "| KPI framework |" "| IRIS BI |" "2. **The product raises the issue.**" "- **One as-of date.**" "- **The rules know nothing about the product.**"; do
    f=$(grep -F -- "$t" "$a" | head -n 1)
    [ -n "$f" ] || { why="architecture.md lacks a line that holds: $t"; return 1; }
    printf '%s\n' "$f" | grep -qiE '\b(only|first|undo|guarantee)\b|every KPI|all or nothing' && { why="a line pinned against claim words holds a banned claim word: $t"; return 1; }
  done
  return 0
}

# check_weather <root>
check_weather() {
  local min f t
  why=""
  min=$(sed -n 's/^Parameter DefaultWeatherMinutes = \([0-9][0-9]*\);$/\1/p' "$1/src/OcuDocket/Core/Config.cls")
  [ -n "$min" ] || { why="Config.cls has no DefaultWeatherMinutes parameter line"; return 1; }
  for f in 10-install.md 11-ipm.md; do
    for t in "US National Weather Service" "OCUDOCKET_WEATHER_SOURCE" "every $min minutes by default" "makes no call"; do
      has "$1/docs/readme/$f" "$t" || { why="$f lacks: $t"; return 1; }
    done
  done
  has "$1/docs/readme/10-install.md" 'the line `OCUDOCKET_WEATHER_SOURCE=` in `.env`' || { why="10-install.md lacks the line that turns the feed off"; return 1; }
  has "$1/docs/readme/11-ipm.md" 'with that variable set to an empty value, the feed makes no call' || { why="11-ipm.md lacks: with that variable set to an empty value, the feed makes no call"; return 1; }
  return 0
}

# check_ipm <root>
check_ipm() {
  local f=$1/docs/readme/11-ipm.md t
  why=""
  for t in 'The install ends before OcuDocket is ready' 'one last step runs in the background after `zpm` returns' 'IsReady()' 'it prints 1 once it has' '^OcuDocket.Config("afterInstall")' 'shows `passed` or `failed`' 'until it has passed, every press is refused and changes nothing' 'after a failed step, install again on a clean instance of the image' 'sign in with the account `sam` and the password `ocudocket`' 'If it keeps printing 0, the install did not finish: install again on a clean instance of the image.'; do
    has "$f" "$t" || { why="11-ipm.md lacks: $t"; return 1; }
  done
  return 0
}

# check_mcp <root>
check_mcp() {
  local f=$1/docs/readme/45-mcp.md t
  why=""
  has "$f" "returns the API's answer as served" && { why="45-mcp.md says: returns the API's answer as served"; return 1; }
  has "$f" "exactly as the API serves it" && { why="45-mcp.md says: exactly as the API serves it"; return 1; }
  has "$f" "on-time share tool keeps only the on-time share by supplier" || { why="45-mcp.md lacks what the on-time share tool keeps"; return 1; }
  for t in "null for an option with no amount" "the tool also returns the current decision list" "If your install uses another port, account or password, use yours." "brings the API client that the MCP server uses up to date" 'Run `npm ci` and the canned request again after you update the repository.'; do
    has "$f" "$t" || { why="45-mcp.md lacks: $t"; return 1; }
  done
  has "$1/mcp/src/lines.ts" "the message below says why" || { why="lines.ts line G lacks: the message below says why"; return 1; }
  return 0
}

# check_superset <root>
check_superset() {
  local f=$1/docs/details/15-superset.md lim word
  why=""
  lim=$(sed -n 's/^  row_limit: \([0-9][0-9]*\)$/\1/p' "$1/superset/report/charts/Late_shipments_by_supplier_1.yaml")
  case $lim in
    [1-9] | 1[0-2]) ;;
    *) why="the chart that ranks the suppliers has no row limit from one to twelve"; return 1 ;;
  esac
  word=$(echo "one two three four five six seven eight nine ten eleven twelve" | cut -d' ' -f"$lim")
  has "$f" "delivered with no requested delivery date" || { why="15-superset.md lacks the no-requested-date case"; return 1; }
  has "$f" "delivered after its requested delivery date" || { why="15-superset.md lacks the late rule"; return 1; }
  has "$f" "ranks the suppliers with the most late shipments, at most $word of them" || { why="15-superset.md lacks: ranks the suppliers with the most late shipments, at most $word of them"; return 1; }
  has "$1/superset/report/datasets/SCO_data/late_supplier_shipments_1.yaml" 'IS NULL OR CAST(sh.actualTimeOfArrival AS DATE) > CAST(sh.requestedTimeOfArrival' || { why="the report's dataset SQL does not count a delivery with no requested delivery date"; return 1; }
  return 0
}

# The files the checks read, copied once.
base=$tmp/base
mkdir -p "$base/docs/readme" "$base/docs/details" "$base/src/OcuDocket/Core" "$base/mcp/src" "$base/expected/supplied/2026-12-11" \
  "$base/superset/report/charts" "$base/superset/report/datasets/SCO_data"
cp "$root"/docs/readme/*.md "$base/docs/readme/"
cp "$root"/docs/details/*.md "$base/docs/details/"
cp "$root/docs/architecture.md" "$base/docs/"
cp "$root/module.xml" "$base/"
cp "$root/src/OcuDocket/Core/Config.cls" "$base/src/OcuDocket/Core/"
mkdir -p "$base/demo"
cp "$root/demo/presses.py" "$base/demo/"
cp "$root/mcp/src/lines.ts" "$base/mcp/src/"
for f in step-2a-engine move-suppliers order-short-parts; do
  cp "$root/expected/supplied/2026-12-11/$f.json" "$base/expected/supplied/2026-12-11/"
done
cp "$root/superset/report/charts/Late_shipments_by_supplier_1.yaml" "$base/superset/report/charts/"
cp "$root/superset/report/datasets/SCO_data/late_supplier_shipments_1.yaml" "$base/superset/report/datasets/SCO_data/"

# Each check on the shipped files.
for c in demo fresh data architecture weather ipm mcp superset; do
  if "check_$c" "$root"; then pass "$c: the shipped files meet the check"; else fail "$c: $why"; fi
done

# mutant <check> <name> <file under the tree> <sed program> [<names>]: the copy with one change must fail the check, and, when names
# (space-separated) are given, the failure must name each of them.
n=0
mutant() {
  local c=$1 name=$2 file=$3 prog=$4 names=${5:-} dir w missing=""
  n=$((n + 1))
  dir=$tmp/m$n
  mkdir -p "$dir"
  cp -R "$base/." "$dir/"
  if ! sed "$prog" "$base/$file" > "$dir/$file"; then
    fail "$c mutant ($name): the sed program failed"
  elif cmp -s "$base/$file" "$dir/$file"; then
    fail "$c mutant ($name): the mutation changed nothing"
  elif "check_$c" "$dir"; then
    fail "$c mutant ($name): the check passed"
  else
    for w in $names; do
      case "$why" in *"$w"*) ;; *) missing="$missing $w" ;; esac
    done
    if [ -n "$missing" ]; then fail "$c mutant ($name): fails without naming$missing ($why)"; else pass "$c mutant ($name): fails ($why)"; fi
  fi
}

D=docs/readme/09-online-demo.md
mutant demo "BI portal removed" $D 's/In the IRIS BI portal, search/Search/'
mutant demo "search removed" $D 's/search is off/it is off/'
mutant demo "sorting and paging removed" $D 's/sorting and paging/sorting/'
mutant demo "Superset removed" $D 's/In Superset, Refresh/Refresh/'
mutant demo "Refresh dashboard removed" $D 's/Refresh dashboard/a button/'
mutant demo "reload the page removed" $D 's/reload the page/try again/'
mutant demo "local install removed" $D 's/A local install has all of them\.//'
mutant demo "a figure added" $D 's/Superset, Refresh/Superset, in 5 seconds, Refresh/'
mutant demo "only added" $D 's/some controls/only some controls/'
mutant demo "second added" $D 's/some controls/some controls, for a second,/'
mutant demo "the restore sentence removed" $D 's/^On the online demo, the list starts fresh .*$//'
mutant demo "the restore sentence says 5" $D 's/starts fresh 10 minutes/starts fresh 5 minutes/'
mutant demo "the restore sentence joined to the owner's paragraph" $D '/^$/d'
mutant demo "a digit elsewhere in the part" $D 's/A local install has all of them\./A local install has all of them, all 3./'
mutant demo "the parameter at 11" src/OcuDocket/Core/Config.cls 's/^Parameter DefaultFreshAfter = 10;/Parameter DefaultFreshAfter = 11;/' "09-online-demo.md"
mutant demo "the restore sentence reworded" $D 's/the header shows when\./the header shows the time./'
mutant fresh "the parameter at 11" src/OcuDocket/Core/Config.cls 's/^Parameter DefaultFreshAfter = 10;/Parameter DefaultFreshAfter = 11;/' "docs/architecture.md demo/presses.py"
mutant fresh "architecture.md back to 5" docs/architecture.md 's/starts fresh 10 minutes after the last change/starts fresh 5 minutes after the last change/'
mutant fresh "presses.py back to 5" demo/presses.py 's/fresh again 10 minutes after the last change/fresh again 5 minutes after the last change/'
mutant demo "a control added" $D 's/reload the page instead\./reload the page instead. The Analyzer is off as well./'

W=docs/details/50-what-the-data-supports.md
E=expected/supplied/2026-12-11
mutant data "expiring point removed" $W 's/Expiring stock is the main problem/Stock is a problem/'
mutant data "late suppliers point removed" $W 's/small as a cause/a cause/'
mutant data "supply gap point removed" $W 's/exists only against the demand forecast/exists/'
mutant data "humidity point removed" $W 's/Humidity has no data behind it/Humidity has data/'
mutant data "the humidity readings widened back" $W 's/no humidity reading from inside the warehouse/no humidity readings/'
mutant data "a figure added" $W 's/by a wide margin in dollars/by 3 times in dollars/'
mutant data "the value of the stock that expires unused falls" $E/step-2a-engine.json 's/^\( *"supply\.expires-unused\.0\.value": "\)[0-9.]*"/\1100.00"/'
mutant data "the money at risk of moving suppliers rises" $E/move-suppliers.json 's/^\( *"move-suppliers\.money-at-risk": "\)[0-9.]*"/\1900000.00"/'
mutant data "the money at risk of ordering short parts rises" $E/order-short-parts.json 's/^\( *"order-short-parts\.money-at-risk": "\)[0-9.]*"/\1900000.00"/'
mutant data "a late supplier makes a new short part" $E/move-suppliers.json 's/^\( *"move-suppliers\.lateness\.new-short": \)[0-9]*/\13/'

A=docs/architecture.md
mutant architecture "the version moved alone" module.xml 's/<Version>[0-9.]*<\/Version>/<Version>99.0.0<\/Version>/' "This page describes OcuDocket"
mutant architecture "the dated sentence back" $A 's/^This page describes OcuDocket [0-9.]*\. It is updated at each release to match what shipped\.$/This page describes the design as of November 30, 2026. It is updated at each release to match what shipped. Nothing described here has been released yet./'
mutant architecture "the old raise arrow" $A "s/^  O->>P: Raise the KPI's issues (one for each record) and start their analysis$/  P->>P: The KPI finds the record and raises an issue/" "Raise the KPI"
mutant architecture "the raise arrow reversed" $A "s/^  O->>P: Raise the KPI's issues/  P->>O: Raise the KPI's issues/" "Raise the KPI"
mutant architecture "not released added" $A 's/^\(This page describes OcuDocket [0-9.]*\. It is updated at each release to match what shipped\.\)$/\1 Nothing described here has been released yet./' "released yet"
mutant architecture "a table row dropped" $A '/^| IRIS BI |/d' "parts table"
mutant architecture "a banned word in a changed row" $A 's/^| IRIS BI | A dashboard/| IRIS BI | The only dashboard/' "banned claim word"
mutant architecture "a third column in a row" $A 's/^| IRIS BI | A dashboard/| IRIS BI | A | dashboard/' "two columns"
mutant architecture "the update promise removed" $A 's/^\(This page describes OcuDocket [0-9.]*\.\) It is updated at each release to match what shipped\.$/\1/' "This page describes OcuDocket"
mutant architecture "the clock sentence back" $A 's/Inside the instance, OcuDocket reads the current time in one place, and a build check fails on any other read\./The current time is read in one place, and a build check fails on any other read./' "Inside the instance"
mutant architecture "the limit removed" $A 's/a write that times out and that the product commits late/a write that times out/'
mutant architecture "the stop reworded back" $A 's/If OcuDocket cannot put every row back, or cannot tell whether the failed row changed, the screen and the API accept no further change/If a row cannot be put back, OcuDocket accepts no further change/'
mutant architecture "all or nothing added" $A 's/^6\. \*\*The list updates\.\*\*/6. **The list updates, all or nothing.**/'
mutant architecture "guarantee added" $A 's/^6\. \*\*The list updates\.\*\*/6. **The list updates, and we guarantee it.**/'
mutant architecture "undo added" $A 's/^6\. \*\*The list updates\.\*\*/6. **The list updates, with an undo.**/'
mutant architecture "every KPI restored in step 6" $A 's/the KPIs of the contest.s tasks reflect/every KPI reflects/'
mutant architecture "the wait removed from step 6" $A 's/It waits until the issue has left the workflow status in the product (it goes on after a set time if the issue has not), runs/It runs/'
mutant architecture "the REST scope reworded back" $A "s/OcuDocket changes the product's data, KPIs, and issues, and reads its KPI values, through/OcuDocket works with the product's data, KPIs, and issues through/"
mutant architecture "the no-REST paragraph removed" $A 's/Three things have no REST call/Three things go another way/'
mutant architecture "loader removed" $A 's/which uses the product.s own loader/which is done another way/'
mutant architecture "analysis record removed" $A 's/saving the analysis record with its options, and //'
mutant architecture "workflow action result removed" $A 's/reporting the result of the workflow action\./reporting./'
mutant architecture "semicolon in a diagram message" $A 's/^  O->>O: Decision log entry$/  O->>O: Decision log entry; done/'
mutant architecture "hash in a diagram message" $A 's/^  O->>O: Decision log entry$/  O->>O: Decision log entry #done/'
mutant architecture "semicolon in a message with an open arrow" $A 's/^  O->>O: Decision log entry$/  O->O: Decision log entry; done/'
mutant architecture "the wait removed from the diagram" $A '/Wait until the issue has left the workflow status/d'
mutant architecture "the report removed from the diagram" $A '/report the result of the workflow action$/d'
mutant architecture "the report loses its trigger in the diagram" $A 's/Once the issue reads workflow action triggered, report/Report/'
mutant architecture "the limit sentence of the chase part removed" docs/details/56-chase-overdue-shipments.md 's/ Confirm has one limit: a write that times out and that the product commits late can leave one shipment marked\.//'
mutant architecture "a README part says all or nothing" docs/readme/36-no-undo.md 's/^There is no Undo\./There is no Undo. The change is all or nothing./'
mutant architecture "a README part says guarantee" docs/readme/36-no-undo.md 's/^There is no Undo\./There is no Undo. We guarantee it./'
mutant architecture "a README part says every KPI" docs/readme/36-no-undo.md 's/^There is no Undo\./There is no Undo. Every KPI shows it./'

mutant weather "the weather service removed from the install part" docs/readme/10-install.md 's/the US National Weather Service/a weather service/'
mutant weather "the weather service removed from the IPM part" docs/readme/11-ipm.md 's/the US National Weather Service/a weather service/'
mutant weather "the source variable removed from the install part" docs/readme/10-install.md 's/OCUDOCKET_WEATHER_SOURCE/OCUDOCKET_WEATHER/g'
mutant weather "the source variable removed from the IPM part" docs/readme/11-ipm.md 's/OCUDOCKET_WEATHER_SOURCE/OCUDOCKET_WEATHER/g'
mutant weather "the interval removed from the IPM part" docs/readme/11-ipm.md 's/every 10 minutes/often/'
mutant weather "by default removed from the install part" docs/readme/10-install.md 's/ minutes by default/ minutes/'
mutant weather "by default removed from the IPM part" docs/readme/11-ipm.md 's/ minutes by default/ minutes/'
mutant weather "the off switch changed in the install part" docs/readme/10-install.md 's/the line `OCUDOCKET_WEATHER_SOURCE=` in `.env`/the line `OCUDOCKET_WEATHER_SOURCE=off` in `.env`/'
mutant weather "the no-call statement removed from the install part" docs/readme/10-install.md 's/the feed then makes no call/the feed then waits/'
mutant weather "the no-call statement removed from the IPM part" docs/readme/11-ipm.md 's/the feed makes no call/the feed waits/'
mutant weather "the empty value reversed in the IPM part" docs/readme/11-ipm.md 's/set to an empty value/set to any value/'
mutant weather "the interval changed in the install part" docs/readme/10-install.md 's/every 10 minutes/every 15 minutes/'
mutant weather "the default changed in Config.cls" src/OcuDocket/Core/Config.cls 's/^Parameter DefaultWeatherMinutes = 10;/Parameter DefaultWeatherMinutes = 15;/'

I=docs/readme/11-ipm.md
mutant ipm "the end before ready removed" $I 's/The install ends before OcuDocket is ready: one/One/'
mutant ipm "the background step removed" $I 's/runs in the background after `zpm` returns/runs after the install/'
mutant ipm "IsReady removed" $I 's/IsReady()/the check/'
mutant ipm "what IsReady prints removed" $I 's/it prints 1 once it has/it prints a value/'
mutant ipm "the global removed" $I 's/\^OcuDocket\.Config("afterInstall")/the record/'
mutant ipm "passed or failed removed" $I 's/shows `passed` or `failed`/shows the step/'
mutant ipm "the refusal until the step has passed removed" $I 's/until it has passed, every press is refused and changes nothing/until it has passed, you can sign in/'
mutant ipm "the clean instance after a failed step removed" $I 's/; after a failed step, install again on a clean instance of the image//'
mutant ipm "the sign-in sentence removed" $I 's/sign in with the account `sam` and the password `ocudocket`/sign in/'
mutant ipm "the keeps-printing-0 sentence removed" $I 's/ If it keeps printing 0, the install did not finish: install again on a clean instance of the image\.//'

M=docs/readme/45-mcp.md
mutant mcp "as served restored" $M "s/Each tool calls OcuDocket's API, so/Each tool calls OcuDocket's API and returns the API's answer as served, so/"
mutant mcp "exactly restored" $M 's/in JSON, as the API serves it/in JSON, exactly as the API serves it/'
mutant mcp "the on-time share note removed" $M 's/, except that the on-time share tool keeps only the on-time share by supplier//'
mutant mcp "the null amount note removed" $M 's/ (null for an option with no amount)//'
mutant mcp "the refusal's decision list removed" $M 's/the tool also returns the current decision list/the tool says so/'
mutant mcp "the port note reworded back" $M 's/If your install uses another port, account or password, use yours\./If you changed the port, the account or the password of your install, use yours./'
mutant mcp "the client note reworded back" $M 's/brings the API client that the MCP server uses up to date with/writes the API client that the MCP server uses, from/'
mutant mcp "the npm ci note removed" $M 's/Run `npm ci` and the canned request again after/Run it again after/'
mutant mcp "line G reworded back" mcp/src/lines.ts 's/; the message below says why//'

S=docs/details/15-superset.md
mutant superset "the no-requested-date case removed" $S 's/, or delivered with no requested delivery date//'
mutant superset "the late rule removed" $S 's/delivered after its requested delivery date/delivered late/'
mutant superset "the supplier limit removed" $S 's/, at most ten of them//'
mutant superset "the chart's row limit changed" superset/report/charts/Late_shipments_by_supplier_1.yaml 's/^  row_limit: 10$/  row_limit: 8/'
mutant superset "the dataset drops the no-requested-date case" superset/report/datasets/SCO_data/late_supplier_shipments_1.yaml 's/ IS NULL OR CAST(sh.actualTimeOfArrival AS DATE) > / IS NOT NULL AND CAST(sh.actualTimeOfArrival AS DATE) > /'

[ "$fails" -eq 0 ]
