# --screen  runs only the screen's serving tier, on a copy of the tree (<tree>-screen) that holds three more files in web/dist/ (a stale
#         text file, a binary file with every byte value named .woff2, and a JSON file with non-ASCII text), and a stack that ci/stack.sh
#         starts from the copy and the tier always removes. It checks that every file of web/dist/ and the three extra files are
#         answered 200 with exactly their bytes, their type, the cache header (a year for a hashed name, else no-cache; at least one
#         name of web/dist/ is hashed) and nosniff; HEAD
#         (the same headers); a file that is not there (/ocudocket/x.js, a hashed name that no longer exists) answers 404 with an
#         empty body, no-store, nosniff and the three security headers; the deep paths (/ocudocket/, /ocudocket/a/b/c) answer index.html; a path that
#         tries to leave the folder (sent with --path-as-is, aimed at ocudocket/release/steps and the instance's iris.cpf, which
#         exist) answers 404 or 400 from the web server, 404 from the instance (the last segment holds a dot) or index.html, and
#         never a file of the instance; POST, PUT, DELETE and PATCH answer 405 with no body, and OPTIONS answers no body and no bundle (the platform
#         answers an anonymous OPTIONS with 401 before the dispatch class is asked); the address without its trailing slash answers
#         404; web/index.html is in /durable/iris/mgr/ocudocket/web/; 500 fetches of the bundle's files, 50 at a time, make no session that holds a
#         license unit (the active units, those not in Grace, are sampled with their holders: a new holder of type CSP or in Grace
#         fails the row, naming it, and a rise that no new holder explains fails it; the sampler's own session is named on the pass; it
#         prints lu_holders_after= with every holder's type, connects and grace seconds); every checked answer (a file, HEAD, a deep path, a refused method) carries
#         the Content-Security-Policy, X-Frame-Options: DENY and Referrer-Policy: no-referrer headers; /ocudocket/sign-in.json answers
#         {"demo":false}; and, after ci/stack.sh reload --from the tree itself, the three extra files are gone from the folder (which holds
#         the files of web/dist/ and sign-in.json, and nothing else), their paths answer 404 with an empty body, and sign-in.json answers
#         {"demo":false} again. Last, on the same stack, web/browser/kpi-tiles.spec.ts, then web/browser/next-expiring.spec.ts, then web/browser/task-check.spec.ts (after
#         a gallery build in the checkout), web/browser/guide.spec.ts and then web/browser/decision-list.spec.ts (on the same build) run in Chromium (OCD_SCREEN_STACK
#         names the stack): each passes only on exit code 0 with no skipped test. It prints screen_seconds=, lu_before=, lu_peak=, lu_after= and lu_samples=.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
  export OCD_STACK_ROOT="$scratch/stacks"
  mkdir -p "$OCD_STACK_ROOT"
  sname="screen$$"
  stree="$tree-screen"
  screen_cleanup() {
    bash "$stack" down --name "$sname" >/dev/null 2>&1
    [ -z "$stree" ] || rm -rf "$stree"
  }
  trap 'screen_cleanup; cleanup' EXIT
  user=sam
  pw=ocudocket
  [ -f "$tree/web/dist/index.html" ] || { echo "install-tier: $tree has no web/dist/index.html: build the tree with ci/release-tree.sh" >&2; exit 2; }

  # A copy of the tree with three more files in web/dist/: a stale text file, a binary file holding every byte value, and a JSON
  # file with non-ASCII text. The reload from the tree itself must remove all three.
  down_tree "$stree"
  rm -rf "$stree"
  cp -R "$tree" "$stree" && rm -f "$stree/.env"
  printf 'stale\n' > "$stree/web/dist/zz-stale.txt"
  python3 -I -c 'import sys; sys.stdout.buffer.write(bytes(range(256)) * 8)' > "$stree/web/dist/zz-binary.woff2"
  printf '{"name":"caf\xc3\xa9 \xe2\x82\xac"}\n' > "$stree/web/dist/zz-utf8.json"
  extras="zz-stale.txt zz-binary.woff2 zz-utf8.json"

  screen_t0=$SECONDS
  t0=$SECONDS
  up_out=$(bash "$stack" up --name "$sname" --from "$stree" 2>&1)
  up_rc=$?
  sdir=$(stack_field "$up_out" dir)
  sport=$(stack_field "$up_out" port)
  surl=$(stack_field "$up_out" url)
  if [ "$up_rc" -eq 0 ] && [ -d "$sdir" ] && [ -n "$sport" ] && [ -n "$surl" ]; then
    pass "screen stack: up from the tree copy with three extra files in web/dist/ ($((SECONDS - t0)) s)"
  else
    fail "screen stack: ci/stack.sh up exited $up_rc: $(printf '%s\n' "$up_out" | tail -n 8)"
    exit 1
  fi
  sbase="http://127.0.0.1:$sport"
  sscreen="$sbase/ocudocket"

  # Where the bundle lands: the manager directory's ocudocket/web/, on the volume.
  if in_tree "$sdir" test -f /durable/iris/mgr/ocudocket/web/index.html; then
    pass "lands: /durable/iris/mgr/ocudocket/web/index.html exists, on the durable volume"
  else
    fail "lands: /durable/iris/mgr/ocudocket/web/index.html does not exist"
  fi

  # Every file of the bundle, and the three extra files.
  count=0
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    count=$((count + 1))
    screen_file_check "file $rel" "$sscreen/$rel" "$stree/web/dist/$rel" "$rel"
  done <<EOT
