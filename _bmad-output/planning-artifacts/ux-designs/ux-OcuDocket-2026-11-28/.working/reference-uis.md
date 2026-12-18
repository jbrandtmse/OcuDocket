# Reference UIs: OcuPilot and OcuTalon

Survey date 2026-11-28. Factual record of two existing UIs by the same owner, offered "for ideas". It proposes nothing for OcuDocket.

## How this was read (coverage and limits)

- **UX documents.** All four were read by two delegated readers working from a written brief; their notes were then spot-checked against the documents (the OcuTalon demo-mode section, the OcuPilot judge journey) and against the built token files, which carry the same hex values.
  - Read in full: OcuTalon `DESIGN.md` and `EXPERIENCE.md`; OcuPilot `DESIGN.md`; OcuPilot `EXPERIENCE.md` lines 1-251 and 647-1086.
  - **Not read line by line:** OcuPilot `EXPERIENCE.md` lines 252-646, a 455 KB table of about 395 fixed on-screen strings. It was keyword-searched (judge, demo, sample, seed, reset, tour, example, welcome, walkthrough, contest and similar) and about 22 rows were sampled for tone. No row concerns a demo mode, tour or judge feature.
- **Screenshots.** Every PNG named in the brief was opened (10 in OcuPilot `.angular/shots`, 2 in `.worktrees/.coordination`, 6 in OcuTalon `docs/images`). Three later OcuPilot screenshots in `docs/images` (used by its README) and both logo files were opened as well.
- **Source.** Package manifests, build configuration, global styles, token files, theme code, app shell, routing and the page or screen lists. Individual components were not read.
- **Not found.** OcuPilot's hosted-demo landing page ("Open the demo") and its reset machinery are not in the repository; only the README and articles mention them. OcuTalon has no screenshot of its splash, resetting view, guide finish state or "Other things to try" panel; the HTML mockups show them as designed.
- `irislib`, `irissys`, `irisui`, `irisdocs`, `node_modules`, `dist`, `.worktrees` (apart from the two named screenshots) and the slot checkouts were not opened.

---

## OcuPilot

Paths are under `~/git/OcuPilot/`. UX folder: `_bmad-output/planning-artifacts/ux-designs/ux-OcuPilot-2026-09-08/`.

### 1. What it is and who the UI is for

- An Angular replacement for the IRIS System Management Portal with an LLM "agent co-pilot" docked beside every screen. The agent reads the open screen, proposes a change as a card, and nothing changes until the user presses Confirm; the write runs with the user's privileges and is marked in the IRIS audit database.
- Contest 48 entry ("Build Your Own Management Portal"); the README records 1st place in the Experts nomination. It has since been developed further as a product.
- Personas in `EXPERIENCE.md`: Dana (developer on her own container), Marcus (operations administrator on a change-controlled production, read-only use), Priya (contest judge, "30 minutes and a laptop").
- Desktop web only, current Chrome supported, English only, no touch or mobile, no CDN.

### 2. UI technology

| Item | Fact |
| --- | --- |
| Framework | Angular 22.1.5, standalone components, `@angular/build:application`, TypeScript 6.0.3 |
| Design system | Angular Material 22.1.5 (Material 3) and the CDK as the theme and token base; `DESIGN.md` calls itself a "brand-layer delta" over Material tokens (theme "V3 Lantern", direction "Bridge") |
| Components in practice | Almost all hand-built: 63 shell components in `ui/src/app/shell` (data table, dialog, toast host, proposal card, command box, rail, side bar, status bar and more). Only `@angular/material/tabs` is imported from Material, plus two CDK modules |
| Styling | SCSS partials in `ui/src/styles`: `_tokens`, `_theme`, `_typography`, `_metrics`, `_components` (9,239 lines), `_print`. CSS custom properties prefixed `--ocu-`. `_tokens.scss` is the only file allowed a literal color; a client lint enforces it and a tool checks the 64 color roles against `DESIGN.md` |
| Other libraries | `marked` and `dompurify` for the agent's Markdown, `highlight.js` and `lowlight` for code |
| Fonts and icons | Inter (400, 500, 600) and JetBrains Mono (400, 600) as bundled woff2; area icons are hand-transcribed outline SVG paths from the mockup |
| Build | `npm run build` in `ui/`: seven pre-build guards (version guard, client lint, screen-registry drift, IPM manifest drift and others), then `ng build` to `ui/dist/ocupilot-ui`, base href `/ocupilot/` |
| Tests | Vitest component specs, Node tool tests, Puppeteer browser specs |
| Routing | Path-based. Routes are generated from `ui/src/app/core/screens.generated.ts`, a client mirror of screen descriptors declared in ObjectScript |
| Serving | From IRIS itself. The IPM module copies the bundle to the instance's `csp/ocupilot/` folder; the web application `/ocupilot` serves it through a dispatch class with a deep-link fallback and a per-response CSP nonce. REST API at `/api/ocupilot` (JWT), readiness at `/api/ocupilot/readiness`. Docker Compose path on `irishealth-community:2026.2`, web port 52774 |

### 3. Visual identity (as specified in DESIGN.md)

**Personality.** "The ship's bridge for an IRIS instance: a dense, light instrument surface framed by a solid navy chrome." Register "bold and branded", but "the brand is carried by the frame, not the content". "An administrator's instrument, not a consumer app." Stated shell reference: VS Code.

**Three colors, three meanings.** Navy is the instance's chrome. Teal is "do something" and is the only action color. Yellow is the agent and is never a control.

