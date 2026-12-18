#!/usr/bin/env bash
# Tier 1, hermetic, no Docker daemon: the files of the Tableau views and their account (Story 31.1). Pins that:
#   - bi/tableau/compose.yml holds one published port and no other setting: 127.0.0.1, the variable OCUDOCKET_TABLEAU_PORT with the
#     default 1972, to container port 1972; with docker-compose.yml, `docker compose config` publishes the instance's web port and
#     this one port, both on 127.0.0.1, and with no override nothing publishes 1972;
#   - docker-compose.yml names no 1972 (the port is published through the override only, and only when .env selects it);
#   - each of the three view classes under src/OcuDocket/BI/Tableau/ has ClassType = view, exactly one ViewQuery, Owner = {_SYSTEM},
#     and no dollar sign, no concatenation operator and no hoursDelayed in its text, and the package holds exactly the three;
#   - no LIMIT stands in the view classes, the two tier 2 test classes, bi/tableau/ or the install-tier case files of Tableau (a
#     ranked, grouped read takes TOP n);
#   - OcuDocket.Ops.TableauReaderRole names exactly the three views in Tables, extends the Superset reader, holds no method, states
#     its own Step 0 (not only by inheritance), and names the role OcuDocket_TableauReader, the account ocudocket_tableau and the
#     variable OCUDOCKET_TABLEAU_PASSWORD (the names the install and the Tableau workbook rely on).
#   - the detail doc docs/details/16-tableau.md (Story 31.3, moved by Story 30.19) exists and states, each equal to the value its source holds (the jar and
#     its path in ci/install-tier/tableau.sh, the default port in bi/tableau/compose.yml, the dialect, port, dashboard, worksheets,
#     control and default pick in bi/tableau/OcuDocket.twb, the account and password variable in TableauReaderRole, the opt-in line
#     and the printed address in install.sh): the three views, the workbook path and what it reads, the opt-in line and the port
#     variable, the jar's copy command and Drivers folder, the URL, the connection type, the port edited in the URL, and the owner's
#     sentence about the password asked twice; names `Suppliers` once (the workbook does not read it); holds no digit outside those
#     tokens, no fenced block, no host but 127.0.0.1 or localhost in a URL (the doc's link-back line to the README aside), no `PASSWORD=`, no "bonus", no "Superset", and none of
#     the words UX-DR149 bans or the UK spellings;
#   - the assembled README (ci/release-tree.sh run over a temporary repository holding the repository's docs/readme parts) holds no
#     Tableau part, and its More detail list and its Bonus Table row link that doc.
# Needs bash and python3; the config rows need docker compose (no daemon), run with an empty environment so that nothing exported in
# the caller's shell changes them, and print one SKIP line with the reason without it.
# Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-tableaufiles.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

override=$root/bi/tableau/compose.yml
compose=$root/docker-compose.yml
views="Suppliers LateShipments OrdersAtStake"
view_dir=$root/src/OcuDocket/BI/Tableau
role=$root/src/OcuDocket/Ops/TableauReaderRole.cls

# The override: its lines that are not comments or blank are exactly these.
want_lines=$(printf '%s\n' 'services:' '  iris:' '    ports:' '      - "127.0.0.1:${OCUDOCKET_TABLEAU_PORT:-1972}:1972"')
have_lines=$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$override" 2>/dev/null)
if [ -n "$have_lines" ] && [ "$have_lines" = "$want_lines" ]; then
  pass "bi/tableau/compose.yml publishes the one mapping 127.0.0.1:\${OCUDOCKET_TABLEAU_PORT:-1972}:1972 and holds no other setting"
else
  fail "bi/tableau/compose.yml holds: $have_lines"
fi

# docker-compose.yml names no 1972.
if [ -f "$compose" ] && ! grep -q '1972' "$compose"; then pass "docker-compose.yml names no 1972"; else fail "docker-compose.yml names 1972 (or is missing)"; fi

