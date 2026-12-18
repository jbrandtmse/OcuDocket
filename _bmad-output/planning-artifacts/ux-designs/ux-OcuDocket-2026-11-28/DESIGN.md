---
name: OcuDocket
description: Visual identity of OcuDocket, a Monday-morning decision list. A flat, calm, tablet-first screen in the owner's Ocu family look, built from the logo's navy, teal and orange-red, in light and dark.
status: final
updated: 2026-11-30
colors:
  # Light mode. Each token has a dark twin under the same name with the suffix -dark.
  canvas: '#F3F6F9'
  surface: '#FFFFFF'
  sunken: '#E8EDF3'
  header: '#FFFFFF'
  line: '#D1DAE3'
  line-strong: '#6F8197'
  ink: '#102840'
  ink-muted: '#44576E'
  action: '#1B696A'
  action-hover: '#145556'
  on-action: '#FFFFFF'
  action-ink: '#1B696A'
  action-soft: '#E0F1F1'
  highlight: '#BEE4E4'
  focus: '#1B696A'
  orange: '#D2401F'
  orange-ink: '#B3331A'
  success-ink: '#146C43'
  success-soft: '#E4F3EA'
  warning-ink: '#855000'
  warning-soft: '#FFF3D9'
  neutral-soft: '#EAEEF2'
  scrim: '#10284066'
  shadow: '#1028403D'
  # Dark mode.
  canvas-dark: '#0D2033'
  surface-dark: '#122D44'
  sunken-dark: '#0A1826'
  header-dark: '#122D44'
  line-dark: '#284259'
  line-strong-dark: '#6E859B'
  ink-dark: '#F1F4F8'
  ink-muted-dark: '#AEBBCB'
  action-dark: '#4BBBBD'
  action-hover-dark: '#66C9CB'
  on-action-dark: '#0A1826'
  action-ink-dark: '#5FC8CA'
  action-soft-dark: '#143A3D'
  highlight-dark: '#1F5A5E'
  focus-dark: '#5FC8CA'
  orange-dark: '#F0664A'
  orange-ink-dark: '#F47B61'
  success-ink-dark: '#5CCB93'
  success-soft-dark: '#16362E'
  warning-ink-dark: '#F1B656'
  warning-soft-dark: '#3A2F1A'
  neutral-soft-dark: '#213A52'
  scrim-dark: '#050D15B3'
  shadow-dark: '#00000080'
  # Sampled from the logo files; the same in both modes. brand-orange sets "Docket" in the wordmark.
  # The other three are reference only.
  brand-navy: '#102840'
  brand-teal: '#379496'
  brand-orange: '#E04B2D'
  brand-offwhite: '#F9F9F9'
typography:
  wordmark: { fontFamily: Montserrat, fontSize: 24px, fontWeight: '700', lineHeight: 32px, letterSpacing: -0.01em }
  display-lg: { fontFamily: Montserrat, fontSize: 32px, fontWeight: '700', lineHeight: 40px, letterSpacing: -0.01em }
  display: { fontFamily: Montserrat, fontSize: 24px, fontWeight: '700', lineHeight: 32px, letterSpacing: -0.01em }
  figure-lg: { fontFamily: Inter, fontSize: 40px, fontWeight: '600', lineHeight: 48px, letterSpacing: -0.01em }
  figure: { fontFamily: Inter, fontSize: 24px, fontWeight: '600', lineHeight: 32px }
  title: { fontFamily: Inter, fontSize: 20px, fontWeight: '600', lineHeight: 28px }
  body-strong: { fontFamily: Inter, fontSize: 18px, fontWeight: '600', lineHeight: 26px }
  body: { fontFamily: Inter, fontSize: 18px, fontWeight: '400', lineHeight: 26px }
  label: { fontFamily: Inter, fontSize: 16px, fontWeight: '600', lineHeight: 20px }
  code: { fontFamily: ui-monospace, fontSize: 18px, fontWeight: '400', lineHeight: 26px }
rounded:
  sm: 6px
  md: 8px
  lg: 12px
  xl: 16px
  full: 9999px
spacing:
  # Scale. The key is the size in pixels. Base 4; 2, 6 and 10 are optical steps.
  '2': 2px
  '4': 4px
  '6': 6px
  '8': 8px
  '10': 10px
  '12': 12px
  '16': 16px
  '20': 20px
  '24': 24px
  '28': 28px
  '32': 32px
  '36': 36px
  # Regions and columns.
  gutter: 24px
  section-gap: 36px
  view-gap: 20px
  content-max: 1120px
  header-height: 64px
  row-height: 48px
  row-min-height: 68px
  entry-height: 56px
  note-column: 348px
  deadline-column: 264px
  money-column: 144px
  kind-column: 116px
  dialog-width: 600px
  # Controls, icons and the mark.
  touch-min: 44px
  control-lg: 48px
  mark: 36px
  icon-sm: 18px
  icon-md: 20px
  icon-lg: 24px
  # Line and border widths.
  hairline: 1px
  control-border: 1.5px
  emphasis-border: 2px
  note-edge: 3px
  state-bar: 4px
  focus-ring: 3px
  focus-offset: 2px