| Token | Light | Dark | Role |
| --- | --- | --- | --- |
| shell / on-shell / shell-edge | #0F3A5F / #EAF2F7 / #1C6A88 | #0B2440 / #E1EAF0 / #155874 | Navy chrome: header, rail, status bar; shell-edge ends the header gradient |
| primary | #12456F | #9CC5EA | Deep blue: focus ring, panel and proposal titles. Not buttons |
| primary-container | #D5E5F4 | #234A6C | User message bubble |
| secondary / on-secondary | #0B7080 / #FFFFFF | #6FD3DC / #003238 | Teal: every button, link, active tab, selection bar |
| secondary-container | #C4ECF1 | #00515A | Selected row and side-bar entry |
| surface | #FAFBFC | #141719 | Content ground |
| surface-container lowest to highest | #FFFFFF, #F3F5F7, #ECEFF2, #E2E7EB, #D8DEE3 | #0B0E10, #1B1F22, #212528, #2A2F33, #34393E | Tonal layers |
| on-surface / on-surface-variant | #1A1F24 / #4A555E | #E4E7EA / #B7BEC4 | Body and secondary text |
| outline / outline-variant | #6B7780 / #C7CED4 | #858D94 / #464C52 | Control borders, hairlines |
| agent-accent | #6B5E00 | #F2D64B | Proposal-card bar, changed-row bar, agent headings |
| agent-container / on- | #FFF6C8 / #2A2500 | #3A3200 / #FFF2B0 | Tint under the model's own words |
| change-highlight | #FFF3B8 | #4A4200 | Row or field an agent write just changed |
| egress-warning / container | #8F4300 / #FFE6CF | #FFB870 / #4A2600 | "Leaves the instance" pill |
| restrained / container | #535F68 / #E6EAED | #B0B8BF / #2A2F33 | Blocked, expired, canceled, privilege-gated |
| error and destructive | #B3261E on #F9DEDC | #F2B8B5 on #8C1D18 | Failure, delete |
| success / container | #1B6B39 / #D6F1DF | #86DDA1 / #0F3A22 | Confirmed, diff "after" |
| warning / container | #7A5000 / #FFEFC2 | #F5C858 / #4A3600 | Warnings |
| info / container | #1E5C9E / #DCEBFA | #9CC8F7 / #123A63 | Informational banners |
| code-surface / on- | #1E252B / #DCE3E8 | #07090B / #D3D9DE | Code blocks, dark in both modes |
| server-flag live, test, failover, development | #B3261E, #7A5000, #5F37A6, #1B6B39 | #FF9B93, #F5C858, #CDB8F7, #86DDA1 | Instance-type badge in the status bar; Live is red |

- 64 color roles in all (30 Material 3 roles plus 34 product roles); the full set is in `ui/src/styles/_tokens.scss`. One literal sits outside the roles: the logo's vivid teal #2090A0, used only as the far stop of the header gradient and two 2px hairlines.
- **Contrast.** WCAG 2.1 AA in both modes (4.5:1 text, 3:1 non-text and focus), with about 60 pairs tabulated.
- **Color rules.** The chrome stays navy in both themes. Gradient only in the header band and two hairlines. Two kinds of disabled: unavailable is 38% opacity; privilege-gated stays readable in the `restrained` role with the reason shown. Status colors always carry their word.
- **Light and dark.** Light by default. A full dark token set exists; the switch is "Dark theme" in the account menu.
- **Typography.** Inter for text, JetBrains Mono for identifiers and code. No display face.

| Role | Size / weight | Use |
| --- | --- | --- |
| display | 16px / 600 | Screen title, the largest text in the product |
| title | 14px / 600 | Panel, card, dialog and section titles |
| body | 13px / 400 | Table cells, transcript, forms; button labels at 600 |
| caption | 12px / 400 | Chips, banners, form labels |
| label | 11px / 600, +0.04em, uppercase | Column headers, eyebrows, status bar |
| code | 12px / 400 mono | Paths, class names, diff values, logs |

- No weight 700, nothing below 11px, numbers tabular and right-aligned.
- **Radii.** 4px (side-bar entries, menus, tags), 6px default (tables, cards, fields, banners, tiles), 12px (dialogs, user bubble), full pill (all buttons, badges, meters).
- **Spacing and density.** 4px base (4 to 32). Header 48, rail 48, side bar 240 fixed, status bar 24, command bar 50, panel 400 default and 320 minimum, table rows 36, log rows 28, controls 32, inputs 36. "13px type, 36px rows, 32px controls, 6px radii. Whitespace is spent between regions, not inside tables."
- **Elevation and motion.** Tonal layers and hairlines first. Shadows only on floating things (live proposal card, menus, dialogs, toasts), tinted navy in light mode. 120ms fades, no bounce or slide; the change highlight settles over 2s; reduced motion removes transitions.
- **Logo.** An eye whose iris is a globe, with a winged left edge and a docked panel holding a yellow robot; teal-to-navy gradient. In the header it is a horizontal lockup image on a fixed white rounded tile, the same in both themes. The robot crop is the agent's avatar. The wordmark is artwork, never typeset.

**Do's and Don'ts (condensed).**
- Say "agent co-pilot", "the agent", "the panel"; never "co-pilot" alone.
- Vendor every font, icon and script.
- Teal for every action. Yellow only for the agent, never on a control, never as a warning.
- Show privilege-gated items disabled and readable with the resource named; never hide them.
- Never fade readable content; never use red for read-only blocks or expiry.
- Gradient only in the header and two hairlines.
- Model-written text always sits on the agent tint under its heading.
- A filled red button only inside a confirm dialog, labeled with the verb, never "OK".
- Identifiers in monospace everywhere; sentences never.
- Keep the density; do not loosen it "to breathe".
- No elevation for hierarchy inside a screen.
- Every status color carries its word.
- The panel is on every route with resize and full-screen; it has no close control.

**Built UI against the specification.**
- Colors, type scale, radii and shell measures in the source equal the document values; the token file says it is transcribed verbatim and a tool checks it.
- Theme: one class on the root element (`ocu-theme-dark`). The choice is stored per user on the instance, not in browser storage. The source has no `prefers-color-scheme` rule, so it does not follow the operating system.
- Material is a token substrate more than a component kit (see section 2).
- Inter 500 is bundled although the type scale names only 400 and 600.
- Home has grown past "six area tiles": the screenshots show favorites, recent items, shortcuts, links, system information, a performance row and findings above the tiles. `EXPERIENCE.md` was amended to cover these, so document and build agree.
- The September screenshots show 7 rail icons; the October ones show 11 areas.
- Not measured pixel by pixel.

