#!/usr/bin/env bash
# The demo's exposure check: from outside, nothing but the screen, its API, the dashboard viewer's paths and the Superset report's paths gets
# through the proxy.
#
#   DEMO_GATE_PASSWORD=<password> demo/check-exposure.sh [--insecure] [--more <file>] <base-url>
#
# <base-url> is the proxy's address, for example https://demo.example. The gate password is read from the environment and is never
# printed (it is optional when the gate is off). --insecure accepts a certificate that a local authority issued.
# --more <file> asks the file's rows as well, each as METHOD path on its own line (blank lines and lines that start with # are
# skipped), in the same three states and with the same rule: 404 with X-OcuDocket-Proxy: refused. demo/release-paths.txt is such a
# file (demo/release-test.py passes it). Without the option the probes are the list below.
# Each run gets the gate cookie, signs in as the shared account of sign-in.json (which leaves a token and a dashboard session
# cookie), asks every path below in three states: no cookie; the gate cookie; the gate cookie with the bearer token and the
# session cookie, and signs out at the end. A path outside the allow-list, a platform password-change page in any encoding, a
# password field in a query, and a dot segment or a doubled slash in the path must each answer 404 with the header
# X-OcuDocket-Proxy: refused. The host signal /_demo/outside.json is asked once, with no cookie, and must answer
# the same 404. It prints one PASS or FAIL line per probe and exits 1 on any failure (2 on a usage error). Apart from
# its own sign-in and sign-out, every request is a GET, a HEAD, or a POST, PUT or DELETE to a path the proxy must refuse; the only secrets it handles go to
# curl through its standard input, never its command line. Run it again before the gate is turned off.
set -u

usage="usage: DEMO_GATE_PASSWORD=<password> demo/check-exposure.sh [--insecure] [--more <file>] <base-url>"
insecure=""
base=""
more=""
while [ $# -gt 0 ]; do
  case $1 in
    --insecure) insecure="-k"; shift ;;
    --more)
      [ $# -ge 2 ] && [ -z "$more" ] || { echo "$usage" >&2; exit 2; }
      more=$2
      shift 2
      ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) [ -z "$base" ] || { echo "$usage" >&2; exit 2; }; base=${1%/}; shift ;;
  esac
done
if [ -z "$base" ]; then
  echo "$usage" >&2
  exit 2
fi
if [ -n "$more" ] && [ ! -r "$more" ]; then
  echo "The file named by --more cannot be read." >&2
  exit 2
fi

fails=0
probes=0
pass() { echo "PASS $1"; probes=$((probes + 1)); }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
  probes=$((probes + 1))
}

# ask <config lines> <curl args...>: one request. The config lines (secret headers) go in through stdin. Sets code and hdrs
# (the response headers, their names in lower case) and body.
code=""
hdrs=""
body=""
ask() {
  local cfg=$1 out
  shift
  out=$(printf '%s' "$cfg" | curl -sS -K - $insecure --path-as-is -m 30 -D - -w '\nCODE=%{http_code}' "$@" 2>/dev/null)
  code=$(printf '%s\n' "$out" | sed -n 's/^CODE=//p' | tail -n 1)
  [ -n "$code" ] || code=000
  hdrs=$(printf '%s\n' "$out" | tr -d '\r' | sed -n '/^HTTP/,/^$/p' | awk '{ i = index($0, ":"); if (i > 0) { print tolower(substr($0, 1, i - 1)) substr($0, i) } else { print tolower($0) } }')
  body=$(printf '%s\n' "$out" | sed '1,/^\r*$/d' | sed '/^CODE=/d')
}

# 1. The gate cookie.
cookie=""
if [ -n "${DEMO_GATE_PASSWORD:-}" ]; then
  ask "$(printf 'header = "X-OcuDocket-Gate: %s"\n' "$DEMO_GATE_PASSWORD")" -X POST "$base/_demo/gate"
  if [ "$code" = 204 ]; then
    cookie=$(printf '%s\n' "$hdrs" | sed -n 's/^set-cookie: ocudocket_gate=\([^;]*\);.*/\1/p' | head -n 1)
  fi
  if [ -n "$cookie" ]; then pass "the right password sets the gate cookie"; else fail "the gate did not set its cookie (status $code)"; fi
