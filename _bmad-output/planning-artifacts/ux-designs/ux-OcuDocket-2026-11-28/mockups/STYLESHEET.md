# ocudocket.css: guide for the mock renderers

## READ THIS FIRST: this stylesheet is of 2026-11-29, and parts of it must not be built

`ocudocket.css` and this guide are of 2026-11-29. [`../DESIGN.md`](../DESIGN.md) and [`../EXPERIENCE.md`](../EXPERIENCE.md) are newer, and they win over both. The four key-screen mockups were drawn again on 2026-11-30 from the two documents, and each carries a short `<style>` block of the rules this stylesheet lacks. No rule was deleted from the stylesheet, and the snippets below were not rewritten. So both still hold things that have gone.

**Do not build what this table lists, and do not copy it from a snippet in this guide.**

| Gone | Classes and snippets that still carry it |
| --- | --- |
| The color mode control | `.theme-control`, `.theme-control__button`, `.theme-control__menu`, `.theme-control__choice`. The screen follows the device. `data-theme` stays only as the mockups' way to draw a light and a dark frame on one page |
| The date link in the header, and the view that changes the date | `.date-switch`, `.date-switch__link`, `.date-switch__block`, `.date-switch__buttons`, `.date-switch__date`, `.date-switch__dates`, `.date-switch__description` |
| Undo, and the "undone" entry | `.log-entry__action`, `.log-entry.is-undone`, the third column of `.log-entry`, Undo as a `.button-secondary.is-action`, the "Not undone" notice |
| The "Your choice" pill | It has no class of its own: the neutral `.status-pill` that reads "Your choice" in the `log-entry` snippet |
| Checkboxes and selection in a job | `.figure-rows__check`, `.figure-rows__checkbox`, `.is-selectable`, `.is-selected` on a row of `.figure-rows__table`, `.job-row__selection`, `.job-row__hint` |
| Paging controls | `.figure-rows__more` ("Show 25 more", "Show all"), `.decision-log__more` ("Show older entries") |
| The pinned line of the guide | `.guide-strip.is-pinned`, `.guide-strip__step-count` |
| "More to try" in the guide's finish | `.guide-strip__more`, `.guide-strip__more-label`, `.guide-strip__more-items`, `.guide-strip__look-for` |
| The busy banner | `.banner.is-busy` |
| The upright layout, under 1024 | `.is-upright`, `.frame-768`, `.frame-768x1024`, every rule under `:is(.is-upright, .frame-768, .frame-768x1024)` and under `@media (max-width:1023px)`, and the `data-label` attributes those rules read |
| The assistant link | `.assistant-link` |
| The countdown, the warning before a reset, and the reset offer | `.demo-reset-info.is-soon`, `.demo-reset-info.is-offer`, `.demo-reset-info.is-refused`, `.demo-reset-info__reason` |
| The dotted underline under the words a note affects, and a bold figure inside a sentence | `.affects`; `<b>` inside a sentence in the snippets |
| The "Next step" marker before a button or a link | `.next-step`. The marker stands only before the title of a row on the home view, as a `.status-pill.is-guide` |
| A `button-secondary` that cannot be used | `.button-secondary:disabled`, `.button-secondary.is-disabled` |
| "Updating…" in a KPI tile | The `.kpi-tile__note` that reads "Updating…" in the snippet |
| "At the last reset" as the second answer of a task check, and a task check with the guide hidden | The `task-check` snippet's column heading and sentences; "Checks" as the words of `.task-ways__label` |
| The large-amount step for a change in Settings, and the step as a fixed box that paints its own scrim | `.large-amount-step` is now a native dialog over a backdrop, and it opens from Approve and Confirm only |
| One row for each data feed in the health view, and the "stale" pill there | The `health-view` snippet's rows and its pill. The view has one block, for the weather feed, and holds counts only |

Wording and dates in the snippets are of 2026-11-29 as well: take every word, date form and figure from `EXPERIENCE.md`.

`ocudocket.css` implements [`../DESIGN.md`](../DESIGN.md). Where the two differ, `DESIGN.md` wins: report the difference, do not patch it in a mock. The words in the snippets are samples; take the wording from [`../EXPERIENCE.md`](../EXPERIENCE.md).

Rules for a mock: no JavaScript, no external resources, no `<style>` block and no `style` attribute for anything the design decides. If a component or a state is missing here, ask for it in the stylesheet.

## Page skeleton

A mock sits in `mockups/`, next to the stylesheet.

```html
<!doctype html>
<html lang="en" data-theme="light">
<head>
<meta charset="utf-8">
<title>OcuDocket mock: the first view</title>
<link rel="stylesheet" href="ocudocket.css">
</head>
<body class="mock-page">
<!-- the icon sprite goes here, once (see Icons) -->
<h2 class="mock-heading">1. The first view</h2>
<p class="mock-caption">Sam's screen with the guide on, step 1 current.</p>
<div class="frame-1024x768"><div class="od-screen">
  <!-- app-header, banner, guide-strip, main-column -->
</div></div>
</body>
</html>
```

| Need | Do |
| --- | --- |
| Sam's screen | Everything of the design goes inside one `.od-screen` (canvas, ink, type, tabular numerals). Order: `app-header`, `banner`, `guide-strip`, `<main class="main-column">` |
| Light page | Keep `data-theme="light"` on `<html>`. Without it the tokens follow the viewer's device |
| Dark mode | `data-theme="dark"` on the `.od-screen` or on its frame |
| Upright layout (under 1024) | Put the screen in `.frame-768` or `.frame-768x1024`: they switch it on. `.is-upright` on any other wrapper does the same. Same markup as the wide layout; cells that lose their column heading take it from `data-label` |
| The fold | `.frame-1024x768` and `.frame-768x1024` are exact and clip. `.frame-1024` and `.frame-768` are as tall as their content. A `.frame-1024…` keeps the wide layout in a narrow window |
| Pinned line, large-amount step | Place them inside the frame; the frame contains them |
| A state that needs a pointer or a key | `.is-hover`, `.is-focus` on the control |
| Motion | None by default. `.is-animated` on a `.progress-line` or on an `.is-changed` figure runs it |

Heights to expect, measured in Chrome with the bundled faces at 1024 wide (the folded strip at 768). If a mock differs, its markup differs from this guide.

| Part | Height |
| --- | --- |
| `app-header` | 64 |
| `guide-strip` at step 1; at steps 2 to 8; finished | 271; 245; 291 |
| `guide-strip` under 1024: at step 1; at steps 2 to 8 | 207; 181 |
| Pinned line | 48 |
| `deadline-group`; the line under an empty "Today" | 48; 59 |
| `decision-row`; with the "Next step" marker and a title on two lines | 93; 121 |
| First decision ends at, guide on, step 1: full plan; must-ship | 561; 696 |