### 4. App shell and information architecture

- **Shell on every route.** Navy header (logo tile left, command box center with Ctrl/Cmd+K, namespace switch and account menu right) · 48px icon rail · 240px side bar listing the current area's screens · content column (breadcrumb "locator bar", command bar, then table, form or viewer) · agent panel docked right, resizable, never closes · navy status bar (server, instance, version, user, license, last update, connection state).
- "Primary navigation is the agent": it can open the screen a conversation is about. Otherwise VS Code conventions.
- **Routes.** `/ocupilot/<area>/<screen>[/<entity>]?ns=<NAMESPACE>`.
- **Screens.** The registry holds 291 screen declarations (lists, details and editors counted separately) built from a small set of archetypes: 152 lists, 63 details, 49 form pages, 11 log viewers, 8 source or OpenAPI viewers, 3 meter pages, 3 external, 1 drill-down, 1 home.

| Rail area | Declarations | One line |
| --- | --- | --- |
| Home | 1 | Performance row, findings with "Fix it", favorites, recents, shortcuts, system information, area tiles |
| Logs | 11 | Unified log hub, alerts.log, messages.log, application errors, audit database, six secondary logs |
| OS management | 72 | Processes, locks, system usage, dashboard, databases, journals, license, ECP, namespaces, settings |
| Tasks | 10 | Schedule, on-demand, upcoming, history, details, new-task wizard |
| Permissions | 11 | Users, roles, resources, services, SQL privileges |
| Web applications and REST API explorer | 13 | Application list and editor, REST list, OpenAPI viewer |
| Security and secrets | 38 | SSL/TLS, X.509, LDAP/Kerberos, wallet, OAuth 2.0, auditing configuration |
| System Explorer | 48 | Classes, routines, search, SQL, data browser, globals |
| Interoperability | 53 | Productions, items, monitor, queues, messages with a sequence-diagram trace |
| Analytics | 25 | Cubes, term lists, MDX query |
| Agent co-pilot (pinned at the bottom) | 9 | Definitions, switches, guardrails, governance policy, audit ledger, transcripts |

- **Dialogs.** Only for confirmations, small editors and warnings; one level, never stacked.
- **First landing.** A sign-in card inside the shell chrome (or silent sign-in from a classic-portal session). An administrator's first sign-in with no model configured is sent once to the agent definition form, which can be skipped. Everyone else, and every later visit, lands on Home.

### 5. Built for judges, reviewers or a demo

The UX documents specify **no demo mode, no guided tour, no reset control and no test-runner or self-check page**. The interface itself has no demo-only element apart from the example card. What exists:

| Feature | Where | How it works |
| --- | --- | --- |
| Hosted demo, no key | README "Try it in two minutes" | A public site with "Open the demo"; published `demo` and `operator` accounts; the agent already has a model. Shared by everyone; resets at the top of every hour and is offline a few minutes. Not in the repository |
| Six-step judge script | README (anchor `for-judges-two-minutes`) | Open Web applications → ask the agent to enable `/csp/myapp` → read the proposal card → Confirm → see the row marked Changed → open the audit database with "Agent-marked events only" → sign in as `operator` to see the refusal → open Guardrails |
| Seeded demonstration objects | Docker path only (`OCUPILOT_DEMO: "1"`); the IPM install never creates them | A disabled web application `/csp/myapp`, a demo SSL/TLS configuration and X.509 credential, a wallet collection, a task that "fails by design", one application error. Their descriptions say they are demo fixtures, and the agent says so when asked about the task |
| No forced password change | Installer | Clears the expired `_SYSTEM` password so the first screen is the sign-in, not an expiry notice |
| Example proposal card | Panel, when no model is configured | A static card labeled "Example — this is what a proposal looks like", no buttons, above three sentences on how the agent works |
| Suggested prompts | Panel, every screen | "I'm ready. Ask about this screen, or try one of these." over two to four prompts grouped by task and specific to the screen; one click sends. An "Explain this screen" button sits above them. Home adds "Suggested view" rows with Open links and three "Getting started" prompts |
| Guided workflows | Panel | Nine prompts ending "step by step" start a multi-turn workflow with Continue and End workflow |
| Findings with "Fix it" | Home | Each security or operations finding has a button that asks the agent for a proposal |
| Second account for the refusal case | Hosted demo | Signed in as `operator`, gated items read "Requires %Admin_Secure:USE" and the agent explains what privilege is missing |
| Guardrails page | Agent co-pilot area | Lists the changes refused outright, each with its reason and code |
| Contest wording on screen | Home tiles, command box aliases | Tiles list each area's screens so the names in the contest task statement are visible on Home |
| Tests | README "Quality" | Not in the UI. One command, `bash scripts/smoke.sh`, asks the running instance whether the install works; the full suites run in CI (README counts: 937 `%UnitTest` classes, 143 Node test files, 356 component specs, 257 browser specs) |

- Journey UJ-5 (the judge): README, `docker compose up`, sign in, see the example card, configure a model, repeat the confirmed-write demo, click each Home tile. Budget 30 minutes. Payoff: "install to first confirmed agent write works without a workaround".
- Journey UJ-3 (the recorded demo): type one request, read a card with two diff rows and "44 unchanged fields" collapsed, Confirm, the row lights up. "Under a minute from the first keystroke."
- Time targets: first page of any screen within 2s, first tool-call card within 10s of Send, changed row highlighted within 2s of a write.
- `review-judge.md` in the UX folder is a pre-build review written as the judge persona. Its main risk was "fresh-container reality": an expired password on the first screen, an empty Home, empty lists, auditing off. The seeding and installer items above answer it.

### 6. Behavior patterns (EXPERIENCE.md)

