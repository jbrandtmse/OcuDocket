#!/usr/bin/env bash
# Tier 1, no instance: the screen's own checks in web/. Installs the packages with `npm ci --ignore-scripts` when web/node_modules is
# missing or older than the lockfile, then runs the license check, the lint, the unit and component tests and the generators'
# --check, and pins on copies of web/ that the lint and the license check each fail on their planted mutants (a fetch call, a
# literal text node, a GPL-3.0 package, a build-only exception the lockfile does not mark dev, a ^ version) and that a test-only
# area (area.ts, routes.ts, guide.ts in a new folder) is found and built with no shared file edited (every tracked file of web/
# unchanged in the copy), while a template that shows a string the catalog does not hold fails the build and an area route with a
# parameter other than :uid fails the component test, which names it, as does a guide file with no event (the guide-file check names its
# folder and field) while the well formed file passes it; that the production build writes web/dist/3rdpartylicenses.txt, which
# ci/release-check.sh accepts and which it refuses once the file names a build-only package; and that dropping lru-cache from the named
# exceptions fails the license check naming it. The look: the lint fails on a planted hex color and on a planted brand-navy reference;
# the production build holds exactly the three font files beside their two OFL texts (byte-equal to the mockups' copies), the five
# brand files and favicon.ico, and no web app manifest; and, with a consumer that draws all eight icons (the test-only area's slot; the
# bundle of the screen itself draws loader-circle, check and triangle-alert through the sign-in), the test-area build's JS holds the
# paths of the eight Lucide icons and not that of another (bell), and 3rdpartylicenses.txt names lucide.
# The shared components: `npm run gallery` builds the test-only gallery into web/dist-gallery/ and checks every component in
# Chromium, in light and dark, on a server it starts on a free port (a missing Chromium is a FAIL, not a skip), and the
# production build of the test-area copy holds no ocu-gallery and no gallery route. The app frame: the same gallery run checks the real
# root component on a test area (the frame harness, address ?frame) and the KPI tiles on the KPI area (the KPI harness, address ?kpi) in
# Chromium, light and dark, with the API stubbed, and the production build of the test-area copy holds no ocu-frame-harness or
# ocu-kpi-harness component and no harness test area.
# The tests by name: `npm test` runs Vitest with its verbose reporter, and `npm test` and `npm run gallery` print, when they pass, every
# test line they wrote (the terminal's color codes removed: Vitest's, node --test's and Playwright's), then one PASS or FAIL line for each of
# the three suites, which passes only when the number of test lines equals the count that the suite prints itself (Vitest's `Tests <n>
# passed`, node --test's `pass <n>`, Playwright's `<n> passed`: each the passed tests), so that a reporter that stops naming its
# tests is a FAIL.
# Needs Node 26, npm, git and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-web.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

web=$root/web
cd "$web" || exit 1

if [ ! -d node_modules ] || [ ! -f node_modules/.package-lock.json ] || [ package-lock.json -nt node_modules/.package-lock.json ]; then
  if npm ci --ignore-scripts --no-audit --no-fund >"$tmp/ci.log" 2>&1; then pass "npm ci --ignore-scripts installs the pinned packages"; else
    fail "npm ci --ignore-scripts: $(tail -n 5 "$tmp/ci.log" | tr '\n' ' ')"
    exit 1
  fi
fi

# step <name> <command...>: the command runs in web/, quietly; its output is shown only when it fails (suite_report prints the test
# lines of a pass). step_ok is 1 after a pass.
step_ok=0
step() {
  local name=$1
  shift
  if "$@" >"$tmp/step.log" 2>&1; then
    step_ok=1
    pass "$name"
  else
    step_ok=0
    fail "$name"
    tail -n 25 "$tmp/step.log"
  fi
}

