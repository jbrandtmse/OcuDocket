---
title: "Story 1.5: The screen's look: tokens, light and dark, fonts, icons and the logo"
type: 'feature'
created: '2026-12-01'
status: 'done'
baseline_revision: '371b7959d77c787c22983d43ebd8cdb644c0b9d8'
baseline_commit: '371b7959d77c787c22983d43ebd8cdb644c0b9d8'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md'
warnings: [oversized]
deferred:
  - summary: >-
      The ocu-icon size classes sm, md and lg are checked only by class name in jsdom, never as rendered sizes.
    evidence: |-
      jsdom does not apply the component stylesheet and no view renders an icon until Story 1.6; swapping two size variables in icon.component.css keeps every test green.
    location: >-
      web/src/app/shell/icon.component.css
    severity: medium
---

<intent-contract>

## Intent

**Problem:** The screen built by Story 1.4 has no look. `tokens.css` is generated but no stylesheet uses it, nothing switches between light and dark, no font, icon, mark, wordmark or favicon is bundled, and nothing stops a later story from hard-coding a color, a shadow or a size in px. Stories 1.6 to 1.8 and every later area need the look to exist first, with checks that keep it.

**Approach:** Extend the tokens generator so it also emits one mode-switched `--color-<key>` property per color token (light value, dark value under `prefers-color-scheme: dark`). Add hand-written global stylesheets (fonts, the ten type classes, base rules for focus, flatness and reduced motion), the three font files with their OFL texts, the Lucide 1.84.0 icons through an `ocu-icon` component, the mark and wordmark through an `ocu-brand` component shown at the top of the shell, the favicons and tab title in `index.html`, tier 1 lints and a contrast check, and one Chromium spec that checks the look on the served screen in both modes.

## Boundaries & Constraints