- **Agent write lifecycle.** Propose, review, confirm. One Confirm per proposal, never batched. The before-and-after comparison is computed on the server. Proposals expire after 10 minutes with a visible countdown. Typing a new message cancels a live proposal. A proposal restored after reload is shown expired.
- **States.** Cold load: skeleton rows in the table's shape, shown once. Empty: one sentence naming the scope, a next step, one primary action, often "Or ask the agent: ...". Errors: instance unreachable (banner with Retry), request refused (inline, names the missing privilege, data stays), generic. Permission-denied: the control stays visible with "Requires <resource>". Refresh in place keeps sort, filter, selection and scroll; auto-refresh pauses while a proposal waits. Changed: yellow row plus a "Changed" tag. Twelve archetypes each have a fixed state set.
- **Interaction primitives.** Keyboard first; a table is one Tab stop with arrow keys. One click selects a row; the name cell is a link. Browser Back undoes agent navigation. Banned: popups, stacked modals, batch approval, hover-only affordances, infinite scroll.
- **Live data.** A confirmed write re-fetches the open screen and highlights the row within 2s; a change elsewhere raises a toast with "Open in <list>".
- **Voice.** Plain, second person, sentences not labels. Every error says what happened and what to do. No exclamation marks, "Oops", emoji or "successfully". The agent speaks in first person and never claims a success it did not verify. Examples: "The instance is unreachable. Check that IRIS is running, then retry." · "You need %Admin_Secure:USE to open Security and secrets." · "No web applications in HSCUSTOM." · "Press Confirm on the card to apply it." A fixed-strings table is the single authority for every on-screen word.
- **Accessibility floor.** WCAG 2.1 AA and full keyboard operation: skip link, landmarks, focus moved to the heading on route change, a named focus destination when a control disappears, `aria-disabled` rather than `disabled`, live regions per message, 24px minimum targets, reduced motion, color never the only signal.
- **Responsive.** Desktop only, 900 to 1,920px. When width is short the side bar collapses, then the panel shrinks to 320px, then content scrolls inside itself.
- **Journeys.** UJ-1 ask about the screen (reply names two accounts as chips that select their rows). UJ-2 fresh install and first-login gate. UJ-3 the confirmed write. UJ-4 read-only production (no card; the agent says the write was blocked). UJ-5 the judge. UJ-6 the agent navigates to a suspended task and proposes the resume.

### 7. Screenshots worth opening

1. `~/git/OcuPilot/.angular/shots/02-proposal.png` — the core moment: live proposal card (diff rows, rationale and impact on yellow, Confirm) beside the Web applications list.
2. `~/git/OcuPilot/.angular/shots/03-changed.png` — after Confirm: the changed row highlighted and tagged, the card reading "Confirmed by demo".
3. `~/git/OcuPilot/docs/images/10-home-findings.png` — Home as shipped: performance tiles, findings with "Fix it", suggested prompts in the panel.
4. `~/git/OcuPilot/.angular/shots/08-operator-refusal.png` — privilege-gated shortcuts with reasons, failed tool-call cards, the agent's refusal text.
5. `~/git/OcuPilot/.angular/shots/07-dark-home.png` — dark theme with the navy chrome unchanged.
6. `~/git/OcuPilot/.worktrees/.coordination/demo-trace-1013-wide.png` — October build: 11-icon rail, an interoperability session trace drawn as a sequence diagram.
7. `~/git/OcuPilot/.angular/shots/05-tasks-question.png` — a long agent answer with tool-call cards beside the task schedule.
8. `~/git/OcuPilot/docs/images/13-guardrails.png` — the Guardrails page: plain sentences with rule codes in monospace.

Also present: `01-webapps`, `04-audit`, `06-ssl-editor`, `v-home`, `v-webapps` in `.angular/shots`, and `11-log-hub`, `12-dashboard`, `14-effective-privileges`, `15-integrity-check` in `docs/images`. The four `.txt` files in `.angular/shots` are not screenshots.

---

## OcuTalon

Paths are under `~/git/contests/contest-49/OcuTalon/`. UX folder: `_bmad-output/planning-artifacts/ux-designs/ux-OcuTalon-2026-10-16/`.

### 1. What it is and who the UI is for

- An AI assistant that runs as an IRIS Interoperability production. For each thing that arrives, an agent makes one "attention decision" (Ignore, Digest, Tell now, Act). When a feed breaks it names the cause and proposes a fix with a dry run that waits for approval. Every decision is a production message that opens in Visual Trace.
- Contest 49 entry. Result per the next-contest handoff: Experts 1st, Community 3rd, 44 entries.
- Primary persona **Dana**: "an InterSystems integration expert on the Experts jury, with a stack of entries, little time for each, and no API key at hand". Second persona Sam, an integration engineer. "Judges try the demo in about two minutes at 1280×720."
- Desktop-first single page; current Chrome, Edge, Firefox, Safari. The phone is simulated on the page.
- Three install contexts change the page: online demo, local Docker, IPM.

### 2. UI technology

| Item | Fact |
| --- | --- |
| Framework | Angular 22.2.3, standalone components, `@angular/build:application`, TypeScript 6.0.3 |
| Design system | None. `@angular/cdk` only (overlays, focus); every component is hand-built from the tokens. `EXPERIENCE.md` says "UI system. Not mandated" |
| Styling | Plain CSS. `web/src/styles/tokens.css` (1,010 lines) is generated from the `DESIGN.md` front matter by `web/scripts/tokens.mjs`, and the build fails on drift. Plus `base.css`, `controls.css` and component-scoped styles. Custom properties are unprefixed (`--bg`, `--action`, `--attention`) |
| Fonts and icons | Montserrat (700, 800), Inter (400, 600), JetBrains Mono (400) as bundled woff2; Lucide outline icon paths inlined |
| Build | `npm run build` in `web/`: checks tokens, payload types and the message catalog against their sources, then `ng build` writes straight into `src/ocutalon/csp/` with hashed chunks (the built bundle is committed). Base href `/ocutalon/` |
| Tests | Playwright projects, among them `demo-path`, `online-demo`, `demo-switch`, a keyboard and contrast "floor" in Chromium, Firefox and WebKit, and a demo rehearsal configuration |
| Routing | Hash routing ("the server only serves files"). `**` is the main page; `#/settings[/section]`, `#/history` and `#/usage` load lazily; `#/documents` |
| Live updates | Polling is the contract; a WebSocket delivers sooner. The online demo uses polling only |
| Serving | From IRIS itself. The IPM module copies the bundle to the instance's `csp/ocutalon-web/` folder, served by the web application `/ocutalon`; the API is under `/ocutalon/api/`. The splash and sign-in pages are separate plain pages with their own small script and CSS (`web/src/signin/`). The demo host also has static `busy.html` and `maintenance.html` pages |