Naming: a component is `.name`, a part is `.name__part`, a state is a second class `.is-…`. Type utilities: `.t-wordmark`, `.t-display-lg`, `.t-display`, `.t-figure-lg`, `.t-figure`, `.t-title`, `.t-body-strong`, `.t-body`, `.t-label`, `.t-code`. Helpers: `.label` (a label: 16 px, muted, on its own line), `.muted`, `.link` (a link inside a sentence), `.affects` (the words an assumption note affects), `.container`, `.section-title`, `.view-title`, `.view-line`, `.empty-state`, `.readout`, `.next-step`, `.sr-only`. Figures inside a sentence are `<b>`.

## Icons

Lucide, inlined once as a sprite right after `<body>`, then used by name. A component sizes its own icons; `.icon-sm`, `.icon-md`, `.icon-lg` (18, 20, 24) are there for other places.

```html
<svg class="icon-sprite" aria-hidden="true">
<symbol id="i-chevron-right" viewBox="0 0 24 24"><path d="m9 18 6-6-6-6"/></symbol>
<symbol id="i-chevron-left" viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></symbol>
<symbol id="i-clock" viewBox="0 0 24 24"><circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/></symbol>
<symbol id="i-check" viewBox="0 0 24 24"><path d="M20 6 9 17l-5-5"/></symbol>
<symbol id="i-triangle-alert" viewBox="0 0 24 24"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3"/><path d="M12 9v4"/><path d="M12 17h.01"/></symbol>
<symbol id="i-loader-circle" viewBox="0 0 24 24"><path d="M21 12a9 9 0 1 1-6.219-8.56"/></symbol>
<symbol id="i-info" viewBox="0 0 24 24"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></symbol>
<symbol id="i-external-link" viewBox="0 0 24 24"><path d="M15 3h6v6"/><path d="M10 14 21 3"/><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/></symbol>
<symbol id="i-monitor" viewBox="0 0 24 24"><rect width="20" height="14" x="2" y="3" rx="2"/><path d="M8 21h8"/><path d="M12 17v4"/></symbol>
<symbol id="i-sun" viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/></symbol>
<symbol id="i-moon" viewBox="0 0 24 24"><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/></symbol>
</svg>
```

Use: `<svg class="icon"><use href="#i-check"/></svg>`. Clock: "Today". Check: done, chosen, matches. Triangle: every warning, failure and refusal. Loader: the spinner. Info: a neutral banner. Monitor, sun, moon: System, Light, Dark.

## Marks and controls

```html
<!-- status-pill: neutral by default -->
<span class="status-pill">Job</span>
<span class="status-pill is-recommended">Recommended option</span>
<span class="status-pill is-success"><svg class="icon"><use href="#i-check"/></svg>Done</span>
<span class="status-pill is-warning"><svg class="icon"><use href="#i-triangle-alert"/></svg>Warning</span>
<span class="status-pill is-guide">Next step</span>

<!-- button-primary: .is-large (Approve, the large-amount step), disabled or .is-disabled, .is-hover -->
<button type="button" class="button-primary">Open it</button>
<button type="button" class="button-primary is-large">Approve</button>
<button type="button" class="button-primary" disabled>Reset the demo</button>

<!-- button-secondary: neutral by default; .is-action for Confirm and Undo; .is-large; disabled -->
<button type="button" class="button-secondary">Hide guide</button>
<button type="button" class="button-secondary is-action">Confirm</button>
<button type="button" class="button-secondary is-action" disabled>Confirm</button>

<!-- figure-link stands alone (44 high); .link sits inside a sentence -->
<a class="figure-link" href="#">See the lines</a>
<p>Done. <a class="link" href="#">See it in the decision log</a></p>
```

The "Next step" marker is `<span class="status-pill is-guide">Next step</span>`, one at a time, written at the start of its target:

| Target | Where the marker goes |
| --- | --- |
| A decision in the list | First thing inside `.decision-row__title` |
| An option | First thing inside `.option-block__head`, before the label pill |
| Approve | First child of `.option-block__actions`, above the button |
| A way into a task or a view | First thing inside the name `<span>` of the `.task-way` or `.view-entry` |
| A button in a view, a link in a notice | `<span class="next-step"><span class="status-pill is-guide">Next step</span><button …>…</button></span>` |

## Header

```html
<header class="app-header">
  <a class="app-header__skip" href="#main">Skip to the decision list</a>
  <a class="app-header__home" href="#" aria-label="OcuDocket, home">
    <img class="app-header__mark app-header__mark--light" src="../../../../../logo/web/OcuDocket-Mark-light.png" alt="" width="56" height="36"><img class="app-header__mark app-header__mark--dark" src="../../../../../logo/web/OcuDocket-Mark-dark.png" alt="" width="55" height="36">
    <span class="app-header__wordmark">Ocu<span class="app-header__docket">Docket</span></span>
  </a>
  <span class="app-header__divider"></span>
  <a class="readout" href="#"><span class="readout__label">Data as of<span class="date-switch__link">Change date</span></span><span class="readout__value">Friday, December 11, 2026</span></a>
  <span class="app-header__spacer"></span>
  <button type="button" class="app-header__switch" role="switch" aria-checked="true"><span>Guide</span><span class="app-header__switch-track"><span class="app-header__switch-knob"></span></span><span class="app-header__switch-state">On</span></button>
  <span class="app-header__divider"></span>
  <div class="readout demo-reset-info"><span class="readout__label">Next reset 10:30 AM</span><span class="readout__value">in 12 min</span></div>
  <div class="theme-control">
    <button type="button" class="theme-control__button" aria-label="Color mode"><svg class="icon"><use href="#i-monitor"/></svg></button>
  </div>
</header>
```

- The mark is two files, the eye alone on a transparent ground: `OcuDocket-Mark-light.png` for light mode and `OcuDocket-Mark-dark.png` for dark mode, 36 px high. Both are in the markup with empty `alt`, and the stylesheet shows the one for the mode in force. The wordmark is typeset: "Ocu" in `ink`, "Docket" in `brand-orange`, with no space between them.
- `app-header`: `.is-tight` closes the gaps to 16. The skip link shows with `.is-focus`.
- Guide switch off: `.app-header__switch.is-off`, `aria-checked="false"`, state word "Off".
- `date-switch` in the header is the `.date-switch__link` on the label line; the whole readout is the link. Before build step 2b: a `<div class="readout">` with no "Change".
- `demo-reset-info`, 2 minutes or less to go: `.demo-reset-info.is-soon`, with `<svg class="icon"><use href="#i-triangle-alert"/></svg>` first inside `.readout__value`. A local install has neither it nor the divider before it.