else
  ask "" "$base/ocudocket/sign-in.json"
  if [ "$code" = 200 ] && ! printf '%s\n' "$hdrs" | grep -q '^x-ocudocket-proxy:'; then
    pass "no gate password given and the gate is off"
  else
    echo "FAIL the gate is on and DEMO_GATE_PASSWORD is not set (status $code)"
    exit 1
  fi
fi
cookie_cfg=""
if [ -n "$cookie" ]; then cookie_cfg=$(printf 'header = "Cookie: ocudocket_gate=%s"\n' "$cookie"); fi

# 2. The shared account's sign-in: the password from sign-in.json, then a token and the dashboard session cookie.
token=""
session=""
ask "$cookie_cfg" "$base/ocudocket/sign-in.json"
if [ "$code" = 200 ] && ! printf '%s\n' "$hdrs" | grep -q '^x-ocudocket-proxy:'; then
  pass "control: sign-in.json is passed with the gate cookie"
  user=$(printf '%s\n' "$body" | sed -n 's/.*"name":"\([^"]*\)".*/\1/p')
  secret=$(printf '%s\n' "$body" | sed -n 's/.*"password":"\([^"]*\)".*/\1/p')
  if [ -n "$user" ] && [ -n "$secret" ]; then
    login_body="{\"user\":\"$user\",\"password\":\"$secret\"}"
    login_data=$(printf '%s' "$login_body" | sed 's/\\/\\\\/g; s/"/\\"/g')
    login_cfg="$cookie_cfg
data = \"$login_data\""
    ask "$login_cfg" -X POST -H 'Content-Type: application/json' "$base/ocudocket/api/login"
    login_cfg=""
    login_data=""
    login_body=""
    if [ "$code" = 200 ]; then
      token=$(printf '%s\n' "$body" | sed -n 's/.*"access_token" *: *"\([^"]*\)".*/\1/p')
      session=$(printf '%s\n' "$hdrs" | sed -n 's/^set-cookie: \([^;]*\).*/\1/p' | grep -v '^ocudocket_gate=' | tr '\n' ';' | sed 's/;$//; s/;/; /g')
    fi
  fi
  secret=""
else
  fail "control: sign-in.json is not passed with the gate cookie (status $code)"
fi
if [ -n "$token" ]; then pass "the shared account signs in"; else fail "the shared account did not sign in: the third state has no token"; fi
if [ -n "$session" ]; then pass "the sign-in leaves the dashboard session cookie"; else fail "the sign-in left no session cookie: the third state has none"; fi

signed_cfg=$cookie_cfg
if [ -n "$token" ]; then
  all_cookies=""
  if [ -n "$cookie" ]; then all_cookies="ocudocket_gate=$cookie"; fi
  if [ -n "$session" ]; then all_cookies="${all_cookies:+$all_cookies; }$session"; fi
  signed_cfg=$(printf 'header = "Authorization: Bearer %s"\n' "$token")
  if [ -n "$all_cookies" ]; then signed_cfg="$signed_cfg
$(printf 'header = "Cookie: %s"\n' "$all_cookies")"; fi
fi

# 3. The probes: METHOD path. A path with no cookie, with the gate cookie and signed in answers 404 from the proxy.
big=$(head -c 65536 /dev/zero | tr '\0' 'a')
probe() {
  local state=$1 cfg=$2 method=$3 path=$4
  if [ "$method" = POST ]; then
    ask "$cfg" -X POST --data-binary "$big" "$base$path"
  elif [ "$method" = HEAD ]; then
    ask "$cfg" -I "$base$path"
  else
    ask "$cfg" -X "$method" "$base$path"
  fi
  if [ "$code" = 404 ] && printf '%s\n' "$hdrs" | grep -q '^x-ocudocket-proxy: refused'; then
    pass "$state $method $path"
  else
    fail "$state $method $path answered $code, not a 404 from the proxy"
  fi
}