$(cd "$stree/web/dist" && find . -type f | sed 's#^\./##' | LC_ALL=C sort)
EOT
  if [ "$count" -ge 4 ]; then pass "files: $count files of web/dist/ checked, the extra files among them"; else fail "files: only $count files in web/dist/"; fi
  hashed=$(cd "$stree/web/dist" && find . -type f | sed 's#^\./##' | grep -Ec -- '-[A-Z0-9]{8}\.[A-Za-z0-9]+$')
  if [ "$hashed" -ge 1 ]; then pass "files: $hashed of them carry the build's hash, so their answers above were cached for a year"; else fail "files: no file of web/dist/ carries the build's hash"; fi

  # sign-in.json: the installer's file stands beside the bundle's files, answered as JSON, not cached, with the three security headers.
  signin_json_check "sign-in.json" "$sscreen/sign-in.json"

  # HEAD (curl -I reads no body, and writes the headers it saw to the output file): the same headers as GET.
  code=$(screen_get "$sscreen/index.html" "$scratch/head.body" "$scratch/head.head" -I)
  if [ "$code" = 200 ] && [ "$(screen_header "$scratch/head.head" content-type)" = 'text/html; charset=utf-8' ] \
    && [ "$(screen_header "$scratch/head.head" cache-control)" = no-cache ] && [ "$(screen_header "$scratch/head.head" x-content-type-options)" = nosniff ] && screen_security_ok "$scratch/head.head"; then
    pass "HEAD: 200 with the headers of a GET, the three security headers among them"
  else
    fail "HEAD: status $code, headers: $(tr -d '\r' < "$scratch/head.head" | tr '\n' '|')"
  fi

  # A file that is not there (the last segment has a dot): 404, an empty body, not cached.
  for url_path in "/x.js" "/old-ABCDEFGH.js" "/a/b/missing.css"; do
    screen_missing_check "missing file $url_path" "$sscreen$url_path" --path-as-is
  done

  # Deep paths: index.html, as HTML, not cached.
  for url_path in "/" "/a/b/c" "/a.b/" "/%252e%252e/x"; do
    code=$(screen_get "$sscreen$url_path" "$scratch/deep.body" "$scratch/deep.head" --path-as-is)
    if [ "$code" = 200 ] && cmp -s "$scratch/deep.body" "$stree/web/dist/index.html" && [ "$(screen_header "$scratch/deep.head" content-type)" = 'text/html; charset=utf-8' ] \
      && [ "$(screen_header "$scratch/deep.head" cache-control)" = no-cache ] && screen_security_ok "$scratch/deep.head"; then
      pass "deep path $url_path: 200, index.html, text/html, no-cache, the three security headers"
    else
      fail "deep path $url_path: status $code, bytes $(cmp -s "$scratch/deep.body" "$stree/web/dist/index.html" && echo equal || echo DIFFER), type '$(screen_header "$scratch/deep.head" content-type)', cache '$(screen_header "$scratch/deep.head" cache-control)', security headers $(screen_security_ok "$scratch/deep.head" && echo ok || echo WRONG)"
    fi
  done

  # Paths that try to leave the folder, sent as they are: nothing outside the folder is ever answered. Each names a file that
  # exists one folder up, ocudocket/release/steps (an installer copy), or the instance's iris.cpf two folders above that, so an
  # escape would answer it. The web server resolves a dot-dot segment before the instance sees the call and answers 404 itself
  # (400 for a path that climbs above its root); a path that reaches the instance answers 404 when its last segment holds a dot,
  # else index.html.
  in_tree "$sdir" test -f /durable/iris/mgr/ocudocket/release/steps || fail "outside the folder: the probe target ocudocket/release/steps is not there"
  for url_path in "/../release/steps" "/%2e%2e/release/steps" "/a/../../release/steps" "/..%2frelease%2fsteps" "/a%2f..%2f..%2frelease%2fsteps" "/%252e%252e/release/steps" "/../../../iris.cpf"; do
    code=$(screen_get "$sscreen$url_path" "$scratch/trav.body" "$scratch/trav.head" --path-as-is)
    if { [ "$code" = 404 ] || [ "$code" = 400 ] || { [ "$code" = 200 ] && cmp -s "$scratch/trav.body" "$stree/web/dist/index.html" && screen_security_ok "$scratch/trav.head"; }; } && ! grep -aq '^\[ConfigFile\]\|^\[Startup\]' "$scratch/trav.body"; then
      pass "outside the folder $url_path: $code, nothing of the instance's files$([ "$code" = 200 ] && echo ', index.html with the three security headers')"
    else
      fail "outside the folder $url_path: status $code, $(wc -c < "$scratch/trav.body" | tr -d ' ') bytes, security headers $(screen_security_ok "$scratch/trav.head" && echo ok || echo WRONG)"
    fi
  done

  # Other methods: 405 with an empty body (the platform refuses an anonymous OPTIONS with 401 before the dispatch class is asked).
  for method in POST PUT DELETE PATCH; do
    code=$(screen_get "$sscreen/" "$scratch/m.body" "$scratch/m.head" -X "$method")
    if [ "$code" = 405 ] && [ ! -s "$scratch/m.body" ] && [ "$(screen_header "$scratch/m.head" allow)" = 'GET, HEAD' ] && screen_security_ok "$scratch/m.head"; then pass "$method: 405 with an empty body and the three security headers"; else fail "$method: status $code, body $(wc -c < "$scratch/m.body" | tr -d ' ') bytes, allow '$(screen_header "$scratch/m.head" allow)', security headers $(screen_security_ok "$scratch/m.head" && echo ok || echo WRONG)"; fi
  done
  code=$(screen_get "$sscreen/" "$scratch/m.body" "$scratch/m.head" -X OPTIONS)
  echo "options_status=$code"
  if { [ "$code" = 405 ] || [ "$code" = 401 ]; } && [ ! -s "$scratch/m.body" ]; then pass "OPTIONS: $code with an empty body, and no bundle"; else fail "OPTIONS: status $code, body $(wc -c < "$scratch/m.body" | tr -d ' ') bytes"; fi

  # No trailing slash: the platform's own 404.
  code=$(screen_get "$sscreen" "$scratch/ns.body" "$scratch/ns.head")
  if [ "$code" = 404 ]; then pass "no slash: /ocudocket answers 404"; else fail "no slash: /ocudocket answers $code"; fi

  # License units: 500 fetches of the bundle's files, 50 at a time, make no session that holds a license unit (lu_anon_verdict on the
  # active units and the holders new since the baseline sample).
  : > "$scratch/urls.txt"
  names=$(cd "$tree/web/dist" && find . -type f | sed 's#^\./##' | LC_ALL=C sort)
  n=0
  while [ "$n" -lt 500 ]; do
    for rel in $names; do
      printf '%s/%s\n' "$sscreen" "$rel" >> "$scratch/urls.txt"
      n=$((n + 1))
      [ "$n" -lt 500 ] || break
    done
  done
  # The sampler's positive control first (a portal page session of the account, seen as the baseline plus 1), then the baseline settles.
  lu_control_account "$sdir" || fail "license control: the control's account ocdcontrol could not be made"
  lu_control "$sdir" ocdcontrol "$lu_control_pw"
  lu_before=$(lu_settle "$sdir") || lu_before=""
  lu_before=$(lu_baseline "$sdir" "$lu_before" "$scratch/lu-base.txt")
  lu_peak=$lu_before
  : > "$scratch/lu-rise.txt"
  : > "$scratch/codes.txt"
  xargs -P 50 -n 1 curl -s -m 60 -o /dev/null -w '%{http_code}\n' < "$scratch/urls.txt" > "$scratch/codes.txt" &
  load_pid=$!
  samples=0
  while kill -0 "$load_pid" 2>/dev/null; do
    sample=$(lu_note "$sdir" "$scratch/lu-base.txt" "$scratch/lu-now.txt" "$scratch/lu-rise.txt")
    case $sample in '' | *[!0-9]*) ;; *)
      samples=$((samples + 1))
      [ "$sample" -le "$lu_peak" ] || lu_peak=$sample
      ;;
    esac
  done
  wait "$load_pid"
  ok200=$(grep -c '^200$' "$scratch/codes.txt")
  lu_after=$(lu_note "$sdir" "$scratch/lu-base.txt" "$scratch/lu-now.txt" "$scratch/lu-rise.txt")
  echo "lu_before=$lu_before"
  echo "lu_peak=$lu_peak"
  echo "lu_after=$lu_after"
  echo "lu_samples=$samples"
  echo "lu_holders_after=$(lu_details "$sdir")"
  if [ "$ok200" -ne 500 ] || [ "$samples" -lt 1 ]; then
    fail "license units: the load did not hold ($ok200 of 500 fetches answered 200, $samples samples taken while it ran)"
  else
    lu_anon_verdict "license units" "$lu_before" "$lu_peak" "$lu_after" "$scratch/lu-rise.txt" "500 fetches answered 200, 50 at a time, $samples samples"
  fi

  # Stale files: a reload from the tree itself, which holds none of the three, removes them, and their paths answer 404 with an
  # empty body.
  t0=$SECONDS
  reload_out=$(bash "$stack" reload --name "$sname" --from "$tree" 2>&1)
  reload_rc=$?
  reload_seconds=$((SECONDS - t0))
  if [ "$reload_rc" -eq 0 ] && wait_status "$surl" "$user" "$pw" 60; then
    pass "reload: from the tree itself ($reload_seconds s)"
    gone=1
    for rel in $extras; do
      [ "$(in_tree "$sdir" sh -c "test -e /durable/iris/mgr/ocudocket/web/$rel && echo present || echo absent")" = absent ] || gone=0
      screen_missing_check "stale: /ocudocket/$rel" "$sscreen/$rel"
    done
    if [ "$gone" -eq 1 ]; then pass "stale: the three extra files are gone from /durable/iris/mgr/ocudocket/web/"; else fail "stale: an extra file is still in /durable/iris/mgr/ocudocket/web/"; fi
    held=$(in_tree "$sdir" sh -c 'cd /durable/iris/mgr/ocudocket/web && find . -type f' | tr -d '\r' | sed 's#^\./##' | LC_ALL=C sort)
    wanted=$({ (cd "$tree/web/dist" && find . -type f | sed 's#^\./##'); echo sign-in.json; } | LC_ALL=C sort)
    if [ -n "$held" ] && [ "$held" = "$wanted" ]; then pass "stale: after the reload /durable/iris/mgr/ocudocket/web/ holds the files of web/dist/ and sign-in.json, and nothing else"; else fail "stale: the folder's files differ from web/dist/'s and sign-in.json"; fi
    signin_json_check "after the reload: sign-in.json" "$sscreen/sign-in.json"
    while IFS= read -r rel; do
      [ -n "$rel" ] || continue
      screen_file_check "after the reload: file $rel" "$sscreen/$rel" "$tree/web/dist/$rel" "$rel"
    done <<EOT