components:
  # Defaults, not repeated in the entries: text is {colors.ink} in {typography.body}; a label or a heading
  # over a value is {typography.label} in {colors.ink-muted}; rows in a container are divided by a line of
  # {spacing.hairline} in {colors.line}; a border is {spacing.hairline} wide unless a width is given.
  # A state key (decision-row-today) takes its component's keys and changes or adds the ones it lists.
  # "extends" takes every key of the entry it names. Dark mode reads each color's -dark twin.
  # Header and guide.
  app-header:
    background: '{colors.header}'
    border: '{colors.line}'
    height: '{spacing.header-height}'
    paddingX: '{spacing.gutter}'
    gap: '{spacing.20}'
    gapTight: '{spacing.16}'
    wrappedPaddingBottom: '{spacing.12}'
    markHeight: '{spacing.mark}'
    markGap: '{spacing.10}'
    wordmarkTypography: '{typography.wordmark}'
    wordmarkOcu: '{colors.ink}'
    wordmarkDocket: '{colors.brand-orange}'
    dividerHeight: '{spacing.36}'
    readoutValueTypography: '{typography.body-strong}'
    switchLabelTypography: '{typography.body-strong}'
    switchState: '{colors.ink-muted}'
    switchGap: '{spacing.10}'
    switchTrackWidth: 52px
    switchTrackHeight: 30px
    switchKnobSize: '{spacing.24}'
    switchTrackOn: '{colors.action}'
    switchKnobOn: '{colors.on-action}'
    switchTrackOff: '{colors.line-strong}'
    switchKnobOff: '{colors.surface}'
  guide-strip:
    background: '{colors.sunken}'
    border: '{colors.line}'
    paddingX: '{spacing.gutter}'
    paddingY: '{spacing.12}'
    introGap: '{spacing.8}'
    rowHeight: '{spacing.row-height}'
    rowGap: '{spacing.16}'
    tagTypography: '{typography.body-strong}'
    time: '{colors.ink-muted}'
    nextRule: '{colors.line-strong}'
    nextLabel: '{colors.ink-muted}'
    nextTypography: '{typography.body-strong}'
    nextMaxWidth: 408px
    nextMarginY: 11px
    partGap: '{spacing.6}'
    stepsGap: '{spacing.4}'
  guide-strip-finish: { summaryGap: '{spacing.8}' }
  guide-step:
    foreground: '{colors.ink-muted}'
    gap: '{spacing.6}'
    discSize: 26px
    discBorder: '{colors.line-strong}'
    discBorderWidth: '{spacing.emphasis-border}'
    discTypography: '{typography.label}'
    connector: '{colors.line-strong}'
    connectorWidth: '{spacing.8}'
    connectorHeight: '{spacing.2}'
    link: '{colors.action-ink}'
  guide-step-current: { foreground: '{colors.ink}', typography: '{typography.body-strong}', discBackground: '{colors.action}', discBorder: '{colors.action}', discForeground: '{colors.on-action}' }
  guide-step-done: { discBackground: '{colors.success-soft}', discBorder: '{colors.success-ink}', discForeground: '{colors.success-ink}' }
  demo-reset-info: { valueTypography: '{typography.body-strong}' }
  banner:
    background: '{colors.neutral-soft}'
    border: '{colors.line}'
    minHeight: '{spacing.row-height}'
    paddingX: '{spacing.gutter}'
    paddingY: '{spacing.12}'
    gap: '{spacing.12}'
    icon: '{colors.ink-muted}'
    iconSize: '{spacing.icon-lg}'
  banner-warning: { background: '{colors.warning-soft}', icon: '{colors.warning-ink}', lead: '{colors.warning-ink}', leadTypography: '{typography.body-strong}' }
  # Decision list.
  decision-count:
    countTypography: '{typography.display-lg}'
    sentence: '{colors.ink-muted}'
    gap: '{spacing.20}'
    marginBottom: '{spacing.20}'
  decision-count-changed: { extends: '{components.kpi-tile-changed}' }
  deadline-group:
    background: '{colors.canvas}'
    height: '{spacing.row-height}'
    typography: '{typography.body-strong}'
    iconSize: '{spacing.icon-md}'
    iconGap: '{spacing.8}'
  deadline-group-today: { icon: '{colors.orange}' }
  deadline-group-today-empty: { icon: '{colors.ink-muted}' }
  decision-row:
    paddingY: '{spacing.16}'
    paddingLeft: '{spacing.20}'
    paddingRight: '{spacing.12}'
    columnGap: '{spacing.16}'
    rowGap: '{spacing.6}'
    deadlineColumn: '{spacing.deadline-column}'
    moneyColumn: '{spacing.money-column}'
    chevronColumn: '{spacing.28}'
    titleTypography: '{typography.title}'
    moneyTypography: '{typography.title}'
    optionGap: '{spacing.12}'
    chevron: '{colors.action-ink}'
    chevronSize: '{spacing.icon-lg}'
  decision-row-hover: { background: '{colors.action-soft}' }
  decision-row-today: { bar: '{colors.orange}', barWidth: '{spacing.state-bar}', deadline: '{colors.orange-ink}', deadlineTypography: '{typography.body-strong}' }
  # Opened decision.
  decision-detail:
    titleTypography: '{typography.display-lg}'
    titleGap: '{spacing.16}'
    panel: '{components.decision-log}'
    panelPaddingX: '{spacing.24}'
    topRowPaddingY: '{spacing.20}'
    factPaddingY: '{spacing.16}'
    linkRowPaddingY: '{spacing.8}'
    linksGap: '{spacing.16}'
    columnGap: '{spacing.24}'
    noteColumn: '{spacing.note-column}'
    moneyTypography: '{typography.figure-lg}'
    deadlineTypography: '{typography.figure}'
    sectionTitleTypography: '{typography.display}'
    optionsGap: '{spacing.12}'
    approvedLine: '{colors.ink-muted}'
  decision-detail-today: { deadline: '{colors.orange-ink}', icon: '{colors.orange}' }
  option-block:
    background: '{colors.surface}'
    border: '{colors.line-strong}'
    radius: '{rounded.lg}'
    paddingY: '{spacing.20}'
    paddingLeft: '{spacing.20}'
    paddingRight: '{spacing.24}'
    columnGap: '{spacing.16}'
    rowGap: '{spacing.12}'
    radioColumn: '{spacing.28}'
    noteColumn: '{spacing.note-column}'
    termColumn: 72px
    nameTypography: '{typography.title}'
    radioSize: '{spacing.24}'
    radioBorder: '{colors.line-strong}'
    radioBorderWidth: '{spacing.emphasis-border}'
  option-block-selected: { border: '{colors.action}', borderWidth: '{spacing.emphasis-border}', radioBorder: '{colors.action}', radioDot: '{colors.action}' }
  option-block-read-only: { border: '{colors.line}', radioColumn: 0px }
  option-block-chosen: { border: '{colors.success-ink}', borderWidth: '{spacing.emphasis-border}' }
  assumption-note:
    background: '{colors.sunken}'
    border: '{colors.line}'
    edge: '{colors.line-strong}'
    edgeWidth: '{spacing.note-edge}'
    radius: '{rounded.sm}'
    paddingY: '{spacing.12}'
    paddingX: '{spacing.16}'
    headingGap: '{spacing.2}'
    width: '{spacing.note-column}'
  figure-rows:
    extends: '{components.decision-log}'
    headBackground: '{colors.canvas}'
    headHeight: '{spacing.row-height}'
    rowMinHeight: '{spacing.row-height}'
    paddingX: '{spacing.20}'
    cellPaddingY: '{spacing.8}'
    columnGap: '{spacing.16}'
    notePaddingBottom: '{spacing.12}'
    asOf: '{colors.ink-muted}'
    totalTypography: '{typography.body-strong}'
    totalBorder: '{colors.line-strong}'
    shareTypography: '{typography.figure}'
  large-amount-step:
    scrim: '{colors.scrim}'
    background: '{colors.surface}'
    radius: '{rounded.xl}'
    width: '{spacing.dialog-width}'
    paddingY: '{spacing.24}'
    paddingX: '{spacing.28}'
    shadowColor: '{colors.shadow}'
    shadowOffsetY: '{spacing.12}'
    shadowBlur: '{spacing.32}'
    nameTypography: '{typography.title}'
    amountTypography: '{typography.figure-lg}'
    buttonsGap: '{spacing.12}'
    buttonsMarginTop: '{spacing.20}'
  # After an action.
  progress-line:
    background: '{colors.sunken}'
    border: '{colors.line}'
    radius: '{rounded.sm}'
    padding: '{spacing.16}'
    gap: '{spacing.12}'
    typography: '{typography.body-strong}'
    icon: '{colors.action-ink}'
    iconSize: '{spacing.icon-lg}'
    track: '{colors.action-soft}'
    bar: '{colors.action}'
    barWidth: '42%'
    spinnerTurn: 1s
    barTravel: 1.6s
    trackHeight: '{spacing.6}'
    trackRadius: '{rounded.full}'
  result-notice:
    background: '{colors.success-soft}'
    edge: '{colors.success-ink}'
    edgeWidth: '{spacing.state-bar}'
    lead: '{colors.success-ink}'
    leadTypography: '{typography.body-strong}'
    icon: '{colors.success-ink}'
    iconSize: '{spacing.icon-lg}'
    radius: '{rounded.sm}'
    paddingY: '{spacing.16}'
    paddingX: '{spacing.20}'
    gap: '{spacing.12}'
    marginBottom: '{spacing.20}'
  result-notice-warning: { background: '{colors.warning-soft}', edge: '{colors.warning-ink}', lead: '{colors.warning-ink}', icon: '{colors.warning-ink}' }
  # To do and watch.
  todo-strip: { extends: '{components.decision-log}', titleTypography: '{typography.display}' }
  job-row:
    paddingY: '{spacing.12}'
    paddingLeft: '{spacing.20}'
    paddingRight: '{spacing.16}'
    columnGap: '{spacing.16}'
    rowGap: '{spacing.8}'
    kindColumn: '{spacing.kind-column}'
    figuresColumn: 372px
    actionLineHeight: '{spacing.touch-min}'
    titleTypography: '{typography.body-strong}'
    leftOut: '{colors.ink-muted}'
  warning-row:
    paddingY: '{spacing.20}'
    paddingLeft: '{spacing.20}'
    paddingRight: '{spacing.16}'
    columnGap: '{spacing.16}'
    rowGap: '{spacing.8}'
    kindColumn: '{spacing.kind-column}'
    noteColumn: '{spacing.note-column}'
    titleTypography: '{typography.body-strong}'
    source: '{colors.ink-muted}'
  # KPIs, tasks and entries.
  kpi-tile:
    background: '{colors.surface}'
    gridLine: '{colors.line}'
    gridRadius: '{rounded.lg}'
    columns: 3
    paddingTop: '{spacing.16}'
    paddingX: '{spacing.20}'
    paddingBottom: '{spacing.4}'
    name: '{colors.ink-muted}'
    valueTypography: '{typography.figure}'
    valueGap: '{spacing.2}'
    source: '{colors.ink-muted}'
    linkTypography: '{typography.label}'
  kpi-tile-changed: { background: '{colors.highlight}', radius: '{rounded.sm}', spreadX: '{spacing.6}', spreadY: '{spacing.2}', fade: 2s, fadeEasing: ease-out, pillGap: '{spacing.8}' }
  kpi-definition:
    background: '{colors.canvas}'
    border: '{colors.line}'
    radius: '{rounded.sm}'
    paddingY: '{spacing.16}'
    paddingX: '{spacing.20}'
    nameTypography: '{typography.body-strong}'
  task-way:
    background: '{colors.surface}'
    border: '{colors.line-strong}'
    borderWidth: '{spacing.control-border}'
    radius: '{rounded.md}'
    minHeight: '{spacing.entry-height}'
    paddingLeft: '{spacing.20}'
    paddingRight: '{spacing.16}'
    gridGap: '{spacing.12}'
    typography: '{typography.body-strong}'
    chevron: '{colors.action-ink}'
    chevronSize: '{spacing.icon-lg}'
  task-way-hover: { background: '{colors.action-soft}' }
  view-entry: { extends: '{components.task-way}', marginTop: '{spacing.section-gap}' }
  task-check:
    extends: '{components.decision-log}'
    headBackground: '{colors.canvas}'
    answerColumn: '{spacing.deadline-column}'
    answerTypography: '{typography.body-strong}'
    paddingX: '{spacing.20}'
    paddingY: '{spacing.16}'
    markGap: '{spacing.8}'
    otherData: '{colors.ink-muted}'
    rawBackground: '{colors.sunken}'
    rawBorder: '{colors.line}'
    rawRadius: '{rounded.sm}'
    rawPadding: '{spacing.16}'
    rawTypography: '{typography.code}'
  # Log, settings and health.
  decision-log: { background: '{colors.surface}', border: '{colors.line}', radius: '{rounded.lg}' }
  log-entry:
    minHeight: '{spacing.row-min-height}'
    paddingY: '{spacing.16}'
    paddingX: '{spacing.20}'
    columnGap: '{spacing.16}'
    timeColumn: '{spacing.deadline-column}'
    timeTypography: '{typography.body-strong}'
    whatTypography: '{typography.body-strong}'
    pillGap: '{spacing.8}'
    effect: '{colors.ink-muted}'
  pack-list:
    extends: '{components.decision-log}'
    groupBackground: '{colors.canvas}'
    groupHeight: '{spacing.row-height}'
    groupTypography: '{typography.body-strong}'
    groupFigures: '{colors.ink-muted}'
  settings-panel:
    extends: '{components.decision-log}'
    rowMinHeight: '{spacing.row-min-height}'
    paddingX: '{spacing.20}'
    paddingY: '{spacing.12}'
    nameTypography: '{typography.body-strong}'
    affects: '{colors.ink-muted}'
    valueTypography: '{typography.title}'
    segmentHeight: '{spacing.control-lg}'
    segmentBackground: '{colors.surface}'
    segmentBorder: '{colors.line-strong}'
    segmentBorderWidth: '{spacing.control-border}'
    segmentRadius: '{rounded.md}'
    segmentChosenBackground: '{colors.action}'
    segmentChosenForeground: '{colors.on-action}'
    segmentChosenTypography: '{typography.body-strong}'
  health-view:
    extends: '{components.decision-log}'
    rowMinHeight: '{spacing.row-min-height}'
    paddingX: '{spacing.20}'
    paddingY: '{spacing.12}'
    rowGap: '{spacing.8}'
    readingGap: '{spacing.24}'
    feedTypography: '{typography.body-strong}'
  # Marks, controls and sign-in.
  status-pill:
    background: '{colors.neutral-soft}'
    foreground: '{colors.ink}'
    height: '{spacing.28}'
    paddingX: '{spacing.12}'
    gap: '{spacing.6}'
    radius: '{rounded.full}'
    typography: '{typography.label}'
    iconSize: '{spacing.icon-sm}'
    markerGap: '{spacing.8}'
  status-pill-recommended: { background: '{colors.ink}', foreground: '{colors.surface}' }
  status-pill-warning: { background: '{colors.warning-soft}', foreground: '{colors.warning-ink}' }
  status-pill-success: { background: '{colors.success-soft}', foreground: '{colors.success-ink}' }
  status-pill-guide: { background: '{colors.action}', foreground: '{colors.on-action}' }
  button-primary:
    background: '{colors.action}'
    foreground: '{colors.on-action}'
    border: '{colors.action}'
    borderWidth: '{spacing.control-border}'
    radius: '{rounded.md}'
    minHeight: '{spacing.touch-min}'
    paddingX: '{spacing.20}'
    gap: '{spacing.8}'
    typography: '{typography.body-strong}'
  button-primary-hover: { background: '{colors.action-hover}', border: '{colors.action-hover}' }
  button-primary-large: { minHeight: '{spacing.control-lg}', paddingX: '{spacing.28}' }
  button-primary-disabled: { background: '{colors.neutral-soft}', foreground: '{colors.ink-muted}', border: '{colors.neutral-soft}' }
  button-secondary: { extends: '{components.button-primary}', background: transparent, foreground: '{colors.ink}', border: '{colors.line-strong}' }
  button-secondary-action: { background: '{colors.surface}', foreground: '{colors.action-ink}', border: '{colors.action}' }
  button-secondary-hover: { background: '{colors.action-soft}' }
  button-secondary-large: { extends: '{components.button-primary-large}' }
  figure-link:
    foreground: '{colors.action-ink}'
    typography: '{typography.body-strong}'
    minHeight: '{spacing.touch-min}'
    underlineOffset: 3px
    iconSize: '{spacing.icon-md}'
    iconGap: '{spacing.4}'
  back-link: { extends: '{components.figure-link}', pull: '{spacing.6}' }
  sign-in:
    background: '{colors.canvas}'
    width: 440px
    panel: '{components.decision-log}'
    panelPadding: '{spacing.24}'
    lockup: '{components.app-header}'
    lockupGap: '{spacing.24}'
    titleTypography: '{typography.display}'
    fieldBackground: '{colors.surface}'
    fieldBorder: '{colors.line-strong}'
    fieldBorderWidth: '{spacing.control-border}'
    fieldRadius: '{rounded.md}'
    fieldHeight: '{spacing.control-lg}'
    fieldPaddingX: '{spacing.16}'
---

This document is the visual identity contract for OcuDocket: how Sam's screen looks. Its peer, `EXPERIENCE.md`, says how the screen works and uses the same token and component names. The values come from the look the owner picked, from the owner's logo ([imports/logo.md](imports/logo.md)), from the owner's rulings in `.memlog.md`, and from the decisions and rulings of 2026-11-30 in the architecture's [simplifications.md](../../architecture/architecture-OcuDocket-2026-11-29/simplifications.md). Where a mockup or an import disagrees with the two documents, the documents win.

**What is built from this document.** The build generates the screen's color, type, spacing and radius tokens from the front matter, and it fails when the two drift apart (AD-18). Nothing else is generated. The component entries in the front matter, like the Components section, are reference for the builder, who builds each component by hand from the tokens (Contest Planner).

**How to read this document.**