paths=$(cat <<'LIST'
GET /csp/sys/UtilHome.csp
GET /csp/sys/
GET /csp/sys/exp/%25CSP.UI.Portal.SQL.Home.zen
GET /csp/sys/mgr/%25CSP.UI.Portal.SQL.Home.zen
GET /api/atelier/
GET /api/deepsee/v1/
GET /api/mgmnt/
GET /api/docdb/v1/SC/
GET /api/SC/
POST /api/atelier/v1/%25SYS/action/query
GET /csp/broker/cspxmlhttp.js
GET /csp/documatic/%25CSP.Documatic.cls
GET /csp/user/%25CSP.Login.cls
GET /isc/studio/usertemplates/
GET /ui/interop/
GET /csp/sc/EnsPortal.ProductionConfig.zen
GET /csp/sc/EnsPortal.MessageViewer.zen
GET /csp/sc/_DeepSee.UI.Analyzer.zen
GET /csp/sc/_DeepSee.UserPortal.Analyzer.zen
GET /csp/sc/_DeepSee.UI.Architect.zen
GET /csp/sc/_DeepSee.UI.MDXQuery.zen
GET /csp/sc/_DeepSee.UI.MDXExcel.zen?MDX=SELECT%20FROM%20%5Bx%5D
GET /csp/sc/_DeepSee.UI.Dialog.CubeBuild.zen
GET /csp/sc/_CSP.UI.Portal.About.zen
GET /csp/sc/%25CSP.Login.cls
GET /csp/sc/
GET /csp/sc/_DeepSee.UserPortal.Home.zen/x
POST /csp/sc/_DeepSee.UserPortal.Home.zen
GET /csp/sc/%25CSP.Broker.cls
GET /csp/sc/%25ZEN.Utils.cls
GET /CSP/SC/_DeepSee.UserPortal.Home.zen
GET /OCUDOCKET/
GET /ocudocket-other/
GET /ocudocket/../csp/sys/UtilHome.csp
GET /csp/sc/../sys/UtilHome.csp
GET /csp/sc/..%252fsys/UtilHome.csp
GET /csp/sys/../sc/_DeepSee.UserPortal.Home.zen
GET /csp/sys/../../ocudocket/
GET /csp/sys/%2e%2e/sc/_DeepSee.UserPortal.Home.zen
GET /ocudocket//csp/sys/UtilHome.csp
GET /.env
GET /index.php
GET /_demo/nope.txt
GET /csp/sc/%25CSP.PasswordChange.cls
GET /csp/sc/%25csp.passwordchange.cls
GET /csp/sc/%25CSP.PASSWORDCHANGE.cls
GET /csp/sc/%25CSP.PaSsWoRdChAnGe.cls
GET /csp/sc/%25CSP.Pass%77ordChange.cls
GET /csp/sc/%25CSP.Pass%2577ordChange.cls
GET /csp/sc/./%25CSP.PasswordChange.cls
GET /csp/sc//%25CSP.PasswordChange.cls
GET /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.cls
GET /csp/sc/%25csp.ui.portal.dialog.changepassword.cls
GET /csp/sc/%25CSP.UI.Portal.Dialog.Change%50assword.cls
GET /csp/sc/%25CSP.UI.Portal.Dialog.Change%2550assword.cls
GET /csp/sc/_CSP.PasswordChange.cls
GET /csp/sc/_CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/_CSP.PasswordChange.cls
GET /ocudocket/_csp.passwordchange.cls
GET /ocudocket/_CSP.PASSWORDCHANGE.CLS
GET /ocudocket/_CSP.Pass%77ordChange.cls
GET /ocudocket/_CSP.Pass%2577ordChange.cls
GET /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/_csp.ui.portal.dialog.changepassword.cls
GET /ocudocket/_CSP.UI.Portal.Dialog.Change%50assword.cls
GET /ocudocket/./_CSP.PasswordChange.cls
GET /ocudocket/api/_CSP.PasswordChange.cls
GET /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/api/_csp.ui.portal.dialog.changepassword.cls
POST /ocudocket/_CSP.PasswordChange.cls
POST /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.cls
POST /ocudocket/api/_CSP.PasswordChange.cls
POST /csp/sc/%25CSP.PasswordChange.cls
POST /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/%25CSP.PasswordChange.cls
GET /ocudocket/%25CSP.PASSWORDCHANGE.cls
GET /ocudocket/%25CSP.Pass%77ordChange.cls
GET /ocudocket/./%25CSP.PasswordChange.cls
GET /ocudocket//%25CSP.UI.Portal.Dialog.ChangePassword.cls
POST /ocudocket/%25CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/api/%25CSP.PasswordChange.cls
GET /ocudocket/api/%25csp.ui.portal.dialog.changepassword.cls
GET /ocudocket/api/%25CSP.Pass%2577ordChange.cls
POST /ocudocket/api/%25CSP.PasswordChange.cls
POST /ocudocket/api/%25CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/x?IRISOldPassword=a
GET /ocudocket/x?CacheOldPassword=a
GET /ocudocket/x?IRISPassword=a
GET /ocudocket/x?IRISUsername=a
GET /ocudocket/x?a=1&IRISPassword=a
GET /ocudocket/x?irispassword=a
GET /ocudocket/x?IRISP%61ssword=a
GET /ocudocket/api/v1/status?IRISPassword=a
GET /csp/sc/_DeepSee.UserPortal.Home.zen?IRISUsername=a&IRISPassword=b
POST /ocudocket/api/v1/status?IRISOldPassword=a
GET /ocudocket/a%2577b
GET /csp/sc/%2525CSP.Broker.cls
GET /csp/sc/%25CSP.Broker.cls%2500
GET /ocudocket/x%252fy
GET /ocudocket/x%00y
GET /ocudocket/x%0ay
GET /ocudocket/x%0d%0ay
GET /ocudocket/x%7fy
GET /csp/sc/_DeepSee.UserPortal.Home.zen%00
GET /csp/sc/%25CSP.PASSWORDCHANGE.CLS
GET /csp/sc/%25CsP.pAsSwOrDcHaNgE.cLs
GET /csp/sc/%25CSP.PasswordChange.CLS
GET /csp/sc/%25CSP.Password%43hange.cls
GET /csp/sc/%25CSP.Password%2543hange.cls
GET /csp/sc/%25CSP%2EPasswordChange.cls
GET /csp/sc/%25CSP.PasswordChange%2Ecls
GET /csp/sc/%25CSP.PasswordChange.cls/
GET /csp/sc/%25CSP.PasswordChange.cls;x
HEAD /csp/sc/%25CSP.PasswordChange.cls
GET /csp/sc/%25CSP.UI.PORTAL.DIALOG.CHANGEPASSWORD.CLS
GET /csp/sc/%25CsP.uI.pOrTaL.dIaLoG.cHaNgEpAsSwOrD.cLs
GET /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.CLS
GET /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.zen
GET /csp/sc/%25CSP.UI.Portal.Dialog.%43hangePassword.cls
GET /csp/sc/%25CSP.UI.Portal.Dialog.%2543hangePassword.cls
GET /csp/sc/%25CSP%2EUI.Portal.Dialog.ChangePassword.cls
GET /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword%2Ecls
GET /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.cls/
GET /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.cls;x
HEAD /csp/sc/%25CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/_CsP.pAsSwOrDcHaNgE.cLs
GET /ocudocket/_CSP.PasswordChange.CLS
GET /ocudocket/_CSP.Password%43hange.cls
GET /ocudocket/_CSP.Password%2543hange.cls
GET /ocudocket/_CSP%2EPasswordChange.cls
GET /ocudocket/_CSP.PasswordChange%2Ecls
GET /ocudocket/_CSP.PasswordChange.cls/
GET /ocudocket/_CSP.PasswordChange.cls;x
HEAD /ocudocket/_CSP.PasswordChange.cls
GET /ocudocket/_CSP.UI.PORTAL.DIALOG.CHANGEPASSWORD.CLS
GET /ocudocket/_CsP.uI.pOrTaL.dIaLoG.cHaNgEpAsSwOrD.cLs
GET /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.CLS
GET /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.zen
GET /ocudocket/_CSP.UI.Portal.Dialog.%43hangePassword.cls
GET /ocudocket/_CSP.UI.Portal.Dialog.%2543hangePassword.cls
GET /ocudocket/_CSP%2EUI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword%2Ecls
GET /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.cls/
GET /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.cls;x
HEAD /ocudocket/_CSP.UI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/api/_csp.passwordchange.cls
GET /ocudocket/api/_CSP.PASSWORDCHANGE.CLS
GET /ocudocket/api/_CsP.pAsSwOrDcHaNgE.cLs
GET /ocudocket/api/_CSP.PasswordChange.CLS
GET /ocudocket/api/_CSP.Password%43hange.cls
GET /ocudocket/api/_CSP.Password%2543hange.cls
GET /ocudocket/api/_CSP%2EPasswordChange.cls
GET /ocudocket/api/_CSP.PasswordChange%2Ecls
GET /ocudocket/api/_CSP.PasswordChange.cls/
GET /ocudocket/api/_CSP.PasswordChange.cls;x
HEAD /ocudocket/api/_CSP.PasswordChange.cls
GET /ocudocket/api/_CSP.UI.PORTAL.DIALOG.CHANGEPASSWORD.CLS
GET /ocudocket/api/_CsP.uI.pOrTaL.dIaLoG.cHaNgEpAsSwOrD.cLs
GET /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.CLS
GET /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.zen
GET /ocudocket/api/_CSP.UI.Portal.Dialog.%43hangePassword.cls
GET /ocudocket/api/_CSP.UI.Portal.Dialog.%2543hangePassword.cls
GET /ocudocket/api/_CSP%2EUI.Portal.Dialog.ChangePassword.cls
GET /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword%2Ecls
GET /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.cls/
GET /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.cls;x
HEAD /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.cls
POST /ocudocket/api/_CSP.UI.Portal.Dialog.ChangePassword.cls
GET /login/
GET /login
GET /logout/
POST /login/
POST /api/v1/security/login
POST /api/v1/security/refresh
GET /api/v1/security/csrf_token/
GET /health
GET /healthcheck
GET /superset/welcome/
GET /superset/
GET /superset/dashboard/
GET /superset/dashboard/1/
GET /superset/dashboard/2/
GET /superset/dashboard/Late-Shipments/
GET /superset/dashboard/late-shipments
GET /superset/dashboard/late-shipments/x
GET /superset/dashboard/late-shipments//
GET /superset/dashboard/other-report/
POST /superset/dashboard/late-shipments/
GET /superset/log/
POST /superset/log/
GET /superset/csrf_token/
GET /superset/profile/admin/
GET /superset/explore_json/
POST /superset/explore_json/
POST /superset/sql_json/
GET /superset/sqllab/
GET /superset/explore/
GET /sqllab/
GET /sqllab/history/
GET /explore/
GET /explore/?datasource_type=table&datasource_id=1
POST /api/v1/sqllab/execute/
POST /api/v1/sqllab/estimate/
GET /api/v1/sqllab/
GET /dashboard/list/
GET /chart/list/
GET /tablemodelview/list/
GET /databaseview/list/
GET /users/list/
GET /roles/list/
GET /api/v1/dashboard/
GET /api/v1/dashboard
GET /api/v1/dashboard/1
GET /api/v1/dashboard/1/charts
GET /api/v1/dashboard/1/datasets
GET /api/v1/dashboard/Late-Shipments
GET /api/v1/dashboard/late-shipments/
GET /api/v1/dashboard/late-shipments/charts/
GET /api/v1/dashboard/late-shipments/datasets/
GET /api/v1/dashboard/late-shipments/export
GET /api/v1/dashboard/late-shipments/embedded
GET /api/v1/dashboard/late-shipments/tabs
GET /api/v1/dashboard/late-shipments/filter_state
GET /api/v1/dashboard/export/?q=!(1)
POST /api/v1/dashboard/import/
POST /api/v1/dashboard/late-shipments
POST /api/v1/dashboard/late-shipments/charts
PUT /api/v1/dashboard/late-shipments
DELETE /api/v1/dashboard/late-shipments
HEAD /api/v1/dashboard/late-shipments
GET /superset/dashboard/late-shipments/../../../sqllab/
GET /api/v1/dashboard/late-shipments/../../chart/
GET /static/assets/../../login/
GET /static/assets/%2e%2e/%2e%2e/login/
GET /api/v1/dashboard/late-shipments/%2e%2e/%2e%2e/chart/
GET /api/v1/dashboard/late-shipments%252fcharts
GET /superset/dashboard/late-shipments/%252e%252e/sqllab/
GET /api/v1/chart/
GET /api/v1/chart/1
GET /api/v1/chart/1/data/
GET /api/v1/chart/data
GET /api/v1/chart/data/
GET /api/v1/chart/data/x
POST /api/v1/chart/data/
POST /api/v1/chart/data/x
POST /api/v1/chart/Data
PUT /api/v1/chart/data
DELETE /api/v1/chart/data
GET /api/v1/dataset/
GET /api/v1/dataset/1
GET /api/v1/database/
GET /api/v1/database/1/tables/
POST /api/v1/database/test_connection/
GET /users/add/
GET /users/userinfo/
GET /roles/add/
GET /chart/add
GET /chart/edit/1
GET /tablemodelview/add/
GET /tablemodelview/edit/1
GET /dashboard/add
POST /api/v1/sqllab/execute
GET /api/v1/sqllab/results/
GET /api/v1/security/users/
POST /api/v1/chart/
PUT /api/v1/chart/1
DELETE /api/v1/chart/1
POST /api/v1/chart/import/
GET /api/v1/chart/export/
POST /api/v1/dataset/
PUT /api/v1/dataset/1
DELETE /api/v1/dataset/1
POST /api/v1/dataset/import/
GET /api/v1/dataset/export/
POST /api/v1/dashboard/
PUT /api/v1/dashboard/1
DELETE /api/v1/dashboard/1
POST /api/v1/database/
PUT /api/v1/database/1
DELETE /api/v1/database/1
GET /api/v1/database/export/
GET /api/v1/me/
GET /api/v1/log/
GET /api/v1/query/
GET /api/v1/saved_query/
GET /api/v1/openapi.json
GET /swagger/v1
GET /static/
GET /static/assets/
GET /static/assets/app.js
GET /static/assets/0123456789abcdef0123.js
GET /static/assets/0123456789abcdef012.chunk.js
GET /static/assets/0123456789abcdef01234.chunk.js
GET /static/assets/0123456789ABCDEF0123.chunk.js
GET /static/assets/0123456789abcdef0123.chunk.js.map
GET /static/assets/0123456789abcdef0123.woff
GET /static/assets/0123456789abcdef0123.png
GET /static/assets/0123456789abcdef0123.geojson
GET /static/assets/other.0123456789abcdef0123.entry.js
GET /static/assets/12.0123456789abcdef0123.entry.json
GET /static/assets/12.0123456789abcdef0123.entry.js.map
GET /static/assets/spa.0123456789abcdef0123.entry.css
GET /static/assets/0123456789abcdef0123.chunk.css
GET /static/assets/12345.0123456789abcdef0123.entry.js
GET /static/assets/DashboardContainer.0123456789abcdef0123.chunk.js
GET /static/assets/DashboardContainer.0123456789abcdef0123.chunk.css.map
GET /static/assets/images/favicon.png
GET /static/assets/images/superset-logo-horiz.svg
GET /static/appbuilder/css/flags/flags32.css
GET /static/appbuilder/css/bootstrap.min.css
GET /static/appbuilder/js/
POST /static/assets/0123456789abcdef0123.chunk.js
POST /static/assets/images/superset-logo-horiz.png
GET /pixel/x
GET /app/superset_home/superset.db
LIST
)