**Always:**
- Every color on the screen comes from a generated token: components use only the mode-switched `--color-<key>`; the raw `--colors-<key>` is used only for `--colors-brand-orange`, only in `ocu-brand`'s stylesheet, on "Docket". `brand-navy`, `brand-teal` and `brand-offwhite` are used nowhere.
- The screen follows `prefers-color-scheme` (`:root { color-scheme: light dark }`); no theme control, no `data-theme`, no `.theme-control`.
- Sizes in hand-written CSS come from the generated tokens (rem from a 16 px root); no `px` unit in hand-written CSS. A height for a bar, row, pill or control (`row-height`, `row-min-height`, `entry-height`, `header-height`, `touch-min`, `control-lg`) is a `min-height`.
- Flat: no `box-shadow` (except one whose color is `var(--color-shadow)`, reserved for `large-amount-step`), no `text-shadow`, `filter`, `backdrop-filter`, `blur(` or `gradient(`; a `:hover` or `:active` rule sets only `background-color` and `border-color`.
- Focus ring: `:focus-visible` draws `var(--spacing-focus-ring)` solid `var(--color-focus)` at `var(--spacing-focus-offset)`; the class `focus-inside` draws it inside the element's edge (negative offset of the ring's width) for rows in a clipping container.
- Under `prefers-reduced-motion: reduce`, no animation or transition runs and scrolling jumps. An animation is written so that, stopped, it shows its resting state (a fade's fill lives only in its keyframes).
- Exactly three font files, unchanged copies of the mockups' (`Inter-Regular.woff2`, `Inter-SemiBold.woff2`, `Montserrat-Bold.woff2`), served unhashed from `fonts/` beside `OFL-Inter.txt` and `OFL-Montserrat.txt`; the fallback stacks exactly as DESIGN's Typography section gives them; Montserrat Bold preloaded (`crossorigin`), `font-display: block` for it and `swap` for Inter.
- Icons: exactly `clock`, `check`, `triangle-alert`, `loader-circle`, `info`, `chevron-right`, `chevron-left`, `external-link`, imported by name from the exact dependency `lucide` 1.84.0 (ISC; its licence reaches `3rdpartylicenses.txt` through `extractLicenses`), drawn as inline SVG: 24 grid, `fill="none"`, `stroke="currentColor"`, `stroke-width="2"`, round caps and joins, `aria-hidden="true"`, `focusable="false"`. No `innerHTML`, no `DomSanitizer` bypass.
- The mark: `<picture>` with `OcuDocket-Mark-dark.png` for `(prefers-color-scheme: dark)` and `OcuDocket-Mark-light.png` otherwise, `alt=""`, height `var(--spacing-mark)`, width from the file's proportions, clear space of at least `spacing-20` left and right and `spacing-12` above and below the mark and wordmark together; never recolored, cropped, stretched or animated. The wordmark is two adjacent spans with no whitespace between them, text from the catalog: "Ocu" in `--color-ink`, "Docket" in `--colors-brand-orange`, in the `wordmark` type.
- Every word the screen shows comes from the generated strings (`ocuText`); the two wordmark parts are new `Shell` catalog entries.
- Brand and font files served by the instance are byte-equal copies of their sources in `logo/web/` and the mockups' `fonts/`, checked by a tier 1 test (Angular cannot read assets outside `web/`).
- Public text uses US spelling ("license").

**Never:**
- No component kit, no icon font, no sprite file, no web app manifest, no `<meta name="theme-color">`, nothing loaded from another host.
- No full logo, no tagline on the screen (the tagline is in the tab title only), no `OcuDocket-Logo-*`, `icon-192.png`, `icon-512.png` or social image in the bundle.
- No build from `mockups/ocudocket.css` and no reference to it under `web/`; no `text-decoration` style other than solid.
- No home link, header, sign-in, banner or shared component of Story 1.6 to 1.8 (the brand becomes the header's home link in Story 1.8).
- No edit to `release/steps`, the root `README.md`, the files in `logo/`, `irislib/` or `irissys/`; no ObjectScript change beyond the `Shell` catalog entries.
- No test on slot A beyond compiling and `CatalogTest`; no browser test outside a `ci/stack.sh` stack or the install tier.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Mode properties | DESIGN front matter as committed | `tokens.css` keeps every `--colors-*` line and adds `:root { color-scheme: light dark; --color-<k>: var(--colors-<k>); … }` and `@media (prefers-color-scheme: dark) { :root { --color-<k>: var(--colors-<k>-dark); … } }` for each of the 24 keys with a `-dark` twin; `brand-*` keys get no `--color-` property | none |
| Missing twin | a test copy where a non-`brand-` color has no `-dark` twin, or a `-dark` key has no base | generator exits 1 naming the key; nothing written | build fails |
| Applied light / dark | the served screen in Chromium, `colorScheme` light, then dark | each `--color-<k>` on `<html>` equals the front matter's light / dark value; `body` background is `canvas` and text `ink` of that mode | none |
| Hex or raw color | `#fff`, `#1B696A`, `rgb(`, `hsl(` in a `.css`, `.ts` or `.html` under `web/src/` outside `src/generated/` | lint exits 1 naming file and line | none |
| Brand color misuse | `--colors-brand-navy`, `-teal` or `-offwhite` anywhere; `--colors-brand-orange` outside `brand.component.css`; any other raw `--colors-` reference | lint exits 1 naming file and line | none |
| Wordmark | the served screen, both modes | `ocu-brand` text is exactly "OcuDocket"; "Docket" computes to `brand-orange`, "Ocu" to `ink` of the mode; family starts with Montserrat, weight 700, 24/32 px, letter-spacing -0.24 px; `document.fonts.check('700 24px Montserrat')` | none |
| Type classes | ten elements with `type-<token>` injected into the served page | font-size, line-height, weight and letter-spacing equal the front matter (px at a 16 px root; -0.01em on the three Montserrat tokens and `figure-lg`); first family as the token; with the root at 32 px every size doubles | none |
| Fonts | the production build | `web/dist/fonts/` holds exactly the three files, byte-equal to the mockups' copies, with `OFL-Inter.txt` and `OFL-Montserrat.txt` beside them; no other font file in `web/dist/`; `ci/release-check.sh` passes; in Chromium each face loads from the instance | an extra or missing font: `web.test.sh` fails |
| Focus ring | a `<button>` injected and reached by Tab, both modes; one with `focus-inside` | outline 3 px solid `focus` of the mode, offset 2 px; with `focus-inside` offset -3 px | none |
| Flat and hover | `box-shadow` with another color, `text-shadow`, `filter`, `blur(`, `gradient(`; a `:hover` rule setting `transform` or `color` | lint exits 1 naming file and line | none |
| Sizes | `px` in hand-written CSS; `height: var(--spacing-touch-min)` (or another bar, row, pill or control height) | lint exits 1 naming file and line | none |
| Reduced motion | an element with a running animation and a transition injected, context `reducedMotion: 'reduce'`; and without it | with reduce: computed `animation-name` `none` and transition duration 0s; without: the animation's name | none |
| Icons | `ocu-icon` with each of the eight names (component test) | one `<svg>` with the attributes above holding one element per node of the Lucide 1.84.0 icon; the type of `name` admits only the eight | an unsupported node tag: the test fails naming the icon |
| Icons in the bundle | the production build | the JS holds the eight icons' paths and not a path of any other Lucide icon (probe: `bell`) | `web.test.sh` fails |
| Mark | the served screen, light then dark | `img.currentSrc` ends `OcuDocket-Mark-light.png` / `-dark.png`, `alt` empty, loaded, rendered 36 px high, clear space held; no request for a full logo | none |
| Favicons and title | the served screen | links: `favicon.ico` (`sizes="16x16 32x32 48x48"`), `favicon-32.png`, `favicon-16.png`, `apple-touch-icon.png`; each fetched answers 200 with `image/x-icon` / `image/png`; the ICO has three frames 16, 32, 48, each complete; the PNGs are 32, 16 and 180 square; no `link[rel=manifest]`; title "OcuDocket: Decision list for Supply Chain Orchestrator" | a missing file answers `index.html`: the type check fails |
| favicon.ico rebuilt | `node tools/favicon.mjs` | `web/public/favicon.ico`: frames 16 and 32 are the two favicon PNGs (PNG entries), frame 48 is the 48-pixel bitmap of `logo/web/favicon.ico` with a full-length mask (opaque) | the committed file differs from a fresh build: `brand.test.mjs` fails |
| No other host | every request of the light and dark loads | same origin as the instance | none |
| Contrast | every pairing of DESIGN's two contrast tables, computed from the front matter in both modes | text ≥ 4.5, large text, boundaries and marks ≥ 3; `line-strong` on `neutral-soft` dark is 3.06 and `orange-ink` on `action-soft` dark is 4.61 (±0.01) | a token moved below its floor: the test fails naming pair and mode |
| Mockup leftovers | `data-theme`, `theme-control`, `ocudocket.css` or a `dotted` text decoration under `web/src/` | lint exits 1 naming file and line | none |
| Integration (Rule 1) | the README install from the release tree (install tier default run) | the Chromium run executes `screen.spec.ts` and `look.spec.ts` on the printed address and both pass | install tier fails |

</intent-contract>

## Code Map

- `web/tools/gen-tokens.mjs` L119-149 `tokensCss` -- colors loop L122-127 emits `--colors-<k>`; extend here (after the existing `:root` block) with the mode block; `parseFrontMatter` L82 is exported and is the one front-matter reader for the new tests and the Chromium spec (extend, don't copy). `GENERATED_HEADER` from `common.mjs`.
- `web/tools/generators.test.mjs` L27-42 -- tokens assertions (keep; add the mode rows); L44-66 bad-value cases (add missing-twin cases with the same shape); `fixture.mjs` makes temp roots.
- `web/tools/lint-screen.mjs` -- `lintScreen(webDir)` L94: `.ts` loop (network, inline `template:`) and `.html` loop under `src/app`. Add a `.css` loop over `web/src/` (not `src/generated/`) and the look rules (hex, raw color, brand, px, heights, flat, hover, mockup leftovers); forbid inline `styles:` in `.ts` like `template:`. Exported pure functions are tested in `checks.test.mjs` (pattern: `textFindings`).
- `web/tools/checks.test.mjs` -- L191 notices test (extend for the fonts and Lucide), L200-222 stack pins (`want` gains `lucide: '1.84.0'`), L224 build pins (keep; `styles` and `assets` are new options, unpinned there).
- `web/angular.json` -- `options.styles: []`; add `src/generated/tokens.css`, `src/styles/fonts.css`, `src/styles/type.css`, `src/styles/base.css` in that order, and `assets: [{"glob": "**/*", "input": "public"}]`. Assets outside `web/` are refused by `@angular/build` ("must be within the workspace root", `normalize-asset-patterns.js` L54/L69), hence copies in `web/public/`. Root-relative `url(/…)` in a stylesheet is left untouched by `css-resource-plugin.js` L48-55; a relative one must resolve at build time.
- `web/src/index.html` -- `<title>OcuDocket</title>`, `<base href="/">` (rewritten to `/ocudocket/`). Gains title, icon links, preload. Not read by the lint.
- `web/src/app/shell/root.component.{ts,html}` -- `<router-outlet />` only; gains `<ocu-brand />` above it. `shell.spec.ts` L28-35 renders the root and expects `ocu-home` (keep passing).
- `web/src/app/shell/text.pipe.ts` -- `ocuText` with `StringKey`; the wordmark parts go through it.
- `src/OcuDocket/Text/Shell.cls` -- `XData Entries` (4 keys); add `shell.brand.ocu` "Ocu" and `shell.brand.docket` "Docket". Pins: `Test/Text/CatalogTest.cls` L81-85 (unchanged keys), `ci/tests/catalogs.test.sh` L45 (`add_entry` anchors on `"Demo visitor"`, still valid), `python3 ci/catalogs.py check` passes today.
- `web/browser/screen.spec.ts`, `web/playwright.config.ts` (`testDir: 'browser'`, Chromium, `OCD_SCREEN_URL`) -- the pattern for `look.spec.ts`; `ci/install-tier.sh` L1758-1766 runs every spec in `web/browser/` on the printed address, so the new spec joins by convention.
- `ci/tests/web.test.sh` -- production build of the area copy L142, dist checks L150-185 (the place for the fonts and icons-in-bundle checks), `copy_web` L49 (excludes nothing in `public/`).
- `ci/release-check.sh` L27-34 -- a font in `web/dist/` needs an `OFL*.txt` in its folder; unchanged.
- `src/OcuDocket/Api/ScreenFiles.cls` L140-155 -- types for `.png`, `.ico`, `.woff2`, `.txt` exist; L170 hashed-name pattern `-[A-Z0-9]{8}\.` is case-sensitive, so `Inter-SemiBold.woff2` stays `no-cache`. No change. `ci/install-tier.sh --screen` L1287-1295 fetches every file of `web/dist/` recursively, so the new files are checked with no edit.
- `THIRD-PARTY-NOTICES.md` -- sections for IPM, the dataset, `caniuse-lite`; add Inter, Montserrat, Lucide.
- `.gitattributes` -- `*.png`, `*.ico` binary; add `*.woff2 binary`.
- Sources of copies: `logo/web/OcuDocket-Mark-light.png` (503x322), `OcuDocket-Mark-dark.png` (485x316), `apple-touch-icon.png` (180), `favicon-32.png`, `favicon-16.png`, `favicon.ico` (three BMP frames 16/32/48, 24-bit, every mask bit zero; the 16 frame's mask is 46 bytes of 64 and the 48 frame's 330 of 384, the "faulty mask data"); `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/mockups/fonts/*.woff2` (SHA-256 `e06f6b1b…`, `5cb7103e…`, `294653dc…`).
- DESIGN.md (`ux-OcuDocket-2026-11-28/DESIGN.md`): front matter L1-122; The logo L559-581; Icons L591; Motion L595-602; Colors and rules L604-645; Contrast tables L647-685; Typography and fallback stacks L687-719; Elevation L838-846; Shapes and focus L848-861; Open items "For the architecture" 3-5.
- Prior pattern (read only, outside the repo): OcuTalon `~/git/contests/contest-49/OcuTalon/web/src/app/icon/icon.ts` (inline Lucide icon component) and `web/public/assets/licenses/{inter-OFL.txt,montserrat-OFL.txt}` -- the OFL texts that shipped with the same three font files (hashes equal); copy those texts as `OFL-Inter.txt` and `OFL-Montserrat.txt`.
- Registry facts (2026-12-01): `lucide@1.84.0` license ISC, `sideEffects: false`, no dependencies, ESM `dist/esm/lucide.mjs`.

## Tasks & Acceptance

**Execution:**
- `web/tools/gen-tokens.mjs`, `web/tools/generators.test.mjs` -- emit the mode block (matrix rows "Mode properties", "Missing twin"); a color key is a brand key when it starts `brand-`; every other key must have its `-dark` twin and every `-dark` key its base. Tests for both rows and that the existing assertions hold.
- `web/package.json`, `web/package-lock.json` -- `lucide` 1.84.0 exact in `dependencies` (`npm install --save-exact --ignore-scripts lucide@1.84.0`); `npm run licences` passes.
- `web/public/fonts/{Inter-Regular,Inter-SemiBold,Montserrat-Bold}.woff2`, `web/public/fonts/{OFL-Inter,OFL-Montserrat}.txt`; `web/public/{OcuDocket-Mark-light,OcuDocket-Mark-dark,apple-touch-icon,favicon-32,favicon-16}.png` -- byte copies of their sources (Code Map).
- `web/tools/favicon.mjs` -- standard library only; `buildIco(png16, png32, ico)` returns the ICO bytes (matrix row "favicon.ico rebuilt"); run as a script it writes `web/public/favicon.ico` from `../logo/web/`. Commit its output.
- `web/tools/brand.test.mjs` -- every copy byte-equal to its source; `favicon.ico` equal to a fresh `buildIco` and parsed as three complete frames (16 and 32 PNG with matching IHDR sizes, 48 bitmap with header + 48x48x3 pixels + 384-byte mask); the fallback stacks in `src/styles/type.css` equal DESIGN's three bullets (read from DESIGN.md); each `type-<token>` rule uses that token's custom properties and the stack of its front-matter family.
- `web/tools/contrast.test.mjs` -- matrix row "Contrast": WCAG 2.1 relative luminance from the front matter (8-digit colors are not paired); the pairs are every row of both DESIGN tables, "any ground or soft fill" expanded to `canvas`, `surface`, `sunken`, `header`, `action-soft`, `success-soft`, `warning-soft`, `neutral-soft`.
- `web/src/styles/fonts.css` -- three `@font-face` rules, `src: url('/ocudocket/fonts/<file>.woff2') format('woff2')`, weights 400/600 (Inter) and 700 (Montserrat).
- `web/src/styles/type.css` -- `--font-inter`, `--font-montserrat`, `--font-mono` holding DESIGN's stacks; ten classes `type-<token>`.
- `web/src/styles/base.css` -- `html`/`body`: `canvas` background, `ink` text, `type-body` values, margin 0; the focus rules; the reduced-motion rule (`animation: none`, `transition: none`, `scroll-behavior: auto`, all `!important`).
- `web/angular.json` -- the `styles` and `assets` options (Code Map).
- `web/src/index.html` -- `<title>OcuDocket: Decision list for Supply Chain Orchestrator</title>`; `<link rel="preload" href="fonts/Montserrat-Bold.woff2" as="font" type="font/woff2" crossorigin>`; the four icon links (matrix row "Favicons and title").
- `src/OcuDocket/Text/Shell.cls` -- the two entries.
- `web/src/app/shell/icon.component.{ts,html,css}` -- `ocu-icon`, input `name` typed as the union of the eight, optional `size` (`sm` | `md` | `lg`, default `md`, from `icon-sm/md/lg`); nodes from `lucide`'s named exports.
- `web/src/app/shell/brand.component.{ts,html,css}` -- `ocu-brand`: the mark and the wordmark (Always). `web/src/app/shell/root.component.{ts,html}` shows it above the outlet.
- `web/src/app/shell/brand-icon.spec.ts` -- component tests: `ocu-icon` (matrix row "Icons"; all eight; no `innerHTML`), `ocu-brand` (text "OcuDocket" with no whitespace, `alt=""`, two sources, catalog keys).
- `web/tools/lint-screen.mjs`, `web/tools/checks.test.mjs` -- the look rules (matrix rows "Hex or raw color", "Brand color misuse", "Flat and hover", "Sizes", "Mockup leftovers") with one passing and one failing case each; the lint's header comment and its success line name the new rules; the stack pins and notices tests updated.
- `ci/tests/web.test.sh` -- on the production build: "Fonts" and "Icons in the bundle" rows, the five brand files and `favicon.ico` present in `web/dist/`, no `manifest.webmanifest`; two lint mutants on the copy (a planted `#1B696A` in a component stylesheet, a planted `var(--colors-brand-navy)`); update the header comment.
- `web/browser/look.spec.ts` -- Chromium, `OCD_SCREEN_URL` required (as `screen.spec.ts`); `test.use({ colorScheme })` per mode; the rows "Applied light / dark", "Wordmark", "Type classes", "Fonts" (each face loads through `document.fonts.load`), "Focus ring", "Reduced motion", "Mark", "Favicons and title", "No other host"; no `data-theme` attribute and no `.theme-control`. Reads the front matter through `tools/gen-tokens.mjs`.
- `THIRD-PARTY-NOTICES.md` -- Inter and Montserrat (SIL Open Font License 1.1, the unchanged files, their license texts at `web/dist/fonts/OFL-*.txt`, served at `/ocudocket/fonts/OFL-*.txt`); Lucide 1.84.0 (ISC, some icons derived from Feather under MIT; bundled, so its text is in `3rdpartylicenses.txt`).
- `.gitattributes` -- `*.woff2 binary`.

**Acceptance Criteria:**
- Given the generated tokens, when the screen renders in Chromium in light and in dark, then the 24 mode tokens equal the front matter's values for that mode, nothing builds a theme control or `data-theme`, and the lint fails on a hex or raw color outside the generated tokens (tier 1).
- Given the brand colors, when the lint runs and the screen renders, then `brand-orange` colors only "Docket" and the three reference brand colors appear nowhere.
- Given the type classes, when they render in Chromium, then the ten tokens have the front matter's sizes, line heights, weights and letter spacing in rem from a 16 px root, and the lint refuses px and a fixed height for a bar, row, pill or control.
- Given the production build, when `web.test.sh` and `ci/release-check.sh` run, then exactly the three font files are bundled with their OFL texts, the stacks are DESIGN's, and in Chromium Montserrat Bold is preloaded and every face loads from the instance.
- Given the base styles, when Chromium focuses a control and the lint reads the stylesheets, then the focus ring is 3 px in `focus` at 2 px (inside the edge with `focus-inside`), and no shadow, filter, blur or gradient exists and hover changes only the fill.
- Given `prefers-reduced-motion: reduce`, when an animated element is on the screen, then nothing animates or transitions.
- Given the icons, when the production build is checked and the component tests run, then only the eight Lucide 1.84.0 icons are inlined, outline, in `currentColor`.
- Given the logo files in `logo/web/`, when the screen shows the mark, then it shows the light mark in light mode and the dark mark in dark mode, 36 px high, empty alt text, with its clear space, and the wordmark reads "OcuDocket" with "Ocu" in ink and "Docket" in brand-orange.
- Given the page, when it loads in Chromium, then it links the touch icon and the favicons itself, `favicon.ico` is the rebuilt three-frame file, there is no manifest, the title is the name and the tagline, and no request goes to another host.
- Given every pairing of DESIGN's contrast tables, when the contrast test runs, then each meets its floor in both modes, with 3.06 and 4.61 for the two nearest pairs.
- Given `web/` and the mockups' stylesheet, when the lint runs, then nothing references `ocudocket.css`, `data-theme`, `theme-control` or a dotted underline.

### Review Findings

Code review 2026-12-01 (`bmad-code-review`, full mode, every layer on the session model: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own pass). 42 raw rows, 36 entries after grouping: 0 high, 6 medium, 28 low, 2 false. All 22 patch entries applied; the 14 others are closed below. Lead AD gate: the lint is green, and a planted `#102840` in `brand.component.css` made it exit 1 naming `brand.component.css:21` (restored, tree identical).

- [x] [Review][Patch] (medium, fix-risk low) Production `index.html` carried Angular's inlined critical CSS and an inline `<script>` that switches the stylesheet from `media="print"`; the CSP Story 1.7 adds (DW-32) would block both and leave the screen unstyled. The production configuration now sets `optimization.styles.inlineCritical: false`, and `brand.test.mjs` pins it; the served page holds one stylesheet link and the module script [web/angular.json:49]
- [x] [Review][Patch] (medium, fix-risk low) UX-DR9 (tabular numerals for figures) was listed for the story but neither built nor handed on. `type-figure-lg` and `type-figure` now set `font-variant-numeric: tabular-nums`, pinned by `brand.test.mjs` and the Chromium type test (figure tokens `tabular-nums`, the other eight `normal`). Money set in `title` or `body-strong` takes it from its own component's rule, per DESIGN's Typography bullet [web/src/styles/type.css:40]
- [x] [Review][Patch] (medium, fix-risk low) The focus-ring test found its first probe by an empty class name, so the first class-less button of a later story would be measured instead. Both probes now carry `data-probe` and `tabTo` matches it [web/browser/look.spec.ts:156]
- [x] [Review][Patch] (medium, fix-risk low) The right clear space was measured against a full-width host (about 1,000 px), so it could not fail. The host is now shrunk to `max-content` before measuring [web/browser/look.spec.ts:114]
- [x] [Review][Patch] (medium, fix-risk low) Nothing checked that the four icon links point at the instance; `page.request` fetched them from wherever the `href` said. Each link's origin now equals the screen's [web/browser/look.spec.ts:312]
- [x] [Review][Patch] (medium, fix-risk low) `contrast.test.mjs` compared `GROUNDS` with the same literal, so a new soft fill in DESIGN would be skipped silently. It now expects the four grounds plus every `-soft` key of the front matter [web/tools/contrast.test.mjs:25]
- [x] [Review][Patch] (low, fix-risk low) The brand-orange allowance matched by suffix and substring: any `*brand.component.css`, and any selector containing `.docket` (`.ocu, .docket`, `.docket-banner`). The triage log's earlier reason ("matches the path under src/app/shell") did not hold. The lint now requires the exact path `src/app/shell/brand.component.css` and the exact selector `.docket`; the served-rules test requires `.docket` with only Angular's attribute [web/tools/lint-screen.mjs:150]
- [x] [Review][Patch] (low, fix-risk low) Nothing kept `lucide` imports inside `ocu-icon`. The lint now refuses a `lucide` import in any `.ts` other than `src/app/shell/icon.component.ts` and spec files [web/tools/lint-screen.mjs:160]
- [x] [Review][Patch] (low, fix-risk low) A multi-layer `box-shadow` passed when one layer used `var(--color-shadow)`. Only a single layer whose only color is `var(--color-shadow)` passes now [web/tools/lint-screen.mjs:169]
- [x] [Review][Patch] (low, fix-risk low) Vendor-prefixed `-webkit-box-shadow`, `-webkit-text-shadow` and `-webkit-(backdrop-)filter` escaped the flat rules' lookbehind; they are findings now [web/tools/lint-screen.mjs:172]
- [x] [Review][Patch] (low, fix-risk low) `8PX` and the other absolute units (`pt`, `pc`, `cm`, `mm`, `in`, `q`) passed the size rule; `px` is case-insensitive now and the others are a finding [web/tools/lint-screen.mjs:165]
- [x] [Review][Patch] (low, fix-risk low) `block-size`, `calc(var(...))` and `var( --spacing-x)` with a space escaped the min-height rule; the rule now reads any `height` or `block-size` value that holds a bar, row, pill or control token [web/tools/lint-screen.mjs:166]
- [x] [Review][Patch] (low, fix-risk low) `hwb(`, `lab(`, `lch(`, `oklab(`, `oklch(` and `color-mix(` passed the raw-color rule; they are findings now (named colors: see Rejected) [web/tools/lint-screen.mjs:146]
- [x] [Review][Patch] (low, fix-risk low) `outerHTML`, `insertAdjacentHTML` and `document.write` passed the rule meant to keep HTML out of the screen; they are findings now [web/tools/lint-screen.mjs:156]
- [x] [Review][Patch] (low, fix-risk low) `contrast.test.mjs` read the front matter with its own regex; it uses `parseFrontMatter` now (the Code Map's one reader) [web/tools/contrast.test.mjs:38]
- [x] [Review][Patch] (low, fix-risk low) Nothing kept other brand files (`icon-512.png`, the full logo) out of `web/public/`, which ships whole. `brand.test.mjs` now lists the folder exactly [web/tools/brand.test.mjs:27]
- [x] [Review][Patch] (low, fix-risk low) The two OFL texts were not tied to their own family. Each must now name its family's project authors [web/tools/brand.test.mjs:36]
- [x] [Review][Patch] (low, fix-risk low) `fonts.css` repeats the build's `baseHref`, and nothing tied the two together. The test now builds the expected URLs from `baseHref`, and the comment no longer says the address follows the base [web/tools/brand.test.mjs:110]
- [x] [Review][Patch] (low, fix-risk low) `ci/install-tier.sh`'s header described only `screen.spec.ts` for the Chromium run that now also runs `look.spec.ts` (comment only) [ci/install-tier.sh:17]
- [x] [Review][Patch] (low, fix-risk low) `ICON_TAGS`'s doc comment said such an icon "does not render", but a node of another tag is silently left out of the icon. Corrected [web/src/app/shell/icon.component.ts:9]
- [x] [Review][Patch] (low, fix-risk low) The served-rules test did not descend into nested style rules; it walks every rule that holds rules now [web/browser/look.spec.ts:191]
- [x] [Review][Patch] (low, fix-risk low) Stray six-space indent on the `text-shadow` line of the lint (rewritten with the prefix fix) [web/tools/lint-screen.mjs:172]

Rejected:
- (low, by-design, DW-39) The tab title is a literal in `index.html`, not a `Shell` entry (acceptance-auditor, citing AD-15). The spec's Tasks and Story 1.4 fix the static title in the host page. That page is not an Angular template, and the strings generator writes only `src/generated/`. The wording was ruled at U-14. Read as outside AD-15's "screen's fixed strings", so not a Rule 6 violation.
- (low) Literal `rem`/`em` sizes are not linted (acceptance-auditor). A rem size follows the reader's text size, and the spec's Sizes row names `px` and the heights. Media-query breakpoints cannot read a custom property, so a ban needs at-rule handling. reopen_if: a hand-written stylesheet outside an at-rule prelude holds a literal rem or em size.
- (low) Named colors (`white`, `red` ...) are not linted (edge-case-hunter). The fix needs a keyword list and value-position parsing, with `transparent` and `currentColor` allowed. reopen_if: a stylesheet under `web/src/` sets a named color.
- (low) The hex rule flags `#add`-like template refs (edge-case-hunter). A loud, fixable false finding; no such text exists.
- (low) `style="..."` attributes and `[style.*]` bindings are not checked for px or flatness (edge-case-hunter). This needs template parsing, and dynamic widths (`[style.width.%]`) are legitimate; template styles arrive with later stories.
- (low) Native CSS nesting hides a `:hover` rule from the lint (edge-case-hunter). The stylesheets are flat, and the fix is a brace-depth parser.
- (low) A `.ts` string holding `/*` or ` //` blanks code up to the next `*/` (edge-case-hunter). Needs a string-aware scanner; no such string exists.
- (low) A malformed printed ratio (`4.61.`) parses as NaN and is not compared (edge-case-hunter). Needs a typo in DESIGN; the row-count assertions catch a skipped row.
- (false) A pairing that names several backgrounds checks only the first (edge-case-hunter). No row of either table names more than two colors.
- (false) A `###` subsection after Contrast would be parsed as pairings (edge-case-hunter). Contrast runs straight into `## Typography` (DESIGN L687).
- (low) `favicon.mjs` does not validate the 48 frame's bit depth (edge-case-hunter). A run-once tool; its output is pinned byte for byte and frame by frame (same as the earlier pass).
- (low, by-design) `font-display: block` cannot promise "never in a fallback face" past the block period (edge-case-hunter). AC 4 and DESIGN state the preload guarantee; the face is same-origin.
- (low) `look.spec.ts` resolves the repository root from the working directory (edge-case-hunter). It fails loudly (ENOENT), and every runner starts it from `web/`.
- (low) The commit message lists "flatness" among the global stylesheets, but the lint holds it (edge-case-hunter). History; the lint is the spec's check.
- (low) `look.spec.ts` parses the ICO directory itself instead of reusing `readIco` (reviewer, Rule 2). Tried: Playwright's loader treats an imported `.mjs` as CommonJS, so `favicon.mjs`'s `import.meta` script guard cannot load there.

## Spec Change Log

## Review Triage Log

### 2026-12-01 -- Review pass
- verdicts: 41 findings -- high 0, medium 7, low 34, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: fonts.css hard-codes /ocudocket/ while the preload is base-relative -- the spec fixes the root-relative form (Design Notes); the base is fixed by angular.json and look.spec.ts asserts one request for the preloaded face
  - `[medium]` `[patch]` Blind: reduced-motion test reads scroll-behavior as auto in both cases -- probe now sets smooth on the root; "reduce" expects auto, "no-preference" smooth; mutation (rule lines removed) red
  - `[medium]` `[patch]` Blind: the Tab test assumed no other focusable element -- tabTo() presses Tab until the injected button with the class is focused (max 20), else throws
  - `[low]` `[patch]` Blind: manifest grep in web.test.sh assumed quoted attributes -- now grep -qiE rel=.?manifest
  - `[low]` `[reject]` Blind: buildIco does not validate the 48-pixel source bitmap -- a run-once tool on a committed source whose output brand.test.mjs pins byte for byte and frame by frame; a different source fails that test
  - `[low]` `[reject]` Blind: brand.test.mjs asserts favicon.ico differs from logo/web/favicon.ico -- the spec requires exactly this (the original is the faulty file; AC 9 mutation)
  - `[low]` `[reject]` Blind: ocu-icon has no label input, always aria-hidden -- the spec fixes aria-hidden; the first consumer (Story 1.6) names its controls
  - `[low]` `[reject]` Blind: hex lint false positives on #add-like ids -- no such text in the screen; the fix adds value-position parsing for a case nobody meets
  - `[low]` `[reject]` Blind: stray indent of one each() line in lint-screen.mjs -- cosmetic
  - `[low]` `[reject]` Blind: OFL-Montserrat.txt trailing space, no upstream versions in the notices -- the OFL text is the unchanged shipped copy; the notices state the files are unchanged
  - `[low]` `[reject]` Blind: Lucide notice checked by substring only -- web.test.sh checks the built 3rdpartylicenses.txt names lucide; the text comes from the build tool
  - `[low]` `[reject]` Intent: tests mostly exercise sources and the build while the served surface is one spec -- by design: tier 1 plus one Chromium spec on the served screen is what the spec asks; look.spec.ts ran on a ci/stack.sh stack and in the install tier (screen and down modes)
  - `[low]` `[reject]` Intent: nothing renders ocu-icon yet, so the real dist holds no icon (tree-shaken) -- the spec says no consumer in this story; web.test.sh checks the eight paths and the licenses entry on a build with a consumer slot; recorded under Design Notes, Decided in-stage
  - `[low]` `[reject]` Edge: named colors, hwb(, lab(, oklch( and color( are not linted -- the spec names hex, rgb( and hsl(
  - `[low]` `[reject]` Edge: the hex rule flags #add-like ids -- same as the blind finding on hex false positives
  - `[low]` `[reject]` Edge: px is checked in .css only -- the spec says hand-written CSS; an inline px style is a template feature of a later story
  - `[low]` `[reject]` Edge: native CSS nesting hides a hover rule from the lint -- no nesting in the screen; the stylesheets are flat
  - `[low]` `[reject]` Edge: a :hover inside :not() is flagged -- a false finding is a loud, fixable failure and no such rule exists
  - `[low]` `[reject]` Edge: brand-orange rule allows a selector list or look-alike class -- lint names the file and needs a .docket rule; AC 2 mutation (orange on Ocu) red in lint and browser
  - `[low]` `[reject]` Edge: a file named like brand.component.css passes the file check -- the check matches the path under src/app/shell
  - `[low]` `[reject]` Edge: outerHTML, insertAdjacentHTML and document.write are not linted -- the spec names innerHTML and the sanitizer bypass
  - `[low]` `[reject]` Edge: var(--color-shadow) allowed in any file -- the spec allows the one shadow color; the rule is reserved by comment for large-amount-step
  - `[low]` `[reject]` Edge: ocu-icon with a name outside ICON_NODES renders an empty svg at runtime -- the name type admits only the eight and the component test names the set
  - `[low]` `[reject]` Edge: the mark has no width and height attributes, so layout may shift on load -- the spec fixes the height by token and the width by proportion; the mark is the only content above the outlet
  - `[low]` `[reject]` Edge: favicon.mjs bitmap48 does not check bit depth or mask -- same as the blind finding on buildIco
  - `[low]` `[reject]` Edge: readIco throws a RangeError on a truncated file -- the input is a committed file pinned by tests
  - `[low]` `[reject]` Edge: a contrast row with non-numeric ratio cells is skipped -- the test requires the full row count for both tables
  - `[low]` `[reject]` Edge: ratio tolerance 0.011 against the matrix 0.01 -- the printed values are two decimals, so a difference of 0.01 is the rounding bound
  - `[low]` `[reject]` Edge: the icon probe uses only the first path of each icon -- adequate to tell the eight from bell; a Lucide upgrade is a pinned, exact change
  - `[low]` `[patch]` Edge: manifest grep assumes quotes -- same patch as the blind finding on the manifest grep
  - `[low]` `[reject]` Edge: fonts.css root-relative URL versus base-relative preload -- same as the blind finding on /ocudocket/
  - `[medium]` `[patch]` Gap: the body rule in base.css (font, size, weight, line height, margin) is unpinned -- look.spec.ts now reads body text and margin against the body token; mutation (margin removed) red in both modes
  - `[medium]` `[patch]` Gap: lintScreen on .ts and .html is not tested end to end -- new checks.test.mjs case plants a template with data-theme and a .ts with a hex; mutation (extension list cut to .css) red
  - `[medium]` `[defer]` Gap: ocu-icon sm, md and lg sizes are never rendered with their sizes (jsdom does not apply the stylesheet) -- no view renders an icon until Story 1.6, whose browser test can pin the rendered size
  - `[low]` `[patch]` Gap: brand-icon.spec.ts expect(other).toBe(bell) cannot fail -- removed; the @ts-expect-error is the guard
  - `[medium]` `[patch]` Gap: scrollBehavior auto in both reduced-motion readings -- same patch as the blind finding on scroll behavior
  - `[low]` `[reject]` Gap: document.fonts.check in the wordmark test may race -- unconfirmed (maybe-false in the reviewer); open() awaits fonts.ready after the Montserrat preload and 15 of 15 passed on three stacks and the install tier; reopen_if a flake appears
  - `[medium]` `[patch]` Gap: the Tab test depends on the page having no other focusable element -- same patch as the blind finding on the Tab test
  - `[low]` `[reject]` Gap: mutation lines cover one clause of some ACs -- Rule 19 asks one demonstrated mutation per AC; the other clauses have table-driven tests
  - `[low]` `[reject]` Gap: web.test.sh and brand.test.mjs read logo/ and mockups from the checkout root -- both are tracked in the tree; follows the script pattern
  - `[low]` `[reject]` Gap: the @ts-expect-error guard holds only if specs are type-checked -- the AC 7 mutation went red on it

## Design Notes

**Governing ADs:** AD-18 (the stack and no component kit; follows the device setting with no control; native controls with a visible focus ring; the four generators from DESIGN, outputs never committed; fonts, icons and scripts bundled with the fonts' license texts; nothing from another site; no manifest); AD-15 (no string outside the catalog: the wordmark parts are catalog entries); AD-2 (the browser spec, the node tests and the components are new files found by convention; no shared list edited); AD-22 (tier 1: generator, lint, contrast and component tests; browser: Chromium on a running stack); AD-23 (stacks only from `ci/stack.sh`; never slot A); AD-16 and AD-17 (the anonymous application serves the new files through `ScreenFiles` and the package copies `web/dist/`, unchanged). Conventions: Screen, Screen build and serving, Third-party licences, Generated files, Catalogs, Public text. Stack rows: "Inter and Montserrat — the three font files of the mockups, SIL Open Font License 1.1" and "Lucide icons, inlined — 1.84.0".

**Licences.** The OFL fonts are covered by the spine: the Stack table names the three files under OFL 1.1 and the "Third-party licences" convention says the release tree carries the fonts' licence texts, which `ci/release-check.sh` enforces. Lucide is ISC, in the allowed list. No owner-only licence item.

**Veto-window items (for the lead).**
1. New dependency: `lucide` 1.84.0 (ISC), exact, in `dependencies` (bundled; tree-shaken to the eight icons; `sideEffects: false`). New third-party material: the three font files (OFL 1.1, unchanged), already named by the Stack table.
2. Public text: the tab title "OcuDocket: Decision list for Supply Chain Orchestrator" (DESIGN gives name then tagline, not the separator; the colon is chosen here); the catalog entries "Ocu" and "Docket"; the three new sections of `THIRD-PARTY-NOTICES.md`.
3. The committed `web/public/favicon.ico` is a derived file made by `web/tools/favicon.mjs` and pinned byte for byte by `brand.test.mjs`. It is treated as a repaired asset (like the derived marks in `logo/web/`), not a generator output under the "Generated files" convention; the alternative (a fifth build-time generator) would contradict AD-18's four.

**Decided in-stage (reversible).**
- Implement stage: `ocu-icon` has no consumer in this story, so the production build tree-shakes `lucide` out and the real `web/dist/` holds no icon path and no Lucide entry in `3rdpartylicenses.txt`. `ci/tests/web.test.sh` therefore builds its test-only area with a slot that draws all eight icons and checks the eight paths, not `bell`'s, and the licenses entry there. The Lucide notice says the text is in `3rdpartylicenses.txt` whenever the screen bundles an icon. Story 1.6 is the first real consumer.
- Light/dark lives in the tokens generator (Epic 1 owns it; extend, don't copy): a hand-written list of 24 mappings could drift from the front matter. Components read `--color-<k>`; `--colors-<k>` stays the raw value.
- `favicon.ico` frames: 16 and 32 from the two favicon PNGs (the AC's "rebuilt from the two favicon PNGs"); the 48 frame, which no PNG can give without resampling, keeps the original file's 48-pixel bitmap with a complete mask. The original's mask bits are all zero (opaque), so the 48 frame looks as before; the 16 and 48 frames were the faulty ones.
- Logo, touch icon, favicon and font files are copied into `web/public/` because `@angular/build` refuses assets outside the workspace; `brand.test.mjs` keeps each copy equal to its source.
- Fonts are unhashed under `fonts/` so the preload can name Montserrat Bold and the OFL texts sit beside the files; `@font-face` uses the root-relative `/ocudocket/fonts/…`, which the build leaves in place and which matches `baseHref`.
- Type is ten global classes `type-<token>` plus three stack properties in `type.css`: the generator reads the front matter only (S-20), and the stacks are in DESIGN's body, so a tier 1 test pins them to DESIGN's text.
- `ocu-brand` shows at the top of `ocu-root` until Story 1.8 places it in `app-header` as the home link; it is not a link here.
- The flat rule allows one `box-shadow`, only in `var(--color-shadow)`, so `large-amount-step` (a later epic) needs no lint edit.
- Hover and press may set `border-color` as well as `background-color`, because a filled button's border follows its fill.
- The lint forbids `rgb(`/`hsl(` as well as hex (UX-DR2: every color from a token).
- UX-DR21's other items are features of later stories; this story's lint covers the look-level ones (theme control, `data-theme`, the mockups' stylesheet, dotted underlines).
- Contrast is computed from the front matter (DESIGN: "computed from the token values"); the Chromium spec proves the screen applies exactly those values, so the two checks together cover the screen.
- No addendum row: no new runtime fact. The ICO's mask lengths are recorded above.
- Split (product default 4): not recommended. All work is in `web/` plus two catalog entries, one tier 1 suite, one browser spec; a split would add a plan, review and QA round for no earlier delivery (the lead's 1.4 ruling weighed the same).

**Rule 1/2.** Integration AC: the install tier's default run executes `look.spec.ts` on the README's printed address (matrix row "Integration"). `ocu-icon` has no consumer in this story; the first consumer will be Story 1.6.
- Consumed-by: 1.6 (`ocu-icon` in `status-pill`, `progress-line`, `back-link`, `banner`; `--color-*`, `type-*`, `focus-inside`, the reduced-motion rule, the lint), 1.7 (`ocu-brand` in `sign-in`), 1.8 (`ocu-brand` as the header's home link; `header-height` as a min-height), every later screen area (tokens, type classes, lint).
- Consumes: 1.4 (`web/`, the tokens generator and `parseFrontMatter`, `ocuText`, the lint, `web.test.sh`, the Playwright setup, `ScreenFiles`, `ci/release-check.sh`, the install tier's Chromium run), 1.2 (the `Shell` catalog, `ci/catalogs.py`).
- Extend, don't copy: the mode block extends `gen-tokens.mjs`; the look rules extend `lint-screen.mjs`; the tests reuse `parseFrontMatter`; `look.spec.ts` follows `screen.spec.ts`; `ocu-icon` follows OcuTalon's icon component, drawing from the `lucide` package instead of copied paths.

**Ledger inbox:** none for this story.

**Lead rulings at spec validation (2026-12-02, unattended run 20261130T2257Z-1-29):**
- Split: not needed (decided).
- `lucide` 1.84.0 (ISC) and the new public text (tab title, "Ocu"/"Docket" catalog entries, the notices sections): kept — inbox U-14.
- The committed `web/public/favicon.ico` built once by `web/tools/favicon.mjs` and pinned by a test: decided — a repaired asset, not build output; AD-18's four generators stand.

## Verification

Export `TMPDIR` as the stage's session scratchpad; make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22); restore a mutated file with `cp` or `git checkout --` and confirm `git status --short`. A fresh tree `$D` is built as in Story 1.4's Verification (temporary index under `$TMPDIR`, `bash ci/release-tree.sh --ref "$t" "$D"`). Once per machine: `(cd web && npx playwright install chromium)`.

**Commands:**
- (loop) `cd web && npm run licences && npm run lint` -- expected: exit 0.
- (loop, timeout 600000) `cd web && npm test` -- expected: component and node tests pass (generators, checks, brand, contrast).
- (loop) `python3 ci/catalogs.py check`, then `bash ci/tests/catalogs.test.sh` -- expected: pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on 1960; `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket/Text/Shell.cls` (`namespace: "SC"`); then one `iris_execute_tests` call for `OcuDocket.Test.Text.CatalogTest` -- expected: pass.
- (loop, timeout 600000) `bash ci/tests/web.test.sh` -- expected: all PASS, every mutant red.
- (loop, timeout 600000) `bash ci/stack.sh up --name look` -- expected: a stack built from the working tree.
- (loop, timeout 600000) `port=$(bash ci/stack.sh info --name look | sed -n 's/^port=//p'); cd web && OCD_SCREEN_URL="http://127.0.0.1:$port/ocudocket/" node_modules/.bin/playwright test` -- expected: `screen.spec.ts` and `look.spec.ts` pass.
- (loop) `bash ci/stack.sh down --name look` -- expected: `ci/stack.sh ls` no longer lists it.
- (once, timeout 600000) build `$D`, then `bash ci/install-tier.sh --tree "$D" --screen` -- expected: pass, the new files among those fetched.
- (once, timeout 600000) build a fresh `$D`, then `bash ci/install-tier.sh --tree "$D" --down` -- expected: pass, the Chromium run with both specs included; no `ocd-it-*` project left.
- (once) `bash ci/static-checks.sh`, then each `ci/tests/*.test.sh`, one command per file -- expected: all pass.

`mutation:` lines (each applied and observed red on 2026-12-01, then reverted with the tree identical; browser mutants were reloaded onto the `look` stack):
- AC 1: the mode block uses the light value in the dark media query -> `generators.test.mjs` red (the mode-properties test) and `look.spec.ts` red on the dark tokens test; the lint's hex pattern disabled -> `checks.test.mjs` red on four look-lint cases (the planted `#fff`, `.ts`, `.html` and the generated-folder case).
- AC 2: `--colors-brand-orange` on "Ocu" in `brand.component.css` -> the lint exits 1 ("used only on the wordmark's Docket rule, not outside the wordmark") and `look.spec.ts` red on the wordmark test, "Ocu" expected `ink` and received `brand-orange`, in both modes.
- AC 3: `letter-spacing` removed from `type-wordmark` in `type.css` -> `brand.test.mjs` red on the type rule test and `look.spec.ts` red on the wordmark and the type-classes tests.
- AC 4: a fourth font file copied into `web/public/fonts/` -> `web.test.sh` red on the font files check ("not exactly the three"); the preload link removed from `index.html` -> `look.spec.ts` red on the preload and faces test.
- AC 5: `outline-offset` set to `var(--spacing-4)` in `base.css` -> `look.spec.ts` red on the focus ring test in both modes; a planted `box-shadow: 0 var(--spacing-hairline) var(--spacing-2) var(--color-ink)` -> the lint exits 1 ("only var(--color-shadow) may cast one").
- AC 6: the reduced-motion rule removed from `base.css` -> `look.spec.ts` red on the reduced-motion test.
- AC 7: Lucide's `bell` imported and added to the names and nodes in `icon.component.ts` -> `web.test.sh` red on "icons in the bundle" (`bell-in-bundle`) and on `npm test` (`brand-icon.spec.ts`: the name set, and the `@ts-expect-error` no longer applies).
- AC 8: the dark `<source>` removed from `brand.component.html` -> `look.spec.ts` red on the mark test in dark mode only.
- AC 9: `favicon-16.png` removed from `web/public/` -> `look.spec.ts` red on the favicon test; `web/public/favicon.ico` replaced by `logo/web/favicon.ico` -> `brand.test.mjs` red (three tests).
- AC 10: `line-strong-dark` set to `#5E7389` in `DESIGN.md` (restored after) -> `contrast.test.mjs` red, the findings naming `line-strong on surface, dark`, `... on neutral-soft, dark` and the other pairs that use the token.
- AC 1 (review pass): the extension list of the lint loop cut to `.css` -> `checks.test.mjs` red on the template and `.ts` case; `margin: 0` removed from the `html, body` rule of `base.css` -> `look.spec.ts` red on the applied-tokens test in both modes.
- AC 6 (review pass): the `scroll-behavior: auto !important` line removed from `base.css` -> `look.spec.ts` red on the reduced-motion test (the root's inline `smooth` wins).
- AC 11: a planted `data-theme` in `root.component.html` -> the lint exits 1 ("a leftover of the mockups").

QA stage (2026-12-01), tests added or changed (QA), each mutation applied, observed red, reverted with `git status --short` back to the three QA-modified files:
- `web/tools/checks.test.mjs` (QA): six `look lint (QA)` cases, one per bar, row, pill or control height (`row-height`, `row-min-height`, `entry-height`, `header-height`, `touch-min`, `control-lg`: refused as `height`, allowed as `min-height`, each a real spacing token of DESIGN.md), and seven raw-color spellings (`rgba(`, `hsla(`, `RGB(`, `#FFFF`, six- and eight-digit and three-digit hex).
- `web/tools/brand.test.mjs` (QA): `.gitattributes` marks the nine served binaries (three fonts, two marks, touch icon, two favicon PNGs, `favicon.ico`) binary and not text, read with `git check-attr`.
- `web/browser/look.spec.ts` (QA): no served style rule reads `--colors-brand-navy`, `-teal` or `-offwhite`; outside `:root`, only a `.docket` rule reads a raw `--colors-*` value, and it reads `brand-orange` alone.
- mutation (AC 3, QA): `'row-height', ` dropped from the lint's `CONTROL_HEIGHTS` -> `checks.test.mjs` red on the `row-height` case only.
- mutation (AC 1, QA): the lint's color-function pattern changed from `(?:rgb|hsl)a?` to `(?:rgb|hsl)` -> `checks.test.mjs` red on the `rgba(` and `hsla(` cases.
- mutation (AC 4, QA): the `*.woff2 binary` line removed from `.gitattributes` -> `brand.test.mjs` red on the `.gitattributes` test.
- mutation (AC 2, QA): `.mark { background-color: var(--colors-brand-offwhite); }` appended to `brand.component.css`, stack reloaded -> `look.spec.ts` red on the new served-rules test alone (15 other tests green); the lint is red on it too.
- Run: `npm run lint`, `npm test` (23 component, 112 node tests), and `playwright test` on a `ci/stack.sh` stack named `qa15` (16 of 16, torn down; `ci/stack.sh ls` empty).

Code review (2026-12-01): each mutation was applied, observed red and reverted, with `git status --short` and `git diff` back to the pre-mutation state. The five browser mutants went into one reload of a `ci/stack.sh` stack named `cr15`; each reddened only its own test, and the other 9 of 16 stayed green.
- mutation (AC 8, review): `brand.component.css` right padding set to 0 -> `look.spec.ts` red on the mark test in both modes (right clear space 0, expected >= 20).
- mutation (AC 5, review): `outline-offset: var(--spacing-4)` in `base.css` -> `look.spec.ts` red on the focus-ring test in both modes, with the `data-probe` buttons.
- mutation (AC 2, review): the Docket rule's selector changed to `.wordmark .docket` -> `look.spec.ts` red on the served-rules test (selector not exactly `.docket`) and the lint exits 1 ("used only in the wordmark's .docket rule").
- mutation (AC 3, review): `font-variant-numeric: tabular-nums` removed from `.type-figure` -> `look.spec.ts` red on the type-classes test (`type-figure`: "normal") and `brand.test.mjs` red on the type rule test.
- mutation (AC 9, review): the touch-icon link pointed at `https://example.invalid/` -> `look.spec.ts` red on the favicon test (origin).
- mutation (AC 2, review): the lint's exact-path check put back to `file.endsWith('brand.component.css')` -> `checks.test.mjs` red on the look-alike brand stylesheet case only.
- mutation (AC 5, review): the box-shadow check put back to "contains var(--color-shadow)" -> `checks.test.mjs` red on the two-layer case only.
- mutation (AC 1, review): `oklch` dropped from the color-function pattern -> `checks.test.mjs` red on the `oklch(` case only.
- mutation (AC 3, review): `(?:height|block-size)` narrowed to `height` -> `checks.test.mjs` red on the `block-size` case only.
- mutation (AC 7, review): the lucide-import pattern disabled -> `checks.test.mjs` red on the lucide-import case only.
- mutation (AC 10, review): `neutral-soft` dropped from `GROUNDS` in `contrast.mjs` -> `contrast.test.mjs` red on the grounds test (and the two pairing tests).
- mutation (AC 8, review): `favicon-16.png` moved aside within `web/public/` (moved back) -> `brand.test.mjs` red on the exact-listing and byte-copy tests.
- mutation (AC 4, review): Montserrat's OFL text copied over `OFL-Inter.txt` -> `brand.test.mjs` red on the license-family test.
- mutation (AC 4, review): `baseHref` set to `/ocudocket2/` -> `brand.test.mjs` red on the stylesheets-and-fonts test; `inlineCritical` set to `true` -> the same test red.
- Run after the patches: `npm run lint`, `npm run licences`, `npm test` (component tests and 129 node tests), `ci/tests/web.test.sh` (25 PASS), `ci/static-checks.sh`, and `playwright test` on stack `cr15` (16 of 16; the served `index.html` holds no inline style or script). The stack was torn down and `ci/stack.sh ls` is empty.

Shared surfaces:
- `tokens.css` (generators.test.mjs token assertions; every later stylesheet);
- the lint's rules and success line (`checks.test.mjs`, `web.test.sh` mutants);
- the `Shell` catalog's entries and the generated `strings.ts` (`CatalogTest`, `catalogs.test.sh`, `shell.spec.ts`);
- `web/package.json` and the lockfile (`checks.test.mjs` stack pins, `licences.mjs`);
- `THIRD-PARTY-NOTICES.md` (`checks.test.mjs` notices test);
- `ocu-root`'s template (`shell.spec.ts`, `screen.spec.ts`);
- `web/dist/`'s file list (`release-check.sh`, `--screen` file count, IPM file checks);
- `index.html` (no test pins its title today).

Every test added or changed passes on a fresh environment, in either order. Browser checks run only on `ci/stack.sh` stacks and in the install tier's own projects, which each run removes; on slot A only compile and `CatalogTest` run.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The screen has its look: the tokens generator emits mode-switched `--color-<key>` properties (light, and dark under `prefers-color-scheme`), with a named failure for a missing twin; hand-written `fonts.css`, `type.css` (ten type classes, three stacks) and `base.css` (canvas and ink, focus ring, `focus-inside`, reduced motion); the three Inter and Montserrat files with their OFL texts, the mark and touch icon and favicons in `web/public/` with a rebuilt three-frame `favicon.ico` (`web/tools/favicon.mjs`); `ocu-icon` (the eight Lucide 1.84.0 icons, inline SVG) and `ocu-brand` (mark and two-span wordmark, shown above the outlet); the title, icon links and Montserrat preload in `index.html`; the two `Shell` catalog entries; the look rules in the lint and a contrast test over DESIGN's two tables; `look.spec.ts` in Chromium; notices for Inter, Montserrat and Lucide.

**Files.** `web/tools/{gen-tokens,lint-screen}.mjs` and `web/tools/{generators,checks}.test.mjs` (mode block, look rules and their cases); new `web/tools/{favicon,contrast}.mjs`, `brand.test.mjs`, `contrast.test.mjs`; `web/src/styles/*.css`; `web/src/app/shell/{icon,brand}.component.*`, `brand-icon.spec.ts`, `root.component.*`; `web/public/**`; `web/angular.json`, `web/src/index.html`, `web/package.json` and lockfile (`lucide` 1.84.0 only); `web/browser/look.spec.ts`; `ci/tests/web.test.sh`; `src/OcuDocket/Text/Shell.cls`; `THIRD-PARTY-NOTICES.md`; `.gitattributes`.

**Review.** 41 findings from four layers: 0 high, 7 medium, 34 low. Patched: the reduced-motion scroll check, the Tab test's reliance on an empty page, the unpinned `body` rule, the lint's `.ts` and `.html` loop (each with a mutation, see Verification), a dead assertion, and the manifest grep. Deferred: the rendered sizes of `ocu-icon` (frontmatter `deferred:`). Every rejected finding and its reason is in the Review Triage Log.

**Follow-up review recommended: true** (first pass, four medium entries patched). Unverified risk: the patched `look.spec.ts` assertions (Tab loop, body styles, smooth scroll probe) ran green on one stack and red under mutation, and nothing re-reviewed the patches.

**Verification.** `npm run licences`, `npm run lint`, `npm test` (23 component tests, 98 node tests), `python3 ci/catalogs.py check`, slot A compile of `Shell.cls` and `CatalogTest` 3 of 3, `ci/tests/web.test.sh` all PASS, `ci/stack.sh` stack `look` with `playwright test` 15 of 15 (torn down), `install-tier.sh --screen` and `--down` all checks passed (the `--down` run executed both specs on the printed address), `ci/static-checks.sh` and every `ci/tests/*.test.sh` exit 0.

**Residual risks.** The production build holds no icon until Story 1.6 consumes `ocu-icon` (see Design Notes). The production `index.html` carries Angular's inlined critical CSS and a small script, which Story 1.7's CSP must allow for. The lint treats any `#abc`-shaped text in `.ts` and `.html` as a hex color.