# The merged configuration.
if docker compose version >/dev/null 2>&1 </dev/null; then
  mkdir -p "$tmp/cfg/bi/tableau"
  cp "$compose" "$tmp/cfg/docker-compose.yml"
  cp "$override" "$tmp/cfg/bi/tableau/compose.yml"
  # The calls run with an empty environment, so that a COMPOSE_FILE, COMPOSE_PROFILES or port exported in the caller's shell
  # cannot change what they read: only the folder's .env does.
  with=$(cd "$tmp/cfg" && printf 'COMPOSE_FILE=docker-compose.yml:bi/tableau/compose.yml\nOCUDOCKET_TABLEAU_PORT=2001\nOCUDOCKET_WEB_PORT=24111\n' > .env \
    && env -i PATH="$PATH" HOME="${HOME:-/}" ${DOCKER_CONFIG:+DOCKER_CONFIG="$DOCKER_CONFIG"} docker compose -p qa --project-directory "$tmp/cfg" config --format json 2>/dev/null </dev/null)
  without=$(cd "$tmp/cfg" && printf 'OCUDOCKET_WEB_PORT=24111\n' > .env \
    && env -i PATH="$PATH" HOME="${HOME:-/}" ${DOCKER_CONFIG:+DOCKER_CONFIG="$DOCKER_CONFIG"} docker compose -p qa --project-directory "$tmp/cfg" config --format json 2>/dev/null </dev/null)
  mapped=$(printf '%s' "$with" | python3 -I -c 'import json, sys; ports = json.load(sys.stdin)["services"]["iris"]["ports"]; print(" ".join(sorted("%s:%s>%s" % (p["host_ip"], p["published"], p["target"]) for p in ports)))' 2>/dev/null)
  plain=$(printf '%s' "$without" | python3 -I -c 'import json, sys; ports = json.load(sys.stdin)["services"]["iris"]["ports"]; print(" ".join(sorted("%s:%s>%s" % (p["host_ip"], p["published"], p["target"]) for p in ports)))' 2>/dev/null)
  if [ "$mapped" = "127.0.0.1:2001>1972 127.0.0.1:24111>52773" ]; then
    pass "docker compose config with the override publishes 127.0.0.1:2001 to 1972 and 127.0.0.1:24111 to 52773, both on 127.0.0.1 and nothing else"
  else
    fail "docker compose config with the override publishes: $mapped"
  fi
  if [ "$plain" = "127.0.0.1:24111>52773" ]; then pass "docker compose config without the override publishes the web port only"; else fail "docker compose config without the override publishes: $plain"; fi
else
  echo "SKIP docker compose config rows: docker compose is not installed on this machine (the override's text is pinned above)"
fi

# The view classes.
for name in $views; do
  file=$view_dir/$name.cls
  if [ ! -f "$file" ]; then fail "$name.cls is missing under src/OcuDocket/BI/Tableau/"; continue; fi
  kind=$(grep -c 'ClassType = view' "$file")
  queries=$(grep -o 'ViewQuery = {' "$file" | wc -l | tr -d ' ')
  owner=$(grep -c 'Owner = {_SYSTEM}' "$file")
  dollars=$(grep -c '\$' "$file")
  concat=$(grep -c ' _ ' "$file")
  hours=$(grep -c 'hoursDelayed' "$file")
  if [ "$kind" = 1 ] && [ "$queries" = 1 ] && [ "$owner" = 1 ] && [ "$dollars" = 0 ] && [ "$concat" = 0 ] && [ "$hours" = 0 ]; then
    pass "$name.cls is a view with one ViewQuery, Owner = {_SYSTEM}, and no dollar sign, concatenation or hoursDelayed"
  else
    fail "$name.cls: ClassType lines $kind, ViewQuery $queries, Owner lines $owner, dollar signs $dollars, concatenations $concat, hoursDelayed $hours"
  fi
  schema=$(sed -n 's/^Class OcuDocket\.BI\.Tableau\.\([A-Za-z]*\) .*/\1/p' "$file" | head -n 1)
  table=$(sed -n 's/.*SqlTableName = \([A-Za-z]*\),.*/\1/p' "$file" | head -n 1)
  if [ "$schema" = "$name" ] && [ "$table" = "$name" ]; then pass "$name.cls is the class OcuDocket.BI.Tableau.$name with the SQL name $name"; else fail "$name.cls: class '$schema', SQL name '$table'"; fi
done
found=$(cd "$view_dir" 2>/dev/null && ls | tr '\n' ' ')
if [ "$found" = "LateShipments.cls OrdersAtStake.cls Suppliers.cls " ]; then pass "src/OcuDocket/BI/Tableau/ holds exactly the three view classes"; else fail "src/OcuDocket/BI/Tableau/ holds: $found"; fi