### 3. Visual identity (as specified in DESIGN.md)

**Personality.** "A well-run operations console, not a consumer chatbot." One job: "show your work". "Calm and dense", "evidence-first". Visual weight goes to evidence, never to decoration or signals that "AI is happening". Color meaning comes from the logo: teal is doing, orange is noticing, navy is text (light) or canvas (dark). "Orange is attention; red is failure."

| Token | Light | Dark | Role |
| --- | --- | --- | --- |
| bg | #F4F7FA | #11192B | Canvas, rails, device column |
| surface | #FFFFFF | #18233A | Chat, cards |
| raised | #FFFFFF | #202D48 | Popovers, dialogs |
| sunken | #EAEFF4 | #0C1322 | User bubbles, dry runs, evidence, prompt bar |
| header-bg | #FFFFFF | #161D2F | App header |
| border / border-strong | #D3DCE5 / #76879B | #2E3D5A / #6B7C99 | Decorative lines / inputs and actionable chips |
| ink / ink-muted / ink-disabled | #102A45 / #4A5C72 / #98A4B3 | #EEF2F7 / #AAB6C8 / #5F6D86 | Text |
| brand-teal / brand-orange | #399897 / #DE5034 | #329C97 / #DB482B | Logo colors, large graphics and the "Talon" wordmark only |
| action / action-hover / on-action | #1A6F6D / #145958 / #FFFFFF | #45B9B3 / #5FC7C1 / #0B1220 | Primary buttons, current step, selected tab, Act |
| action-ink / action-soft | #1A6F6D / #E3F2F1 | #5CC9C3 / #173A43 | Links / hover fill, Act chip |
| attention / attention-hover | #B83A1E / #9A2F17 | #F26B4F / #F5826A | Break the feed, incident accent |
| attention-ink / attention-soft | #B03519 / #FDEDE8 | #F47A60 / #3B2128 | Tell-now chip, "Demo control" label |
| success-ink / -soft | #146C43 / #E5F3EB | #5CCB93 / #16362E | Passed, resolved, dry-run "After" |
| warning-ink / -soft | #8A5300 / #FFF4DC | #F1B656 / #3A2F1A | Fallback, "Not checked", "Simulated" label |
| danger-ink / -soft | #B42318 / #FDECEA | #F7867B / #3D1E24 | Failures, field errors, dry-run "Before" |
| info-ink / -soft | #2D5788 / #E7EEF7 | #8DB3E6 / #1B2E4C | Digest outcome, Fixing state |
| neutral-soft | #ECEFF3 | #222E44 | Ignore chip, badges |
| focus | #1A6F6D | #5CC9C3 | Focus ring |
| phone-frame | #102A45 | #6B7C99 | Simulated phone frame |

- **Contrast.** Load-bearing text pairs meet WCAG 2.1 AA 4.5:1 in both themes; interactive boundaries meet 3:1. The logo teal fails with white text (3.4:1), so actions use a deeper teal in light and a brighter teal with dark labels in dark.
- **Light and dark.** Follows the operating system, with a System / Light / Dark menu in the header, remembered per browser.
- **Typography.** Three bundled families. Montserrat for the wordmark, display titles and the empty-chat headline, never body. Inter for the interface. JetBrains Mono for values to compare or copy.

| Role | Face, size / weight |
| --- | --- |
| display-lg | Montserrat 28 / 700 |
| display-md, wordmark | Montserrat 20 / 700 and 20 / 800 |
| headline | Inter 17 / 600, reserved for the incident headline ("the demo's climax") |
| title, body-chat | Inter 15 / 600 and 15 / 400 |
| body, body-strong | Inter 14 / 400 and 14 / 600 ("the dense default") |
| body-sm, mono | 13 |
| label | Inter 12 / 600, tracked, uppercase |
| caption, mono-sm | 12, the smallest text |

- **Radii.** 4 (inputs), 6 (buttons, notices), 10 (cards, bubbles, composer), 16 (dialogs, phone screen), 28 (phone frame), full (chips, badges). Pills mean state or category; buttons are never pill-shaped; an actionable chip always has an outline.
- **Spacing and density.** 4px scale (4 to 48). Header 56, guide strip 92 minimum, status rail 288, device column 352, chat text 72ch maximum, controls 36. Regions are separated by 1px borders, not gutters, "so the page reads as one instrument panel". The page fills the viewport and each region scrolls on its own. Acceptance test: at 1280×600 the incident card's headline, cause, dry-run count, Approve and Reject show without scrolling.
- **Elevation.** Flat. Shadows in four places only: popovers, dialogs, the floating new-messages button, the simulated phone. Cards never lift on hover.
- **Logo.** An eye split teal and orange on navy, with a talon-like crescent in the iris. Header: the mark at 28px plus a typeset wordmark, "Ocu" in ink and "Talon" in brand orange. The full logo image appears only on the splash, sign-in page and resetting view.

**Do's and Don'ts (condensed).**
1. Teal only for actions, links, focus, selected tab, Act; never decoration.
2. Orange only for things that need a person, plus the wordmark; never errors or warnings.
3. Every state color gets a text label and an icon.
4. Underline every link.
5. The current guide step is a filled disc; rings are for focus only.
6. Mono for values to compare or copy; never for reasons or chat.
7. The "Simulated" label is always visible in amber outline.
8. A generic phone; never imitate Telegram or a phone brand.
9. Full logo only on the splash canvas; never recolored, cropped or animated.
10. Flat surfaces; no hover lift, glassmorphism or gradient cards.
11. Actionable chips get a border and a hover fill.
12. Show cost on every decision in quiet caption text.
13. No gradients, glows or "sparkle colors"; skeletons never shimmer.