```html
<!-- theme-control, menu open. The button's icon shows the choice in force. -->
<div class="theme-control is-open">
  <button type="button" class="theme-control__button" aria-label="Color mode" aria-expanded="true"><svg class="icon"><use href="#i-monitor"/></svg></button>
  <div class="theme-control__menu" role="menu">
    <button type="button" class="theme-control__choice is-chosen" role="menuitemradio" aria-checked="true"><svg class="icon"><use href="#i-check"/></svg>System</button>
    <button type="button" class="theme-control__choice" role="menuitemradio" aria-checked="false">Light</button>
    <button type="button" class="theme-control__choice" role="menuitemradio" aria-checked="false">Dark</button>
  </div>
</div>
```

```html
<!-- banner: neutral; .is-busy (the loader icon, no button); .is-warning (a lead in warning-ink). "Close" only where it can be closed. -->
<div class="banner" role="status">
  <svg class="icon"><use href="#i-info"/></svg>
  <p class="banner__text">The online demo was reset at 10:30 AM. Decisions made before that were cleared, and the decision log is empty.</p>
  <button type="button" class="button-secondary">Close</button>
</div>
<div class="banner is-busy" role="status">
  <svg class="icon"><use href="#i-loader-circle"/></svg>
  <p class="banner__text">A reset is in progress. The screen will be ready again within a minute.</p>
</div>
<div class="banner is-warning" role="status">
  <svg class="icon"><use href="#i-triangle-alert"/></svg>
  <p class="banner__text"><span class="banner__lead">OcuDocket cannot be reached.</span> The figures on this screen are from 9:42 AM. The screen checks again every few seconds.</p>
</div>
```

## Guide strip

```html
<section class="guide-strip" aria-label="Guide">
  <p class="guide-strip__intro">You are Sam, a warehouse manager, on the morning of Friday, December 11, 2026. These are the decisions your data needs from you.</p>
  <div class="guide-strip__row">
    <span class="guide-strip__tag">Guide</span>
    <span class="guide-strip__time">About 5 minutes</span>
    <span class="guide-strip__step-count">Step 4 of 8</span>
    <p class="guide-strip__next"><span class="guide-strip__next-label">Next:</span><span class="guide-strip__next-words">Open the decision log.</span></p>
    <button type="button" class="button-primary">Open it</button>
    <span class="guide-strip__spacer"></span>
    <button type="button" class="button-secondary">Hide guide</button>
  </div>
  <div class="guide-strip__part">
    <div class="guide-strip__part-label">Try a decision · about 2 minutes</div>
    <ol class="guide-strip__steps">
      <li class="guide-step is-done"><span class="guide-step__disc"><svg class="icon"><use href="#i-check"/></svg></span><span>Open the largest decision</span></li>
      <li class="guide-step is-done"><span class="guide-step__disc"><svg class="icon"><use href="#i-check"/></svg></span><span>Read the recommended option</span></li>
      <li class="guide-step is-done"><span class="guide-step__disc"><svg class="icon"><use href="#i-check"/></svg></span><span>Approve it</span></li>
      <li class="guide-step is-current"><span class="guide-step__disc">4</span><a class="guide-step__link" href="#">Open the decision log</a></li>
    </ol>
  </div>
  <div class="guide-strip__part">
    <div class="guide-strip__part-label">Check the four tasks · about 3 minutes</div>
    <ol class="guide-strip__steps">
      <li class="guide-step"><span class="guide-step__disc">5</span><a class="guide-step__link" href="#">Supplier on-time</a></li>
      <li class="guide-step"><span class="guide-step__disc">6</span><a class="guide-step__link" href="#">Next-expiring lot</a></li>
      <li class="guide-step"><span class="guide-step__disc">7</span><a class="guide-step__link" href="#">Storm warning</a></li>
      <li class="guide-step"><span class="guide-step__disc">8</span><a class="guide-step__link" href="#">Warehouse KPIs</a></li>
    </ol>
  </div>
</section>
```

- `guide-step`: upcoming (no class), `.is-current`, `.is-done` (a check for the number). The words of steps 1 to 3 are a `<span>`; those of steps 4 to 8 are an `<a class="guide-step__link">`.
- Steps 1 to 3 have no button in row one. Step 1's "Next" words wrap to two lines by themselves, which makes the strip 271 high; at every other step it is 245.
- `.guide-strip__step-count` is always in the markup: it shows only in the pinned line and under 1024. If the "Next" words would run past one line, leave `.guide-strip__time` out.

```html
<!-- The pinned line: directly after the app-header, when the strip is scrolled out of view. No button at steps 1 to 3. -->
<div class="guide-strip is-pinned">
  <span class="guide-strip__step-count">Step 4 of 8</span>
  <p class="guide-strip__next"><span class="guide-strip__next-label">Next:</span><span class="guide-strip__next-words">Open the decision log.</span></p>
  <button type="button" class="button-primary">Open it</button>
</div>
```

```html
<!-- The finish state. Its pinned line holds only <span class="guide-strip__step-count">Done. The summary is at the top.</span> -->
<section class="guide-strip is-finished" aria-label="Guide">
  <div class="guide-strip__row">
    <span class="guide-strip__tag">Guide</span>
    <span class="status-pill is-success"><svg class="icon"><use href="#i-check"/></svg>Done</span>
    <span class="guide-strip__spacer"></span>
    <button type="button" class="button-secondary">Run again</button>
    <button type="button" class="button-secondary">Hide guide</button>
  </div>
  <p class="guide-strip__summary">You approved “Stop buying parts that are already covered”. Value on order for covered parts went from <b>$415,894.50</b> to <b>$72,437.00</b>. The choice is in the decision log. Task checks: 4 of 4 match the README as of the last reset. Every recommendation here comes from stated rules, with no AI model.</p>
  <div class="guide-strip__more">
    <div class="guide-strip__more-label">More to try</div>
    <ul class="guide-strip__more-items">
      <li><a class="figure-link" href="#">The rows behind a figure</a><p class="guide-strip__look-for">Look for: rows that add up to the figure.</p></li>
      <li><a class="figure-link" href="#">A job in “To do and watch”</a><p class="guide-strip__look-for">Look for: what is selected before you confirm.</p></li>
      <li><a class="figure-link" href="#">Undo</a><p class="guide-strip__look-for">Look for: the figure going back.</p></li>
    </ul>
  </div>
</section>
```

## Decision list