# No LIMIT, in any letter case.
limited=""
for path in "$view_dir" "$root/src/OcuDocket/Test/BI/TableauViewsTest.cls" "$root/src/OcuDocket/Test/Ops/TableauReaderRoleTest.cls" "$root/bi/tableau" "$root"/ci/install-tier/tableau*; do
  [ -e "$path" ] || { fail "$path is missing"; continue; }
  if grep -r -i -w -q 'LIMIT' "$path"; then limited="$limited $path"; fi
done
if [ -z "$limited" ]; then pass "no LIMIT stands in the views, the two tests, bi/tableau/ or the Tableau install-tier files (TOP n is the ranked read)"; else fail "LIMIT stands in:$limited"; fi

# The role.
tables=$(sed -n 's/^Parameter Tables = "\(.*\)";/\1/p' "$role" 2>/dev/null)
if [ "$tables" = "OcuDocket_BI_Tableau.Suppliers,OcuDocket_BI_Tableau.LateShipments,OcuDocket_BI_Tableau.OrdersAtStake" ]; then
  pass "TableauReaderRole.Tables names exactly the three views"
else
  fail "TableauReaderRole.Tables is '$tables'"
fi
methods=$(grep -c -E '^(Class)?Method ' "$role" 2>/dev/null)
if grep -q '^Class OcuDocket.Ops.TableauReaderRole Extends OcuDocket.Ops.BiReaderRole$' "$role" 2>/dev/null && [ "$methods" = 0 ]; then
  pass "TableauReaderRole extends BiReaderRole and holds no method (parameters only)"
else
  fail "TableauReaderRole: its Class line or its methods ($methods) differ"
fi

names=$(sed -n -e 's/^Parameter Step = "\(.*\)";/step=\1/p' -e 's/^Parameter RoleName = "\(.*\)";/role=\1/p' -e 's/^Parameter AccountName = "\(.*\)";/account=\1/p' -e 's/^Parameter PasswordVariable = "\(.*\)";/variable=\1/p' "$role" 2>/dev/null | tr '\n' ' ')
if [ "$names" = "step=0 role=OcuDocket_TableauReader account=ocudocket_tableau variable=OCUDOCKET_TABLEAU_PASSWORD " ]; then
  pass "TableauReaderRole states its own step 0 and names the role OcuDocket_TableauReader, the account ocudocket_tableau and the variable OCUDOCKET_TABLEAU_PASSWORD"
else
  fail "TableauReaderRole names: $names"
fi

# The README part (Story 31.3). Each fact is read from the file that holds it, so that a change there fails the part.
part=$root/docs/details/16-tableau.md
twb=$root/bi/tableau/OcuDocket.twb
if [ ! -f "$part" ]; then
  fail "docs/details/16-tableau.md is missing"