**Built UI against the specification.**
- `tokens.css` is generated from the document, so colors, type, radii and spacing match by construction.
- Theme code matches: a `prefers-color-scheme` rule, a `data-theme` attribute for the manual choice, the choice kept in `localStorage` and applied before the app starts.
- The screenshots show what is specified: white header with mark and two-tone wordmark, context pill, rectangular teal buttons, an orange bar on the incident card, the amber "Simulated" label, flat bordered regions.
- The screenshots date from November 3 and predate the "More to try" link and panel (added November 6).
- No difference from the specification was found. Not measured pixel by pixel.

### 4. App shell and information architecture

**One main page**, top to bottom:
1. **Header (56px):** mark, wordmark, context pill ("Online demo" or "Demo mode"), Demo view switch, header navigation; at the right the reset countdown, a Visual Trace menu, the theme menu, the account menu.
2. **Banner slot.**
3. **Demo guide strip** (demo mode only) with the Break the feed box at its right end.
4. **Three columns:** status rail (Telegram, Approval requests, Background checks, Reminders, Recent decisions; later Heartbeat, Persona, Memory) | chat with composer | simulated devices (tabs "Simulated phone" and "Simulated mailbox"; demo mode only).

| Page, view or dialog | One line |
| --- | --- |
| Splash (online demo) | What the demo is, prefilled sign-in, a read-only Visual Trace account, warnings |
| Sign-in page (local, IPM) | Branded sign-in card under the full logo |
| Resetting view (online demo) | "The demo is resetting."; returns to the splash by itself |
| Main page | Chat and rail, plus guide and simulated devices in demo mode |
| Settings (admins) | Sections: Models, Budgets, Channels, Daily digest, Time zone, Check thresholds, Demo mode, and later ones |
| Documents | Add and remove documents; "Add the sample runbook" |
| History | Decisions and Incidents tabs with filters |
| Usage | Tokens and cost over time, chart plus table |
| About dialog | Version, tagline, default model, links, credits |

**First landing.**
- **Online demo:** the splash with credentials already filled in; "Sign in and start" goes to the main page in demo mode with guide step 1 current.
- **Local Docker:** sign-in page (no forced password change), then the main page with demo mode on.
- **IPM:** sign-in page, then the main page with demo mode off; the empty chat reads "Ask OcuTalon to watch a production, set a reminder, or say what you need."

### 5. Built for judges, reviewers or a demo

| Feature | How it works on screen |
| --- | --- |
| **Demo mode** | Adds the guide, Break the feed and the simulated devices. On by default for the online demo and local Docker, off for IPM. An admin switches it from a terminal with one documented line; the page changes within a minute |
| **Demo view switch** | A header switch labeled "Demo view", on by default, shown only in demo mode. Off hides the guide, Break the feed and the devices and widens the chat, to show the page "as it looks on your own install". Nothing is sent to the server; kept per browser tab. The demo pill, countdown and allowance lines stay |
| **Splash** | Centered column: full logo, "Try OcuTalon in two minutes", "Break the feed, and approve the fix from your phone.", one paragraph ending "No API key needed.", a "Sign in to the demo" card with user name and password prefilled and visible plus copy buttons and a full-width "Sign in and start", a "Before you start" card (next reset time, session privacy, message limit), a read-only Visual Trace account card. The button must sit above the fold at 1280×600 |
| **Demo guide** | A strip under the header. Row 1: "Demo guide", five steps joined by chevrons, "About 2 minutes", "More to try", "Hide guide". Row 2: "Next:", the step's exact prompt in quotes, one action button |
| Guide steps | 1 Watch (Send) → 2 Reminder (Send) → 3 Break the feed (a "Next step" tag points at the control and focus moves to it) → 4 Approve ("Show me" selects the phone tab and focuses the notice, never presses Approve) → 5 Open the trace |
| Guide mechanics | Check, filled teal disc and hollow circle mark done, current and upcoming. A step completes "from the session's real state, never from the click alone"; the server signals completion and the guide advances by itself. Steps 1 and 2 send their text verbatim as the user's own chat turn. The reminder comes first so its minute overlaps the incident wait. Step 4 changes its text after a rejection or a failed diagnosis and says how to retry |
| **Finish state** | Replaces the prompt bar: "Done. You saw an AI Hub agent read 50 failed orders and name the cause. ...", then a run total such as "This run: 3 decisions · 9,850 tokens · $0.0041 on Claude Haiku 5.5", links to the whole conversation in Visual Trace, the install guide and the developer guide, and "Run again", which resets the guide's markers only |
| **"Other things to try" panel** | Opened by "More to try"; open by itself in the finish state. Sixteen items under four headings (Incidents and fixes; Memory and documents; Safety and settings; Usage and history). Each has a label, one "look for" line and one button that presses a real control, sends a fixed chat message or opens a page. An item the instance cannot do is absent, not disabled |
| **"Try it yourself" chips** | Four example prompts in the empty chat and the finish state; one press sends the text as the user's message |
| **Break the feed** | An orange button with a lightning icon in a box labeled "Demo control". It makes a simulated partner send 50 orders in a changed date format, which fail for real. States: inactive with a hint and a "Do step 1" link → active → "Sending 50 orders…" → "Sent. OcuTalon usually notices within a minute." with elapsed seconds and live status lines → "Still waiting" at 90s → a pointer to the trace at 3 minutes. Pressing it on a resolved incident closes that one first, so every run opens a new incident |
| **Simulated phone** | A generic phone outline in the right column with an always-visible amber "Simulated" label. It is a real channel: notifications arrive on it and Approve and Reject work there |
| **Simulated mailbox and sample emails** | Three chips ("Sample: newsletter", "Sample: partner notice", "Sample: suspicious request") plus a form to simulate an incoming email, so a judge can see the Ignore and Digest outcomes and a prompt-injection case. Each is decided live; canned responses are rejected |
| **Scheduled reset** | No reset button exists. The header pill reads "Next reset 16:00 · in 1 h 42 min", turns amber 10 minutes before, and a banner appears 5 minutes before. At the reset the page switches to the resetting view, polls, and returns to the splash. It clears sessions, pairings, documents and memories |
| **Session isolation and limits** | Each visitor sees only their own chat, phone, mailbox, orders and incident. 50 messages an hour per session, 20 simulated emails an hour, a daily model allowance after which decisions "use fixed rules" and say so, about six visitors at once and then "The demo is busy right now ...". Features that need an admin or a public address are off, each with a sentence ending "They work on your own install." |
| **Trace links** | Wherever a decision, check or reminder appears, a link opens Visual Trace in a new tab at that item, already signed in on the online demo |
| **Cost shown everywhere** | Every decision line shows confidence and cost in caption text |
| **README for judges** | "Try it in two minutes" at the top; a "For judges: where to look" table with one row per judging criterion; a "Contest checklist" table mapping each bonus item to a file or link |
| **Tests** | Not in the UI: no test-runner or self-check page is specified or built. The guide names `bash ci/checks.sh`; the suites run in CI against a model mock so no key is needed. Nearest product features: code-computed check rows under "Is anything wrong right now?", a per-model Test button in Settings, "Run the heartbeat now" |