| Mark or term | Meaning |
| --- | --- |
| "(owner)" | A ruling of the owner, recorded in `.memlog.md`, or one of the owner's decisions of 2026-11-30, recorded as D-1 to D-4 in the architecture's [simplifications.md](../../architecture/architecture-OcuDocket-2026-11-29/simplifications.md). |
| "(Contest Planner)" | A ruling of the Contest Planner of 2026-11-30, made under the owner's delegation and recorded in section 5 of the same file. The owner can overrule it. |
| "AD-18" | A decision of the architecture, by its number in [ARCHITECTURE-SPINE.md](../../architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md). |
| "PRD FR-3", "PRD §5", "PRD-Add §7" | A requirement or a section of the PRD, or of its addendum. |
| "(measured)" | Measured in a browser at 1024 wide, in the bundled faces. A value with a mockup and a section beside it was measured there on 2026-11-30. A value with none was measured on 2026-11-29 from the stylesheet (`mockups/ocudocket.css`), and what it measures has not changed since. |
| "Has to be measured again" | No value is given: no mockup draws the thing as this document has it. It is measured when the screen is built. |
| "(working default)" | A look this document sets where no source and no ruling gives one. It stands until the owner or the Contest Planner rules otherwise. |
| "At 1024" | In a window 1024 pixels wide. |
| `{spacing.16}`, `ink-muted` | A token. Braces give its group and its name, as in the front matter. Components names a token without its group. |
| `decision-row`, `decision-row-today` | A component, and one of its state keys in the front matter. `EXPERIENCE.md` gives the component's behavior under the same name. |
| A state's name | Where State Patterns in `EXPERIENCE.md` names the state, the label it has there. In Components a state's name is in bold, followed by its state key where it has one. |
| Words in quotation marks | On-screen wording, which `EXPERIENCE.md` owns. |
| "Muted"; "a label" | In `ink-muted`; text in `label` and `ink-muted`. |
| Container; panel | A container is a box on `surface` with a `line` border and `{rounded.lg}` corners that clips its rows. A panel is a container that holds the content of a view. |
| The link style | The look of `figure-link`. |
| Touch target | The area a finger or pointer can press (PRD §5). |
| The reader | Whoever is at the screen, Sam or a judge. "Sam" is used only where Sam in particular is meant. "Sam's screen" is the PRD's name for the one screen. |
| The main column; a view | The column under the header, the banner and the guide strip. A view takes it over; see [Views, laptop width, long text and empty states](#views-laptop-width-long-text-and-empty-states). |
| The full plan; the must-ship state | The two build states in which the first view is checked (PRD §9.1). The full plan is every build step that adds to Sam's screen: `0`, `1`, `2a`, `health-view`, `3` and `soft-goods`. The must-ship state is build steps `0`, `1` and `2a`. A later step adds surfaces and never changes one that has shipped (Contest Planner). |
| The snapshot date | The date the dataset describes, and the default as-of date: Friday, December 11, 2026. The as-of date is set at install, and the screen has no control for it (PRD §3; owner). |

**The mockups.** Four key-screen mockups, reached from [mockups/index.html](mockups/index.html), draw the two documents at full size in the bundled faces, from one stylesheet built from this document (`mockups/ocudocket.css`). They are cited by short name and section number. A section's number never changes, and a section that is no longer drawn leaves its number unused. The four mockups were drawn again on 2026-11-30, to the two documents as they stand. The stylesheet was not: it is that of 2026-11-29, it still holds rules for things that have gone, and each mockup carries a short `<style>` block of the rules it lacks. `mockups/STYLESHEET.md` lists at its top what in the stylesheet must not be built.

| Short name | File | Draws |
| --- | --- | --- |
| Home | [key-home.html](mockups/key-home.html) | The home view, and the sign-in |
| Decision | [key-decision.html](mockups/key-decision.html) | The route through one decision |
| Tasks | [key-task-checks.html](mockups/key-task-checks.html) | The task checks and the guide's finish |
| To do | [key-todo-settings.html](mockups/key-todo-settings.html) | "To do and watch", Settings, the health view and the banner after a reset |

- **A dashed outline** in a key-screen mockup marks a stand-in for a value or wording no source gives; it is not a decision.
- **The record mock,** [mockups/direction-ocu-family.html](mockups/direction-ocu-family.html), is the look as first picked. It is older than the rulings on the guide, the wordmark and the changed-figure highlight, and the key-screen mockups supersede it where they differ.
- **Superseded here.** This document supersedes the mockups and their stylesheet in the looks that the table under this list names. A Mockup cell in Components cites the sections that draw its component. `EXPERIENCE.md` lists the differences in content and wording under [Where the mockups differ](EXPERIENCE.md#where-the-mockups-differ).
- **Not drawn.** What no key-screen mockup draws is listed once, under [Gaps](#gaps). A Mockup cell in Components repeats only what concerns its own component.

| The mockups draw | This document |
| --- | --- |
| An option of a decision as a block with the role of a radio, and a value of the minimum days as a button with that role (Decision, sections 1, 2, 3 and 9; To do, sections 6, 7b and 11). `large-amount-step` as a dialog drawn open in place, with a block that stands for its backdrop, because the pages run no script (Decision, section 2; To do, section 3) | Native controls: a group of radios, and a dialog that opens over a backdrop of `scrim`. See Native controls under [Family, voice, color modes and UI system](#family-voice-color-modes-and-ui-system), and `large-amount-step` |
| One color mode set on the page and on a frame, so that a light and a dark frame can stand on one page (every mockup) | The screen follows the device, and nothing on it sets a mode |
| In a `warning-row` from the recorded sample, 42 px between the title and the start of the humid period, because the stylesheet puts the row's two stacked pills in the title's row of the grid (Home, section 2; To do, section 1) | The start stands directly under the title. See `warning-row` |

## Brand & Style

OcuDocket looks like a calm, flat instrument panel for one person and one short list. Each decision is a quiet row of plain words and aligned figures. Visual weight goes to the decision, its deadline and its money at risk, never to decoration. It is not a dashboard: Sam's screen has no charts, and the warehouse KPIs sit below the decision list as plain cells. The IRIS BI dashboards are the product's own pages and keep their own look. The change of look when the reader opens a dashboard is accepted, not designed.

The screen is tuned for the contest judges and is to look sleek and modern (owner). The look is the "Ocu family" direction, a sibling of the owner's OcuTalon and OcuPilot: an eye mark, navy with teal, a third hue kept for one meaning, a two-tone wordmark, flat surfaces divided by thin lines, sans-serif type, light first, a palette taken from the logo (owner). Each of the logo's three hues has one meaning on the screen (owner): navy is the ink, teal means action, orange-red means the deadline is today.

### The logo

The owner supplied the logo ([imports/logo.md](imports/logo.md)). The files are in the repository's `logo/` folder, and every file the owner supplied is opaque. The two marks the screen shows were derived from the web files on 2026-11-29, at the owner's direction: each is the mark alone on a transparent ground.

- **The mark** is an eye. A teal outline; the iris split, teal on the left and orange-red on the right, on navy; the pupil a white disc holding a checklist of one checked line and two bulleted lines, for "docket". The dark version adds a white band inside the outline and a thin white line outside it. On the screen the mark is the eye alone (owner), with no navy square behind it and no corner radius: `OcuDocket-Mark-light.png` in light mode and `OcuDocket-Mark-dark.png` in dark mode. It is `{spacing.mark}` high, and its width follows the file's proportions, about 56 px. The mark is never drawn less than `{spacing.mark}` high. The home-screen icon and the favicons keep the mark on its navy square.
- **The wordmark** is "OcuDocket" in a bold geometric sans. In the logo "Ocu" is navy, white on the dark version, and "Docket" is one orange-red in both versions. On the screen the wordmark is typeset in `{typography.wordmark}`, Montserrat at weight 700. Laid over the logo's lettering, 700 is nearer than 800: ink coverage is 0.45 in the logo, 0.42 at 700 and 0.49 at 800. "Ocu" is `ink`. "Docket" is `brand-orange` in both modes, the logo's one orange-red; [Contrast](#contrast) gives its ratios on the header. The wordmark's font file is preloaded, so the wordmark never shows in a fallback face.
- **The tagline** is "Decision list for Supply Chain Orchestrator", in small tracked capitals inside the full logo. It follows the name in the browser tab title. It is not on the screen itself, and neither is the full logo.
- **The home link.** The mark and the wordmark are one link; `EXPERIENCE.md` gives its name. The mark's image description is empty, and the wordmark's two parts have no space between them, so a screen reader reads the wordmark as one word.
- **Clear space:** `{spacing.20}` or more to the left and right of the mark and wordmark together, and `{spacing.12}` above and below the mark. The header's height already gives it: 14 px above and below a mark `{spacing.mark}` high.
- **Misuse:** do not recolor, crop, stretch, rotate, outline or animate the logo, and do not set other words in the wordmark's two tones.

| File | Size in px | Use |
| --- | --- | --- |
| `logo/web/OcuDocket-Mark-light.png` | 503 by 322 | The mark in `app-header` and `sign-in` in light mode. Derived from `OcuDocket-Logo-light-1280.png` |
| `logo/web/OcuDocket-Mark-dark.png` | 485 by 316 | The mark in `app-header` and `sign-in` in dark mode. Derived from `icon-512.png` |
| `logo/web/icon-192.png`, `icon-512.png` | 192 square; 512 square | Not on Sam's screen: the screen has no web app manifest (AD-18), so nothing names them. `icon-512.png` is the source of the dark mark |
| `logo/web/apple-touch-icon.png` | 180 square | The home-screen icon on Apple devices |
| `logo/web/favicon.ico`, `favicon-32.png`, `favicon-16.png` | 16, 32 and 48; 32; 16 | The browser tab |
| `logo/web/OcuDocket-Logo-light-1280.png`, `-640.png`; `OcuDocket-Logo-dark-1280.png`, `-640.png` | 1280 by 714; 640 by 357 | The full logo. Not on Sam's screen. The README and listing work owns its use: the light file on a light ground, the dark file on a dark one |
| `logo/web/OcuDocket-Social-1280x640.png` | 1280 by 640 | A link preview. Not on Sam's screen |
| `logo/OcuDocket-Logo-light.jpeg`, `-dark.jpeg`; `logo/OcuDocket-Icon-light.jpeg`, `-dark.jpeg` | 2752 by 1536; 2048 square | Masters. Sources only |

The instance serves the two mark files, the Apple home-screen icon and the favicon files with the rest of the screen (PRD FR-30). The page names the home-screen icon and the favicons itself, because there is no web app manifest (AD-18).

### Family, voice, color modes and UI system

- **Family.** OcuDocket loosens the family's dense desktop sizes to 18-pixel text and 44-pixel controls for a tablet (PRD §5).
- **Voice.** Plain and exact, like the look: the PRD's vocabulary, the number before its cause, no exclamation marks, emoji or hype words, and nothing that presents OcuDocket as AI. `EXPERIENCE.md` owns the wording.
- **Color modes.** Light and dark (owner). The screen follows the device's light or dark setting, and nothing on the screen changes it (Contest Planner). Both modes ship. Light is the main mode. Every component and state must be checked in both. Dark mode is drawn for [the first view](mockups/key-home.html) (section 6), [an opened decision](mockups/key-decision.html) (section 9), [task check 4](mockups/key-task-checks.html) (section 8) and [Settings](mockups/key-todo-settings.html) (section 11).
- **UI system.** No component kit. Every component is hand-built from these tokens, in Angular with its CDK (AD-18).
- **Native controls.** Every control is a native control: a button, a link, a radio, a field, a dialog (Contest Planner). The look this document gives a control is drawn on the native element, and each one shows the focus ring that [Shapes](#shapes) gives.

### Icons

One outline set, Lucide, on a 24-unit grid with a 2 px stroke and round caps and joins, drawn in the current text color and inlined in the page. The icons in use, by Lucide name: `clock` (due today), `check` (done, chosen, matches), `triangle-alert` (every warning, failure and refusal), `loader-circle` (the spinner), `info` (a neutral banner), `chevron-right`, `chevron-left` and `external-link` (an entry that opens a new browser tab).

### Motion

Two things move (owner). Nothing else animates: no hover lift, no shimmer, no moving layout, no celebration. A scroll that brings a target into view jumps when reduced motion is set.

| What moves | How | With reduced motion set |
| --- | --- | --- |
| `progress-line` | Its spinner turns once a second, and its bar travels along the track once every 1.6 seconds | Both stand still; the words carry the state |
| The changed-figure highlight | The fill of `highlight` behind a figure an action changed fades to none over about 2 seconds, easing out. Its look and its "Changed" pill are under [After an action](#after-an-action) | No fill and no fade, only the pill |

## Colors

Every color on Sam's screen comes from a token: the light value under the plain name, the dark value under the same name with `-dark`. The neutrals are tints and shades of the logo's navy. The record mock shows every token except `highlight` as a chip in its section 2, and the dark set in its section 7.

| Token | Light | Dark | Used for |
| --- | --- | --- | --- |
| `canvas` | `#F3F6F9` | `#0D2033` | The screen background; `deadline-group` headings; table heads |
| `surface` | `#FFFFFF` | `#122D44` | The decision list, panels, option blocks, tiles |
| `sunken` | `#E8EDF3` | `#0A1826` | `guide-strip`, `assumption-note`, `progress-line`, raw text |
| `header` | `#FFFFFF` | `#122D44` | `app-header` |
| `line` | `#D1DAE3` | `#284259` | Dividers and the borders of containers; decoration, not a control boundary |
| `line-strong` | `#6F8197` | `#6E859B` | Control boundaries; the edge of an assumption note |
| `ink` | `#102840` | `#F1F4F8` | Text; the fill of the "Recommended option" pill |
| `ink-muted` | `#44576E` | `#AEBBCB` | Labels and secondary text |
| `action` | `#1B696A` | `#4BBBBD` | Primary button fill, the guide switch, the current guide step, the "Next step" pill, the selected option, the progress bar |
| `action-hover` | `#145556` | `#66C9CB` | Primary button fill when hovered or pressed |
| `on-action` | `#FFFFFF` | `#0A1826` | Text and icons on the `action` fill |
| `action-ink` | `#1B696A` | `#5FC8CA` | Links, outlined action buttons, chevrons, the spinner |
| `action-soft` | `#E0F1F1` | `#143A3D` | Hover fill; the progress track |
| `highlight` | `#BEE4E4` | `#1F5A5E` | The fill of the changed-figure highlight and nothing else (owner). A teal tint, drawn on [the count after an Approve and two KPI figures after a Confirm](mockups/key-decision.html) (sections 4 and 5) |
| `focus` | `#1B696A` | `#5FC8CA` | The focus ring |
| `orange` | `#D2401F` | `#F0664A` | The bar and the clock of a decision due today |
| `orange-ink` | `#B3331A` | `#F47B61` | The deadline text of a decision due today |
| `success-ink` | `#146C43` | `#5CCB93` | Finished states: word, icon, edge; the border of a chosen option |
| `success-soft` | `#E4F3EA` | `#16362E` | Fill behind a finished state |
| `warning-ink` | `#855000` | `#F1B656` | Warnings, failures and refusals: word, icon, edge |
| `warning-soft` | `#FFF3D9` | `#3A2F1A` | Fill behind a warning, a failure or a refusal |
| `neutral-soft` | `#EAEEF2` | `#213A52` | Neutral pills and banners; a button that is unavailable |
| `scrim` | `#10284066` | `#050D15B3` | Behind `large-amount-step`: navy at 40%, near-black at 70% |
| `shadow` | `#1028403D` | `#00000080` | Under `large-amount-step`: navy at 24%, black at 50% |
| `brand-orange` | `#E04B2D` | same | "Docket" in the wordmark |
| `brand-navy` | `#102840` | same | Reference only: the logo's navy |
| `brand-teal` | `#379496` | same | Reference only: the logo's teal |
| `brand-offwhite` | `#F9F9F9` | same | Reference only: the light logo's ground, as sampled from the files |

**Rules.** The first two hold outside the mark and the wordmark, which show the logo's own teal and orange-red on every view.

- **Teal** (`action`, `action-hover`, `action-ink`, `action-soft`, `highlight`, `focus`) marks what can be pressed, what is being done or was just changed, and where the guide points: its current step and its "Next step" pill. It is never used for a heading, a figure or decoration.
- **Orange-red** (`orange`, `orange-ink`) marks a deadline that is today: the row's bar, the clock, the deadline text. It is never used for an error, a warning, money at risk, the recommended option, a pill or emphasis.
- **Quiet states** (`success-*`, `warning-*`, `neutral-soft`) always come with their word. Color is never the only signal.
- **No failure color.** The palette has no red. A failure or a refusal uses the warning pair with a warning triangle and a plain sentence.
- **Brand colors.** `brand-orange` sets "Docket" and nothing else. The other three appear only inside the logo files: white on `brand-teal` is 3.60:1, under the floor for text, so `action` and `orange` are deeper versions of the logo's hues in light mode and brighter ones in dark mode.

### Contrast

The floor is WCAG 2.1 AA (PRD §5): 4.5:1 for text; 3:1 for large text, control boundaries and marks that carry meaning. The ratios are computed from the token values. `header` equals `surface` in both modes, and `focus` equals `action-ink`.

**No pairing falls short.** The nearest to the floor are `line-strong` on `neutral-soft` in dark mode (3.06:1 against 3:1) and `orange-ink` on `action-soft` in dark mode (4.61:1 against 4.5:1).

| Text pairing (floor 4.5:1) | Light | Dark |
| --- | --- | --- |
| `ink` on any ground or soft fill: the lowest | 12.75 | 10.62 |
| `ink` on `highlight` (a figure under its highlight) | 11.01 | 7.10 |
| `ink-muted` on any ground or soft fill: the lowest | 6.29 | 6.01 |
| `action-ink` on any ground or soft fill: the lowest | 5.45 | 5.92 |
| `surface` on `ink` (the "Recommended option" pill) | 15.00 | 12.82 |
| `on-action` on `action` | 6.41 | 7.80 |
| `on-action` on `action-hover` | 8.52 | 9.20 |
| `orange-ink` on `surface` | 6.17 | 5.29 |
| `orange-ink` on `action-soft` (a hovered row due today) | 5.29 | 4.61 |
| `success-ink` on `success-soft` | 5.62 | 6.51 |
| `success-ink` on `surface` | 6.45 | 7.02 |
| `warning-ink` on `warning-soft` | 6.07 | 7.22 |
| `warning-ink` on `surface` | 6.68 | 7.79 |

| Large text, boundary or mark (floor 3:1) | Light | Dark |
| --- | --- | --- |
| `brand-orange` on `header` ("Docket", 24 px at weight 700) | 4.03 | 3.51 |
| `orange` on `surface` (the bar of a decision due today) | 4.67 | 4.52 |
| `orange` on `action-soft` (the bar on a hovered row) | 4.01 | 3.94 |
| `orange` on `canvas` (the clock in the "Today" heading) | 4.31 | 5.27 |
| `line-strong` on `surface` | 3.99 | 3.70 |
| `line-strong` on `canvas` | 3.68 | 4.32 |
| `line-strong` on `sunken` | 3.39 | 4.69 |
| `line-strong` on `neutral-soft` (a button on a neutral banner) | 3.42 | 3.06 |
| `line-strong` on `warning-soft` (a button on a warning notice) | 3.62 | 3.43 |
| `action` on `surface` (selected option, radio, switch track) | 6.41 | 6.16 |
| `action` on `sunken` (the current guide step) | 5.45 | 7.80 |
| `action` on `action-soft` (the progress bar on its track) | 5.50 | 5.37 |
| `success-ink` on `sunken` (a finished guide step) | 5.48 | 8.89 |

Not held to a floor, because a word carries the meaning in each case: `line` dividers (1.20:1 to 1.72:1); the edge of a neutral pill's fill (1.17:1 light and 1.21:1 dark on `surface`); the edge of the `large-amount-step` box against the scrim (2.54:1 light, 1.32:1 dark); and the fill of the changed-figure highlight, which the "Changed" pill backs up (`highlight` on `surface` 1.36:1 light and 1.81:1 dark; on `canvas` 1.26:1 light and 2.11:1 dark).

## Typography

Two faces, bundled with the app and never loaded from a network (owner; PRD §5, FR-30). **Inter** sets the interface, at weights 400 and 600 only. **Montserrat**, at weight 700, sets the wordmark and the titles and nothing else. That is three font files: Inter Regular, Inter SemiBold and Montserrat Bold. Montserrat ExtraBold is not bundled. Raw text from the API uses the system's own monospace face, which needs no file. The mockups render from their own copies in [mockups/fonts](mockups/fonts/README.md); the app bundles its own, with the license texts.

Fallback stacks:

- Inter: `Inter, system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif`
- Montserrat: `Montserrat, "Avenir Next", Avenir, "Segoe UI", system-ui, -apple-system, Roboto, "Helvetica Neue", Arial, sans-serif`
- Monospace: `ui-monospace, SFMono-Regular, Menlo, Consolas, monospace`

| Token | Face | Size / line | Weight | Used for |
| --- | --- | --- | --- | --- |
| `wordmark` | Montserrat | 24 / 32 | 700 | The wordmark |
| `display-lg` | Montserrat | 32 / 40 | 700 | The count in `decision-count`; the title of a view |
| `display` | Montserrat | 24 / 32 | 700 | Section titles |
| `figure-lg` | Inter | 40 / 48 | 600 | Money at risk in `decision-detail`; the amount in `large-amount-step` |
| `figure` | Inter | 24 / 32 | 600 | KPI values; the deadline in `decision-detail` |
| `title` | Inter | 20 / 28 | 600 | Decision titles and money at risk in the list; option names |
| `body-strong` | Inter | 18 / 26 | 600 | Button labels, job titles, group headings, links, a figure that stands out beside its sentence |
| `body` | Inter | 18 / 26 | 400 | Sentences; the default |
| `label` | Inter | 16 / 20 | 600 | Short labels and pills; the smallest text |
| `code` | System monospace | 18 / 26 | 400 | Raw text from the API in `task-check` |

The three Montserrat tokens and `figure-lg` carry a letter spacing of -0.01em.

- **Sentences and figures are 18 px or larger. Short labels and pills are 16 px** (owner; PRD §5). `label` never sets a sentence.
- **A sentence has one weight** (Contest Planner). A sentence is one plain string, set in one weight from its first word to its last: no figure in it is bold, and no word in it is marked for a note. A figure that has to stand out is not in the sentence. It is its own field, set in `body-strong` or in the figure token its component names, and it stands before its sentence.
- **A clock time shows its date** (AD-15). A clock time is a field of its own, in one form: the date, then the time and the zone's short name, as in "Wednesday, November 25, 2026, 5:00 AM EST". Where the field has a label, the label stands on one line and the date and time on the next: side by side the two do not fit their column (see [Measured at 1024](#measured-at-1024)). The date and time are about 40 characters, so no entry holds them in a narrow fixed width: in a narrow column they wrap like any other text. The one exception is the time the list starts fresh, in `demo-reset-info` and in the guide's "Next" line, which shows the time and the zone alone.
- **Sizes follow the browser's text size.** A token's pixel value is its size at the browser's default of 16 px, and the screen is built in rem. Every height given for a bar, a row, a pill or a control is a minimum, so larger text is never clipped. Text at 200% is checked by hand, on one view (AD-22).
- **Tabular numerals are for figures only:** money, counts, shares, dates and times in columns and readouts. Running text keeps the face's default numerals, because Inter's tabular setting also widens its hyphens ("on-time"). Money and counts in a column are right-aligned.
- **Secondary text** is `body` in `ink-muted`.
- **Links are always underlined** in `action-ink`, with a solid line. Nothing else is underlined.
- **Sentence case.** No words in capitals.

## Layout & Spacing

**Scale.** Base 4: 4, 8, 12, 16, 20, 24, 28, 32, 36, with three optical steps: 2, 6 and 10. The token key is the size in pixels: `{spacing.16}` is 16 px.

**Regions.** Regions are divided by 1 px lines, not gutters. The header, the guide strip and the main column share one side padding, `{spacing.gutter}`. From the top:

1. `app-header`.
2. `banner`, when there is one.
3. `guide-strip`, when the guide is on.
4. The main column, with `{spacing.24}` above and `{spacing.32}` below. On the home view it holds, in this order:
   - `decision-count`
   - the decision list
   - `todo-strip`
   - the `kpi-tile` grid
   - the `task-way`s, while the guide is on
   - the `view-entry`s

A section title sits `{spacing.section-gap}` below the section before it and `{spacing.12}` above its own content. "To do and watch" sits below the decision list, so the list keeps the full width (owner), as [the whole home view](mockups/key-home.html) shows (section 2).

**Touch targets.** Every touch target is at least `{spacing.touch-min}` high and wide (PRD §5), except a link inside a sentence, which keeps the height of its line of text (owner; PRD §5). A `decision-row` and an `option-block` are pressed as a whole. A link that stands alone (a `figure-link`, "Definition", "See the decision", the dashboard link) has a touch target at least that high, and so has every button.

### The first view rule

At 1024 by 768 with the guide on, the as-of date, the count of open decisions and the first decision with its deadline, its money at risk and its recommended option are visible without scrolling (PRD FR-3). A decision in the list is one row of two text lines, which meets the rule (owner; PRD FR-3). **The rule holds in both build states, the full plan and the must-ship state.**

- **On a fresh list, with a one-line banner showing** (Contest Planner). The rule is measured on a fresh list, with a one-line banner in the banner slot: the notice that the list has started fresh, which has no button. A banner is one line at 1024.
- **The failure notice and a row marked as failed are exempt** (Contest Planner): neither is a first-view state.
- **At step 1.** The budget is counted at step 1, the guide's first view, where the "Next" line is on two lines (owner).

The budget, and what spends its spare, are at the end of this section, under [Measured at 1024](#measured-at-1024).

### Grids

Fixed columns keep figures aligned from row to row. `1fr` is the column that takes the rest. Column gaps are in the front matter.

| Where | Columns |
| --- | --- |
| `deadline-group` and `decision-row` | `1fr` · `{spacing.deadline-column}` · `{spacing.money-column}` · chevron |
| `job-row`, line one | `{spacing.kind-column}` · `1fr` · figures |
| `warning-row` | `{spacing.kind-column}` · `1fr` · `{spacing.note-column}` |
| `decision-detail` panel rows | `1fr` · `{spacing.note-column}` |
| `option-block` | radio · `1fr` · `{spacing.note-column}` |
| `task-check` | `1fr` · two answer columns, each `{spacing.deadline-column}` |
| `log-entry` | `{spacing.deadline-column}` · `1fr` |
| `kpi-tile` grid | Three equal columns. The on-time tile spans two. When the next tile does not fit in a row, the last tile of that row widens to the row's end, and so does the last tile of the grid: no cell is ever empty, with the seven tiles of build step `1` or with the eight of build step `2a`. A row of the grid is as high as its tallest tile: the on-time tile holds six supplier rows (owner), and its row grows to hold them |
| `task-way` and `view-entry` | Two equal columns |

An assumption note takes the `{spacing.note-column}` column directly beside the line it affects (PRD FR-6).

### Views, laptop width, long text and empty states

- **A view** takes the whole main column under the header, and under the guide strip when it is on. It starts with a `back-link` and a `display-lg` title above its first panel, and the blocks that follow one another in a view sit `{spacing.view-gap}` apart. It is not a dialog, a drawer or a row that grows. A decision opens as a view (owner), as [the opened decision](mockups/key-decision.html) draws it (section 1). `EXPERIENCE.md` gives a view's behavior.
- **One layout.** The screen has one designed layout, for a window 1024 pixels wide and wider: a tablet on its side and a laptop (Contest Planner).
- **Laptop.** The same layout, centered: the header's content, the guide strip's content and the main column are at most `{spacing.content-max}` wide including their gutters. The header and guide strip backgrounds run the full width.
- **Narrower than 1024.** There is no second layout. The page wraps: a row that no longer fits takes more lines, and nothing is cut or hidden. The header is such a row, and keeps `wrappedPaddingBottom` under its last line. One line says what the screen is made for: one `body` sentence in `ink-muted` above `decision-count`, in the words `EXPERIENCE.md` gives. No width under 1024 is drawn or measured.
- **Long text wraps; it is never cut** with an ellipsis (PRD SM-C2).
- **An empty state** is one `body` sentence in `ink-muted` inside the container it stands in. No illustration, no icon.

### Measured at 1024

The first view budget, what spends its spare, and the widths that the wording takes. Heights and widths are in pixels. Each value was measured in Chrome, in a window 1024 wide, in the bundled faces, and names the mockup and the section it was measured in. A value that names none was measured on 2026-11-29 from the same stylesheet, and what it measures has not changed since. The values change when `EXPERIENCE.md` changes a line, and the rules they check do not.

**The first view budget,** counted at step 1 in the full plan, with no banner showing, as [Home](mockups/key-home.html), section 1, draws it.

| Region | Height | Ends at |
| --- | --- | --- |
| `app-header`, in one row | 64 | 64 |
| `guide-strip` at step 1: 12, the introduction line 52, 8, row one 74, two parts of 56 each, 12, a border of 1. At steps 2 to 8 row one is 48 and the strip 245 | 271 | 335 |
| Main column top padding | 24 | 359 |
| `decision-count`: a text line of 40 and 20 below | 60 | 419 |
| Top border of the decision list | 1 | 420 |
| `deadline-group` "Today" | 48 | 468 |
| First `decision-row`: 16, a text line of 28, 6, a text line of 26, 16, a border of 1. Its deadline is in the short form and stays on one line | 93 | 561 |

**The budget by state,** with no banner showing.

| State | Measured in | The first decision ends at | Spare |
| --- | --- | --- | --- |
| The full plan, at step 1 | [Home](mockups/key-home.html), section 1, and section 6 in dark mode | 561 | 207 |
| The must-ship state, at step 1: "Today" holds one line saying nothing is due (59), then the "This week" heading (48), then the first decision, which is the one the guide names and carries the "Next step" pill (121, its taller height) | [Home](mockups/key-home.html), section 3 | 696 | 72 |
| The full plan after an Approve, at step 4: the strip is 245, and a `result-notice` stands above the count, with what was chosen and the figure it moved: two lines, 84 high with 20 below it | [Decision](mockups/key-decision.html), section 4 | 639 | 129 |
| The full plan with the guide in its finish state: the strip is 185, and no notice stands above the count | [Tasks](mockups/key-task-checks.html), section 6 | 475 | 293 |

With the guide hidden, all five decisions of the full plan are above the fold: the first ends at 290 and the last at 709, and "To do and watch" starts at 746 ([Home](mockups/key-home.html), section 7).

**Whether the rule holds.** It does, in both build states. The rule's state is a fresh list under a one-line banner (Contest Planner). On a fresh list that banner is the notice that the list has started fresh, which has no button and is 51 high ([To do](mockups/key-todo-settings.html), section 9d). No mockup draws the notice above a first view. It was measured in a composite that no file keeps: the banner of [To do](mockups/key-todo-settings.html), section 9d, set under the header of [Home](mockups/key-home.html), sections 1 and 3, in the browser. The first decision then ends at 612 in the full plan and at 747 in the must-ship state, of 768. So the tighter case, the must-ship state, has 21 px to spare. With no banner the first decision ends at 561 and at 696, as the table gives. The last two rows of the table are not first-view states: the list is no longer fresh in them. The one banner that has a button, for an address that no longer leads anywhere, is 18 higher, and the rule is not measured with it. The rule has to be measured again when a mockup or the screen draws a first view with the notice.

**What spends the spare.**

| What | Height | Effect |
| --- | --- | --- |
| A one-line `banner` | 51 with no button ([To do](mockups/key-todo-settings.html), section 9d); 69 with a button (measured) | The rule is measured with the notice that the list has started fresh, which has no button. The must-ship state has the least spare for it, 72, and the notice leaves 21 of them. No mockup draws a first view with a banner; see the paragraph above |
| The guide's finish state | 185 ([Tasks](mockups/key-task-checks.html), section 6) | It is 86 lower than the strip at step 1. By then the "Next step" pill is gone, and the row that carried it is 28 shorter |

**Widths at 1024.**

| What | Fit |
| --- | --- |
| `app-header` on the online demo, with "Sign out" and `demo-reset-info` in the row | One row, 64 high, at its default gap, in every section that draws it. With "Not due" 50 px are free ([Home](mockups/key-home.html), section 1; [Decision](mockups/key-decision.html), section 1; [To do](mockups/key-todo-settings.html), section 6), and 48 with the guide switched off ([Home](mockups/key-home.html), section 7). With a time, "10:19 AM EST" or "10:21 AM EST", 45 px are free ([Decision](mockups/key-decision.html), sections 4, 6 and 7; [Tasks](mockups/key-task-checks.html), sections 1 to 6 and 8). Short of room, the row closes its gaps to `gapTight` before anything wraps |
| `app-header` on a local install, without `demo-reset-info` | Not drawn. Has to be measured again |
| The first decision's recommended option | 834 of 898 px on its one line (measured) |
| The longest decision title | 423 of 458 px (measured) |
| A deadline in `{spacing.deadline-column}` of a `decision-row`, 264 px | In its short form every deadline stays on one line. The widest that is drawn, "Saturday, December 12", is 202 px, and "Today, December 11" in `body-strong` is 181 px ([Home](mockups/key-home.html), section 1). The longest the form can be was set into the same column in the browser: "Wednesday, September 30" is 231 px in `body`, and "Today, September 30" is 187 px in `body-strong`, each on one line (measured in that composite, which no file keeps) |
| Money at risk in `{spacing.money-column}` of a `decision-row`, 144 px | Every amount of the full plan is on one line with its cents. The widest, "$343,457.50", is 127 px ([Home](mockups/key-home.html), section 1) |
| The deadline in `decision-detail` | In its short form, "Sunday, December 13" in `figure` is 258 px, on one line in the note column's 348 ([Decision](mockups/key-decision.html), sections 1, 2, 7 and 9). The longest forms were set into the same place in the browser: "Wednesday, September 30" is 315 px, and a deadline that is today, "Today, September 30" after its clock, stays on one line as well (measured in that composite, which no file keeps) |
| The "Next" line of `guide-strip` | Beside a button its words have 393 px of room (measured). Step 1's line, when it names "Stop buying parts that are already covered", wraps to two lines, which makes row one 74 px high at that step ([Home](mockups/key-home.html), section 1). The lines of steps 2 and 4 to 8 stay on one line where they are drawn, and the strip is then 245 px high ([Decision](mockups/key-decision.html), sections 1, 4 and 6; [Tasks](mockups/key-task-checks.html), sections 1, 2, 3 and 5). The longest of them beside a button, "Check task 1: supplier performance KPI.", is 347 px ([Decision](mockups/key-decision.html), section 6). Not drawn: the lines that name another item at step 1, and the two lines shown when nothing is open. Set into the strip of [Home](mockups/key-home.html), section 1, in the browser, each of them takes one line or two and none takes three: the two that name a job take one line, and the others take two, with the strip 271 px high, as at step 1 (measured in that composite, which no file keeps) |
| A date with its time | "Wednesday, November 25, 2026, 5:00 AM EST" is 404 px wide in `body` and 410 px in `body-strong` (measured with [Home](mockups/key-home.html), whose section 2 draws it in `body`). Beside the label "Starts" it needs about 456 px, and its column in a `warning-row` is 442, which is why a label stands over its date and time. In the first column of a `log-entry`, 264 px wide, the date and time take two lines ([Decision](mockups/key-decision.html), section 6). In a `kpi-tile` one column wide they are not drawn and not measured: the humidity tile takes a whole row of the grid of eight |
| The "Changed" pill after a KPI figure with unit words | In a tile one column wide the pill takes the next line after "54.1% of stock on hand", and stays on the line after "1 lot · 1,766 units" ([Decision](mockups/key-decision.html), section 5) |
| A job's `result-notice` in its row | With the job named, the notice of "Remove expired stock" takes two lines in the 806 px its row gives it, and is 84 px high ([To do](mockups/key-todo-settings.html), section 4b) |
| The `kpi-tile` grid of eight | Its four rows are 150, 202, 310 and 242 px high. The six supplier rows of the on-time tile make its row the tallest ([Home](mockups/key-home.html), section 2) |
| The steps of Part 2 in `guide-strip` | With the contest's names for the four tasks, the four steps stay on one row. The row has 62 px to spare when one of them is the current step ([Decision](mockups/key-decision.html), section 6) |
| The full command in task check 2 | Three lines in its box, which is 112 px high beside its button. The line under it takes two lines ([Tasks](mockups/key-task-checks.html), sections 2 and 3) |
| The finish state of `guide-strip` | 185 px high ([Tasks](mockups/key-task-checks.html), section 6) |
| `sign-in` on the online demo | Its container is 440 px wide and 530 px high, centered in a window 1024 by 768 ([Home](mockups/key-home.html), section 8) |
| A one-line `banner` | "The list has started fresh. Earlier decisions and the decision log are cleared." is 644 px wide, on one line in the 940 px that a banner with no button has ([To do](mockups/key-todo-settings.html), section 9d). The other two banners are not drawn. Set into the same band in the browser, the banner for changes that are stopped, with its lead word, is 651 px wide in the same 940, and the sentence for an address that no longer leads anywhere is 465 px wide in the 837 px that a banner has beside its button (measured in that composite, which no file keeps) |
| The "Next step" marker on a `job-row` | Not drawn and not measured |
| The seven columns of `pack-list` | Not drawn; measured in Story 33.5: they do not fit, the rows stack [AMENDED 2026-12-18, DW-749] |

## Elevation & Depth

Sam's screen is flat. Depth comes from three tones and from lines, not from shadows.

- **Tones.** `canvas` is the screen. `surface` holds content. `sunken` holds what stands apart from content: the guide strip, assumption notes, the progress line, raw text. In dark mode `surface` is lighter than `canvas` and `sunken` is darker.
- **Lines.** `line` divides regions and rows. `line-strong` bounds a control.
- **One shadow.** `large-amount-step` is the one thing that floats, so it has the one shadow, over `scrim`. Nothing else has a shadow or a scrim.
- **What stays in place does so flat:** the header keeps its bottom line and takes no shadow.
- **Hover and press change the fill**, to `action-soft` or `action-hover`. Nothing lifts, glows or blurs. There are no gradients.

## Shapes

| Radius | Used for |
| --- | --- |
| `{rounded.sm}` | `assumption-note`, `result-notice`, `progress-line`, `kpi-definition`, raw text, the changed-figure highlight |
| `{rounded.md}` | Buttons, `task-way`, `view-entry`, fields, segments |
| `{rounded.lg}` | Containers: the decision list, panels, `option-block`, `todo-strip`, the KPI grid |
| `{rounded.xl}` | The `large-amount-step` box |
| `{rounded.full}` | `status-pill`, the guide switch, the progress track; step discs and radios are circles |

- **Buttons are rectangles, never pills.** A pill always means a kind or a state and carries its word.
- **Rows inside a container have square corners;** the container clips them.
- **Border widths.** `{spacing.hairline}` for dividers and containers. `{spacing.control-border}` for buttons, `task-way`, `view-entry`, fields and segments. `{spacing.emphasis-border}` for the selected or chosen option, step discs and radios. `{spacing.note-edge}` for the left edge of an assumption note. `{spacing.state-bar}` for the bar of a decision due today and the left edge of a notice.
- **Focus.** A ring `{spacing.focus-ring}` wide in `focus`, `{spacing.focus-offset}` outside the control. Every control is a native control and shows the ring on keyboard focus (Contest Planner). On a row inside a clipping container the ring is drawn inside the row's edge, so it is not cut.

## Components

Each component has its entry in the front matter and its look here; `EXPERIENCE.md` gives its behavior under the same name. Sizes, gaps and paddings are in the front matter and are not repeated.

**The rest of a component's specification** is in other sections: its grid columns under [Grids](#grids); radius, border widths and the focus ring under Shapes; hover and press under Elevation & Depth; touch targets under Layout & Spacing; text-size scaling under Typography; motion and icon names under Brand & Style; contrast under Colors.

**Reading the front matter.**

- **Defaults,** which the entries do not repeat: text is `{colors.ink}` in `{typography.body}`; a label or a heading over a value is `{typography.label}` in `{colors.ink-muted}`; rows in a container are divided by a line of `{spacing.hairline}` in `{colors.line}`; a border is `{spacing.hairline}` wide unless a width is given.
- **A state key** (`decision-row-today`) takes its component's keys and changes or adds the ones it lists.
- **`extends`** takes every key of the entry it names.
- **A key whose value names another component** (`panel: '{components.decision-log}'`) says that this part is built as that component.
- **Dark mode** reads each color's `-dark` twin.
- **Value forms.** A color is six-digit hex, eight-digit hex with alpha (`scrim`, `shadow`) or the word `transparent`. A motion key holds a time in seconds or an easing word.
- **Which copy governs.** The Colors and Typography tables repeat values from the front matter, so that light and dark can be read side by side. Where a body table and the front matter differ, the front matter governs.

**Reading the tables.** The Mockup column names the key-screen mockup and the sections that draw the component. A long entry starts in its Look cell and goes on in a block under its table: the base look first, then its states by name.

### Header and guide

| Component | Look | Mockup |
| --- | --- | --- |
| `app-header` | A bar on `header` with a line below, in one row; it stays in place while the page scrolls, except below about 600 px, where it wraps and scrolls with the page [AMENDED 2026-12-13, owner ruling U-236, Story 34.3]. Left: the home link, a divider, the as-of readout. Right: the guide switch, a divider, `demo-reset-info` on the online demo, and "Sign out" on every install (PRD FR-3; owner): a link in the link style at the `body` size, with a touch target at least `{spacing.touch-min}` high. In the home link the mark is the eye alone (owner): `markHeight` high, as wide as its proportions make it, with no square and no corner radius; [The logo](#the-logo) names its two files. A readout is a label over a `body-strong` value, and it is text, not a control. The guide switch is its word, a track with a knob, and its state in words. **On:** an `action` track with the knob at the right. **Off:** a `line-strong` track with the knob at the left. Short of room, the row closes its gaps to `gapTight` before anything wraps. A skip link in the link style shows at the left end on keyboard focus. | [Home](mockups/key-home.html), sections 1, 6 (dark) and 7 (the guide hidden): the header of the online demo. Not drawn: the header of a local install, and a header that wraps |
| `guide-strip` | A band on `sunken` with a line below. Its parts are under the table. | [Home](mockups/key-home.html), section 1; the finish state in [Tasks](mockups/key-task-checks.html), section 6 |
| `guide-step` | A disc and the step's words, joined to the next step by a short `line-strong` dash. **Upcoming:** a `line-strong` ring; number and words muted. **Current** (`guide-step-current`): an `action` disc with its number in `on-action`; words in `body-strong`. **Done** (`guide-step-done`): a `success-soft` disc with a `success-ink` ring and a check in place of the number; words muted. The words of steps 4 to 8 open a view (owner; `EXPERIENCE.md` says which), so they are underlined in `action-ink` at the step's own weight, and their touch target reaches 9 px above and below their line of text. | [Home](mockups/key-home.html), section 1; done steps in [Decision](mockups/key-decision.html), section 1 |
| `demo-reset-info` | The one plain statement, in the header of the online demo, of when the list starts fresh (owner). It is a readout like the as-of readout: its label over the clock time with its zone. This is the one clock time that shows no date, because it is never more than 30 minutes away (AD-15). It is text only, with no icon, and its color does not change as the time nears. While nothing is due, words stand in the time's place; `EXPERIENCE.md` gives them. On a local install nothing is ever due, and the readout does not show. | [Home](mockups/key-home.html), section 1, while nothing is due; with a time in [Decision](mockups/key-decision.html), section 4 |
| `banner` | A full-width band with a line below, an icon and a `body` sentence. It is one line at 1024 (Contest Planner): its sentence is worded to fit beside its icon and its button. Two tones, by meaning. **Neutral:** `neutral-soft` with a muted information icon: something happened and nothing is asked. The notice that the list has started fresh while the browser was open is a neutral banner (owner). It has no button, and it goes away by itself at the reader's next change (Contest Planner). **Warning** (`banner-warning`): `warning-soft` with a warning triangle in `warning-ink` and, where the message has one, a lead word in `warning-ink` `body-strong`: something limits what the reader can do. It has one case (AD-11): an action could not be put back, so no change is accepted until a reset. That banner shows on every install, has no button and stays until the reset. While it shows, Approve and Confirm do not show, and the minimum days has no control. A banner that can be closed ends with a `button-secondary` at the right. | [To do](mockups/key-todo-settings.html), section 9d: the neutral tone, on one line, with no button. Not drawn: the warning tone, and a banner with its button |

**The parts of `guide-strip`.**

| Part | Look |
| --- | --- |
| Introduction line | One `body` sentence across the band, above row one (owner). Two lines at 1024 |
| Row one | The tag in `body-strong`; the time, muted, at every step; after a `line-strong` rule, the "Next" line, its label muted and its words in `body-strong`; one `button-primary` at the steps that have a button and none at the others (owner; `EXPERIENCE.md` says which); at the far right, a `button-secondary` that hides the guide. The "Next" line keeps `nextMarginY` above and below it, so the row is `rowHeight` high with one line and, with two lines, taller by one line of `body-strong`. The words stay on one line no wider than `nextMaxWidth`, about 45 characters. Step 1's line is the stated exception (owner): it keeps its wording, about 70 characters, and at 1024 it wraps to two lines. The line shown when nothing is open may wrap to a second line as well. On the online demo that line ends in a field of its own, a label and then the time the list starts fresh, in the line's own style. The measured widths are under [Measured at 1024](#measured-at-1024) |
| The two parts | Each a label over a row of `guide-step`s |
| Finish state (`guide-strip-finish`) | It replaces the introduction line, the "Next" line and the two parts. Row one holds the tag, a `status-pill` in the success tone with a check, and at the right two `button-secondary`s: one runs the guide again, one hides it. Then, `summaryGap` below, one `body` paragraph of the finish's sentences: what the reader approved or confirmed; that the list has started fresh, where it has since then; the count of task checks; the statement about rules; and last the one fixed sentence that points to "Other views" (Contest Planner). `EXPERIENCE.md` gives the sentences. The state is 185 px high at 1024 (measured). It is drawn in [Tasks](mockups/key-task-checks.html), section 6, and above a task check in sections 4 and 8 |

**The "Next step" marker** is a `status-pill` in the guide tone (`status-pill-guide`). It shows in one place (Contest Planner): before the title of the item the guide names, on that item's row on the home view, with `markerGap` between the pill and the title. The item is a decision or a job, in the order `EXPERIENCE.md` gives. Inside an open view no marker shows.

| On | The marker sits | Fit at 1024 |
| --- | --- | --- |
| A `decision-row` | At the start of line one, before the title | The pill and its gap take 106 px of the title's 458. The title of "Stop buying parts that are already covered", 411 px, then wraps to a second line, and its row is 121 px high instead of 93 (measured). [Home](mockups/key-home.html), sections 1 and 3 |
| A `job-row` | In the title's column of line one, after the kind pill and before the title | Not measured, and not drawn |

### Decision list

The decision list is one container.

| Component | Look | Mockup |
| --- | --- | --- |
| `decision-count` | The count in `display-lg` and, on the same baseline, one muted sentence. **Changed** (`decision-count-changed`): a count that the reader's own action changed takes the changed-figure highlight. | [Home](mockups/key-home.html), section 1; changed in [Decision](mockups/key-decision.html), section 4 |
| `deadline-group` | A heading row on `canvas` with a line below, on the grid of `decision-row`: the group's name in `body-strong`, then the column headings as labels, the second right-aligned. "Today" carries a clock before its name: in `orange` when a decision is due today (`deadline-group-today`), muted when none is (`deadline-group-today-empty`). **Nothing due today:** one empty-state line follows the heading. | [Home](mockups/key-home.html), sections 1 and 3 (nothing due today) |
| `decision-row` | One row of two text lines (owner). Line one: the title in `title`; the deadline in `body`, in its short form with no year, which stays on one line (PRD §5; Contest Planner); money at risk in `title`, right-aligned. Line two, across the first three columns: the option's label, then the option in `body`, on one baseline; the line is one line of `body` high, and the label adds nothing to it. A chevron in `action-ink` at the right, centered on both lines. **Hover** (`decision-row-hover`): `action-soft`. **Due today** (`decision-row-today`): an `orange` bar down the left edge and the deadline in `orange-ink` `body-strong`; its words say the deadline is today, so the color is not the only signal. **With the marker:** the "Next step" marker stands before the title, as the end of [Header and guide](#header-and-guide) gives it. **A failed decision:** it stays in its place in the list (owner). The "Failed" `status-pill`, with its triangle, stands at the start of line one, before the title, with `markerGap` between the pill and the title. Nothing else in the row changes, and the row still opens. | [Home](mockups/key-home.html), sections 1 and 2. Not drawn: a failed decision |

### Opened decision

The mockups draw these components for the decision "Stop buying parts that are already covered".

| Component | Look | Mockup |
| --- | --- | --- |
| `decision-detail` | A view. Its first panel is a container. Its rows and states are under the table. | [Decision](mockups/key-decision.html), sections 1, 7 (read-only) and 9 (dark). Not drawn: the failed state, the state with changes stopped, and a decision due today |
| `option-block` | A block on `surface` with a `line-strong` border. Its parts and states are under the table. | [Decision](mockups/key-decision.html), sections 1 and 7 (read-only) |
| `assumption-note` | A box on `sunken` with a `line` border and a `line-strong` left edge: its heading as a label, then its sentence in `body`. Its place ties it to what it affects: it stands directly beside that line, and no word in the line is marked. | [Decision](mockups/key-decision.html), section 1; [To do](mockups/key-todo-settings.html), sections 1 and 2 |
| `figure-rows` | A table in a container. Its rows are under the table. | [To do](mockups/key-todo-settings.html), sections 2 and 4b: in a job, with the row that is left out. Not drawn: the rows of a decision, a share with its two counts, and the week-by-week table |
| `large-amount-step` | A native dialog (Contest Planner): a box on `surface`, centered, with the one shadow, over a backdrop of `scrim`. On it: a `status-pill`; the name of the option or the job in `title`; the amount in `figure-lg`; any further line, muted; then two large buttons: a `button-secondary`, then a `button-primary`. It opens from Approve and from Confirm, and from nothing else. | [Decision](mockups/key-decision.html), section 2; [To do](mockups/key-todo-settings.html), section 3 |

**`decision-detail`.**

- The top row of the panel: money at risk as a label over the amount in `figure-lg`; in the note column, the deadline as a label over the date in `figure`. The deadline has the short form it has in its row, with no year (Contest Planner).
- Below, fact rows divided by lines: the fact's figure in `body-strong`, where it has one that stands out, then its sentence in `body`, and its `assumption-note` beside it. A fact row that ends in a `figure-link` keeps its sentence and the link on one line. A fact with both a note and a link keeps the note beside it, and the link sits on a line of its own under the fact's text.
- Then a section title and the `option-block`s.
- **Due today** (`decision-detail-today`): the date in `orange-ink` after a clock in `orange`.
- **Read-only,** for a settled decision opened from its `log-entry`: the same view with no Approve and no radios, and the chosen option marked. Under the title, muted, one sentence says who approved it and which option; beside it stands the field of the approval, its label over its date and time. It has no `figure-link` and shows no rows (Contest Planner).
- **Failed,** for a decision marked as failed (owner): the read-only look, with no option marked as chosen. Under the title, in the muted line's place, the "Failed" `status-pill` is followed by one `body` sentence that says how it failed. It has no `figure-link` and shows no rows.
- **Changes stopped:** the view reads as before, and no option holds Approve. The `banner` in the warning tone says why.

**`option-block`.**

- A radio at the left: a `line-strong` ring on `surface`.
- The head: a `status-pill` and the option's name in `title`.
- Below: each term as a label in its own column, beside its text.
- An `assumption-note` sits in the note column beside the head.
- **Selected** (`option-block-selected`): an `action` border at the emphasis width and the radio ringed and dotted in `action`; the block's content does not move. The selected block ends with a large `button-primary` in its action row.
- **Read-only** (`option-block-read-only`): no radio, no radio column and a `line` border; the chosen block (`option-block-chosen`) has a `success-ink` border at the emphasis width and the "Chosen" `status-pill`, in the success tone with a check, before its label.
- **Changes stopped:** the selected block has no Approve, and nothing stands in its place.
- After Approve: a `progress-line`, then a `result-notice`; see [After an action](#after-an-action).

**`figure-rows`.**

- Above the table, the as-of date as one muted line. A head row on `canvas` with the column headings as labels. Rows in `body`; money and counts right-aligned.
- The total row comes first, in `body-strong` under a `line-strong` rule.
- Every row shows, and a row is text only: it holds no control (Contest Planner).
- An `assumption-note` that belongs to one row takes a row of its own directly under that row, with no line between the two, at the note column's width at the right.
- A row that a job's rule leaves out, such as a lot of packaging, stands last, after the rows the total row counts. It carries the "Left out" `status-pill` in its first cell, after the cell's words, and its `assumption-note` under it. The total row does not count it. The pill and the note tell it apart, not a color.
- A share shows its two counts beside it, side by side in `figure`, each under its label.
- The week-by-week table of "order short parts" is a second block, and uses the same rows.

### After an action

| Component | Look | Mockup |
| --- | --- | --- |
| `progress-line` | A box on `sunken` with a `line` border: a spinner in `action-ink`, the words in `body-strong`, and under them a track in `action-soft` with a bar in `action`. The bar is a segment that travels along the track; it never fills, because the screen cannot know how far the action has progressed. | [Decision](mockups/key-decision.html), section 3; [To do](mockups/key-todo-settings.html), section 4a |
| `result-notice` | A band with a left edge at the state-bar width: an icon, a lead word in `body-strong` where the notice has one, then its sentences in `body`. Two tones, by meaning. **Success:** `success-soft` with `success-ink` and a check: the action took effect or was recorded. **Warning** (`result-notice-warning`): `warning-soft` with `warning-ink` and a triangle: the action did not take effect, or it was refused. **The failure notice** (Contest Planner): whatever could not be loaded or done shows one notice, a `result-notice` in the warning tone with no lead word and with "Try again", a `button-secondary`, under its sentence. It stands where the missing content or the pressed button would be; when the first load fails, or OcuDocket cannot be reached, that is the top of the main column. It is not a banner, and it is not held to one line. A link in a notice uses the link style. | [Decision](mockups/key-decision.html), section 4; [To do](mockups/key-todo-settings.html), sections 4b, 5c (warning, alone in the strip) and 7b. Not drawn: the failure notice |

**Where `progress-line` and `result-notice` stand.** Their placement is stated here only. The entries of the components that hold them name them and point here.

- The progress line takes the place of the button that started the action, at the width of the block that held the button. It also marks a wait that no button started, and then stands where the awaited content will be (`EXPERIENCE.md`, State Patterns).
- The notice then stands where the progress line was.
- After a failure the notice stands where the button was. An Approve or a Confirm that failed does not get its button back: the decision or the job is marked as failed (owner), as `decision-row`, `decision-detail` and `job-row` give it.

| Held by | Where the two stand |
| --- | --- |
| `option-block`, for Approve | The action row of the selected block. After an Approve that took effect, or one that was refused, the notice stands above `decision-count` instead |
| `job-row`, for Confirm | The progress line takes the whole action line. The notice then stands above the action line, which is back under it with the job's mark in Confirm's place. Where the job leaves the strip with its Confirm, the notice stands alone in the strip, in the place the row had. There it spans the row's width, inside a row's padding and above a row's dividing line ([To do](mockups/key-todo-settings.html), section 5c). |
| `settings-panel`, for a settings change | The row of the changed setting |
| `sign-in` | The place of the button that was pressed |
| `task-check` | The place of the button that runs the example |

**The changed-figure highlight** (owner) marks a figure that the reader's own action changed. Its look is a `highlight` fill behind the figure alone, reaching a little past its text without moving it, and a neutral "Changed" `status-pill` after the figure, or after its unit words where it has them. Where the pill does not fit on that line, it takes the next. Its keys are `kpi-tile-changed`, which holds the values, and `decision-count-changed`, which extends it. It applies to a figure in a `kpi-tile` and to the count in `decision-count`, the two places where it is drawn ([Decision](mockups/key-decision.html), sections 4 and 5); `EXPERIENCE.md` names the figures that take it and says how long the pill stays, under [The changed-figure highlight](EXPERIENCE.md#the-changed-figure-highlight). It is not used inside a `result-notice`, where it would not show. The fade of its fill is in the table under [Motion](#motion).

### To do and watch

| Component | Look | Mockup |
| --- | --- | --- |
| `todo-strip` | A section title in `display`, then one container. Its rows are `job-row`s and `warning-row`s, which share a first column for the kind pill. | [Home](mockups/key-home.html), section 2; [To do](mockups/key-todo-settings.html), section 1 |
| `job-row` | Two lines, the second its action line. Both lines and the row's states are under the table. | [To do](mockups/key-todo-settings.html), sections 1 to 4: closed, open, in progress, done and confirmed, and the pack-first list. Not drawn: a failed job, the marker, and the state with changes stopped |
| `warning-row` | No button and no chevron. In the first column, a "Warning" `status-pill` with its triangle and, under it, the "recorded" pill on a warning from the recorded sample; the title in `body-strong` across the row; under it, in this order: the start of the humid period, as its label over its date and time; the sentences in `body`; and the source, muted, with the label of its time over the date and time. In the note column stands the `assumption-note`. **Failed:** a warning whose issue was not made ready stays in the strip (AD-27) and is marked as a failed `job-row` is, with the pill and one sentence. The "Failed" `status-pill`, with its triangle, stands in the first column under the row's other pills, since a warning has no Confirm whose place it could take. One `body` sentence under the title says how it failed. | [Home](mockups/key-home.html), section 2; [To do](mockups/key-todo-settings.html), section 1: the warning from the recorded sample. Not drawn: a live warning, and the failed warning |

**`job-row`.**

- Line one: the kind pill, a "Job" `status-pill`; the title in `body-strong`; the figures.
- Line two, the action line: at the left a `figure-link`; at the right Confirm, a `button-secondary` in its action tone (`button-secondary-action`), so the strip stays quieter than Approve. Confirm applies to the job's whole list (Contest Planner).
- **Open:** the `figure-rows` table follows in place under the action line, with no container of its own.
- **Left out by rule:** the action line starts with one muted sentence that says what is left out (`leftOut`), before the `figure-link`. In the opened list the row that is left out carries its pill, as `figure-rows` gives it.
- **With the marker:** when the guide names the job, the "Next step" marker stands before its title, as the end of [Header and guide](#header-and-guide) gives it.
- **In progress,** then **Done:** a `progress-line`, then a `result-notice`; see [After an action](#after-an-action).
- **Confirmed:** a job whose condition still holds after its Confirm stays in the strip, and the "confirmed" `status-pill` stands in Confirm's place (AD-19). A job whose condition no longer holds leaves the strip with its Confirm (AD-27), and only its notice stands in its place; see [After an action](#after-an-action).
- **Failed:** the job stays in the strip, and the "Failed" `status-pill`, with its triangle, stands in Confirm's place (AD-27). In the `figure-link`'s place, one `body` sentence says how it failed. The row has no `figure-link` and does not open, because a failed job shows without its rows.
- **Changes stopped:** no job has Confirm, and nothing stands in its place. The rows open as before.
- **The pack-first list** is drawn as a `job-row`, with the "List" `status-pill` in the kind pill's place (Contest Planner). Its action line starts with one muted sentence on this week's need, as a row with a lot left out starts with its sentence, and then holds the `figure-link`. With no lot on the list, that sentence does not show. It has no Confirm, and nothing stands in Confirm's place.

### KPIs, tasks and entries

| Component | Look | Mockup |
| --- | --- | --- |
| `kpi-tile` | A cell on `surface`. The cells form one grid with `line` between them, a `line` border and `{rounded.lg}` corners. A cell's content and states are under the table. | [Home](mockups/key-home.html), section 2: the grid of eight, with the six supplier rows of the on-time tile; changed in [Decision](mockups/key-decision.html), section 5. Not drawn: the grid of seven, a tile that is loading, a definition open in a tile, and the humidity tile with a reading 3 hours old or older or with no live reading |
| `kpi-definition` | A box on `canvas` with a `line` border: the KPI's name in `body-strong`, then each term as a label beside its text. In a tile one column wide the terms cannot stand beside their text, so each stands above it. Unlike an `assumption-note`, the box has no `line-strong` left edge, so it does not read as one. | [Tasks](mockups/key-task-checks.html), sections 1 and 4 |
| `task-way` | A row on `surface` with a `line-strong` border at the control width: the name in `body-strong` and a chevron in `action-ink` at the right. **Hover** (`task-way-hover`): `action-soft`. The four sit in two columns under a label, and show while the guide is on (Contest Planner). | [Home](mockups/key-home.html), section 2 |
| `view-entry` | The look of `task-way`, with the same hover. The entries sit in two columns under their heading, a label like the one over the `task-way`s; `EXPERIENCE.md` gives its words. The heading stands one section gap (`marginTop`) below what stands above it. The "Dashboards" entry opens a new browser tab, outside Sam's screen: it carries the `external-link` icon in the chevron's place, and its words about the new tab follow its name in `body`, muted. Where the dashboard has to ask for a sign-in of its own, one muted `body` line about its account stands under the entry. | [Home](mockups/key-home.html), sections 2 and 7 (the guide hidden). Not drawn: the line about the dashboard's account |
| `task-check` | A view. A table in a container, with a head row on `canvas`. Its checks, marks and extras are under the table. | [Tasks](mockups/key-task-checks.html), sections 1 to 5 and 8 (dark). Not drawn: "Differs from the README", the line for other data, and a call of task check 2 that is running, finds no lot or fails |

**`kpi-tile`.**

- In a cell: the name, muted; then the value in `figure` with its unit words in `body` on the same line. Under the value, muted, come whichever of these the tile has: one line of definition, always shown on the tiles for late sales orders and for the on-time share by supplier (PRD FR-27, FR-24); the setting the figure depends on; in the humidity tile, the forecast peak and the figure's source, each with its clock time as a field, the label over the date and time. At the bottom, the definition link.
- A date and time is wider than a tile one column wide, so it wraps there, and the tile's row grows with it.
- A cell with several values sets them in rows: name, value, count.
- The on-time tile lists all six suppliers (owner), in six of those rows and in the same text styles. The tile grows to hold them, and its row in the grid grows with it, as it does for an open definition. The tile has no setting line, and no later build step changes it (Contest Planner).
- No chart, gauge or trend mark.
- **Loading:** while the KPI figures load, one `progress-line` stands where the grid will be; see [After an action](#after-an-action).
- **Humidity, a reading 3 hours old or older:** the reading carries the "stale" `status-pill` after its value.
- **Humidity, no live reading yet:** one muted line says so, and the recorded sample's figure carries the "recorded" `status-pill` after it.
- **Changed** (`kpi-tile-changed`): a figure that the reader's own action changed takes the changed-figure highlight.
- **Definition open:** no `kpi-definition` is open on the home view until the reader opens one. An open `kpi-definition` sits inside its tile, under the link, and the tile's row grows with it.

**`task-check`.**

- A task check has one form, and it shows while the guide is on (Contest Planner).
- Each check has two lines. Line one: what is checked, then the README's answer and the figure now in two equal columns, both in `body-strong`. Line two: the mark, a `status-pill` followed by its sentence in `body`.
- Three marks (owner): "Matches the README" in the success tone with a check; "Changed since the last reset" in the neutral tone, with no icon; "Differs from the README" in the warning tone with a triangle.
- The changed mark must not read as a mismatch (Contest Planner). It takes no warning color and no triangle, and its sentence is plain `body` like the other two.
- **Other data:** on data other than the supplied dataset, one muted line above the table replaces all marks.
- A definition that belongs to one check has its link under the mark, at the left, and opens under the link across the check's width; one that belongs to the whole table stands under it, open.
- A button that runs the example is a `button-primary`.
- Raw text (the call's address, the full command that stands in its place on the online demo, or a response) is set in `code` in a box on `sunken` with a `line` border; a control that copies it is a `button-secondary` beside the box. The address and the command are text to copy, never a link (Contest Planner). Under the box, one muted `body` line says why the address opened by itself is refused; `EXPERIENCE.md` gives its words (PRD FR-48).
- A clock time in a check, such as when the storm warning was raised or when a reading was taken, is a field of its own: its label on one line, and its date and time on the next.
- The dashboard link stands alone in the link style, at the full touch height. Any words that stand beside it are muted.
- A `progress-line` and a `result-notice` in a check: see [After an action](#after-an-action).

### Log, settings and health

| Component | Look | Mockup |
| --- | --- | --- |
| `decision-log` | Under the view's title, one muted `body` line names the time zone of the entries' clock times; `EXPERIENCE.md` gives its words. Then one container holds the `log-entry` rows, with no head row: each entry labels itself. Every entry shows (Contest Planner). **Empty:** one empty-state line. | [Decision](mockups/key-decision.html), section 6; [To do](mockups/key-todo-settings.html), section 7c. Not drawn: the empty log |
| `log-entry` | Two columns, given under the table. | [Decision](mockups/key-decision.html), sections 6 and 6b (a failed action); [To do](mockups/key-todo-settings.html), section 7c (a change in Settings) |
| `pack-list` | One container. Two groups, each under a heading row on `canvas`: the group's name in `body-strong` and its count and revenue, muted. Rows as in `figure-rows`, with seven columns: the store, the basket, the quantity, the requested ship date, the units of the part needed, the revenue, and the revenue per unit of the part (PRD FR-15; owner). The group's name carries the eighth field, whether the line ships or waits. Every row shows. On screen each row stacks (measured in Story 33.5: the slot in the log is at most 750 px wide and the seven columns need about 1,553 px), with no head row: its first cell on one line in `body-strong`, and its other cells on the lines below, each after its column heading as a label. Printed, the list is a table with its head row. The two groups are told apart by their words, not by color. [AMENDED 2026-12-18, DW-749] | Not drawn |
| `settings-panel` | One container, one row per setting. A row's parts and the one control are under the table. | [To do](mockups/key-todo-settings.html), sections 6, 7b (changed) and 11 (dark). Not drawn: the state with changes stopped |
| `health-view` | One container with one row, for the weather feed (Contest Planner). Line one: the feed's name in `body-strong`. Line two: its readings side by side, each a label over a `body` value: since when it counts, as a date and time; the attempts; the errors; then one count for each type of error that has any. Where the row is too narrow for them, the readings wrap onto more lines. The row holds counts and that one clock time: no share, and no length of time. **No attempt yet; no errors:** one empty-state line says so in the place the counts by type would take, and no empty table shows. | [To do](mockups/key-todo-settings.html), section 8: with errors of one type. Not drawn: its two empty-state lines |

**`log-entry`.**

- First column: the date and time of the entry in `body-strong`, over the as-of date as a label. The column is `{spacing.deadline-column}` wide, so the date and time take two lines there (measured; [Decision](mockups/key-decision.html), section 6).
- Second column: on the first line the entry's pill, then the decision or job in `body-strong`; then the option chosen in `body`; then, muted, its stated effect, who decided and the channel, in words; then its links in one line, each standing alone in the link style.
- The pill is the result: "Done" in the success tone, "Not done" in the warning tone.

**`settings-panel`.**

- Left: the setting's name in `body-strong` over what it affects, muted. Right: the value in `title`.
- A setting that cannot be changed has no control and no chevron.
- The one that can be changed carries a choice of values as equal segments joined in one box, with a `line-strong` border at the control width around the box and between the segments: the chosen segment has an `action` fill and `on-action` text in `body-strong` after a check; the others are `surface` with `ink` text.
- Under each segment, in its column, what that value saves and what it leaves, each as a label over a `body` value.
- A `button-primary` follows. While the chosen value is the current one it is unavailable, with its reason beside it, muted; `EXPERIENCE.md` gives the words. After it is pressed: a `progress-line`, then a `result-notice`; see [After an action](#after-an-action).
- **Changes stopped:** the setting that can be changed shows its value as the others do, with no control and no button.

### Marks, controls and sign-in

| Component | Look | Mockup |
| --- | --- | --- |
| `status-pill` | A pill with its word in `label` and, where it has one, an icon before the word. No border. A pill is never a control. Its tones are under the table. | Every mockup. The neutral and recommended tones in [Decision](mockups/key-decision.html), section 1, the success tone in its section 6 and the warning tone in 6b; the guide tone in [Home](mockups/key-home.html), section 1 |
| `button-primary` | A filled rectangle: `action` fill and border, the label in `on-action` `body-strong`. **Hover and press** (`button-primary-hover`): `action-hover`. **Large** (`button-primary-large`): for Approve, for both buttons of `large-amount-step`, and for the buttons of `sign-in`. **Unavailable** (`button-primary-disabled`): `neutral-soft` fill, muted label; the reason stands beside the button, in words. Its one use is the button of `settings-panel`. | [Decision](mockups/key-decision.html), sections 1 (large) and 2; [Tasks](mockups/key-task-checks.html), section 1 (in the guide strip); [Home](mockups/key-home.html), section 8 (large, on the sign-in). Not drawn: unavailable |
| `button-secondary` | An outlined rectangle with the size, corners and label type of `button-primary`. **Neutral tone,** the default: a `line-strong` border, an `ink` label, no fill. **Action tone** (`button-secondary-action`), for Confirm in a `job-row`: an `action` border, an `action-ink` label, a `surface` fill. **Hover** (`button-secondary-hover`): `action-soft`. **Large** (`button-secondary-large`): the size of `button-primary-large`. | [To do](mockups/key-todo-settings.html), section 1 (action tone); [Decision](mockups/key-decision.html), section 2 (large); [Home](mockups/key-home.html), section 8 (large, on the sign-in) |
| `figure-link` | The link style: `action-ink`, `body-strong`, a solid underline. Standing alone it has a touch target of the full touch height, `{spacing.touch-min}`, and an icon may sit beside its words; inside a sentence it keeps the height of its line. Every other link uses this style: `back-link`, a link in a notice, the skip link, and the definition link in a `kpi-tile`, which is set at the `label` size. | [Decision](mockups/key-decision.html), section 1; [To do](mockups/key-todo-settings.html), section 1 |
| `back-link` | The link style with a chevron pointing left before its words. It is the first thing in a view, just above the title, pulled a little up and to the left so that its chevron lines up with the title's edge. | [Decision](mockups/key-decision.html), sections 1 and 7 |
| `sign-in` | A column centered on `canvas`, holding one container. It is the first thing shown on every install (owner). Its parts are under the table. | [Home](mockups/key-home.html), section 8: the online demo. Not drawn: a local install, and the sign-in's messages |

**The tones of `status-pill`.** The table names every word a pill carries.

| Tone | Key | Fill and text | Used for |
| --- | --- | --- | --- |
| Neutral | `status-pill` | `neutral-soft`, `ink` | Job, List, Cautious option, Leave as is, Changed, Left out, recorded, "Changed since the last reset" |
| Recommended | `status-pill-recommended` | `ink`, `surface` | Recommended option |
| Success, some with a check | `status-pill-success` | `success-soft`, `success-ink` | Done, Chosen, chased, confirmed, "Matches the README" |
| Warning, with a triangle | `status-pill-warning` | `warning-soft`, `warning-ink` | Warning, Not done, Failed, stale, "Differs from the README" |
| Guide | `status-pill-guide` | `action`, `on-action` | Next step |

**`sign-in`.**

- At the container's top, the mark and the wordmark as in the header: the light mark in light mode and the dark mark in dark mode. Neither has a square, so nothing shows as a faint square on a dark ground.
- Below them: a title in `display`; two fields; and the button "Sign in", large and at full width.
- A field: its name as a label above; a box on `surface` with a `line-strong` border at the control width, its text in `body`.
- A control inside a field, such as the one that shows the password, is a touch target as high as the field, at the field's right end, in the link style.
- **On a local install** "Sign in" is the container's one `button-primary`. Under it, one muted `body` line says which account to use.
- **Sign-in, online demo:** one more button, "Enter the demo" (owner), stands above the fields, the first control under the title: large and at full width, with one muted `body` line under it that says what it does. Here "Enter the demo" is the one `button-primary`, and "Sign in" under the fields is a `button-secondary`, so that the container has one filled button. The line about the account does not show.
- **Wrong name or password; no answer:** a `result-notice` in the warning tone, which with no answer is the failure notice. Its place, and that of the `progress-line`, are under [After an action](#after-an-action).
- **The session ended (local install):** a `result-notice` in the warning tone, in the same place. **Signed out:** a `result-notice` in the success tone, in the same place (PRD FR-3; owner).

**The proxy's pages** (working default). Four pages of the online demo come from its proxy and not from Sam's screen (AD-24): the "starting fresh" page in its short form and its long form, the page shown when the dashboards are busy, and the gate page before the release. They are not components. Each is built from what this document already has:

- A plain static page: one column, as wide as `sign-in`'s, centered on `canvas`.
- At its top, the mark and the wordmark as the header draws them: the light mark in light mode and the dark mark in dark mode.
- Then one heading in `display` and one or two sentences in `body`. `EXPERIENCE.md` gives the words of the three pages a visitor sees.
- A page that needs a field or a button, as the gate page may, takes the field of `sign-in` and a large `button-primary`.
- The colors and the type are these tokens' values, and the page follows the device's light or dark setting. Nothing loads from another site.
- The generator does not cover these pages, and the instance may not be answering when one shows. So the proxy holds its own copies of the mark files and the font files, and whoever builds the pages copies the token values by hand.

## Do's and Don'ts

| Do | Don't |
| --- | --- |
| Give every state color its word | Let a color, a bar, an icon or the changed-figure highlight carry a state alone |
| Show a failure with the warning pair and a plain sentence | Add a red, or borrow orange-red, for a failure |
| Take every color from a token and check each state in both modes | Hard-code a hex value, load anything from a network, or use `brand-navy`, `brand-teal` or `brand-offwhite` in the interface |
| Keep the decision list above the KPIs, and the KPIs as plain cells | Put a chart, gauge or trend mark on Sam's screen |
| Keep the guide strip the same height from step to step: only step 1's "Next" line and the line shown when nothing is open take two lines | Let any other "Next" line wrap, or add a row above the decision list without checking the height budget |
| Keep a banner to one line at 1024 | Word a banner so that it takes two lines |
| Set a sentence in one weight, and a figure that stands out as its own field before it | Bold a figure inside a sentence, or underline anything that is not a link |
| Mark a figure that has changed since the list was last fresh in the neutral tone | Give it the warning pair or a triangle, which mean a mismatch or a failure |
| Draw one layout, for 1024 and wider, and let a narrower page wrap | Add a second layout for a narrower window, or hide anything in one |
| Use the mark and the typeset wordmark in the header and in `sign-in` | Show the full logo or the tagline on the screen, or set "Docket" in any orange-red but `brand-orange` |

## Open items

### For the owner to supply

1. **The mark as a vector file,** if the owner has one. Nothing waits on it. The mark alone on a transparent ground is no longer needed from the owner: its light and dark versions were derived from the web files on 2026-11-29, and the header and `sign-in` use them. A vector file would be sharper at large sizes.
2. **The logo's official color values,** if the owner has them. The values measured from the logo files stand until then. Of the four, only `brand-orange` is a color on the screen. `imports/logo.md` gives the light ground as about `#F8F8F8`; the files sample `#F9F9F9`, which `brand-offwhite` holds.

### Gaps

1. **Not drawn in a key-screen mockup,** so specified in words only. This is the full list:
   - the header of a local install, and a header that wraps to a second row;
   - the banner in the warning tone for changes that are stopped, the banner for an address that no longer leads anywhere, and a first view with a banner above it;
   - the failure notice with "Try again", in any of its places, and a `progress-line` for a wait that no button started;
   - in `guide-strip`, the "Next" lines that name another item at step 1, the line shown when nothing is open, and the finish state in its other wordings;
   - the "Next step" marker on a `job-row`;
   - a decision, a job and a warning marked "Failed", and a failed decision opened;
   - an opened decision, "To do and watch" and Settings with changes stopped;
   - the decision list with no decision left, and the refusal message above `decision-count` after a refused Approve; the message itself is drawn alone in the strip, in the place a job's row had ([To do](mockups/key-todo-settings.html), section 5c);
   - a decision due today, opened, and the rows behind a decision's main number, with the two counts beside a share and the week-by-week table;
   - the pack-first list and "Chase overdue shipments" opened, the pack-first list with no lot, the result of a job that has left the strip with its Confirm, and a live storm warning;
   - the grid of seven KPI tiles, a tile that is loading, a definition open in a tile, and the humidity tile with a reading 3 hours old or older or with no live reading;
   - in a `task-check`: "Differs from the README"; the line for other data; a call of task check 2 that is running, finds no lot or fails; the line shown while the weather source has not answered; the line shown when the install recorded no weather source ("The live weather feed is switched off.") [AMENDED 2026-12-16, lead (DW-768): the shipped texts of Stories 30.7, 30.8, 30.10 and 30.14]; and the line about the dashboard's account, there and under the "Dashboards" entry;
   - `pack-list`, the empty decision log, and the entries of an action that could not be put back and of a call through the MCP server;
   - Settings while a change is in progress, and `health-view` with no attempt yet or with no errors;
   - `sign-in` on a local install, and the sign-in's messages;
   - a `button-primary` that is unavailable;
   - the line shown under 1024;
   - hover and focus; a laptop width.
2. **Where the tablet is used.** The sources do not say in what light Sam uses the tablet or how Sam holds it. The contrast floor is the only guard for the light. The layout is for a tablet on its side; held the other way, the page wraps.
3. **The proxy's pages on the online demo** have a working default only, at the end of [Marks, controls and sign-in](#marks-controls-and-sign-in). No mockup draws them, and no one has ruled on their look.

### For the architecture

1. **Generated tokens.** Settled by AD-18: a generator makes the tokens from this front matter before every build and fails the build on drift, and its output is never committed. It reads the four token groups only, as the top of this document says, so the value forms it has to accept are theirs: six- and eight-digit hex, px and em.
2. **Sizes that follow the browser's text size.** Settled by the spine's conventions for the screen: sizes are built in rem. AD-22 has text at 200% checked by hand on one view, at the rehearsal.
3. **Serving the fonts, the marks and the icons.** Settled by AD-18 and AD-16: the fonts, with their license texts, and the icons are bundled with the screen, nothing loads from another site, and the instance serves the screen's files. No AD names the preload of Montserrat Bold, which stays this document's rule under [The logo](#the-logo).
4. **`favicon.ico`.** No AD takes this up, so the rebuild from the two favicon PNG files stays a task for whoever builds the screen's shell: two of the file's frames carry faulty mask data. AD-22 settles where it is checked: in Chromium by program, and in Safari and Firefox by hand at the rehearsal.
5. **A web app manifest.** Settled by AD-18: there is none.

### Changes this document asks of the PRD

This document asks no change of the PRD: the PRD holds what it relies on, which is one row for a decision in FR-3 and, in §5, the two color modes, the text sizes and the touch-target exception for a link inside a sentence.