```html
<main class="main-column" id="main">
  <div class="decision-count">
    <h1 class="decision-count__count">5 decisions</h1>
    <p class="decision-count__sentence">You decide everything. Nothing changes until you say so.</p>
  </div>
  <div class="decision-list">
    <div class="deadline-group is-today">
      <h2 class="deadline-group__name"><svg class="icon"><use href="#i-clock"/></svg>Today</h2>
      <span class="deadline-group__col">Deadline</span><span class="deadline-group__col is-money">Money at risk</span><span></span>
    </div>
    <a class="decision-row is-today" href="#">
      <span class="decision-row__title">Candy canes are short today</span>
      <span class="decision-row__deadline" data-label="Deadline">Today, Friday, December 11</span>
      <span class="decision-row__money" data-label="Money at risk">$499.90</span>
      <span class="decision-row__option"><span class="decision-row__option-label">Recommended option</span><span>Pack first the orders that earn the most per candy cane: 131 lines ship, 8 wait</span></span>
      <span class="decision-row__chevron"><svg class="icon"><use href="#i-chevron-right"/></svg></span>
    </a>
    <div class="deadline-group">
      <h2 class="deadline-group__name">This week</h2>
      <span class="deadline-group__col">Deadline</span><span class="deadline-group__col is-money">Money at risk</span><span></span>
    </div>
    <a class="decision-row" href="#">
      <span class="decision-row__title"><span class="status-pill is-guide">Next step</span>Stop buying parts that are already covered</span>
      <span class="decision-row__deadline" data-label="Deadline">Sunday, December 13</span>
      <span class="decision-row__money" data-label="Money at risk">$343,457.50</span>
      <span class="decision-row__option"><span class="decision-row__option-label">Recommended option</span><span>Cancel 172 purchase order lines</span></span>
      <span class="decision-row__chevron"><svg class="icon"><use href="#i-chevron-right"/></svg></span>
    </a>
  </div>
</main>
```

- `decision-row`: `.is-today` (the bar, the deadline in `orange-ink`), `.is-hover`, `.is-focus`.
- `deadline-group`: `.is-today` colors the clock. With nothing due it is `.is-today.is-empty`, followed by the line.

```html
<!-- "Today" with nothing due; then the count after an action, on the Monday date -->
<div class="decision-list">
  <div class="deadline-group is-today is-empty">
    <h2 class="deadline-group__name"><svg class="icon"><use href="#i-clock"/></svg>Today</h2>
    <span class="deadline-group__col">Deadline</span><span class="deadline-group__col is-money">Money at risk</span><span></span>
  </div>
  <p class="empty-state">Nothing is due today. 2 decisions are due this week.</p>
</div>
<div class="decision-count">
  <h1 class="decision-count__count"><span class="is-changed">4 decisions</span></h1>
  <span class="status-pill">Changed</span>
  <p class="decision-count__sentence">You decide everything. Nothing changes until you say so.</p>
  <div class="assumption-note"><span class="assumption-note__heading">Assumption note</span><p>This data was taken on Friday, December 11, 2026. It cannot show what arrived after that date.</p></div>
</div>
```

```html
<!-- No decision left, on the online demo: the reset offer, or where it is refused -->
<div class="decision-list">
  <div class="demo-reset-info is-offer">
    <p class="muted">No decision is left. An earlier visitor has decided everything. Reset the demo to start again.</p>
    <button type="button" class="button-primary">Reset the demo</button>
  </div>
</div>
<div class="decision-list">
  <div class="demo-reset-info is-refused">
    <p class="demo-reset-info__reason">No decision is left. Another visitor has used the demo in the last 5 minutes, so it cannot be reset yet.</p>
    <div class="readout"><span class="readout__label">You can reset it at about</span><span class="readout__value">10:22 AM</span></div>
    <p class="demo-reset-info__reason">It resets by itself at 10:30 AM.</p>
  </div>
</div>
```

## Opened decision

```html
<main class="main-column">
  <a class="back-link" href="#"><svg class="icon"><use href="#i-chevron-left"/></svg>Decision list</a>
  <h1 class="view-title">Stop buying parts that are already covered</h1>
  <div class="decision-detail">
    <section class="decision-detail__panel" aria-label="What is at risk">
      <div class="decision-detail__top">
        <div><span class="label">Money at risk</span><span class="decision-detail__money">$343,457.50</span></div>
        <div><span class="label">Deadline</span><span class="decision-detail__deadline">Sunday, December 13</span></div>
      </div>
      <div class="decision-detail__fact">
        <p><b>$415,894.50</b> is on order for 10 parts that are <span class="affects">already covered</span> through January 31, 2027.</p>
        <div class="assumption-note"><span class="assumption-note__heading">Assumption note</span><p>This rests on the demand forecast.</p></div>
      </div>
      <div class="decision-detail__fact is-link-row">
        <p><b>172 purchase order lines</b> (48,640 units, $343,457.50) can still be stopped.</p>
        <a class="figure-link" href="#">See the lines</a>
      </div>
    </section>
    <h2 class="section-title">Options</h2>
    <div class="decision-detail__options" role="radiogroup" aria-label="Options">
      <div class="option-block is-selected" role="radio" aria-checked="true" tabindex="0">
        <span class="option-block__radio"></span>
        <div class="option-block__main">
          <div class="option-block__head"><span class="status-pill is-recommended">Recommended option</span><span class="option-block__name"><span class="affects">Cancel</span> the 172 lines</span></div>
          <dl class="option-block__terms"><dt>Effect</dt><dd>Value on order for covered parts falls from <b>$415,894.50</b> to <b>$72,437.00</b>.</dd></dl>
        </div>
        <div class="assumption-note"><span class="assumption-note__heading">Assumption note</span><p>Nothing in the data says an order can be canceled, or at what cost.</p></div>
        <dl class="option-block__terms"><dt>Reason</dt><dd>These 10 parts are covered through January 31 by stock on hand and what is already on the way.</dd></dl>
        <div class="option-block__actions">
          <span class="status-pill is-guide">Next step</span>
          <button type="button" class="button-primary is-large">Approve</button>
        </div>
      </div>
      <div class="option-block" role="radio" aria-checked="false" tabindex="0">
        <span class="option-block__radio"></span>
        <div class="option-block__main">
          <div class="option-block__head"><span class="status-pill">Cautious option</span><span class="option-block__name">Defer the 172 lines until after January 31, 2027</span></div>
          <dl class="option-block__terms"><dt>Effect</dt><dd>Nothing is canceled; the orders arrive later.</dd></dl>
        </div>
      </div>
    </div>
  </div>
</main>
```