- **Timing targets.** "About 2 minutes" for the guided run, with a budget per moment: sign-in 10s, watch 10s, reminder 5s, Break the feed to notice up to 60s, approve and result 15s, trace 15 to 30s. The handoff section admits 2:15 to 2:30 if every step runs at its ceiling.
- **"What to look at" devices.** The "Next:" line, the "Next step" tag, each panel item's "look for" line, empty states that point at the guide ("Start with step 1 of the demo guide above."), and the finish text restating what was seen.

### 6. Behavior patterns (EXPERIENCE.md)

- **States.** A 35-row table. Cold load: static skeletons, then "Couldn't load your session." with Retry after 10s. A specific sentence for each empty rail section, the phone and the mailbox. Turn in progress: "Deciding…", "Working…". Send failed: "Not sent" with "Retry sending". Live updates interrupted: silent polling, "Reconnecting…" at 10s, "Can't reach OcuTalon" at 30s. Also reset soon, demo busy, allowance used up, no model key. There is no state named "stale"; the nearest are the reconnecting banner and "Last run 14:09 (late)".
- **Incident lifecycle.** One card per incident, updated in place: Awaiting approval → Fixing → Resolved → Closed. The approval block shows the action, a dry run with labeled Before and After examples and "Nothing has changed yet.", then Approve and Reject. The first answer from any channel wins.
- **Interaction primitives.** Full keyboard parity. A server button goes busy on press and keeps its label; after 10s it shows "Couldn't reach OcuTalon. Try again. Nothing was changed." Disclosures open inline. Approve and Reject act on one press with no confirmation. Live content never moves focus; a "New messages" button replaces auto-scroll. Banned: toast-only information, sounds, tabs that switch by themselves, hover-only affordances, fake progress bars, celebration effects.
- **Voice.** "Numbers first, cause second, choice third." Plain English; raw error text only behind "Show details". No exclamation marks, emoji or hype words. "Nothing was changed." in every rejection and failure. All-clear sentences come only from code-computed checks. Examples: "50 orders failed since 14:12 ET. The partner changed its date format. I can repair and resend all 50. Approve?" · "Approved from Telegram at 14:15" · "All 50 orders went through." · "Not checked: Jira (unreachable since 02:10). Everything else I checked passed." A keyed message catalog holds every fixed string.
- **Accessibility floor.** Keyboard use, labeled controls and WCAG 2.1 AA contrast, "not a full audit". Double focus ring, a focus-replacement table, one polite live region, color never the only signal, text to 200%, reduced motion honored.
- **Responsive.** 1280 to 1439 is the reference. 1024 to 1279 turns the rail into a drawer. Under 1024 one stacked column with "This page is designed for a wider window. Everything still works."
- **Anti-patterns rejected.** A phone that imitates Telegram, a chatty persona, sparkle icons for AI, hidden cost, a model-written all-clear, "are you sure?" on approvals, canned demo responses.
- **Journeys.** UJ-1 "Dana sees a broken feed fixed from their phone in two minutes": payoff in two beats, "All 50 orders went through." landing on the phone, the simulated phone and the incident card at once, then Visual Trace opening at the diagnosis with each step, tokens and cost. UJ-2 "Sam reads one message and knows the day is quiet": a 30-second morning digest.

### 7. Screenshots worth opening

1. `~/git/contests/contest-49/OcuTalon/docs/images/page-incident.png` — the whole page mid-demo: guide at step 4, Break the feed box, status rail, incident card awaiting approval, simulated phone with the same request, header with reset countdown and Demo view switch.
2. `~/git/contests/contest-49/OcuTalon/docs/images/page-demo-view-off.png` — the same session with Demo view off: no guide or devices, resolved incident, wider chat.
3. `~/git/contests/contest-49/OcuTalon/docs/images/incident-card.png` — the incident card close up: status pill, numbers-first headline, dry run with Before and After, Approve and Reject, decision line with cost and trace link.
4. `~/git/contests/contest-49/OcuTalon/docs/images/incident-resolved.png` — the same card resolved: green bar, "Approved from the web chat at ...", "All 50 orders went through."
5. `~/git/contests/contest-49/OcuTalon/docs/images/vt-decision.png` — IRIS Visual Trace of one decision. This is the vendor's portal, not OcuTalon's UI; it is where the demo's last step lands.
6. `~/git/contests/contest-49/OcuTalon/docs/images/ocutalon-logo.png` — the eye mark.

Designed-only views: `mockups/splash.html`, `mockups/main-page.html` and `mockups/states.html` in the UX folder.

---

## Comparison

### What the two share