else
  jar_path=$(sed -n 's/^jar=\(.*\)$/\1/p' "$root/ci/install-tier/tableau.sh" 2>/dev/null | head -n 1)
  jar_name=${jar_path##*/}
  port=$(sed -n 's/.*\${OCUDOCKET_TABLEAU_PORT:-\([0-9][0-9]*\)}.*/\1/p' "$override" 2>/dev/null | head -n 1)
  account=$(sed -n 's/^Parameter AccountName = "\(.*\)";/\1/p' "$role" 2>/dev/null)
  variable=$(sed -n 's/^Parameter PasswordVariable = "\(.*\)";/\1/p' "$role" 2>/dev/null)
  dialect=$(grep -o "dialect='[^']*'" "$twb" 2>/dev/null | sort -u | sed "s/^dialect='\(.*\)'$/\1/")
  twb_port=$(grep -o " port='[0-9]*'" "$twb" 2>/dev/null | sort -u | sed "s/^ port='\(.*\)'$/\1/")
  dashboard=$(sed -n "s/^ *<dashboard name='\([^']*\)'.*/\1/p" "$twb" 2>/dev/null | head -n 1)
  sheet_one=$(sed -n "s/^ *<worksheet name='\([^']*\)'>.*/\1/p" "$twb" 2>/dev/null | sed -n 1p)
  sheet_two=$(sed -n "s/^ *<worksheet name='\([^']*\)'>.*/\1/p" "$twb" 2>/dev/null | sed -n 2p)
  control=$(sed -n "s/.*caption='\([^']*\)'.*name='\[Parameter 1\]'.*/\1/p" "$twb" 2>/dev/null | head -n 1)
  pick=$(sed -n "s/.*name='\[Parameter 1\]'.*value='&quot;\([^&]*\)&quot;'.*/\1/p" "$twb" 2>/dev/null | head -n 1)
  # The address install.sh prints at the end, with its port variable written <port>, and the opt-in line it reads from .env.
  url=$(sed -n 's/^ *echo "  Tableau:  \(jdbc:[^"]*\)"$/\1/p' "$root/install.sh" 2>/dev/null | head -n 1 | sed 's/\$tableau_port/<port>/')
  optin=$(sed -n 's/.*"$(env_value \(OCUDOCKET_TABLEAU\))" = \([0-9][0-9]*\) .*/\1=\2/p' "$root/install.sh" 2>/dev/null | head -n 1)
  copy="docker compose cp iris:$jar_path ."

  # The facts: "name|text the part must hold". A source that yields nothing makes its fact fail.
  bad=""
  [ -n "$jar_path" ] && [ -n "$port" ] && [ -n "$account" ] && [ -n "$variable" ] && [ "$dialect" = genericjdbc ] && [ "$twb_port" = "$port" ] \
    && [ -n "$dashboard" ] && [ -n "$sheet_one" ] && [ -n "$sheet_two" ] && [ -n "$control" ] && [ -n "$pick" ] && [ -n "$url" ] && [ -n "$optin" ] \
    || bad="$bad source(jar=$jar_name port=$port dialect=$dialect twb-port=$twb_port account=$account variable=$variable dashboard=$dashboard sheets=$sheet_one/$sheet_two control=$control pick=$pick url=$url opt-in=$optin)"
  facts=$(printf '%s\n' \
    "workbook path|\`bi/tableau/OcuDocket.twb\`" \
    "opt-in line|\`$optin\`" \
    "port variable|\`OCUDOCKET_TABLEAU_PORT\` ($port, or the next free port)" \
    "local only|on your computer only (127.0.0.1)" \
    "account|\`$account\`" \
    "password variable|\`$variable\`" \
    "jar|\`$jar_name\`" \
    "copy command|\`$copy\`" \
    "drivers folder|\`~/Library/Tableau/Drivers\`" \
    "url|\`$url\`" \
    "connection type|\"Other Databases (JDBC)\"" \
    "dialect|\`$dialect\`" \
    "stored port|It stores port $twb_port:" \
    "port field|change the port in its URL" \
    "dashboard|\"$dashboard\"" \
    "first worksheet|\"$sheet_one\"" \
    "second worksheet|\"$sheet_two\"" \
    "control|the $control control" \
    "default pick|opens on $pick." \
    "tableau version|Tableau Desktop 2026.3" \
    "workbook reads|The workbook's two tables read \`LateShipments\` and \`OrdersAtStake\`." \
    "decision|which supplier to call about late deliveries")
  for v in $views; do facts=$(printf '%s\nview %s|`OcuDocket_BI_Tableau.%s`' "$facts" "$v" "$v"); done
  while IFS='|' read -r label text; do
    [ -n "$label" ] || continue
    grep -q -F -e "$text" "$part" || bad="$bad $label"
  done <<EOF_FACTS
$facts
EOF_FACTS
  head -n 1 "$part" | grep -q -x '## Tableau' || bad="$bad heading"
  # The sentence about what the workbook reads must hold for the workbook itself: its relations are exactly LateShipments and OrdersAtStake.
  relations=$(grep -o "table='\[OcuDocket_BI_Tableau\]\.\[[A-Za-z]*\]'" "$twb" 2>/dev/null | sed "s/.*\.\[\(.*\)\]'$/\1/" | sort -u | tr '\n' ' ')
  [ "$relations" = "LateShipments OrdersAtStake " ] || bad="$bad workbook-relations($relations)"
  if [ -z "$bad" ]; then
    pass "README part 16 names the views, the workbook path, the opt-in line, the port, the account and its password variable, the jar and its copy command, the URL, the dialect, the dashboard, the worksheets, the control and the default pick, each as its source holds it"
  else
    fail "README part 16 differs from its sources at:$bad"
  fi

  # The owner's sentence (U-170), verbatim.
  if grep -q -F 'The workbook has two data sources, so Tableau may ask for the password twice.' "$part"; then
    pass "README part 16 holds the sentence about the password asked twice"
  else
    fail "README part 16 lacks the sentence 'The workbook has two data sources, so Tableau may ask for the password twice.'"
  fi

  # The workbook does not read the Suppliers view: the word stands once, in the view's name.
  suppliers=$(grep -o 'Suppliers' "$part" | wc -l | tr -d ' ')
  if [ "$suppliers" = 1 ]; then pass "README part 16 names Suppliers once (the view's name)"; else fail "README part 16 names Suppliers $suppliers times"; fi

  # No digit outside the allowed tokens: no figure.
  left=$(python3 -I -c '
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
for token in sys.argv[2:]:
    text = text.replace(token, " ")
print(" ".join(re.findall(r"[0-9]+", text)))
' "$part" "$copy" "$jar_name" "$url" "127.0.0.1" "$optin" "$port" "2026.3")
  if [ -z "$left" ]; then pass "README part 16 holds no digit but the port, the jar, the address, the opt-in line and the Tableau version"; else fail "README part 16 holds the digits: $left"; fi

  # Forbidden text.
  bad=""
  grep -q -i 'bonus' "$part" && bad="$bad bonus"
  grep -q -i 'Superset' "$part" && bad="$bad Superset"
  grep -q '```' "$part" && bad="$bad fenced-block"
  grep -q -i 'PASSWORD=' "$part" && bad="$bad PASSWORD="
  hosts=$(grep -v '^\[Back to the README\](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)$' "$part" | grep -o -E '[A-Za-z][A-Za-z0-9+.-]*://[^/ `]+' | sed -e 's#^[^/]*://##' -e 's#:.*$##' | grep -v -x -e '127.0.0.1' -e 'localhost' | tr '\n' ' ')
  [ -z "$hosts" ] || bad="$bad host($hosts)"
  # The UX vocabulary's banned words (UX-DR149; "dashboard" names the workbook's own dashboard) and the UK spellings.
  words=$(grep -o -i -E 'in transit|alert|\bAI\b|\bcard|ticket|\bOK\b|oops|successfully|please|substitute|write off|pickable|store order|\bissue|\berror|colour|behaviour|centre|organis|favour' "$part" | tr '\n' ' ')
  [ -z "$words" ] || bad="$bad vocabulary($words)"
  if [ -z "$bad" ]; then
    pass "README part 16 holds no bonus, Superset, fenced block, PASSWORD=, host but 127.0.0.1 or localhost, or word of the vocabulary list"
  else
    fail "README part 16 holds:$bad"
  fi
fi


# The consumer (Story 30.1, Story 30.19): ci/release-tree.sh assembles docs/readme/*.md in name order. In a temporary repository holding
# the real script and the repository's own parts, the assembled README.md holds no `## Tableau` part (the detail moved to docs/details/),
# and its "More detail" list and its Bonus Table row link docs/details/16-tableau.md.
if [ -f "$part" ] && command -v git >/dev/null 2>&1; then
  rt=$tmp/reltree
  mkdir -p "$rt/ci" "$rt/docs/readme"
  cp "$root/ci/release-tree.sh" "$root/ci/release-check.sh" "$rt/ci/"
  cp "$root"/docs/readme/*.md "$rt/docs/readme/"
  git -C "$rt" init -q
  git -C "$rt" add -A
  rt_tree=$(git -C "$rt" write-tree)
  if bash "$rt/ci/release-tree.sh" "$tmp/reltree-out" --ref "$rt_tree" >/dev/null 2>&1; then
    readme=$tmp/reltree-out/README.md
    link=https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md
    if [ "$(grep -c -x '## Tableau' "$readme")" = 0 ] \
      && [ "$(grep -c -x -F -- "- [Tableau]($link)" "$readme")" = 1 ] \
      && grep -qF -- "(see \"[Tableau]($link)\")" "$readme"; then
      pass "the assembled README.md holds no Tableau part, and its More detail list and its Bonus Table row link docs/details/16-tableau.md"
    else
      fail "the assembled README.md holds a Tableau part, or lacks the More detail link or the Bonus Table link to docs/details/16-tableau.md"
    fi
  else
    fail "ci/release-tree.sh did not assemble the repository's docs/readme parts"
  fi
fi

[ "$fails" -eq 0 ]
