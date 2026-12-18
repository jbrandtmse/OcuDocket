---
title: 'Story 1.6: The shared components the shell owns'
type: 'feature'
created: '2026-12-01'
status: 'done'
baseline_revision: 'f101c7dd94726cdf1881435285a2dba9c17e78c3'
baseline_commit: 'f101c7dd94726cdf1881435285a2dba9c17e78c3'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Every later screen area needs the same status pill, buttons, links, progress line, notices, banner, empty-state line, clock-time field and in-place content, with the same words and states. None exists yet, so each area would build its own. `ocu-icon` (Story 1.5) also has no consumer, so the rendered sizes of its size classes are pinned by nothing (DW-38).

**Approach:** Build each shared component once in `web/src/app/shell/`, hand-made from the generated tokens and type classes. Every word comes from the generated strings or the caller's content. Pin the words, structure and behavior with Vitest component tests, extend the screen lint with the "never" rules that can be read from source, and render every component in every state in a test-only gallery. A Chromium spec checks that gallery in light and dark, with no instance; this is where `ocu-icon`'s rendered sizes are pinned.

## Boundaries & Constraints

**Always:**
- Selectors and names: `ocu-status-pill`, `ocu-button-primary`, `ocu-button-secondary`, `ocu-button-pair`, `ocu-figure-link`, `ocu-back-link`, `ocu-progress-line`, `ocu-result-notice`, `ocu-failure-notice`, `ocu-banner`, `ocu-empty-state`, `ocu-clock-time`, `ocu-in-place`. All are standalone, `OnPush` and in `web/src/app/shell/`, with an `.html` template and a `.css` stylesheet (the lint forbids inline `template:` and `styles:`).
- Every size, color, radius and type comes from DESIGN's front matter entries (`status-pill*`, `button-primary*`, `button-secondary*`, `figure-link`, `back-link`, `progress-line`, `result-notice*`, `banner*`), read through the generated `--color-*`, `--spacing-*`, `--rounded-*` and `type-*` classes and properties. A height is a `min-height`. The one value with no token, the underline offset of 3 px, is the literal `0.1875rem`.
- Words: a fixed word the component owns comes from the `Shell` catalog through `ocuText`. A word the caller chooses is either a `StringKey` input (progress words, the figure-link's two words, the back-link's words, the clock-time label, the unavailable reason) or projected content (a pill's word, a button's label, the sentences and lead word of notices and banners, the empty-state sentence). So the existing lint and `strictTemplates` keep literal text out of every caller.
- Native controls only: a button is a `<button>`, and a link that navigates is an `<a>`. A control that opens content in place is a `<button>` with `aria-expanded` and `aria-controls`, drawn in the link style. Each takes the global focus ring.
- The link style is one global rule in `base.css`, for `a` and `.link`: `action-ink`, `body-strong` weight, a solid underline at `0.1875rem`. Nothing else is underlined. The class `.link-standalone` gives a standalone link its touch target of at least `touch-min`.
- Long text wraps. Nothing on the screen has `text-overflow: ellipsis`, `line-clamp`, or `overflow` set to `auto` or `scroll`. Hover changes only `background-color` and `border-color` (the existing lint). No template or class listens for hover or a gesture: mouseenter, mouseover, mouseleave, mouseout, dblclick, touch events, contextmenu, drag events, wheel, pointerenter or pointerover.
- `src/app/shell/clock-time.ts` is the only source that formats a date or a time. It uses `Intl.DateTimeFormat('en-US')` and joins `formatToParts` itself, so the form is always "Wednesday, November 25, 2026, 5:00 AM EST" (ICU's joined string puts " at " between the date and the time).
- The gallery (`src/app/shell/gallery/`) is test-only. It is built by its own Angular build configuration and never imported by `main.ts`, so the production bundle holds none of it.
- US spelling. Non-ASCII in catalog JSON and source is written as an escape (`…`).

**Never:**
- No component kit, no new npm dependency, no `innerHTML`, no timer in `result-notice`, `failure-notice` or `banner` (only `progress-line` holds one, for its one change of words).
- No `role="banner"` (that role is the page header's landmark), no `<progress>` element, no `role="progressbar"`, no `aria-valuenow`, no percentage text.
- No sign-in, header, banner slot, view or frame behavior. Those are Stories 1.7 and 1.8. This story places no shared component on the served screen.
- No edit to the generators, `release/steps`, the root `README.md`, `logo/`, `irislib/` or `irissys/`. No ObjectScript change beyond the `Shell` catalog entries.
- No browser test on slot A or on port 52773. The gallery spec starts no instance and uses no fixed port.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Pill tones | `ocu-status-pill` with `tone` neutral, recommended, success (with `check` on and off), warning and guide, both modes | Fill and text are, in order: `neutral-soft`/`ink`, `ink`/`surface`, `success-soft`/`success-ink` (with a check icon only when `check` is set), `warning-soft`/`warning-ink` (always a triangle-alert icon), `action`/`on-action`. Rendered at least 28 px high, `label` type, radius full, padding 12, gap 6, icon `sm` | none |
| Pill is no control | any pill | not focusable (no `tabindex`, never reached by Tab), no `role`, no click handler; `status-pill.component.css` names no `orange` token | none |
| Buttons | `ocu-button-primary` and `ocu-button-secondary`, default and `large`, both modes | one native `<button>` (`type` input, default `button`), rendered at least 44 high and 44 wide (48 high when large), radius md, border 1.5 px, label `body-strong`, padding 20 (28 when large). Primary: `action` fill and border, `on-action` label, and `action-hover` on hover. Secondary neutral: `line-strong` border, `ink` label, no fill. Secondary action tone: `action` border, `action-ink` label, `surface` fill. Secondary hover: `action-soft` | none |
| Unavailable | `ocu-button-primary` with `unavailable: { reason: <StringKey>, params? }` | the button is `disabled` with `neutral-soft` fill and border and an `ink-muted` label; the reason text stands beside it on the same row and is the button's `aria-describedby`; hover changes nothing | none |
| Secondary has no disabled state | `ocu-button-secondary` | its inputs are exactly `type`, `large`, `tone`, `progress`; its button never carries `disabled`; binding `unavailable` or `disabled` fails the type check | none |
| Pair order | `ocu-button-pair` with the caller's `[act]` button written before its `[safe]` button | the DOM and reading order are the `safe` slot first, then `act`; they wrap and never overlap | none |
| Press → progress | a button with `progress: { text, params?, later?, laterParams? }` set by its press handler | in the same change detection the `<button>` is removed and an `ocu-progress-line` stands in its place at the block's width; a second press at the same spot does nothing (the gallery's press count stays 1); in Chromium it is visible within 1 s | none |
| Link style | every `a` and `.link` in the gallery, both modes | `action-ink`, weight 600, `text-decoration-line: underline`, style solid, offset 3 px; no other element computes an underline | none |
| Standalone and inline links | `.link-standalone`, `ocu-figure-link`, `ocu-back-link`; an `<a>` inside a `type-body` sentence | each standalone one is at least 44 high; the sentence holding the inline link is as high as the same sentence with no link (one line of 26 px) | none |
| Figure link | `ocu-figure-link` with `closed` and `open` keys and an optional `icon` | a `<button type="button">` in the link style showing the `closed` words and `aria-expanded="false"`; a press shows the `open` words with `aria-expanded="true"` and emits `expandedChange`; the icon is `md` with a 4 gap | none |
| Back link | `ocu-back-link` with `text` and `to` | an `<a>` to `to` (router link), a chevron-left icon `md` and then the words; its box is 6 px above and 6 px left of its container's content box | none |
| Progress line | `ocu-progress-line` with `text` (and `later`), both modes | a `sunken` box with a `line` border, radius sm, padding 16; a loader-circle icon `lg` in `action-ink`; one `body-strong` line; a track 6 high in `action-soft`, radius full, holding a bar 42% wide in `action` that travels (spinner 1 s, bar 1.6 s). The bar is 42% of the track at any two moments (it never fills). No `%` text and no progress role. `role="status"` | with reduced motion, both are still (animation `none`) and the words carry the state |
| Ten seconds | the same, 10 s after it was created (fake timers in tier 1; `page.clock` in Chromium) | the words change once to `later`, and are still `later` at 20 s; with no `later` they never change; the timer is cleared when the component is destroyed | none |
| Result notice | `ocu-result-notice` `tone` success or warning, projected `[lead]` and sentences, both modes | success: `success-soft` fill, `success-ink` 4 px left edge, a check icon `lg` and lead in `success-ink`; warning: the `warning-*` pair with triangle-alert; radius sm, padding 16/20, gap 12, sentences `body`. `role="status"`, `aria-live="polite"`; nothing gets focus (the active element is unchanged after it renders); still shown after 10 minutes of fake time | none |
| Failure notice | `ocu-failure-notice` with `read` | a warning `result-notice` with no lead; the sentence `shell.failure.message`; under it a `button-secondary` with `shell.failure.try-again`; it is not held to one line. A press calls `read` once and nothing else. The component's inputs are exactly `read` and `decisionLog` | `read` throws or rejects: the notice stays, and nothing is shown raw |
| Press with no answer | `ocu-failure-notice` with `decisionLog` set to a router path | also `shell.failure.no-answer` and a link `shell.failure.open-log` to that path, in the link style | `decisionLog` null: the plain notice |
| Banner | `ocu-banner` neutral, and warning with `[lead]`, with and without `closable`, both modes | a band across its parent's full width; a 1 px `line` below; at least 48 high; padding 12 and 24; gap 12; icon `lg` (neutral: info in `ink-muted` on `neutral-soft`; warning: triangle-alert in `warning-ink` on `warning-soft`, lead in `warning-ink` `body-strong`); one `body` sentence; when `closable`, a `button-secondary` with `shell.banner.close` at the right end that emits `close`. In normal flow: the element after it starts at its bottom edge | none |
| Empty state | `ocu-empty-state` with a projected sentence | one `<p>` in `body` and `ink-muted`; no `svg` and no `img` | none |
| Clock time, fixed zone (tier 1) | `formatInstant('2026-11-25T10:00:00Z', 'date-time', 'America/New_York')`; `'2026-11-25T15:19:00Z'` with the time form; `'2026-07-01T16:00:00Z'`; `'2026-12-11T05:00:00Z'` | "Wednesday, November 25, 2026, 5:00 AM EST"; "10:19 AM EST"; "Wednesday, July 1, 2026, 12:00 PM EDT"; "Friday, December 11, 2026, 12:00 AM EST" | not `YYYY-MM-DDTHH:MM:SS[.fff]Z` (`''`, `'2026-11-25'`, an offset form): `null` |
| Clock time field | `ocu-clock-time` with `label`, `instant` and `startsFresh` false or true; Chromium with `timezoneId: 'America/Chicago'` | the label (`label` type, `ink-muted`) on one line, and the value on the next (its top at or below the label's bottom), in the browser's zone: "Wednesday, November 25, 2026, 4:00 AM CST"; with `startsFresh` the time form only ("9:19 AM CST"); the value wraps in a narrow column | an invalid instant: the component renders nothing |
| One formatter | `Intl.DateTimeFormat`, `Intl.RelativeTimeFormat`, `.toLocaleString(`, `.toLocaleDateString(`, `.toLocaleTimeString(`, `.toDateString(`, `.toTimeString(`, `.toUTCString(`, `DatePipe`, `formatDate(` in a `.ts` under `src/` other than `src/app/shell/clock-time.ts` and spec files; `\| date` in an `.html` | lint exits 1 naming the file and line | none |
| In place | two `ocu-in-place` with `closed`/`open` keys and `load` | a press opens a region right under its control (region top at or below the control's bottom; the next sibling moves down by the region's height), `aria-controls` names it; both can be open at once; a click elsewhere or Escape closes nothing; a second press on the same control closes it; each opening calls `load` again | none |
| In place, waiting or failed | `load` pending; `load` rejecting once, then resolving | pending: an `ocu-progress-line` with `shell.in-place.loading` and no second line; rejected: `ocu-failure-notice` in the region; its "Try again" calls `load` again and the content shows | none |
| Never rules (lint) | `text-overflow: ellipsis`, `line-clamp`, `-webkit-line-clamp`, `overflow`/`overflow-x`/`overflow-y` `auto` or `scroll` in a stylesheet; `(mouseenter)`, `(dblclick)`, `(touchstart)`, `(dragstart)`, `(contextmenu)`, `(wheel)` in a template; the same names in `@HostListener(` or `addEventListener(` in a `.ts` | lint exits 1 naming the file and line | none |
| Never rules (rendered) | every element of the gallery, both modes, with long text in a narrow column | no computed `text-overflow: ellipsis`, no `-webkit-line-clamp`, no `overflow` `auto` or `scroll`; each long text's `scrollWidth` is at most its `clientWidth` and it spans more than one line | none |
| DW-38 icon sizes | `ocu-icon` `sm`, `md`, `lg` in the gallery; then the root at 32 px | rendered 18, 20 and 24 px square; 36, 40 and 48 with the 32 px root | none |
| States in both modes | every state above in the gallery, `colorScheme` light then dark | each component's colors equal its tokens' front matter values for that mode (one table-driven test reading `parseFrontMatter`) | none |
| Gallery stays out | the production build | `web/dist/` JS holds no `ocu-gallery` and no `gallery` route | `web.test.sh` fails |
| Integration (Rule 1) | the gallery, the test-only consumer, built by `ng build --configuration gallery` and served by `tools/serve-dist.mjs` | `npm run gallery` passes in Chromium with every row above that says "in the gallery" | `web.test.sh` fails |

</intent-contract>

## Code Map

- `web/src/app/shell/icon.component.{ts,css}` -- `ocu-icon` (`name` among eight, `size` `sm`/`md`/`lg` from `--spacing-icon-*`); the icon of every component here. The `.sm/.md/.lg` rules are DW-38's subject. It is not changed.
- `web/src/app/shell/text.pipe.ts` -- `ocuText` with `fill`; `StringKey` from `src/generated/strings.ts` types every key input.
- `web/src/app/shell/brand-icon.spec.ts`, `shell.spec.ts` -- Vitest component test pattern (`TestBed.createComponent`, `componentRef.setInput`, `whenStable`; zoneless). Runs under jsdom, which applies no component stylesheet, so rendered checks go to the gallery spec.
- `web/src/app/shell/app.config.ts` -- `provideZonelessChangeDetection`, `provideRouter(routes, withHashLocation())`; the gallery's `main.ts` provides the same with an empty route list.
- `web/src/styles/base.css` -- global `html, body`, `:focus-visible`, `.focus-inside` and the reduced-motion rule (it stops the progress line's animations). Extend it with the link rules.
- `web/src/styles/type.css` -- the ten `type-*` classes (`type-label`, `type-body`, `type-body-strong` …). `web/src/generated/tokens.css` -- `--color-*` (mode-switched), `--spacing-*`, `--rounded-*`, `--type-*` (no component entries are generated).
- DESIGN.md (`_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md`): front matter `banner` L187-196, `progress-line` L303-318, `result-notice` L319-332, `status-pill` L449-462, `button-*` L463-479, `figure-link`/`back-link` L480-487. Body: Motion L595-602, Typography and the clock-time rule L687-719, empty states L770-778, Elevation L838-846, Shapes L848-861, After an action L960-982, Marks and controls L1066-1100. EXPERIENCE.md: Number, date and time formats L327-341, Frame and controls L357-386, Asking, progress and results L442-482, S20 L776-787, Interaction Primitives L789-827, Accessibility Floor L828-853.
- `web/tools/lint-screen.mjs` -- `lookFindings(file, text)` L131 (look rules per file; `each(pattern, message)`; `css`/`spec` flags), `textFindings` L76 (literal text in `src/app/**/*.html`), `lintScreen` L192, success line L223, header L1-17. Extend these for the never rules and the one formatter. Cases go in `web/tools/checks.test.mjs`, following the look-lint cases.
- `web/tools/gen-tokens.mjs` -- `parseFrontMatter` L81 and `modeColors` L126 are the one way a test reads token values. `web/browser/look.spec.ts` L19 has a local `rgb(hex)` and L30 an `open()` that listens for page errors: the pattern for the gallery spec.
- `web/angular.json` -- `build.options` (`browser: src/main.ts`, `index`, `baseHref: /ocudocket/`, `styles` ×4, `assets` from `public`); `configurations.production|development`. Add a `gallery` configuration. `tools/checks.test.mjs` L357-369 and `tools/brand.test.mjs` L104-110 pin `options`, `production` and `defaultConfiguration` only.
- `web/playwright.config.ts` -- `testDir: 'browser'`, the config the install tier runs on the printed address. The gallery spec uses its own config, so the install tier never runs it.
- `web/package.json` -- scripts (`test` = `ng test --watch=false && node --test tools/`); add `gallery`. Unpinned by tests.
- `ci/tests/web.test.sh` -- `copy_web` L53 (excludes `dist` …: add `dist-gallery`), the `step` helper L39, the test-area build and dist checks L104-200, the header L1-14. The test-area slot keeps its eight-icon check: the production bundle still holds no icon until Story 1.7 renders a shared component.
- `src/OcuDocket/Text/Shell.cls` -- `XData Entries` (6 keys). Keep the `"shell.demo.visitor-name": "Demo visitor",` line as it is: `ci/tests/catalogs.test.sh` L45 anchors on it. `ci/catalogs.py` `KEY` L19 requires 3 kebab segments; `FIXED` L39 is unchanged. `Test/Text/CatalogTest.cls` pins only the four fixed keys and `common.error.internal`.
- `.gitignore` L34-38 -- web build outputs; add `web/dist-gallery/`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/Shell.cls` -- add `shell.failure.message` "OcuDocket could not load or do that.", `shell.failure.no-answer` "The decision log shows whether your action was applied.", `shell.failure.open-log` "Open the decision log", `shell.in-place.loading` "Loading…" (escaped), `shell.banner.close` "Close".
- `web/src/styles/base.css` -- the link rules: `a, .link` (link style) and `.link-standalone` (inline-flex, centered, `min-height: var(--spacing-touch-min)`, gap `--spacing-4`); `button.link` resets the UA button look (no background, border or padding; font inherited).
- `web/src/app/shell/status-pill.component.{ts,html,css}` -- matrix rows "Pill tones" and "Pill is no control". Inputs: `tone` (default neutral) and `check` (shown on success only).
- `web/src/app/shell/button.css`, `button-primary.component.{ts,html,css}`, `button-secondary.component.{ts,html,css}` -- the shared button look lives in `button.css`, and each component lists it with its own sheet in `styleUrls`. Primary inputs: `type`, `large`, `unavailable`, `progress`. Secondary inputs: `type`, `large`, `tone` (`neutral` | `action`), `progress`. Output `press` on both. Rows "Buttons", "Unavailable", "Secondary has no disabled state", "Press → progress".
- `web/src/app/shell/button-pair.component.{ts,html,css}` -- `<ng-content select="[safe]"/>` then `<ng-content select="[act]"/>`, flex, wrap, gap `--spacing-12`. Row "Pair order".
- `web/src/app/shell/figure-link.component.{ts,html,css}`, `back-link.component.{ts,html,css}` -- rows "Figure link", "Back link", "Standalone and inline links". `expanded` is a `model()`.
- `web/src/app/shell/progress-line.component.{ts,html,css}` -- exports `ProgressWords`. The timer is a `setTimeout` of 10 000 ms into a signal, cleared through `DestroyRef`. Keyframes `turn` (1 s linear) and `travel` (1.6 s). At rest, the bar is at the start of the track. Rows "Progress line", "Ten seconds".
- `web/src/app/shell/result-notice.component.{ts,html,css}`, `failure-notice.component.{ts,html,css}` -- rows "Result notice", "Failure notice", "Press with no answer". The failure notice is built on `ocu-result-notice` and `ocu-button-secondary` (extend, don't copy).
- `web/src/app/shell/banner.component.{ts,html,css}`, `empty-state.component.{ts,html,css}` -- rows "Banner", "Empty state".
- `web/src/app/shell/clock-time.ts`, `clock-time.component.{ts,html,css}` -- `formatInstant(instant, form: 'date-time' | 'time', timeZone?: string): string | null` and `ocu-clock-time` (inputs `label`, `instant`, `startsFresh`). Rows "Clock time, fixed zone", "Clock time field".
- `web/src/app/shell/in-place.component.{ts,html,css}` -- generic over the loaded value. The content is a projected `ng-template` whose `$implicit` is the value. Built on `ocu-figure-link`, `ocu-progress-line` and `ocu-failure-notice`. Rows "In place", "In place, waiting or failed".
- `web/src/app/shell/shared-components.spec.ts` -- the Vitest tests of every row marked tier 1 above, plus each component's words read from `strings[...]` (no sentence written in the test except the Fixed "Try again"), `reflectComponentType(...).inputs` for the two exact-input rows, fake timers for "Ten seconds" and the result notice's 10 minutes, and a source read that `result-notice`, `failure-notice` and `banner` hold no `setTimeout`/`setInterval`.
- `web/tools/lint-screen.mjs`, `web/tools/checks.test.mjs` -- the rules of rows "One formatter" and "Never rules (lint)", each with one passing and one failing case (a `.ts` in `clock-time.ts` itself passes). Update the header comment and the success line.
- `web/tools/gen-tokens.mjs`, `web/browser/look.spec.ts` -- move `rgb(hex)` from `look.spec.ts` into `gen-tokens.mjs` as the exported `cssRgb(hex)`, and import it in both specs (extend, don't copy).
- `web/src/app/shell/gallery/{main.ts,gallery.component.ts,gallery.component.html,gallery.component.css}` -- `ocu-gallery`: every component in every state of the matrix, each host marked `data-probe="<name>"`. The words come from existing catalog keys (a long one, `common.error.not-open`, for the wrap rows). There are two in-place loads: one that never settles, and one that rejects once and then resolves. A press count is kept in a `data-presses` attribute. There is a narrow column for the wrap rows, and a back-link above a `type-display-lg` title. No new catalog key.
- `web/angular.json` -- configuration `gallery`: `browser: src/app/shell/gallery/main.ts`, `outputPath: { base: dist-gallery, browser: '' }`, `extractLicenses: false`, `outputHashing: none`, `optimization: false`. If a configuration cannot override `browser`, add the same as a second architect target `gallery` instead, and record which in the spec.
- `web/tools/serve-dist.mjs` -- standard library only. `serveDist(folder) → Promise<{ url, close }>` listens on 127.0.0.1 port 0. It answers GET under `/ocudocket/` from `folder`, answers `index.html` for a missing file, gives the content types for `.html .js .css .woff2 .png .ico .txt`, and answers 404 outside `/ocudocket/`.
- `web/playwright.gallery.config.ts`, `web/components/shared-components.spec.ts` -- Chromium, `testDir: 'components'`. The spec starts `serveDist('dist-gallery')` in `beforeAll` and closes it in `afterAll`, fails on page errors and console errors (as `look.spec.ts` does), and covers every matrix row that says "in the gallery" or "Chromium", for each mode, including DW-38 and the 32 px root.
- `web/package.json` -- script `"gallery": "node tools/generate.mjs && ng build --configuration gallery && playwright test --config playwright.gallery.config.ts"`.
- `ci/tests/web.test.sh` -- add the step `npm run gallery` (a FAIL, not a skip, when Chromium is missing); `copy_web` excludes `dist-gallery`; check the row "Gallery stays out" on the test-area production build; update the header comment.
- `.gitignore` -- `web/dist-gallery/`.

**Acceptance Criteria:**
- Given `ocu-status-pill`, when the component tests and the gallery render each tone, then the five tones show UX-DR22's fills and words in `label`, at least 28 high, with the check only when asked and the triangle on warning, never focusable and never in orange.
- Given the two buttons, when they render, then each is a native button at least 44 high (48 large), radius md, with its tone's colors and hover; `unavailable` exists on `button-primary` only, with its reason beside it; `button-secondary` cannot be disabled; and in `ocu-button-pair` the `safe` button comes first in reading order whatever the caller's order.
- Given a press that sets `progress`, when the button's handler runs, then a progress line stands in the button's place within 1 s and the button cannot be pressed again.
- Given `ocu-figure-link`, `ocu-back-link` and an inline link, when they render in both modes, then every link has the link style and nothing else is underlined, standalone ones are at least 44 high, an inline one keeps its line height, the figure link toggles between its caller's closed and open words, and the back link carries a chevron-left and sits 6 px up and left.
- Given `ocu-progress-line`, when it shows, then it has the spinner, one `body-strong` line and a traveling bar that never fills and shows no percentage, its words change once after 10 s to the caller's second line, and with reduced motion nothing moves.
- Given `ocu-result-notice` in either tone, when it renders, then it is announced through a polite live region without taking focus, and it stays with no timer.
- Given `ocu-failure-notice`, when it renders and "Try again" is pressed, then it is a warning notice with no lead word, "OcuDocket could not load or do that." and a `button-secondary` "Try again" that calls only the caller's `read`; with `decisionLog` it adds "The decision log shows whether your action was applied." and the link "Open the decision log".
- Given `ocu-banner`, when it renders in the neutral and warning tones, then it is a full-width band with a line below, an icon `lg`, one body sentence, an optional warning lead word and an optional right-aligned "Close", and it pushes the content after it down.
- Given `ocu-empty-state`, when it renders, then it shows one body sentence in `ink-muted` with no icon or illustration.
- Given an instant from the API, when the clock-time helper shows it with a fixed time zone (tier 1) and in Chromium with the browser's zone, then the label sits on one line and "Wednesday, November 25, 2026, 5:00 AM EST" (in that zone's form) on the next; the time form ("10:19 AM EST") is reached only through `startsFresh`; and the lint refuses any other date or time formatting on the screen.
- Given two `ocu-in-place` blocks, when their controls are pressed, then each opens right under its control and pushes the rest down, both stay open together, only the same control closes one, and each shows "Loading…" while it loads and the failure notice, whose "Try again" loads again, when it fails.
- Given every shared component, when the lint, the component tests and the gallery spec run, then every word comes from the generated strings or the caller's content, long text wraps and is never cut with an ellipsis, nothing scrolls inside another region, nothing listens for hover or a gesture, and each component's states have their tokens' colors in light and in dark.
- Given `ocu-icon` in the gallery (DW-38), when it renders at the default root and at a 32 px root, then the `sm`, `md` and `lg` icons are 18, 20 and 24 px square, and twice that with the 32 px root.

### Review Findings

Code review 2026-12-02 (bmad-code-review, full; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own checks): 46 raw findings, 21 rejected, 25 grouped into 19 entries (high 2, medium 7, low 10). 18 patched in this pass; 1 deferred (DW-40). DW-38 is closed by the delivered gallery test.

- [x] [Review][Patch] (high) CI's `static` job runs `web.test.sh`, whose new `npm run gallery` step needs Playwright's Chromium, but only the `install` job installed it: every PR's static job would go red. The static job now installs the packages and Chromium in `web/` before the test loop (timeout 10 → 15 min), pinned by `package-files.test.sh` [.github/workflows/ci.yml:28, ci/tests/package-files.test.sh:278] — reviewer+blind-hunter; fix-risk low (one workflow step, pinned)
- [x] [Review][Patch] (high) The tier 1 spec pinned five non-Fixed catalog sentences word for word, against AD-22's Rule ("a test names a state, not its sentence, except for wording marked Fixed"), the Catalogs convention and this spec's Task. Replaced by a check that each of the five entries appears, quoted, in EXPERIENCE.md [web/src/app/shell/shared-components.spec.ts] — acceptance-auditor (Rule 6); fix-risk low
- [x] [Review][Patch] (med) `button.link` (0,1,1) out-ranked `.type-body-strong` (0,1,0) and set the figure link's (and `ocu-in-place`'s) font size, line height and face to its parent's. Now `:where(button.link)`; gallery test in a 2rem parent [web/src/styles/base.css:32] — reviewer+edge-case-hunter+acceptance-auditor+blind-hunter; fix-risk low
- [x] [Review][Patch] (med) A long word with no break point spilled out of pills, buttons, notices, empty states and banners (no `overflow-wrap` anywhere). `body` now has `overflow-wrap: anywhere`; five long-word probes join the gallery's narrow column [web/src/styles/base.css:16, web/src/app/shell/gallery/gallery.component.html] — acceptance-auditor; fix-risk low
- [x] [Review][Patch] (med) The "drops the answer of a load that a close has overtaken" test could not fail: once closed, no region renders whatever the state holds. Rewritten as open, close, reopen, then the stale load resolves or rejects, in two cases [web/src/app/shell/shared-components.spec.ts] — verification-gap; fix-risk low
- [x] [Review][Patch] (med) The tier 1 clock-time regex fixed the weekday, so the test failed on a machine at UTC−11/−12 or UTC+14 (Rule 19: not self-contained) [web/src/app/shell/shared-components.spec.ts] — blind-hunter; fix-risk low
- [x] [Review][Patch] (med) `banner` and `result-notice` repeated the text block's rules (Rule 2, no stated reason). The shared rules moved to `notice-text.css`, listed by both, as `button.css` is [web/src/app/shell/notice-text.css] — reviewer; fix-risk low
- [x] [Review][Patch] (med) The lead word ran into the sentence ("DoneThe decision…") for screen readers and copied text whenever a caller wrote no space; only a CSS margin set it apart. Both components now put a word space after the lead (`&ngsp;`), as the mockups set it, in place of the margin [web/src/app/shell/result-notice.component.html, banner.component.html] — blind-hunter; fix-risk low
- [x] [Review][Patch] (low) `ocu-figure-link` could render without `aria-controls`, against "a control that opens content in place is a button with aria-expanded and aria-controls". `controls` is now a required input [web/src/app/shell/figure-link.component.ts:22] — acceptance-auditor
- [x] [Review][Patch] (low) The never-rule lint missed equivalent forms: `overflow: overlay`, `overflow-block`/`overflow-inline`, `on-event=`/`onevent=` in a template, `listen(`/`fromEvent(` and `.on<event> =` in a class. Six cases added [web/tools/lint-screen.mjs:170,174,187, web/tools/checks.test.mjs] — edge-case-hunter+blind-hunter
- [x] [Review][Patch] (low) The gallery spec's header said every expected value came from the front matter; it now names the values written as the matrix states them (Rule 14) [web/components/shared-components.spec.ts:11] — edge-case-hunter
- [x] [Review][Patch] (low) No neutral banner with Close in the gallery; added, with its colors in the table [web/src/app/shell/gallery/gallery.component.html] — acceptance-auditor
- [x] [Review][Patch] (low) "Still shown after ten minutes" counted elements only. Tier 1 now compares each notice's words, `hidden` and `aria-hidden`; the gallery fast-forwards ten minutes and checks every notice, the failure notice and the banners are visible with the same words — verification-gap
- [x] [Review][Patch] (low) "Try again calls only read" was pinned by the inputs alone; the press test now also pins no outputs and no navigation — verification-gap
- [x] [Review][Patch] (low) The QA port test asserted a system-picked port is neither 52773 nor 52860, which fails by chance; the inequality is removed [web/tools/shell-gates.test.mjs:103] — verification-gap
- [x] [Review][Patch] (low) The clock-time value had no tabular numerals, which DESIGN gives to dates and times in readouts [web/src/app/shell/clock-time.component.css] — blind-hunter
- [x] [Review][Patch] (low) No test brought a button back after its caller cleared `progress` (Story 1.7's failed sign-in path); two tier 1 tests added — blind-hunter
- [x] [Review][Patch] (low) `ci/static-checks.sh` did not guard `web/dist-gallery` (ignored and never tracked), as it guards every other build output [ci/static-checks.sh:61,65] — blind-hunter
- [x] [Review][Defer] (med, unverified) A notice, the failure notice or a progress line inserted with its text already inside its `role="status"` host may not be announced by a screen reader (AC6; EXPERIENCE Announcements) [web/src/app/shell/result-notice.component.ts:17] — deferred: DW-40 decision-pending owner=burndown note=human=screen-reader check; settled by a VoiceOver and NVDA check of an inserted notice; if it is not announced, a shell-owned live region or the CDK LiveAnnouncer (Story 1.8 owns the shell) — blind-hunter

Rejected:
- (false) Focus drops to the page when a pressed button becomes a progress line — EXPERIENCE "Where focus goes": after an action the screen does not move focus; it stays where the browser leaves it.
- (false) `ocu-in-place` with no projected template throws only after a load — a loud NG0951 on a caller's own mistake, seen in that caller's first test.
- (false) Rule 19 needs a mutation line for each clause — it asks for one per AC; all 13 ACs have one.
- (low) A `read` that never settles leaves Try again inert — a caller defect; guarding it needs an abort or timeout parameter.
- (low) New progress words do not restart the ten-second timer — the matrix counts ten seconds from creation; a restart changes specified behavior.
- (low) `ocu-button-pair` drops a child marked neither `safe` nor `act` — the spec defines exactly those two slots; the caller sees the missing child at once.
- (low) A lead word in a neutral banner renders in plain ink — DESIGN gives the lead to the warning tone only; harmless misuse.
- (low) The cached formatter keeps the old zone after the device's zone changes — rare; a reload fixes it.
- (low) `serveDist` has no read-stream error handler — a test-only server on files the build just wrote.
- (low) The gallery spec resolves `dist-gallery` and DESIGN.md from the working folder — it fails loudly elsewhere, follows `look.spec.ts`, and `npm run gallery` runs in `web/`.
- (low) `cssRgb` drops an alpha channel — no compared token has one; a misuse fails visibly.
- (low) `web.test.sh` and `shell-gates.test.mjs` match any "gallery" — a false failure only; it errs toward catching a leak (as in the first review).
- (low) The commit message says the gallery never reaches the release tree, but its source ships — the ruling is about the build; the source ships like every test file.
- (low) `ci/release-check.sh` has no gallery check — theoretical hardening: the tree is a `git archive` built with the production configuration, and two checks already guard the bundle.
- (low) `ocu-clock-time` always sets its value in `body-strong` — DESIGN gives the header readouts `body-strong` (its first caller, 1.8's `demo-reset-info`); a later `body` caller extends the component with an input.
- (low) The gallery spec reads a `dist-gallery` it did not build; the ten-second test leans on real time before its first fast-forward; the tier 1 source reads need `web/` as the working folder — each fails loudly or was measured (first review), and `npm run gallery` and `ng test` run in `web/`.
- (low) Two presses inside one frame, before change detection removes the button — theoretical.
- (low) `shell-gates.test.mjs` and the QA additions are uncommitted — bookkeeping for the lead's commit, not a defect.
- (spec edit) The Tasks' wording on `serveDist`'s missing-file answer and the Auto Run Result's test counts predate the review and QA passes — a fix would edit the spec under review.

## Spec Change Log

## Review Triage Log

### 2026-12-01 — Review pass
- verdicts: 43 findings — high 0, medium 6, low 34, false 3, maybe-false 0
- intent-alignment layer: descriptive only; it reports reading A (components plus a test-only gallery consumer) as implemented, which is the spec's stated approach; the `cssRgb`/`jsonAscii` edits are test-helper moves, not generator output changes
- findings:
  - `[medium]` `[patch]` (BH) serve-dist answers index.html for a missing asset with an extension — a missing .js/.woff2 would pass the gallery's response check; fixed: only extensionless paths fall back, others 404
  - `[medium]` `[patch]` (BH) formatInstant accepts Feb 30 / hour 24 (rollover) — verified in code; ISO round-trip check added with three bad-input cases
  - `[low]` `[patch]` (BH) gesture lint misses pointerleave/pointerout and has thin cases — added mousemove, pointerleave, pointerout, pointermove and six test cases
  - `[low]` `[patch]` (BH) failure notice can fire concurrent reads — in-flight guard plus a tier 1 test
  - `[low]` `[reject]` (BH) focus after a button is replaced by progress is untested; role=status on already-present text — spec states no focus-move or announcement contract here; a real screen-reader check is not available; fix would add behavior
  - `[low]` `[reject]` (BH) aria-controls names an absent region while collapsed — ARIA tolerates an absent target when collapsed; the matrix pins aria-controls only for the open region
  - `[low]` `[reject]` (BH) web.test.sh grep for 'gallery' is loose — a false failure needs an unrelated 'gallery' word in the bundle; the check errs toward catching a leak
  - `[low]` `[reject]` (BH) hard-coded 26 and 10 in the gallery spec — the matrix states 26 px and the wrap rows; a token change would be a deliberate spec change
  - `[low]` `[reject]` (BH) ocu-button-pair drops unmarked children — the spec defines exactly the safe and act slots; a default slot would change the pair's contract
  - `[low]` `[patch]` (BH) banner lead color not scoped to the warning tone — CSS scoped to data-tone warning, as result-notice does
  - `[low]` `[reject]` (BH) spec-node.d.ts under src/ enters the production type-check — it declares one test-only module; the production build and its bundle are unaffected, and Node typings are not in the workspace
  - `[medium]` `[patch]` (EC) same as BH rollover (clock-time) — carried from the rollover patch above
  - `[low]` `[patch]` (EC) invalid timeZone throws from formatInstant — try/catch returns null, as the doc says
  - `[false]` `[reject]` (EC) unavailable input undefined makes a dead button — strictTemplates types the input as object or null with a default; no template binds undefined
  - `[false]` `[reject]` (EC) type input undefined drops the attribute — the input is typed with a default 'button'; strictTemplates refuses undefined
  - `[low]` `[reject]` (EC) button-pair unmarked child vanishes — same as the BH pair row
  - `[low]` `[patch]` (EC) failure notice concurrent reads — carried from the guard patch
  - `[low]` `[reject]` (EC) press emits again until the caller sets progress — the matrix has the caller set progress in the press handler in the same change detection; the gallery test proves the second press does nothing
  - `[low]` `[patch]` (EC) banner lead color in neutral tone — carried from the banner patch
  - `[low]` `[patch]` (EC) gesture lint event list is incomplete — carried from the lint patch; Renderer.listen and fromEvent are not in the spec's list
  - `[low]` `[reject]` (EC) inline template/style bypasses the never rules — the lint already forbids inline template: and styles:
  - `[low]` `[reject]` (EC) date parts read through getters pass the formatter lint — the spec's formatter list is explicit; getters are not formatting a screen string by themselves
  - `[false]` `[reject]` (EC) in-place contentChild.required throws when loaded — the loaded branch renders only when the caller's template exists; the gallery and tier 1 tests render it
  - `[low]` `[reject]` (EC) load input replaced while open does not reload — no caller swaps the loader; Story 1.8 adds its reload hook
  - `[low]` `[patch]` (EC) serve-dist stream error and missing content types — content types added for svg, json, map, woff; the stream error cannot occur on files the build just wrote
  - `[low]` `[reject]` (EC) serve-dist stream error handler — test-only server on files the build just wrote
  - `[low]` `[reject]` (EC) cssRgb accepts non-#RRGGBB — its input is the generated token map; the gallery spec fails visibly on a bad value
  - `[low]` `[reject]` (EC) 'gallery' grep matches unrelated words — same as the BH grep row
  - `[medium]` `[patch]` (EC) claim: formatInstant answers null for any non-instant — carried from the rollover patch
  - `[low]` `[patch]` (EC) claim: banner lead is warning only — carried from the banner patch
  - `[low]` `[patch]` (EC) claim: lint refuses any gesture listener — carried from the lint patch
  - `[low]` `[reject]` (EC) claim: a pressed button cannot be pressed again before the caller sets progress — carried from the press row
  - `[medium]` `[patch]` (VG) result-notice no-focus test focuses after the first render — the notices now render after the button holds focus; mutation recorded
  - `[low]` `[reject]` (VG) gallery ten-seconds test depends on real time before fastForward — tried page.clock.pauseAt: the page does not bootstrap under a paused clock, so the test went red; the margin is 1 s against a measured 0.1 s
  - `[low]` `[reject]` (VG) ACs lack a mutation line for every clause — Rule 19 asks for one demonstrated mutation per AC, and each of the 13 has one
  - `[medium]` `[patch]` (VG) five new catalog wordings pinned by no test — one tier 1 assertion pins the five entries to the wording EXPERIENCE gives
  - `[low]` `[patch]` (VG) lint gesture alternatives untested — six cases added; mutation recorded
  - `[low]` `[reject]` (VG) two never-rules pinned by source text only — the spec chose source reads for these; the colors and DOM tests cover the rendered side
  - `[low]` `[reject]` (VG) serve-dist has no test of its 404 and escape guard — test-only server on 127.0.0.1
  - `[low]` `[reject]` (VG) gallery spec reads a dist-gallery it did not create — npm run gallery always builds first
  - `[low]` `[reject]` (VG) 1.5 px border pinned through the token and rule, not the rendered width — Chromium rounds the width; the spec records this
  - `[low]` `[reject]` (VG) hard-coded 26 in the inline-link check — same as the BH hard-coded row
  - `[low]` `[reject]` (VG) exact float equality in layout assertions — passes on every run so far; fixing means tolerances without a named failure

## Design Notes

**Governing ADs:** AD-18 (Angular and the CDK, no component kit, hand-built components named as in DESIGN and EXPERIENCE; native controls with a visible focus ring; follows the device's mode; the four generators unchanged); AD-15 (no string outside the catalog; one clock-time helper in the shell, with one form plus the starts-fresh time form; the screen never formats a date or a number elsewhere); AD-2 (new component files found by import, and the gallery and its spec are new files; no shared list edited); AD-22 (tier 1: component tests, lint, and a Chromium run of the gallery with no instance); AD-23 (no stack and no instance started for the gallery; port 0; never slot A); AD-14 (no component calls the network: `in-place` and `failure-notice` take the caller's read). Conventions: Screen, Screen look, Screen build and serving, Catalogs, Dates and times, Errors ("One failure notice on the screen, with Try again"), Generated files, Public text.

**Decided in-stage (reversible).**
- *Rendered checks run on a test-only gallery in tier 1, not on a `ci/stack.sh` stack.* No shipped view uses a shared component until Story 1.7, and the production build tree-shakes unused components. So the served screen cannot show them, and the epic context's "web.test.sh's icon checks then apply to the real bundle" does not hold until 1.7. The AC places the light and dark state checks in tier 1, and AD-22's tier 1 covers component tests with no instance. A gallery build served by a 40-line static server on port 0 meets both and starts no instance. The alternative considered is a gallery area added to a temporary git tree and run with `ci/stack.sh up --ref`, which costs a full install per run. It would also add a test-only area to `areas.ts` that Story 1.8's feature filter must then handle. **For the lead's gate:** if browser checks must run on a stack whatever the tier, that alternative is the fallback; the components and tier 1 tests do not change.
- Words: fixed words are `Shell` entries. Caller words are typed `StringKey` inputs where the words are always fixed screen strings. Where later areas may pass the server's rendered text (pills, notices, banners, empty states, button labels), they are projected content, which the existing lint already checks in each caller's template.
- `shell.failure.message` is a new `Shell` entry with the same words as `common.error.internal`. The screen's failure notice and the API's `internal` message are one wording today, but a later rewording of either must not change the other.
- `in-place` shows "Loading…" with no second line: EXPERIENCE S20 gives one wording, and a second sentence would be new public text. The progress line's `later` is therefore optional.
- `ocu-button-pair` is a layout helper with no look of its own (a gap and wrapping). It exists so that "the one that changes nothing comes first" is a property of the component, not of each caller.
- `ocu-figure-link` is the toggle that DESIGN describes ("toggles to Hide the …", states closed and open). A navigating standalone link ("Definition", "See the decision") is an `<a class="link-standalone">` and needs no component.
- Unavailable uses native `disabled` plus `aria-describedby` on the reason. The reason is visible text beside the button, so nothing depends on focusing a disabled control.
- Notices use `role="status"`, which is polite, for both tones. EXPERIENCE asks for announcement without focus and gives no urgency difference.
- The underline offset is the literal `0.1875rem`. DESIGN gives `underlineOffset: 3px` as a component key, and the generator emits no component keys. `note-edge` and `focus-ring` are also 3 px, but they mean other things.
- `formatInstant` takes an optional `timeZone` only so tier 1 can fix the zone. The component never passes one, and the Chromium row with `timezoneId` proves the browser's zone is used.
- An instant that is not ISO 8601 UTC with `Z` renders nothing. The contract guarantees the form, and the screen never shows a raw value (NFR-7).
- Split (product default 4): not recommended. Every part is a small, file-local component on one shared look, tier 1 tests and one gallery. A split would duplicate the gallery and its spec setup for no earlier delivery. If the lead wants one, the cut line is A: pill, buttons, pair, links, progress line, notices, banner, empty state and the gallery; and B: clock time, in place and the never-rule lints.
- No addendum row: no runtime fact on an instance.

**Decided in-stage (implementation).**
- The `gallery` configuration overrides `browser` (the application builder accepts it), so no second architect target. `main.ts` appends the `ocu-gallery` element itself, so `index.html` is shared with the production build.
- Chromium computes a border width at a whole pixel (1.5 px reads as 1 px), so the gallery spec pins the control border through the `--spacing-control-border` token and the `.button` rule that applies it, and checks the computed width is at least 1 px.
- Gallery spec colors are one table read through `modeColors`/`cssRgb`; sizes and type are read from the same front matter. Keyframe names are scoped by Angular, so the spec matches `turn` and `travel` by suffix.
- `ButtonBase` (an abstract `@Directive`) holds the inputs `type`, `large`, `progress` and the output `press` that both buttons share, beside `button.css`.
- `ocu-progress-line` always arms its 10 s timer; with no `later` the words never change. Its bar travels from the start of the track to 58% and back in 1.6 s, and rests at the start.
- `ocu-result-notice` has no bottom margin: `marginBottom` of DESIGN's `result-notice` belongs to the caller that stands it above `decision-count`. `ocu-failure-notice` shows "Open the decision log" as its own standalone link under the two sentences.
- `ocu-in-place` shows the progress line again while "Try again" reloads, and drops the answer of a load that a close or a later press has overtaken. Its region takes the 8 px gap as padding, so the next sibling moves down by exactly the region's height.
- The tier 1 spec reads sources through `node:fs`; `src/spec-node.d.ts` declares that one function because the workspace has no Node typings. `generators.test.mjs` compares catalog text through `jsonAscii`, since the generated `strings.ts` writes non-ASCII as an escape.

**Public text (new `Shell` entries, all worded in EXPERIENCE):** "OcuDocket could not load or do that."; "The decision log shows whether your action was applied."; "Open the decision log"; "Loading…"; "Close". No new dependency. No licence change.

**Rule 1/2.** No consumers on the served screen in this story; the first consumer will be Story 1.7. The test-only gallery is the integration consumer here (matrix row "Integration").
- Consumed-by: 1.7 (`button-primary`/`button-secondary` large in `sign-in`; `progress-line` "Signing in…" in the pressed button's place; `result-notice` for the refusal, session-ended and signed-out messages; the failure notice; the link style for the show-password control); 1.8 (`banner` in the banner slot; `back-link` and the failure notice in views; `progress-line` "Loading the decision list…"; `ocu-clock-time` with `startsFresh` in `demo-reset-info`; `.link-standalone` for "Sign out" and the skip link; the in-place reload hook on a state-version change, which 1.8 adds); every later area (all components, `ocu-in-place` for rows, KPI definitions and the pack list; `ocu-empty-state`; the lint).
- Consumes: 1.5 (`ocu-icon`, tokens, type classes, `base.css`, the look lint, `parseFrontMatter`/`modeColors`); 1.4 (`ocuText`, `StringKey`, the generators, `web.test.sh`, Playwright); 1.2 (the `Shell` catalog, `ci/catalogs.py`).
- Extend, don't copy: the never rules and the one formatter extend `lint-screen.mjs`; both buttons share `button.css`; the failure notice is built on `result-notice` and `button-secondary`; `in-place` on `figure-link`, `progress-line` and `failure-notice`; `cssRgb` moves into `gen-tokens.mjs` for both Chromium specs; the gallery spec follows `look.spec.ts`. `serve-dist.mjs` has no sibling (no static server exists; `ScreenFiles` is the instance's).

**Ledger inbox:** DW-38 is addressed by the matrix row "DW-38 icon sizes" and the last acceptance criterion.

**Lead rulings at spec validation (2026-12-02, unattended run 20261130T2257Z-1-29):**
- Decision 1 accepted: the component gallery is a separate test-only Angular build served by `web/tools/serve-dist.mjs` on port 0 and checked by its own Playwright config — no IRIS instance and no `ci/stack.sh` stack. The ACs put these checks in tier 1, and no shipped view uses the components before Story 1.7. The gallery build must never reach the release tree (`ci/release-check.sh` / `web.test.sh` keep the shipped bundle free of it).
- Decisions 2 and 3 accepted (own `shell.failure.message` key; "Loading…" with no second line). The five catalog entries use wording EXPERIENCE.md already gives, so they are specified public text (decided, no veto item).
- Split: not needed. DW-38 is addressed (icon sizes pinned in the gallery check).

## Verification

Export `TMPDIR` as the stage's session scratchpad; make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22); restore a mutated file with `cp` or `git checkout --` and confirm `git status --short`. Once per machine: `(cd web && npx playwright install chromium)`.

**Commands:**
- (loop) `cd web && npm run licences && npm run lint` -- expected: exit 0.
- (loop, timeout 600000) `cd web && npm test` -- expected: the component tests (old and `shared-components.spec.ts`) and the node tests pass.
- (loop, timeout 600000) `cd web && npm run gallery` -- expected: the gallery builds into `web/dist-gallery/` and `components/shared-components.spec.ts` passes in Chromium in both modes; no instance is started.
- (loop) `python3 ci/catalogs.py check`, then `bash ci/tests/catalogs.test.sh` -- expected: pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on 1960; `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket/Text/Shell.cls` (`namespace: "SC"`); then one `iris_execute_tests` call for `OcuDocket.Test.Text.CatalogTest` -- expected: pass.
- (loop, timeout 600000) `bash ci/tests/web.test.sh` -- expected: all PASS, including the gallery step and "Gallery stays out".
- (once, timeout 600000) `bash ci/stack.sh up --name sc16`, then `port=$(bash ci/stack.sh info --name sc16 | sed -n 's/^port=//p'); cd web && OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" node_modules/.bin/playwright test`, then `bash ci/stack.sh down --name sc16` -- expected: `screen.spec.ts` and `look.spec.ts` still pass with the new link rules in `base.css`; `ci/stack.sh ls` no longer lists the stack. One command per step, each in its own call.
- (once) `bash ci/static-checks.sh`, then each `ci/tests/*.test.sh`, one command per file -- expected: all pass.

Planned `mutation:` lines (the implement stage applies each one, sees red, reverts, and records the line here):
- Pill: `status-pill-success` given the `warning-soft` fill -> the gallery's dark and light color tests go red.
- Buttons: `min-height` of `.large` set to `--spacing-touch-min` -> the gallery's 48 px test goes red. A `disabled` input added to `button-secondary` -> the exact-inputs test goes red.
- Press: the busy `@if` removed -> the "Press → progress" tests go red (tier 1 and gallery).
- Links: `text-underline-offset` removed -> the gallery's link-style test goes red.
- Progress: 10 000 changed to 20 000 -> the "Ten seconds" test goes red; the bar's width set to 100% -> the never-fills test goes red.
- Result notice: `role="status"` removed -> the tier 1 announcement test goes red.
- Failure notice: "Try again" bound to a second callback -> the "calls only `read`" test goes red.
- Banner: `position: absolute` added -> the pushes-down test goes red.
- Empty state: an `ocu-icon` added -> the no-icon test goes red.
- Clock time: `formatToParts` replaced by `format()` -> the tier 1 form test goes red (" at "); a planted `toLocaleDateString(` in a component -> the lint goes red.
- In place: a `(document:click)` close handler added -> the "closes only with the same control" test goes red.
- Never rules: a planted `text-overflow: ellipsis` and a planted `(mouseenter)` -> the lint goes red.
- DW-38: `.sm` and `.lg` sizes swapped in `icon.component.css` -> the gallery's icon-size test goes red.

Recorded `mutation:` lines (each applied, red observed, reverted, `git status --short` unchanged):
- mutation: `status-pill` success fill set to `warning-soft` -> gallery "colors equal" tests red (light and dark).
- mutation: `.large` min-height set to `--spacing-touch-min` -> gallery "buttons are native" tests red (light and dark).
- mutation: a `disabled` input added to `button-secondary` -> the spec fails to compile (its `@ts-expect-error` on `keyof ButtonSecondaryComponent` becomes unused, TS2578), so the exact-inputs test cannot pass.
- mutation: `progress` input of the buttons forced to null (the busy branch never shows) -> tier 1 "a press on the primary/secondary button" tests and the gallery "a press on press-*" tests red.
- mutation: `text-underline-offset` removed from the link rule in `base.css` -> gallery "every a and .link has the link style" red.
- mutation: `PROGRESS_LATER_MS` 10 000 -> 20 000 -> tier 1 "changes its words once, ten seconds after..." red; bar width 42% -> 100% -> gallery progress-line test red.
- mutation: `role: 'status'` removed from `result-notice` -> tier 1 "is a polite status region..." red.
- mutation: `failure-notice` "Try again" no longer calls `read` -> tier 1 "a press calls read once" red.
- mutation: `position: absolute` added to `banner` -> gallery banner test red.
- mutation: an `ocu-icon` added to `empty-state` -> tier 1 "one body sentence with no icon" red.
- mutation: `formatToParts` replaced by `format()` -> tier 1 `formatInstant` form test red; a planted `toLocaleDateString(` in a component -> `npm run lint` red naming file and line.
- mutation: a `@HostListener('document:click')` close handler added to `in-place` -> tier 1 in-place tests red.
- mutation: a planted `text-overflow: ellipsis` and a planted `(mouseenter)` -> `npm run lint` red for each.
- mutation: `.sm` and `.lg` sizes swapped in `icon.component.css` -> gallery DW-38 test red (light and dark).
- mutation (review pass): the `toISOString` round-trip removed from `formatInstant` -> tier 1 "answers null for anything that is not an ISO 8601 UTC instant" red (Feb 30, Apr 31, hour 24).
- mutation (review pass): the in-flight guard removed from `failure-notice` -> tier 1 "a second press while read is pending calls nothing" red.
- mutation (review pass): `ngAfterViewInit` of `result-notice` blurring the active element -> tier 1 "takes no focus when it renders" red (the notices now render after the button holds focus).
- mutation (review pass): `mouseleave`, `mouseout`, `mousemove` and `pointerleave|out|move` dropped from `GESTURE_EVENT` -> `checks.test.mjs` look-lint cases for `(mouseleave)`, `(mouseout)` and `(pointerleave)` red.

QA stage (2026-12-01), tests added or extended (QA):
- `web/tools/shell-gates.test.mjs` (QA, new; runs in `npm test` through `node --test tools/`): the lint as a command (exit 0 on a clean folder, exit 1 naming file and line for `toLocaleTimeString(`, `Intl.DateTimeFormat`, a date pipe, `text-overflow: ellipsis`, `overflow: scroll`, `(mouseenter)`, `addEventListener('wheel'`; `clock-time.ts` alone may format); `serveDist` (127.0.0.1, free port, content types, index fallback only without an extension, 404 outside `/ocudocket/`, for POST and for an escape from the folder, `close()`); the gallery's separation from the production build (no source outside `gallery/` and specs names it, `angular.json` options/production/development hold none of it, `.gitignore`, `web.test.sh`, the two Playwright configs).
- `web/components/shared-components.spec.ts` (QA, two tests added, light and dark): every native control takes the global focus ring (3 px solid `focus`, offset 2 px; an unavailable button and a pill take no focus), and a control in the link style has none of the browser button look.
- mutation (QA): `if (full !== root && !full.startsWith(...))` escape guard deleted from `serve-dist.mjs` -> `shell-gates` "anything outside /ocudocket/ ... escape" red.
- mutation (QA): `requestPath.startsWith(BASE)` replaced by `true` in `serve-dist.mjs` -> the same test red.
- mutation (QA): the index fallback made unconditional (no extension check) -> "a missing route answer index.html; a missing file with an extension is a 404" red.
- mutation (QA): the `.js` content type changed to `text/plain` -> "answers a file under /ocudocket/ with its content type" red.
- mutation (QA, lead AD gate): `new Date().toLocaleTimeString()` appended to `empty-state.component.ts` -> `npm run lint` printed `src/app/shell/empty-state.component.ts:11: a date or time formatted outside src/app/shell/clock-time.ts` (red); restored with `git checkout --`, lint green.
- mutation (QA): the `.toLocale(Date|Time)?String(` alternative dropped from the lint's formatter pattern -> "lint command: toLocaleTimeString( in a component exits 1" red.
- mutation (QA): `process.exitCode = 1` changed to `0` in `lint-screen.mjs` -> eight "lint command ... exits 1" tests red.
- mutation (QA): `import './app/shell/gallery/main';` appended to `src/main.ts` -> "gallery separation: no source outside the gallery folder" red.
- mutation (QA): `outline: none` added to the `.button` rule of `button.css` -> gallery "every native control takes the global focus ring" red (light and dark).
- mutation (QA): `border: 0` removed from `button.link` in `base.css` -> gallery "a control drawn in the link style has none of the browser button look" red (light and dark).
- Every mutation restored with `git checkout --`; `git status --short` equalled its pre-mutation state each time; final runs: `npm test` 61 component and 181 node tests, `npm run gallery` 39 Chromium tests, `npm run lint` and `npm run licences` green.

Code review (2026-12-02), tests added or changed, each mutation applied, red observed, restored by `cp` or `git checkout --`, `git status --short` and `git diff --stat` equal to before:
- mutation (CR, lead AD gate, re-run after the lint change): `export const leak = () => new Date().toLocaleTimeString();` appended to `empty-state.component.ts` -> `npm run lint` red naming `src/app/shell/empty-state.component.ts:11`.
- mutation (CR): the static job's Chromium step absent from `ci.yml` -> `package-files.test.sh` "workflow: ..." red ("the static job does not install Chromium in web/ before the test files run").
- mutation (CR): `"shell.banner.close"` reworded to "Dismiss" in `Shell.cls` -> tier 1 "the shell entries of the shared components use the wording EXPERIENCE gives, quoted there" red.
- mutation (CR): `:where(button.link)` back to `button.link` in `base.css` -> gallery "a control in the link style keeps the body-strong type in a parent of another size" red (light and dark; 32px against 18px).
- mutation (CR): `overflow-wrap: anywhere` removed from `body` -> gallery "nothing is cut ... long text wraps in a narrow column" red (`wrap-word-pill wraps`, light and dark).
- mutation (CR): both `request === this.requests` guards removed from `in-place.component.ts` -> tier 1 "drops the answer of a load that a close and a reopening have overtaken, when it resolves / rejects" red.
- mutation (CR): `&ngsp;` removed after the lead in `result-notice` and `banner` -> tier 1 "is a polite status region with an icon, the lead word and the sentences" and "shows the icon of its tone, an optional lead word and one sentence" red.
- mutation (CR): `controls` made optional again in `figure-link.component.ts` -> tier 1 "cannot render without the region it controls" red.
- mutation (CR): the new lint alternatives (overflow `overlay` and logical axes, `on-event=`, `listen(`/`fromEvent(`, `.on<event> =`) dropped from `lint-screen.mjs` -> the six new `checks.test.mjs` look-lint cases red.
- mutation (CR): `result-notice` sets its host `hidden` from a timer of 8 s written as `globalThis['setTime' + 'out']` (unseen by the source regex) -> tier 1 "takes no focus when it renders and is still shown after ten minutes" red; the same timer setting `style.display = 'none'` -> gallery "the notices, the failure notice and the banners are still shown ... ten minutes after they appear" red. (A `hidden` host stays visible in Chromium: the component's `:host { display: flex }` overrides the browser's `[hidden]` rule.)
- mutation (CR): `retried = output<void>()` added to `failure-notice` and emitted in `tryAgain` -> tier 1 "a press calls read once, and nothing else is called: no output, no navigation" red.
- mutation (CR): `font-variant-numeric: tabular-nums` absent from the clock-time value -> gallery "a clock time shows its label on one line ..." red ("a readout takes tabular numerals").
- mutation (CR): the `web/dist-gallery/` line removed from `.gitignore` -> `ci/static-checks.sh` red ("not ignored: web/dist-gallery/x").
- Final runs after the review patches: `npm run lint`, `npm run licences`, `npm test` (66 component, 187 node), `npm run gallery` (42 Chromium), `bash ci/tests/web.test.sh` (27 PASS), `bash ci/static-checks.sh`, `bash ci/tests/package-files.test.sh`: all green. `Shell.cls` is unchanged by the review, so the slot A compile and `CatalogTest` stand. Not re-run: the `ci/stack.sh` once-line for `screen.spec.ts`/`look.spec.ts` (the served screen holds no `button.link`, and `overflow-wrap` changes only a word wider than its box; inference).

Shared surfaces:
- the `Shell` catalog and the generated `strings.ts` (`CatalogTest`, `catalogs.test.sh` anchor on "Demo visitor", `shell.spec.ts`);
- `base.css` (`look.spec.ts` body and focus tests);
- the lint's rules and success line (`checks.test.mjs`, `web.test.sh` mutants);
- `angular.json` (`checks.test.mjs` build pins, `brand.test.mjs` stylesheet pins);
- `look.spec.ts`'s `rgb` helper (moved);
- `web/package.json` scripts; `.gitignore`;
- `web.test.sh`'s `copy_web` and its steps.

Every test added or changed passes on a fresh environment, in either order. The gallery spec builds and serves its own output and holds no state between tests. Browser checks of the served screen run only on `ci/stack.sh` stacks and in the install tier's own projects. On slot A only the compile and `CatalogTest` run.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The thirteen shared components of the shell (`ocu-status-pill`, `ocu-button-primary`, `ocu-button-secondary`, `ocu-button-pair`, `ocu-figure-link`, `ocu-back-link`, `ocu-progress-line`, `ocu-result-notice`, `ocu-failure-notice`, `ocu-banner`, `ocu-empty-state`, `ocu-clock-time`, `ocu-in-place`), the one clock-time formatter, the link style in `base.css`, five `Shell` catalog entries, the never-rule and one-formatter lints, and a test-only gallery (own Angular build configuration, `tools/serve-dist.mjs` on port 0, its own Playwright config, 35 Chromium tests in light and dark, no instance). The gallery pins `ocu-icon`'s rendered sizes (DW-38) at the default and a 32 px root. `web.test.sh` runs the gallery and checks the production bundle holds none of it.

**Files changed.** `src/OcuDocket/Text/Shell.cls` (five entries); `web/src/app/shell/*.component.{ts,html,css}`, `button.base.ts`, `button.css`, `clock-time.ts` (the components); `web/src/app/shell/shared-components.spec.ts` (tier 1); `web/src/app/shell/gallery/*` (test-only gallery); `web/components/shared-components.spec.ts`, `web/playwright.gallery.config.ts`, `web/tools/serve-dist.mjs` (gallery run); `web/src/styles/base.css` (link rules); `web/tools/lint-screen.mjs`, `checks.test.mjs`, `gen-tokens.mjs` (`cssRgb`), `generators.test.mjs`, `web/browser/look.spec.ts`; `web/angular.json`, `web/package.json`, `web/src/spec-node.d.ts`; `ci/tests/web.test.sh`; `.gitignore`.

**Review.** 43 findings from three layers (the intent-alignment layer is descriptive). Patched: 17 rows in 8 root causes: the clock-time rollover and invalid-zone nulls, the gallery server's 404 for a missing file with an extension (and more content types), the failure notice's in-flight guard, the banner lead color scoped to the warning tone, the wider gesture-listener lint with six cases, the result-notice focus test (notices now render after the button holds focus), the five-wording catalog pin. Deferred: none. Rejected with reasons: see the triage log. Patched counts: high 0, medium 6, low 11.

**Verification.** `npm run licences`, `npm run lint`, `npm test` (61 component tests, 164 node tests), `npm run gallery` (35 Chromium tests), `python3 ci/catalogs.py check`, `ci/tests/catalogs.test.sh`, `ci/tests/web.test.sh` (all PASS incl. "Gallery stays out"), slot A compile of `Shell.cls` and `CatalogTest` (3 of 3, before the review patches, which touch no ObjectScript), once-lines: stack `sc16` with `screen.spec.ts` and `look.spec.ts` (16 passed; stack down, `ci/stack.sh ls` empty), `ci/static-checks.sh` and every `ci/tests/*.test.sh` pass. `git status --short` matched its pre-mutation state after every mutation.

**Follow-up review recommended: true.** Unverified risk: the review patches (the clock-time round-trip check, the failure-notice guard and the reordered focus test) were checked by mutation and the suites but not by a second review layer.

**Residual risks.** The gallery's ten-second test depends on real elapsed time before its first fast-forward (margin about 1 s against about 0.1 s measured). The control border is pinned through its token and rule because Chromium reports a whole pixel for 1.5 px.