- `decision-detail.is-today`: the date in `orange-ink`, with `<svg class="icon"><use href="#i-clock"/></svg>` first inside `.decision-detail__deadline`.
- `option-block`: `.is-selected` holds `.option-block__actions`; the others have none. The note beside the head is a direct child, after `.option-block__main`. The reason is a second `.option-block__terms`, a direct child.
- Running: `.option-block__actions` holds a `.progress-line` only. Failed: a `.result-notice.is-warning`, then Approve again.
- The rows behind a figure, open: add `.is-open` to the link row and follow it with `<div class="decision-detail__rows">` holding a `.figure-rows`.

```html
<!-- Read-only, opened from its log-entry: a line under the title, no radios, no Approve, the chosen option marked -->
<div class="decision-detail">
  <p class="decision-detail__approved">Approved at 9:14 AM by Demo visitor: Cancel the 172 lines.</p>
  <div class="decision-detail__options">
    <div class="option-block is-read-only is-chosen">
      <div class="option-block__main">
        <div class="option-block__head"><span class="status-pill is-success"><svg class="icon"><use href="#i-check"/></svg>Chosen</span><span class="status-pill is-recommended">Recommended option</span><span class="option-block__name">Cancel the 172 lines</span></div>
        <dl class="option-block__terms"><dt>Effect</dt><dd>Value on order for covered parts falls from <b>$415,894.50</b> to <b>$72,437.00</b>.</dd></dl>
      </div>
    </div>
    <div class="option-block is-read-only">
      <div class="option-block__main">
        <div class="option-block__head"><span class="status-pill">Leave as is</span><span class="option-block__name">Keep everything</span></div>
        <dl class="option-block__terms"><dt>Effect</dt><dd><b>$343,457.50</b> more stock arrives for parts that are already covered.</dd></dl>
      </div>
    </div>
  </div>
</div>
```

```html
<!-- figure-rows. Cells after the first carry data-label for the upright layout; money and counts are .is-num. -->
<div class="figure-rows">
  <p class="figure-rows__as-of">Data as of Friday, December 11, 2026</p>
  <div class="figure-rows__box">
    <table class="figure-rows__table">
      <thead><tr><th>Purchase order line</th><th class="is-num">Units</th><th class="is-num">Value</th></tr></thead>
      <tbody>
        <tr class="figure-rows__total"><td>172 purchase order lines</td><td class="is-num" data-label="Units">48,640</td><td class="is-num" data-label="Value">$343,457.50</td></tr>
        <tr><td>{line}</td><td class="is-num" data-label="Units">{units}</td><td class="is-num" data-label="Value">{value}</td></tr>
        <tr><td>{line}</td><td class="is-num" data-label="Units">{units}</td><td class="is-num" data-label="Value">{value}</td></tr>
      </tbody>
    </table>
    <div class="figure-rows__more"><button type="button" class="button-secondary">Show 25 more</button><button type="button" class="button-secondary">Show all 172</button></div>
  </div>
</div>

<!-- With a selection: a checkbox cell first; .is-selected checks it. .is-bare: no container of its own (in a job-row). -->
<div class="figure-rows is-bare">
  <div class="figure-rows__box">
    <table class="figure-rows__table">
      <thead><tr><th class="figure-rows__check"></th><th>Lot</th><th class="is-num">Units</th></tr></thead>
      <tbody>
        <tr class="is-selectable is-selected"><td class="figure-rows__check"><span class="figure-rows__checkbox"><svg class="icon"><use href="#i-check"/></svg></span></td><td>{lot}</td><td class="is-num" data-label="Units">{units}</td></tr>
        <tr class="is-selectable"><td class="figure-rows__check"><span class="figure-rows__checkbox"><svg class="icon"><use href="#i-check"/></svg></span></td><td>{lot}</td><td class="is-num" data-label="Units">{units}</td></tr>
      </tbody>
    </table>
  </div>
</div>

<!-- The two figures behind a share -->
<div class="figure-rows">
  <div class="figure-rows__box">
    <div class="figure-rows__share">
      <div><span class="label">Delivered on time</span><span class="figure-rows__share-value">186</span></div>
      <div><span class="label">Delivered</span><span class="figure-rows__share-value">292</span></div>
    </div>
  </div>
</div>
```

```html
<!-- large-amount-step: the last child of the .od-screen, over the view it came from -->
<div class="large-amount-step">
  <div class="large-amount-step__panel" role="dialog" aria-modal="true" aria-label="Cancel the 172 lines">
    <span class="status-pill is-recommended">Recommended option</span>
    <span class="large-amount-step__name">Cancel the 172 lines</span>
    <span class="large-amount-step__amount">$343,457.50</span>
    <p class="large-amount-step__line">Amounts of $10,000 or more ask first.</p>
    <div class="large-amount-step__buttons">
      <button type="button" class="button-secondary is-large">Go back</button>
      <button type="button" class="button-primary is-large">Agree to cancel $343,457.50</button>
    </div>
  </div>
</div>
```

## After an action

```html
<!-- progress-line: in place of the button that started the action. .is-animated runs it. -->
<div class="progress-line" role="status">
  <svg class="icon progress-line__spinner"><use href="#i-loader-circle"/></svg>
  <span class="progress-line__words">Canceling 172 purchase order lines…</span>
  <span class="progress-line__track"><span class="progress-line__bar"></span></span>
</div>

<!-- result-notice: success by default. After an Approve it is the first thing in the main column, above the decision-count. -->
<div class="result-notice" role="status">
  <svg class="icon"><use href="#i-check"/></svg>
  <div class="result-notice__body">
    <p><span class="result-notice__lead">Done.</span> Value on order for covered parts: <b>$415,894.50</b> → <b>$72,437.00</b>. 4 decisions left. <a class="link" href="#">See it in the decision log</a></p>
  </div>
</div>

<!-- .is-warning: not done, not applied, refused, could not be loaded. A button-secondary under the sentence where there is something to try. -->
<div class="result-notice is-warning" role="status">
  <svg class="icon"><use href="#i-triangle-alert"/></svg>
  <div class="result-notice__body">
    <p><span class="result-notice__lead">Not done.</span> The 172 purchase order lines could not be canceled. Nothing was changed.</p>
    <button type="button" class="button-secondary">Try again</button>
  </div>
</div>
```

The changed-figure highlight: `.is-changed` on the figure's own inline element, then a neutral pill. It goes on a `kpi-tile` figure and on the `decision-count`, never inside a notice.

```html
<span class="kpi-tile__value"><b class="kpi-tile__figure is-changed">$72,437.00</b><span class="status-pill">Changed</span></span>
```

## To do and watch