# The marks of the three reporters, as bytes (no non-ASCII character in this file): Vitest's check and cross, node --test's check and
# cross, Playwright's check and cross, and node --test's info mark.
vitest_pass=$(printf '\342\234\223')
vitest_fail=$(printf '\303\227')
node_pass=$(printf '\342\234\224')
node_fail=$(printf '\342\234\226')
play_fail=$(printf '\342\234\230')
node_info=$(printf '\342\204\271')

# suite_report <suite> <test line pattern> <sed that prints the suite's own count>: after a passing step, prints the step log's test
# lines (the terminal's color and cursor codes removed), then one PASS when their number equals the suite's own count and one FAIL
# when it does not (or the suite printed no count).
suite_report() {
  local suite=$1 lines=$2 counted=$3 got want
  [ "$step_ok" = 1 ] || return 0
  sed "s/$(printf '\033')\[[0-9;?]*[A-Za-z]//g" "$tmp/step.log" > "$tmp/plain.log"
  grep -E "$lines" "$tmp/plain.log" | grep -v 'Building\.\.\.' > "$tmp/suite-lines.log"
  cat "$tmp/suite-lines.log"
  got=$(wc -l < "$tmp/suite-lines.log" | tr -d ' ')
  want=$(sed -n "$counted" "$tmp/plain.log" | tail -n 1)
  if [ -n "$want" ] && [ "$got" = "$want" ]; then pass "$suite named $got tests, its own count"; else fail "$suite named $got tests, and its own count is ${want:-missing}"; fi
}
step "npm run licenses: the lockfile holds the license rule and every dependency is pinned" npm run licenses
step "npm run lint: no network call outside the generated client, no literal text in a template" npm run lint
step "npm test: the component tests and the generators' tests" npm test
suite_report "Vitest" "^ +($vitest_pass|$vitest_fail) " 's/^ *Tests  *\([0-9][0-9]*\) passed.*$/\1/p'
suite_report "node --test" "^ *($node_pass|$node_fail) " "s/^$node_info pass \\([0-9][0-9]*\\)\$/\\1/p"
step "npm run gallery: the shared components in every state and the app frame on its harness, in Chromium, light and dark, with no instance" npm run gallery
suite_report "the gallery (Playwright)" "^ +($vitest_pass|$play_fail) +[0-9]+ \\[chromium\\] " 's/^ *\([0-9][0-9]*\) passed.*$/\1/p'
step "a second run of the generators writes the same files: node tools/generate.mjs --check (drift itself: generators.test.mjs)" node tools/generate.mjs --check

# A copy of web/ without what is built or installed, inside a temporary repository root that holds the notices file.
copy_web() {
  mkdir -p "$1/web"
  tar -C "$web" --exclude=node_modules --exclude=dist --exclude=dist-gallery --exclude=.angular --exclude=src/generated --exclude=test-results --exclude=playwright-report -cf - . | tar -C "$1/web" -xf -
  cp "$root/THIRD-PARTY-NOTICES.md" "$1/"
}

# mutant <name> <tool> <expected text> <python edit of the copy>: the tool must exit 1 and say the text.
n=0
mutant() {
  local name=$1 tool=$2 expect=$3 edit=$4 dir out
  n=$((n + 1))
  dir=$tmp/mutant-$n
  copy_web "$dir"
  (cd "$dir/web" && python3 -c "$edit") >/dev/null 2>&1
  out=$(cd "$dir/web" && OCD_ROOT="$dir" node "tools/$tool.mjs" 2>&1)
  if [ $? -eq 1 ] && printf '%s' "$out" | grep -qF -- "$expect"; then pass "$name: $tool exits 1 with '$expect'"; else fail "$name: $tool did not exit 1 with '$expect': $out"; fi
}