| Aspect | Shared trait |
| --- | --- |
| Name and logo | "Ocu" plus a noun; an eye mark in teal and navy; a bold geometric wordmark with a navy "Ocu" |
| Palette logic | Navy and teal in both. Teal is the single action color (OcuPilot #0B7080, OcuTalon #1A6F6D). Navy is chrome or ink (#0F3A5F, #102A45). A third hue is reserved for one meaning: yellow for the agent in OcuPilot, orange for "needs a person" in OcuTalon |
| Type | Inter for the interface and JetBrains Mono for identifiers and values, bundled, no CDN |
| Surface style | Dense, flat, 1px hairlines, tonal layers, shadows only on floating elements, 4px spacing base, 32 to 36px controls. Both documents use the word "instrument" |
| Themes | Complete light and dark token sets with tabulated WCAG 2.1 AA contrast; color never the only signal |
| Token pipeline | Tokens live in the `DESIGN.md` front matter and reach the CSS through a drift check |
| Technology | Angular 22 single-page app, hand-built components, served from IRIS itself, installable by Docker or IPM |
| Central interaction | The agent proposes; a card shows the exact change (a diff or a dry run) with "nothing has changed yet" language; a person confirms or approves; the result is recorded in the IRIS audit log |
| Copy | Plain sentences, no exclamation marks or emoji, errors say what to do, a fixed-string catalog as the single authority |
| Around the UI | A hosted demo that needs no key, a README that opens with "Try it in two minutes", a scheduled demo reset, one-click suggested prompts |

### Where they differ

| Aspect | OcuPilot | OcuTalon |
| --- | --- | --- |
| Shell | VS Code-like: header, icon rail, side bar, content, permanent agent panel, status bar | One page: header, guide strip, three columns |
| Size | 291 screen declarations in 11 areas | One main page plus four secondary pages |
| Chrome | Navy header with a navy-to-teal gradient, navy rail and status bar, in both themes | White header in light; no gradients anywhere |
| Type scale | 13px body, 16px largest, no display face | 14 to 15px body, Montserrat display up to 28px, a 17px incident headline |
| Buttons | Pills | 6px rectangles; pills reserved for state |
| Component base | Material 3 token layer | None (CDK only) |
| Styling | SCSS | Plain CSS generated from the design document |
| Theme default | Light; a per-user toggle stored on the instance | Follows the operating system; choice stored in the browser |
| Routing | Paths | Hash |
| Designed for | An administrator's daily tool; the judge is one of three personas with a 30-minute budget | A judge with two minutes and no key |
| Demo scaffolding in the interface | None beyond an example card and suggested prompts; the judge path lives in the README, seeded objects and the hosted demo | Splash, guide, one-click scenario, simulated devices, finish state, "Other things to try", Demo view switch, reset countdown |

### Which is closer to "tuned for contest judges, main features and tests in five minutes"

OcuTalon, on these facts:
- Its primary persona is a judge, and its layout budget is the judge's screen (1280×720, key content above the fold at 1280×600).
- The first screen removes sign-up work: credentials prefilled, "No API key needed."
- A five-step on-page guide labeled "About 2 minutes" supplies the exact text to send and advances from real server state.
- One button creates the scenario; the simulated phone puts the cross-channel payoff on the same screen.
- A finish state restates what was shown, with its cost, and offers sixteen further things to try, each with a "look for" line.
- A switch shows the page without the demo parts.
- Its README maps each judging criterion and each bonus item to a place to check.

OcuPilot's judge path is README-driven (six steps), budgeted at 30 minutes in its UX documents, and relies on breadth, seeded objects and per-screen suggested prompts.

**Neither UI lets a visitor run the tests from the interface.** Both leave tests to a shell command and CI (OcuPilot `scripts/smoke.sh`; OcuTalon `ci/checks.sh`). OcuTalon's own documents also flag its two-minute run as tight (2:15 to 2:30 at the ceilings).

---

## Recorded lessons

Searched: OcuTalon `docs/` and `_bmad-output/`, and `~/git/contests/next-contest-handoff-2026-11-27.md`. **No verbatim judge comments about either UI were found.** What is recorded is results, experts' general advice, outside reviews of the README, and the owner's own walk-through feedback.

| Lesson | File and section |
| --- | --- |
| Repeat: "An online demo that needs no key and no install, with a guide on the page." It was public six days before the deadline and stayed up through judging | `next-contest-handoff-2026-11-27.md`, section 3 "What to repeat" |
| Experts' advice OcuTalon missed: an owner-narrated video, a first-person "Why I built this", "an install that reaches a first result in 5 minutes, and a README top that reads in 5 minutes" | same file, section 4 "What to change" |
| The demo's model key died and went unnoticed for a day; alert when the demo's model stops answering | same file, section 4 |
| OcuTalon's bonus put it in the top tier; the judges' points decided the place | same file, section 2 "What happened in c49" |
| README length: "every outside review names its length as the entry's weak spot" (6,605 words at the time) | OcuTalon `_bmad-output/implementation-artifacts/spec-0-30-a-shorter-readme-for-judges-...md`, Intent |
| Owner's walk-through: a guide button that only moved focus to Break the feed was judged redundant with the Break the feed button right beside it; it was removed | OcuTalon `EXPERIENCE.md`, "The demo guide", amendment of 2026-11-01 (Story 4.8) |
| On a demo page a judge cannot see what a real install looks like; the Demo view switch was added | OcuTalon `spec-4-9-a-demo-view-switch-...md`, Intent; `EXPERIENCE.md`, "Demo Mode and the Online Demo" |
| A judge who finishes the guide "has no list of the other things the demo can show"; the "Other things to try" panel was added | OcuTalon `spec-4-11-other-things-to-try.md`, Intent |
| A judge with an empty chat "has to think of what to ask"; the one-press example prompts were added | OcuTalon `spec-4-10-try-it-yourself-example-prompts-one-press-each.md`, Intent |
| From OcuPilot: a hands-on pass with real keys "found nine problems the tests missed" | OcuTalon `docs/handoff/ocutalon-scope-brief.md`, section 6 "Capacity reality" |
| From OcuPilot: "Treat the demo as product, not collateral." Its demo was cut, then rebuilt in the last 48 hours, "nearly costing first place" | same file, section 6 |
| From contest 48: "Try it in two minutes" sits at the top of the README | same file, section 2 "Non-negotiables", row N5 |

The three "was added" rows are gaps the owner or planner identified during the demo and judging weeks, not reports from judges.