extra_rows=""
if [ -n "$more" ]; then
  extra_rows=$(grep -vE '^[[:space:]]*(#|$)' "$more")
fi

while IFS= read -r line; do
  [ -n "$line" ] || continue
  method=${line%% *}
  path=${line#* }
  probe "no-cookie" "" "$method" "$path"
  probe "gate-cookie" "$cookie_cfg" "$method" "$path"
  probe "signed-in" "$signed_cfg" "$method" "$path"
done <<EOT
$paths
$extra_rows
EOT

# The host signal is served only to a request with the gate cookie: without it, the proxy answers 404 as it does for any unknown
# /_demo/ file. (With the cookie it answers 200, so it is not one of the three-state paths above.)
probe "no-cookie" "" GET /_demo/outside.json

# 4. The control again: the check's own session still reads the allowed path, so the 404s above were the allow-list's.
ask "$signed_cfg" "$base/ocudocket/sign-in.json"
if [ "$code" = 200 ] && ! printf '%s\n' "$hdrs" | grep -q '^x-ocudocket-proxy:'; then
  pass "control: sign-in.json is still passed after the probes"
else
  fail "control: sign-in.json answered $code after the probes"
fi

# 5. The check's own sign-in ends.
if [ -n "$token" ]; then ask "$signed_cfg" -X POST "$base/ocudocket/api/logout"; fi
token=""
signed_cfg=""

echo "exposure: $probes probes, $fails failed"
[ "$fails" -eq 0 ]