planted='
import pathlib
p = pathlib.Path("src/app/shell/planted.%s")
p.write_text(%s)
'
mutant "a planted fetch call" lint-screen "src/app/shell/planted.ts:2:" "$(printf "$planted" ts "'// planted\\nconst x = fetch(\"/x\");\\n'")"
mutant "a planted text node" lint-screen "src/app/shell/planted.html:1:" "$(printf "$planted" html "'<p>Hello</p>\\n'")"
mutant "a planted literal title" lint-screen "src/app/shell/planted.html:1:" "$(printf "$planted" html "'<span title=\"Close\"></span>\\n'")"
mutant "a planted hex color in a stylesheet" lint-screen "src/app/shell/planted.css:1:" "$(printf "$planted" css "'a { color: #1B696A; }\\n'")"
mutant "a planted brand-navy reference" lint-screen "src/app/shell/planted.css:1:" "$(printf "$planted" css "'a { color: var(--colors-brand-navy); }\\n'")"
lock_edit='
import json
lock = json.load(open("package-lock.json"))
%s
json.dump(lock, open("package-lock.json", "w"))
'
mutant "a GPL-3.0 package in the lockfile" licenses "tslib@2.9.1 (GPL-3.0)" "$(printf "$lock_edit" "lock[\"packages\"][\"node_modules/tslib\"][\"license\"] = \"GPL-3.0\"")"
mutant "caniuse-lite not marked dev" licenses "does not mark it dev" "$(printf "$lock_edit" "del lock[\"packages\"][\"node_modules/caniuse-lite\"][\"dev\"]")"
mutant "lru-cache dropped from the named exceptions" licenses "lru-cache@11.5.4 (BlueOak-1.0.0) is under a license outside the allowed ones and is not a named exception" '
import json
e = json.load(open("license-exceptions.json"))
del e["packages"]["lru-cache"]
json.dump(e, open("license-exceptions.json", "w"))
'
mutant "a ^ version in package.json" licenses 'rxjs is "^7.8.2"' '
import json
m = json.load(open("package.json"))
m["dependencies"]["rxjs"] = "^7.8.2"
json.dump(m, open("package.json", "w"))
'

# The test-only area: a new folder with area.ts, routes.ts and guide.ts is found by the generated lists and built, and no shared
# file is edited.
area_root=$tmp/area
copy_web "$area_root"
ln -s "$web/node_modules" "$area_root/web/node_modules"
# The component tests read the EXPERIENCE file beside web/; the copy links the repository's, so that its npm test fails only on
# what a case below plants.
ln -s "$root/_bmad-output" "$area_root/_bmad-output"
# shared_files: a checksum line for each file of the copy that the repository tracks under web/.
shared_files() {
  git -C "$root" ls-files web | while IFS= read -r tracked; do (cd "$area_root" && cksum "$tracked"); done
}
shared_before=$(shared_files)
zz=$area_root/web/src/app/zz-test-area
mkdir -p "$zz"
cat > "$zz/area.ts" <<'TS'
import type { AreaInfo } from '../shell/area';

export const area: AreaInfo = {
  feature: 'zz',
  slot: { order: 99, component: () => import('./zz-slot.component').then((m) => m.ZzSlotComponent) },
  entry: { order: 99, label: 'shell.failure.try-again', opens: { route: 'zz/entry' } },
};
TS
cat > "$zz/routes.ts" <<'TS'
import type { Routes } from '@angular/router';

export const routes: Routes = [{ path: 'zz/:uid', loadComponent: () => import('./zz.component').then((m) => m.ZzComponent) }];
TS
# A well formed guide file (the guide-file check passes on it); the guide-file case before the route rule below plants a malformed one.
zz_guide_ok() {
  cat > "$zz/guide.ts" <<'TS'
import type { GuideFile } from '../guide/steps';

export const guide: GuideFile = {
  id: 'zz-guide-step',
  number: 5,
  label: 'shell.failure.try-again',
  next: 'shell.failure.try-again',
  event: 'zz-guide-done',
};
TS
}
zz_guide_ok
cat > "$zz/zz.component.ts" <<'TS'
import { Component } from '@angular/core';

import { TextPipe } from '../shell/text.pipe';