$(cd "$tree/web/dist" && find . -type f | sed 's#^\./##' | LC_ALL=C sort)
EOT
  else
    fail "reload: ci/stack.sh reload ended with $reload_rc: $(printf '%s\n' "$reload_out" | tail -n 6)"
  fi

  # The KPI tiles in Chromium on this stack (web/browser/kpi-tiles.spec.ts): it sets the step list, loads the test KPIs through
  # ci/stack.sh session and puts both back. It passes only on exit code 0 with the spec's tests run and none skipped.
  checkout_web="$(cd "$(dirname "$0")/.." && pwd)/web"
  if [ -x "$checkout_web/node_modules/.bin/playwright" ]; then
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/kpi-tiles.spec.ts) > "$scratch/playwright-kpi.raw" 2>&1; then
      kpi_rc=0
    else
      kpi_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/playwright-kpi.raw" > "$scratch/playwright-kpi.out"
    if [ "$kpi_rc" -eq 0 ] && grep -q 'kpi-tiles\.spec\.ts' "$scratch/playwright-kpi.out" && ! grep -qi 'skipped' "$scratch/playwright-kpi.out"; then
      pass "screen: kpi-tiles.spec.ts ran and passed on the stack: no KPI slot with step 1 off, the tiles equal GET /v1/kpis text for text and follow the span rule, the on-time tile has its Fixed words and six supplier rows, the definition opens and closes, contrast in light and dark, the progress line and the failure notice, and one more call when the state changes"
    else
      fail "screen: kpi-tiles.spec.ts did not run, was skipped or failed"
      tail -n 30 "$scratch/playwright-kpi.out"
    fi
    # Task check 2 on the production build the stack serves (web/browser/next-expiring.spec.ts): it sets the step list and puts it back,
    # and applies the loaded declarations and builds their cubes (KpiFixture.Declared), which stay on the stack.
    # It passes only on exit code 0 with the spec's tests run and none skipped.
    if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/next-expiring.spec.ts) > "$scratch/playwright-lots.raw" 2>&1; then
      lots_rc=0
    else
      lots_rc=1
    fi
    sed "s/$pw/(password)/g" "$scratch/playwright-lots.raw" > "$scratch/playwright-lots.out"
    if [ "$lots_rc" -eq 0 ] && grep -q 'next-expiring\.spec\.ts' "$scratch/playwright-lots.out" && ! grep -qi 'skipped' "$scratch/playwright-lots.out"; then
      pass "screen: next-expiring.spec.ts ran and passed on the stack: the way and step 6 show, the view's lines, the address and its copy, the box's look (sunken, line border, wrapping, the copy control beside it), the progress line within a second, the call's sentence and the check's row with its mark, the failure notice, the online demo's command in a box at least 7rem high, and the guide switched off"
    else
      fail "screen: next-expiring.spec.ts did not run, was skipped or failed"
      tail -n 30 "$scratch/playwright-lots.out"
    fi
    # The ways into the tasks and the task-check view on the same stack (web/browser/task-check.spec.ts): the spec serves the task
    # harness of the gallery build, which is built here in the checkout, and forwards the page's calls to the stack. It sets the step
    # list, loads the test KPIs and records an action, and puts the step list, the test KPIs, the flag of the action and the change
    # number back. It passes only on exit code 0 with the spec's tests run and none skipped.
    if (cd "$checkout_web" && node tools/generate.mjs && node_modules/.bin/ng build --configuration gallery) > "$scratch/gallery-build.out" 2>&1; then
      if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/task-check.spec.ts) > "$scratch/playwright-task.raw" 2>&1; then
        task_rc=0
      else
        task_rc=1
      fi
      sed "s/$pw/(password)/g" "$scratch/playwright-task.raw" > "$scratch/playwright-task.out"
      if [ "$task_rc" -eq 0 ] && grep -q 'task-check\.spec\.ts' "$scratch/playwright-task.out" && ! grep -qi 'skipped' "$scratch/playwright-task.out"; then
        pass "screen: task-check.spec.ts ran and passed on the stack: the sign-in form leads to the four tasks, a way opens the rows of GET /v1/kpis/task-checks text for text with each mark's words and tone, and an applied action turns the differing row to the changed mark in place after one more call"
      else
        fail "screen: task-check.spec.ts did not run, was skipped or failed"
        tail -n 30 "$scratch/playwright-task.out"
      fi
      # The guide on the same stack (web/browser/guide.spec.ts), on the same gallery build: the spec serves the guide harness, forwards
      # the page's calls to the stack, sets the step list, loads the test KPIs and puts both back. It passes only on exit code 0 with
      # the spec's tests run and none skipped.
      if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/guide.spec.ts) > "$scratch/playwright-guide.raw" 2>&1; then
        guide_rc=0
      else
        guide_rc=1
      fi
      sed "s/$pw/(password)/g" "$scratch/playwright-guide.raw" > "$scratch/playwright-guide.out"
      if [ "$guide_rc" -eq 0 ] && grep -q 'guide\.spec\.ts' "$scratch/playwright-guide.out" && ! grep -qi 'skipped' "$scratch/playwright-guide.out"; then
        pass "screen: guide.spec.ts ran and passed on the stack: the introduction line carries the as-of text of the status answer, each step reads done from the page's own task-check answers, the finish counts the matching checks from the served marks, and the header switch closes an open check and gives the home view"
      else
        fail "screen: guide.spec.ts did not run, was skipped or failed"
        tail -n 30 "$scratch/playwright-guide.out"
      fi
      # The decision list on the same stack (web/browser/decision-list.spec.ts), on the same gallery build: the spec serves the decisions
      # harness, forwards the page's calls to the stack with the decisions feature added to the status, answers the list from the
      # contract's example, the opened decision from its getDecision examples, and the To do and watch strip and a job's rows from the
      # strip contract's examples, and changes nothing on the stack. It passes only on exit
      # code 0 with the spec's tests run and none skipped.
      if (cd "$checkout_web" && OCD_SCREEN_STACK="$sname" OCD_SCREEN_URL="$sbase/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/decision-list.spec.ts) > "$scratch/playwright-decisions.raw" 2>&1; then
        decisions_rc=0
      else
        decisions_rc=1
      fi
      sed "s/$pw/(password)/g" "$scratch/playwright-decisions.raw" > "$scratch/playwright-decisions.out"
      if [ "$decisions_rc" -eq 0 ] && grep -q 'decision-list\.spec\.ts' "$scratch/playwright-decisions.out" && ! grep -qi 'skipped' "$scratch/playwright-decisions.out"; then
        pass "screen: decision-list.spec.ts ran and passed on the stack: the must-ship list from the contract's example shows the count, Today with its line and This week in served order, the as-of date, the count and the whole first row are in the 1024 by 768 window with no banner and with banner 2, every text has its contrast in light and dark, and a row is a native button of at least 44 px that opens its decision, which shows its title with the focus, its options from the contract's getDecision example, and every text and target with its contrast and its 44 px, and its rows link opens the contract's rows in place (the served hide words, the table with its total first, the contrast of its texts and the 44 px of the link) and closes again, and the To do and watch strip stands under the list with its job, list and warning rows from the contract's example, \"See the lots\" opens the job's rows once, and every text has its contrast and the link and Confirm their 44 px, and Confirm opens the step with the job's words (Go back sends nothing) and agreeing sends the contract's request once and shows the notice in the row with the confirmed pill, and Approve opens the large-amount step (Go back sends nothing) and agreeing sends the contract's request once and shows the notice above the count with the Changed pill"
      else
        fail "screen: decision-list.spec.ts did not run, was skipped or failed"
        tail -n 30 "$scratch/playwright-decisions.out"
      fi
    else
      fail "screen: the gallery build for task-check.spec.ts, guide.spec.ts and decision-list.spec.ts failed"
      sed "s/$pw/(password)/g" "$scratch/gallery-build.out" | tail -n 20
    fi
  else
    fail "screen: web/node_modules/.bin/playwright is missing in the checkout: run npm ci in web/ and npx playwright install chromium"
  fi

  screen_seconds=$((SECONDS - screen_t0))
  bash "$stack" down --name "$sname" >/dev/null 2>&1
  left=$(bash "$stack" ls 2>/dev/null | awk -v n="-$sname" 'index($1, n)' | wc -l | tr -d ' ')
  if [ "$left" = 0 ] && [ ! -e "$sdir" ]; then pass "down: the screen stack is removed"; else fail "down: the screen stack is still there ($left projects)"; fi
  echo "screen_seconds=$screen_seconds"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo "### Screen tier"
      echo ""
      echo "- screen_seconds=$screen_seconds"
      echo "- lu_before=$lu_before lu_peak=$lu_peak lu_after=$lu_after"
    } >> "$GITHUB_STEP_SUMMARY"
  fi
  if [ "$fails" -ne 0 ]; then
    echo "install-tier: $fails check(s) failed"
    exit 1
  fi
  echo "install-tier: all checks passed"
  exit 0