```html
<section class="todo-strip">
  <h2 class="todo-strip__title">To do and watch</h2>
  <div class="todo-strip__rows">
    <!-- job-row, open, with not everything selected -->
    <div class="job-row is-open">
      <span class="status-pill">Job</span>
      <span class="job-row__title">Remove expired stock</span>
      <span class="job-row__figures">7 lots · {units} units · {value}</span>
      <div class="job-row__action">
        <span class="job-row__selection">7 of 8 lots selected. 1 packaging lot is left out.</span>
        <a class="figure-link" href="#">Hide the lots</a>
        <span class="job-row__confirm"><button type="button" class="button-secondary is-action">Confirm</button></span>
      </div>
      <div class="figure-rows is-bare">
        <p class="figure-rows__as-of">Data as of Friday, December 11, 2026</p>
        <div class="figure-rows__box">
          <table class="figure-rows__table">
            <thead><tr><th class="figure-rows__check"></th><th>Lot</th><th class="is-num">Units</th><th class="is-num">Value</th></tr></thead>
            <tbody>
              <tr class="is-selectable is-selected"><td class="figure-rows__check"><span class="figure-rows__checkbox"><svg class="icon"><use href="#i-check"/></svg></span></td><td>{lot}</td><td class="is-num" data-label="Units">{units}</td><td class="is-num" data-label="Value">{value}</td></tr>
              <tr class="is-selectable"><td class="figure-rows__check"><span class="figure-rows__checkbox"><svg class="icon"><use href="#i-check"/></svg></span></td><td>{packaging lot}</td><td class="is-num" data-label="Units">{units}</td><td class="is-num" data-label="Value">{value}</td></tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>
    <!-- nothing selected: a hint, and Confirm cannot be used -->
    <div class="job-row">
      <span class="status-pill">Job</span>
      <span class="job-row__title">Chase overdue shipments</span>
      <span class="job-row__figures">0 shipments</span>
      <div class="job-row__action">
        <span class="job-row__selection">0 of 18 shipments selected.</span>
        <a class="figure-link" href="#">See the shipments</a>
        <span class="job-row__confirm"><span class="job-row__hint">Select at least one.</span><button type="button" class="button-secondary is-action" disabled>Confirm</button></span>
      </div>
    </div>
    <!-- confirmed and kept: a success pill in Confirm's place -->
    <div class="job-row">
      <span class="status-pill">Job</span>
      <span class="job-row__title">Pack these lots first this week</span>
      <span class="job-row__figures">5 lots · 4,457 units</span>
      <div class="job-row__action">
        <a class="figure-link" href="#">See the lots</a>
        <span class="job-row__confirm"><span class="status-pill is-success"><svg class="icon"><use href="#i-check"/></svg>confirmed</span></span>
      </div>
    </div>
    <!-- warning-row -->
    <div class="warning-row">
      <span class="warning-row__kind"><span class="status-pill is-warning"><svg class="icon"><use href="#i-triangle-alert"/></svg>Warning</span></span>
      <span class="warning-row__title">Storm warning: humid period starts tomorrow morning</span>
      <div class="warning-row__body">
        <p><b>16,823 units</b> of Cookies and Candy worth <b>$91,446</b> are exposed</p>
        <p class="warning-row__source">Weather source, 6:00 AM</p>
      </div>
      <div class="assumption-note"><span class="assumption-note__heading">Assumption note</span><p>The forecast is for outdoor air. The data has no reading from inside the warehouse.</p></div>
    </div>
  </div>
</section>
```

- `job-row`: closed has no `.is-open` and no `.figure-rows`. Running: a `.progress-line` replaces `.job-row__action`. After it: a `.result-notice` in the same place; a failed one is followed by `.job-row__action` again.
- `warning-row`: a second pill ("recorded", "stale") goes under the first, inside `.warning-row__kind`.
- Empty strip: `<p class="empty-state">Nothing to do or watch right now.</p>` inside `.todo-strip__rows`.

## KPIs, tasks and entries

```html
<h2 class="section-title">Warehouse KPIs</h2>
<div class="kpi-grid">
  <div class="kpi-tile">
    <span class="kpi-tile__name">Stock expiring within 3 weeks</span>
    <span class="kpi-tile__value"><b class="kpi-tile__figure">52.6%</b> of stock on hand</span>
    <span class="kpi-tile__note">Minimum days: 21</span>
    <a class="kpi-tile__link" href="#">Definition</a>
  </div>
  <div class="kpi-tile">
    <span class="kpi-tile__name">Value on order for covered parts</span>
    <span class="kpi-tile__value"><b class="kpi-tile__figure is-changed">$72,437.00</b><span class="status-pill">Changed</span></span>
    <a class="kpi-tile__link" href="#">Definition</a>
  </div>
  <div class="kpi-tile">
    <span class="kpi-tile__name">Late sales orders</span>
    <span class="kpi-tile__value"><b class="kpi-tile__figure">94</b></span>
    <span class="kpi-tile__note">Updating…</span>
    <a class="kpi-tile__link" href="#">Hide the definition</a>
    <div class="kpi-definition">
      <p class="kpi-definition__name">Late sales orders</p>
      <dl class="kpi-definition__terms"><dt>What is counted</dt><dd>{text}</dd><dt>Against which date</dt><dd>{text}</dd><dt>What is left out</dt><dd>{text}</dd></dl>
    </div>
  </div>
  <div class="kpi-tile">
    <span class="kpi-tile__name">Overdue shipments</span>
    <span class="kpi-tile__value"><b class="kpi-tile__figure">18</b></span>
    <a class="kpi-tile__link" href="#">Definition</a>
  </div>
  <div class="kpi-tile is-wide">
    <span class="kpi-tile__name">On-time share by supplier</span>
    <div class="kpi-tile__rows">
      <span>Golden Oven Bakery</span><b class="kpi-tile__figure">63.7%</b><span class="kpi-tile__count">(186 of 292)</span>
      <span>Prairie Crunch Snacks</span><b class="kpi-tile__figure">59.6%</b><span class="kpi-tile__count">(159 of 267)</span>
    </div>
    <a class="kpi-tile__link" href="#">Definition</a>
  </div>
</div>

<h2 class="task-ways__label">The four tasks</h2>
<nav class="task-ways" aria-label="The four tasks">
  <a class="task-way" href="#"><span><span class="status-pill is-guide">Next step</span>Supplier on-time</span><svg class="icon"><use href="#i-chevron-right"/></svg></a>
  <a class="task-way" href="#"><span>Next-expiring lot</span><svg class="icon"><use href="#i-chevron-right"/></svg></a>
  <a class="task-way" href="#"><span>Storm warning</span><svg class="icon"><use href="#i-chevron-right"/></svg></a>
  <a class="task-way" href="#"><span>Warehouse KPIs and dashboards</span><svg class="icon"><use href="#i-chevron-right"/></svg></a>
</nav>
<nav class="view-entries" aria-label="Other views">
  <a class="view-entry" href="#"><span>Decision log</span><svg class="icon"><use href="#i-chevron-right"/></svg></a>
  <a class="view-entry" href="#"><span>Settings</span><svg class="icon"><use href="#i-chevron-right"/></svg></a>
  <a class="view-entry" href="#"><span>Data feeds</span><svg class="icon"><use href="#i-chevron-right"/></svg></a>
</nav>
<p class="assistant-link"><a class="figure-link" href="#" target="_blank">Demonstration of the MCP server: ask an AI assistant about this decision list. Opens in a new tab.<svg class="icon"><use href="#i-external-link"/></svg></a></p>
```