@Component({ selector: 'ocu-zz-test', imports: [TextPipe], templateUrl: './zz.component.html' })
export class ZzComponent {}
TS
printf "<p>{{ 'shell.failure.try-again' | ocuText }}</p>\n" > "$zz/zz.component.html"
cat > "$zz/zz-slot.component.ts" <<'TS'
import { Component } from '@angular/core';

import { IconComponent } from '../shell/icon.component';

@Component({ selector: 'ocu-zz-slot', imports: [IconComponent], templateUrl: './zz-slot.component.html' })
export class ZzSlotComponent {}
TS
cat > "$zz/zz-slot.component.html" <<'HTML'
<ocu-icon name="clock" />
<ocu-icon name="check" />
<ocu-icon name="triangle-alert" />
<ocu-icon name="loader-circle" />
<ocu-icon name="info" />
<ocu-icon name="chevron-right" />
<ocu-icon name="chevron-left" />
<ocu-icon name="external-link" />
HTML
if (cd "$area_root/web" && OCD_ROOT="$root" npm run build >"$tmp/area-build.log" 2>&1); then
  areas=$area_root/web/src/generated/areas.ts
  # The generator numbers the areas in folder order, so the test area's number comes from its own import line.
  zn=$(sed -n "s|^import { area as area\([0-9][0-9]*\) } from '../app/zz-test-area/area';\$|\1|p" "$areas")
  if [ -n "$zn" ] && grep -qF "'../app/zz-test-area/routes'" "$areas" && grep -qF "...routesOf(area$zn, routes$zn)," "$areas" && grep -qF "...slotsOf('zz-test-area', area$zn)," "$areas" \
    && grep -qF "...entriesOf('zz-test-area', area$zn)," "$areas" \
    && grep -qF "'../app/zz-test-area/guide'" "$areas" && grep -qF "guideOf('zz-test-area', area$zn, guide$zn)," "$areas"; then
    pass "the test-only area's route, slot, view entry and guide step are in areas.ts"
  else
    fail "the test-only area is not in areas.ts: $(cat "$areas")"
  fi
  if grep -lF 'zz/:uid' "$area_root"/web/dist/*.js >/dev/null 2>&1 && grep -lF 'ocu-zz-test' "$area_root"/web/dist/*.js >/dev/null 2>&1 && grep -lF 'ocu-zz-slot' "$area_root"/web/dist/*.js >/dev/null 2>&1; then
    pass "the test-only area's route path, its route's component and its slot's own component are in the built JS"
  else
    fail "the built JS does not hold the test-only area's route path, route component and slot component"
  fi
  if [ -f "$area_root/web/dist/index.html" ] && grep -q '^Package: @angular/core$' "$area_root/web/dist/3rdpartylicenses.txt" 2>/dev/null && ! grep -qE '^Package: (caniuse-lite|lightningcss|lru-cache)' "$area_root/web/dist/3rdpartylicenses.txt"; then
    pass "the production build writes web/dist/index.html and 3rdpartylicenses.txt, which names the bundled packages and no build-only one"
  else
    fail "the production build left no web/dist/index.html or no usable 3rdpartylicenses.txt"
  fi
  dist=$area_root/web/dist
  if grep -rliE 'ocu-gallery|gallery' "$dist" --include='*.js' --include='*.html' >/dev/null 2>&1; then
    fail "the production build holds the test-only gallery: $(grep -rliE 'ocu-gallery|gallery' "$dist" --include='*.js' --include='*.html' | tr '\n' ' ')"
  elif [ -f "$area_root/web/src/app/shell/gallery/main.ts" ] && [ -f "$dist/index.html" ]; then
    pass "Gallery stays out: the production build's JS and index hold no ocu-gallery and no gallery route, with the gallery in the source tree"
  else
    fail "Gallery stays out: the copy holds no gallery source or no production build to check"
  fi
  # The harnesses are part of the gallery build: the components and the test area (route, slot, feature) of the frame harness, and the
  # components of the KPI harness with its test KPI id, the task harness's and the guide harness's components and test views, and the
  # decisions harness's test steps, never reach the production build.
  if grep -rliE 'ocu-frame-harness|harness-view|harness-tall|ocu-kpi-harness|OcuZzClock|ocu-task-harness|ocu-zz-task-view|ocu-guide-harness|ocu-zz-guide-view|zz-guide["/]|zz-decisions' "$dist" --include='*.js' --include='*.html' >/dev/null 2>&1; then
    fail "the production build holds a test-only harness: $(grep -rliE 'ocu-frame-harness|harness-view|harness-tall|ocu-kpi-harness|OcuZzClock|ocu-task-harness|ocu-zz-task-view|ocu-guide-harness|ocu-zz-guide-view|zz-guide["/]|zz-decisions' "$dist" --include='*.js' --include='*.html' | tr '\n' ' ')"
  elif [ -f "$area_root/web/src/app/shell/gallery/frame/frame-harness.ts" ] && [ -f "$area_root/web/src/app/kpi/gallery/kpi-harness.ts" ] && [ -f "$area_root/web/src/app/task-check/gallery/task-harness.ts" ] && [ -f "$area_root/web/src/app/guide/gallery/guide-harness.ts" ] && [ -f "$area_root/web/src/app/decisions/gallery/decisions-harness.ts" ] && [ -f "$dist/index.html" ]; then
    pass "Harness stays out: the production build's JS and index hold no ocu-frame-harness, ocu-kpi-harness, ocu-task-harness or ocu-guide-harness component, no test view of the guide harness, no test step of the decisions harness and no harness test area, with the harnesses in the source tree"
  else
    fail "Harness stays out: the copy holds no harness source or no production build to check"
  fi
  # Fonts: exactly the three files of the mockups, unchanged, beside their two license texts; no other font file in the bundle.
  mockup_fonts=$root/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/mockups/fonts
  font_files=$(cd "$dist" && find . -type f \( -iname '*.woff2' -o -iname '*.woff' -o -iname '*.ttf' -o -iname '*.otf' \) | sort | tr '\n' ' ')
  if [ "$font_files" = "./fonts/Inter-Regular.woff2 ./fonts/Inter-SemiBold.woff2 ./fonts/Montserrat-Bold.woff2 " ] \
    && [ "$(ls "$dist/fonts" | tr '\n' ' ')" = "Inter-Regular.woff2 Inter-SemiBold.woff2 Montserrat-Bold.woff2 OFL-Inter.txt OFL-Montserrat.txt " ] \
    && cmp -s "$dist/fonts/Inter-Regular.woff2" "$mockup_fonts/Inter-Regular.woff2" && cmp -s "$dist/fonts/Inter-SemiBold.woff2" "$mockup_fonts/Inter-SemiBold.woff2" \
    && cmp -s "$dist/fonts/Montserrat-Bold.woff2" "$mockup_fonts/Montserrat-Bold.woff2"; then
    pass "the production build holds exactly the three font files, byte-equal to the mockups' copies, beside OFL-Inter.txt and OFL-Montserrat.txt"
  else
    fail "the production build's font files are not exactly the three of the mockups with their two OFL texts: $font_files"
  fi
  brand_missing=
  for brand_file in OcuDocket-Mark-light.png OcuDocket-Mark-dark.png apple-touch-icon.png favicon-32.png favicon-16.png favicon.ico; do
    [ -s "$dist/$brand_file" ] || brand_missing="$brand_missing $brand_file"
  done
  if [ -z "$brand_missing" ] && [ ! -e "$dist/manifest.webmanifest" ] && ! ls "$dist"/*.webmanifest >/dev/null 2>&1 && ! grep -qiE 'rel=.?manifest' "$dist/index.html"; then
    pass "the production build holds the two marks, the touch icon and the three favicon files, and no web app manifest"
  else
    fail "the production build lacks a brand file ($brand_missing) or holds a web app manifest"
  fi
  # Icons: the first path of each of the eight icons is in the built JS (the slot draws them all), and a ninth icon's is not.
  probe=$(cd "$web" && node --input-type=module -e "
import { Clock, Check, TriangleAlert, LoaderCircle, Info, ChevronRight, ChevronLeft, ExternalLink, Bell } from 'lucide';
const path = (icon) => icon.find(([tag]) => tag === 'path')[1].d;
for (const icon of [Clock, Check, TriangleAlert, LoaderCircle, Info, ChevronRight, ChevronLeft, ExternalLink]) console.log('IN ' + path(icon));
console.log('OUT ' + path(Bell));
" 2>&1)
  missing=
  inside=0
  while IFS= read -r line; do
    case $line in
      "IN "*)
        inside=$((inside + 1))
        grep -qF -- "${line#IN }" "$dist"/*.js || missing="$missing [${line#IN }]"
        ;;
      "OUT "*)
        if grep -qF -- "${line#OUT }" "$dist"/*.js; then missing="$missing bell-in-bundle"; fi
        ;;
    esac
  done <<EOT
$probe
EOT
  if [ "$inside" -eq 8 ] && [ -z "$missing" ]; then
    pass "the test-area build's JS holds the paths of the eight Lucide icons and not the path of bell"
  else
    fail "icons in the test-area bundle: $inside paths probed, problems:$missing ($probe)"
  fi
  if grep -q '^Package: lucide$' "$dist/3rdpartylicenses.txt"; then pass "3rdpartylicenses.txt names lucide once the screen bundles an icon"; else fail "3rdpartylicenses.txt does not name lucide"; fi
else
  fail "the app with the test-only area does not build: $(tail -n 15 "$tmp/area-build.log")"
fi
shared_files_after=$(shared_files)
# The release check on what the production build really wrote: the bundle passes it, and the same file in the build's own format
# fails it when it names one of the three build-only packages.
rel_tree=$tmp/release-tree
mkdir -p "$rel_tree/web" "$rel_tree/docs/images" "$rel_tree/contract"
# The contract's real bundle: ci/release-check.sh refuses a tree without contract/ocudocket-api.json.
if ! bundle_out=$(python3 "$root/ci/contract.py" bundle "$rel_tree/contract/ocudocket-api.json" 2>&1); then fail "ci/contract.py bundle does not write the release tree's contract: $bundle_out"; fi
# The README's three screenshots as minimal PNG files made here: ci/release-check.sh refuses a tree without them.
for image in decision-list decision-options decision-log; do
  printf '\211PNG\r\n\032\n\000\000\000\rIHDR\000\000\000\001\000\000\000\001\010\006\000\000\000\037\025\304\211' > "$rel_tree/docs/images/$image.png"
done
if [ -d "$area_root/web/dist" ] && cp -R "$area_root/web/dist" "$rel_tree/web/dist"; then
  if out=$(bash "$root/ci/release-check.sh" "$rel_tree" 2>&1); then pass "the production build's bundle passes ci/release-check.sh"; else fail "the production build's bundle fails ci/release-check.sh: $out"; fi
  for build_only in caniuse-lite lightningcss-linux-x64-gnu lru-cache; do
    printf '%s\nPackage: %s\nLicense: "MPL-2.0"\n\nSome license text.\n' '--------------------------------------------------------------------------------' "$build_only" >> "$rel_tree/web/dist/3rdpartylicenses.txt"
  done
  out=$(bash "$root/ci/release-check.sh" "$rel_tree" 2>&1)
  rc=$?
  named=0
  for build_only in caniuse-lite lightningcss-linux-x64-gnu lru-cache; do
    if printf '%s\n' "$out" | grep -qF "names a build-only package: Package: $build_only"; then named=$((named + 1)); fi
  done
  if [ "$rc" -eq 1 ] && [ "$named" -eq 3 ] && [ "$(printf '%s\n' "$out" | grep -c '^FAIL')" -eq 3 ]; then
    pass "the build's own 3rdpartylicenses.txt format, naming caniuse-lite, lightningcss-linux-x64-gnu and lru-cache, fails ci/release-check.sh with one FAIL each"
  else
    fail "ci/release-check.sh on the build's license file with three build-only packages: rc $rc: $out"
  fi
else
  fail "no production build output to run ci/release-check.sh on"
fi
# No shared file edited: after the generators and the build ran in the copy, every tracked file of web/ in it is as it was
# copied, before the test-only area was added.
edited=$(printf '%s\n' "$shared_files_after" | grep -vxF -f <(printf '%s\n' "$shared_before") | awk '{print $3}' | tr '\n' ' ')
if [ "$(printf '%s\n' "$shared_before" | wc -l)" -gt 10 ] && [ -z "$edited" ]; then pass "no shared file edited: every tracked file of web/ is unchanged in the copy that holds the test-only area"; else fail "shared files changed in the copy: $edited"; fi
printf "<p>{{ 'zz.missing' | ocuText }}</p>\n" > "$zz/zz.component.html"
if (cd "$area_root/web" && OCD_ROOT="$root" npm run build >"$tmp/area-bad.log" 2>&1); then fail "a template that shows a string the catalog does not hold still builds"; else pass "a template that shows a string the catalog does not hold fails the build"; fi

printf "<p>{{ 'shell.failure.try-again' | ocuText }}</p>\n" > "$zz/zz.component.html"

# The guide-file check on a real guide file: a step with no event is not well formed, so `npm test` (the generators, then the
# component tests) fails and names the folder and the field; with the well formed file back and the generators run again, the
# check passes.
cat > "$zz/guide.ts" <<'TS'
import type { GuideFile } from '../guide/steps';

export const guide = {
  id: 'zz-guide-step',
  number: 5,
  label: 'shell.failure.try-again',
  next: 'shell.failure.try-again',
  opens: '/zz/x',
  task: 1,
} as unknown as GuideFile;
TS
if (cd "$area_root/web" && OCD_ROOT="$root" npm test >"$tmp/area-guide.log" 2>&1); then
  fail "a guide file with no event passes the component tests"
elif grep -qF 'web/src/app/zz-test-area/guide.ts: event' "$tmp/area-guide.log"; then
  pass "a guide file with no event fails the guide-file check, which names web/src/app/zz-test-area/guide.ts: event"
else
  fail "the component tests failed without naming the guide file and field: $(tail -n 15 "$tmp/area-guide.log")"
fi
zz_guide_ok
if (cd "$area_root/web" && OCD_ROOT="$root" npm run generate >"$tmp/area-guide-gen.log" 2>&1 && OCD_ROOT="$root" npx ng test --watch=false --include src/app/guide/guide-files.spec.ts >"$tmp/area-guide-ok.log" 2>&1); then
  pass "with a well formed guide file the guide-file check passes"
else
  fail "the guide-file check fails on a well formed guide file: $(tail -n 15 "$tmp/area-guide-gen.log" "$tmp/area-guide-ok.log" 2>&1)"
fi

# The route-parameter rule on a real generated list: an area route with a parameter other than :uid fails the component test,
# which names it.
cat > "$zz/routes.ts" <<'TS'
import type { Routes } from '@angular/router';

export const routes: Routes = [
  { path: 'zz/:uid', loadComponent: () => import('./zz.component').then((m) => m.ZzComponent) },
  { path: 'zz/:id/edit', loadComponent: () => import('./zz.component').then((m) => m.ZzComponent) },
];
TS
if (cd "$area_root/web" && OCD_ROOT="$root" npm test >"$tmp/area-route.log" 2>&1); then
  fail "an area route zz/:id/edit passes the component tests"
elif grep -qF 'zz/:id/edit' "$tmp/area-route.log"; then
  pass "an area route zz/:id/edit fails the component test over areaRoutes, which names it"
else
  fail "the component tests failed without naming zz/:id/edit: $(tail -n 15 "$tmp/area-route.log")"
fi

[ "$fails" -eq 0 ]