- `kpi-grid`: three columns, two under 1024. No cell may be empty: `.kpi-tile.is-wide` spans two columns, `.kpi-tile.is-full` the whole row. Give the last tile of a short row one of them.
- `kpi-definition` in a tile one column wide stacks each term above its text; elsewhere the term stands beside it.
- `task-way` and `view-entry`: `.is-hover`.

```html
<!-- task-check, in the view frame. Three marks: success with a check, neutral, warning with a triangle. -->
<main class="main-column">
  <a class="back-link" href="#"><svg class="icon"><use href="#i-chevron-left"/></svg>Decision list</a>
  <h1 class="view-title">Task 1: Supplier on-time</h1>
  <div class="task-check">
    <p>{one line on what the contest task asks}</p>
    <div class="task-check__table">
      <div class="task-check__head"><span>{what is checked}</span><span>README</span><span>At the last reset</span></div>
      <div class="task-check__check">
        <span class="task-check__what">Golden Oven Bakery: on-time share</span>
        <span class="task-check__answer" data-label="README">63.7%</span>
        <span class="task-check__answer" data-label="At the last reset">63.7%</span>
        <div class="task-check__mark"><span class="status-pill is-success"><svg class="icon"><use href="#i-check"/></svg>Matches the README</span><p>Nothing has changed it since the last reset.</p></div>
      </div>
      <div class="task-check__check">
        <span class="task-check__what">{what is checked}</span>
        <span class="task-check__answer" data-label="README">{figure}</span>
        <span class="task-check__answer" data-label="At the last reset">{figure}</span>
        <div class="task-check__mark"><span class="status-pill">Changed since the last reset</span><p>Now: <b>{figure}</b>, changed at {time} by “{action}”.</p></div>
      </div>
      <div class="task-check__check">
        <span class="task-check__what">{what is checked}</span>
        <span class="task-check__answer" data-label="README">{figure}</span>
        <span class="task-check__answer" data-label="At the last reset">{figure}</span>
        <div class="task-check__mark"><span class="status-pill is-warning"><svg class="icon"><use href="#i-triangle-alert"/></svg>Differs from the README</span><p>The figure at the last reset is not the README's.</p></div>
      </div>
    </div>
    <!-- on other data, in place of all marks, above the table -->
    <p class="task-check__other-data">The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared.</p>
    <!-- task 2: the example, its address, the full response -->
    <p><span class="next-step"><span class="status-pill is-guide">Next step</span><button type="button" class="button-primary">Run the example</button></span></p>
    <div class="task-check__raw-row"><pre class="task-check__raw">{the address of the example call}</pre><button type="button" class="button-secondary">{copy}</button></div>
    <pre class="task-check__raw">{ "the full response": "as the API sent it" }</pre>
    <!-- task 4: the dashboard link, with the account's name on a local install -->
    <p class="task-check__dashboard"><a class="link" href="#">Open the dashboard “{name}”</a><span class="task-check__account">It may ask you to sign in. Use the account {name}.</span></p>
  </div>
</main>
```

## Log, settings and health

```html
<main class="main-column">
  <a class="back-link" href="#"><svg class="icon"><use href="#i-chevron-left"/></svg>Decision list</a>
  <h1 class="view-title">Decision log</h1>
  <p class="view-line muted">Times are in your time zone ({zone}).</p>
  <div class="decision-log">
    <!-- the most recent action, the reader's own: "Your choice" and Undo -->
    <div class="log-entry">
      <div class="log-entry__when"><span class="log-entry__time">9:14 AM</span><span class="log-entry__as-of">Data as of Friday, December 11, 2026</span></div>
      <div class="log-entry__body">
        <p class="log-entry__what"><span class="status-pill is-success"><svg class="icon"><use href="#i-check"/></svg>Done</span><span class="status-pill">Your choice</span><span class="log-entry__title">Stop buying parts that are already covered</span></p>
        <p>Cancel the 172 lines</p>
        <p class="log-entry__effect">Value on order for covered parts: $415,894.50 → $72,437.00. Demo visitor, on Sam's screen.</p>
        <p class="log-entry__links"><a class="link" href="#">See the decision</a></p>
      </div>
      <div class="log-entry__action"><button type="button" class="button-secondary is-action">Undo</button></div>
    </div>
    <!-- undone: the text turns muted, the pill says so -->
    <div class="log-entry is-undone">
      <div class="log-entry__when"><span class="log-entry__time">9:02 AM</span><span class="log-entry__as-of">Data as of Friday, December 11, 2026</span></div>
      <div class="log-entry__body">
        <p class="log-entry__what"><span class="status-pill">undone</span><span class="log-entry__title">{decision or job}</span></p>
        <p>{option chosen}</p>
        <p class="log-entry__effect">{effect as stated at the time}. Demo visitor, on Sam's screen.</p>
      </div>
    </div>
    <!-- a failed action; here with the result of a failed Undo under the entry's lines -->
    <div class="log-entry">
      <div class="log-entry__when"><span class="log-entry__time">8:57 AM</span><span class="log-entry__as-of">Data as of Friday, December 11, 2026</span></div>
      <div class="log-entry__body">
        <p class="log-entry__what"><span class="status-pill is-warning"><svg class="icon"><use href="#i-triangle-alert"/></svg>Not done</span><span class="log-entry__title">{decision or job}</span></p>
        <p>{option chosen}</p>
        <p class="log-entry__effect">The action failed. Nothing was changed. Channel: MCP server.</p>
      </div>
      <div class="result-notice is-warning" role="status">
        <svg class="icon"><use href="#i-triangle-alert"/></svg>
        <div class="result-notice__body"><p><span class="result-notice__lead">Not undone.</span> Nothing was changed. You can undo it again.</p></div>
      </div>
    </div>
    <div class="decision-log__more"><button type="button" class="button-secondary">Show older entries</button></div>
  </div>
</main>
```

- Undo in progress: a `.progress-line` as the entry's last child, and no Undo button. Undone: a `.result-notice` in the same place.
- Empty log: `<p class="empty-state">…</p>` inside `.decision-log`.
- An open pack list is the entry's last child:

```html
<div class="pack-list">
  <div class="pack-list__group"><span class="pack-list__name">Ship</span><span class="pack-list__figures">131 lines · {revenue}</span></div>
  <table class="figure-rows__table">
    <tbody>
      <tr><td>{sales order line}</td><td class="is-num" data-label="Revenue">{revenue}</td></tr>
      <tr><td>{sales order line}</td><td class="is-num" data-label="Revenue">{revenue}</td></tr>
    </tbody>
  </table>
  <div class="pack-list__group"><span class="pack-list__name">Wait</span><span class="pack-list__figures">8 lines · {revenue}</span></div>
  <table class="figure-rows__table">
    <tbody>
      <tr><td>{sales order line}</td><td class="is-num" data-label="Revenue">{revenue}</td></tr>
    </tbody>
  </table>
  <p class="pack-list__note">This is a plan. Stock on hand does not change.</p>
</div>
```

```html
<!-- settings-panel: a setting that cannot be changed, then the minimum-days choice -->
<div class="settings-panel">
  <div class="settings-panel__row">
    <div><p class="settings-panel__name">{setting}</p><p class="settings-panel__affects">{the figures it affects}</p></div>
    <div><p class="settings-panel__value">$10,000</p><p class="settings-panel__origin">Set at install</p></div>
  </div>
  <div class="settings-panel__row">
    <div><p class="settings-panel__name">Minimum days</p><p class="settings-panel__affects">{the figures it affects}</p></div>
    <div><p class="settings-panel__value">21 days</p></div>
    <div class="settings-panel__control">
      <div class="settings-panel__segments" role="radiogroup" aria-label="Minimum days">
        <button type="button" class="settings-panel__segment" role="radio" aria-checked="false">21</button>
        <button type="button" class="settings-panel__segment is-chosen" role="radio" aria-checked="true"><svg class="icon"><use href="#i-check"/></svg>14</button>
        <button type="button" class="settings-panel__segment" role="radio" aria-checked="false">7</button>
        <button type="button" class="settings-panel__segment" role="radio" aria-checked="false">0</button>
      </div>
      <div class="settings-panel__effects">
        <div class="settings-panel__effect"><span class="label">Saves</span>{amount}<span class="label">Shelf life left for stores</span>{shelf life}</div>
        <div class="settings-panel__effect"><span class="label">Saves</span>{amount}<span class="label">Shelf life left for stores</span>{shelf life}</div>
        <div class="settings-panel__effect"><span class="label">Saves</span>{amount}<span class="label">Shelf life left for stores</span>{shelf life}</div>
        <div class="settings-panel__effect"><span class="label">Saves</span>{amount}<span class="label">Shelf life left for stores</span>pack until expiry</div>
      </div>
      <button type="button" class="button-primary">Change to 14 days</button>
    </div>
  </div>
</div>
```

Changing: a `.progress-line` in place of the button, inside `.settings-panel__control`. Then a `.result-notice` there.

```html
<!-- health-view: one row per feed; each reading a label over a value -->
<div class="health-view">
  <div class="health-view__feed">
    <p class="health-view__name">{weather feed}<span class="status-pill is-warning"><svg class="icon"><use href="#i-triangle-alert"/></svg>stale</span></p>
    <div class="health-view__readings">
      <div><span class="label">Last good reading</span>{time}, {n} hours ago</div>
      <div><span class="label">No answer</span>2</div>
      <div><span class="label">Answer that could not be read</span>1</div>
    </div>
  </div>
  <div class="health-view__feed">
    <p class="health-view__name">{data load}</p>
    <div class="health-view__readings">
      <div><span class="label">Last good load</span>{time}</div>
      <div><span class="label">Errors in the last 24 hours</span>0</div>
    </div>
  </div>
</div>
```

```html
<!-- date-switch, the view -->
<main class="main-column">
  <a class="back-link" href="#"><svg class="icon"><use href="#i-chevron-left"/></svg>Decision list</a>
  <h1 class="view-title">Change the date</h1>
  <div class="date-switch">
    <div class="date-switch__dates">
      <div class="date-switch__block"><span class="date-switch__date">Friday, December 11, 2026</span><span class="date-switch__description">the date of the data</span><span class="status-pill">In use</span></div>
      <div class="date-switch__block"><span class="date-switch__date">Monday, December 14, 2026</span><span class="date-switch__description">the Monday after</span></div>
    </div>
    <div class="result-notice is-warning">
      <svg class="icon"><use href="#i-triangle-alert"/></svg>
      <div class="result-notice__body"><p>Switching to Monday, December 14, 2026 starts over. It clears every change made to the data, every decision made, and the decision log. This cannot be undone.</p></div>
    </div>
    <div class="date-switch__buttons">
      <button type="button" class="button-secondary is-large">Go back</button>
      <button type="button" class="button-primary is-large">Clear everything and switch to Monday, December 14, 2026</button>
    </div>
  </div>
</main>
```

## Sign-in

No header and no guide. The `.sign-in` is the only child of the `.od-screen`.

```html
<main class="sign-in">
  <form class="sign-in__panel">
    <div class="sign-in__lockup">
      <img class="app-header__mark app-header__mark--light" src="../../../../../logo/web/OcuDocket-Mark-light.png" alt="" width="56" height="36"><img class="app-header__mark app-header__mark--dark" src="../../../../../logo/web/OcuDocket-Mark-dark.png" alt="" width="55" height="36">
      <span class="app-header__wordmark">Ocu<span class="app-header__docket">Docket</span></span>
    </div>
    <h1 class="sign-in__title">Sign in to OcuDocket</h1>
    <label class="sign-in__field"><span class="sign-in__label">Name</span><span class="sign-in__box"><input class="sign-in__input" type="text" value="{name}"></span></label>
    <label class="sign-in__field"><span class="sign-in__label">Password</span><span class="sign-in__box"><input class="sign-in__input" type="password" value="secret"><button type="button" class="sign-in__show">Show</button></span></label>
    <div class="result-notice is-warning" role="alert">
      <svg class="icon"><use href="#i-triangle-alert"/></svg>
      <div class="result-notice__body"><p>That name or password is not right. Check the account in the README and try again.</p></div>
    </div>
    <button type="submit" class="button-primary is-large sign-in__submit">Sign in</button>
    <p class="sign-in__hint">Use the account from the README.</p>
  </form>
</main>
```

Checking: a `.progress-line` in place of the button. A focused field: `.sign-in__box.is-focus`.
