# Reconcile: the UX documents against the architecture spine

- **Inputs:** `ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md` and `DESIGN.md` (both `status: final`, updated 2026-11-29).
- **Derived:** `architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md` (draft, 2026-11-29).
- **Date:** 2026-11-29. Read-only pass. Nothing was run on an instance.
- **What counts as a gap:** a UX rule that needs something from the server, the API, the build or the install and has no decision behind it; a contradiction; or a UX open item that the spine left open or closed differently. A screen behavior with no architectural consequence is not listed.
- **References:** "E l.322" is line 322 of `EXPERIENCE.md`; "D l.615" is line 615 of `DESIGN.md`.

## Verdict

The spine gives the UX most of what it needs: the contract and its areas, the poll on one state version, the visitor cookie, the sign-in answers, the reset that waits for an action, the one catalog, the one expected-answers file, the bundled screen and the token generator. Four things are missing or contradicted at a level that would let lanes diverge, and all four are in the must-ship state: clock times (AD-15 against the browser's time zone), the full reach of "getting ready" and how the screen learns that a decision is ready, what the status call carries, and how the screen learns which figures an action changed. There are 4 high, 10 medium and 12 low gaps.

## 1. The fifteen "For the architecture" items

| Item | What the UX needs | Where the spine provides it |
| --- | --- | --- |
| E-1 The API contract (E l.1169) | A call for each of: the figures at the last install or reset and its time; the next reset, whether this visitor may reset, and when; a settled decision read-only; the rows behind a figure; the pack list; the health view; the date change; a visitor's reset; a change to the minimum days; signing out; which build steps are present | **Provided for the calls:** AD-14 (contract first, one file per area, envelope, status lists build steps), "API areas and their owners", AD-23 (a contract story opens each step). **Missing behind two of them:** the settled decision has no stored copy (gap M-1), and the time and kind of the last reset is in no named call (gap H-3). The pack list has no named area; AD-23's step 3 contract story covers it |
| E-2 Two things known before a press (E l.1170) | That the dashboard cannot be opened; that a reset or a date change would be refused for this visitor; "Your choice" | **Provided:** AD-24 ("the API tells the screen whether one can be opened"), AD-16 (visitor cookie marks "Your choice" and feeds the five-minute rule), area `demo`. Both facts change with time alone, so see gap H-1 for how the screen keeps them current |
| E-3 How soon KPIs follow an action (E l.1171) | A new figure within FR-10's 10 seconds; "Updating…" until then | **Provided, and faster than the UX assumes:** AD-5 (a full rebuild after every change, about 0.2 s) and AD-9 (the rebuild is inside the change, before the answer). "Updating…" is now a state of well under a second (gap L-10). Which tiles an action affects is not provided (gap H-4) |
| E-4 An action in flight when a reset arrives (E l.1172) | Kept in full or dropped in full | **Provided:** AD-10 (the reset waits, the change completes, the reset removes it, the screen says so). How the answer to that press reads once the log is empty is a contract detail (gap M-4) |
| E-5 One source for each thing said twice (E l.1173) | One keyed catalog; one place for the expected answers | **Provided:** AD-15 and AD-18 (catalog classes, the screen's fixed strings generated from them), AD-21 (one file under `expected/`). Two edges: the task checks must not compare on other data (gap M-6), and the KPI definitions "in the README's words" have no single source (gap L-11) |
| E-6 No forced password change (E l.1174) | None before the sign-in, none before the dashboard's sign-in | **Missing.** AD-16 makes the sign-in OcuDocket's own call, but no line says the account is created with no change required, and the dashboard's sign-in on a local install is not decided (gap M-8). The memlog says D7 answers this item; the spine's text does not |
| E-7 A plain page for a stopped, full or unreleased demo (E l.1175) | A page the instance does not have to serve | **Provided:** AD-24 (busy page, maintenance page, password gate, pages in the repository). See gap L-9 for API paths |
| E-8 The address and response format of the next-expiring-lot call; the dashboard's name (E l.1176) | Real values for task checks 2 and 4 and the README | **Provided in part:** the path `/ocudocket/api/v1/lots/next-expiring` and the envelope (AD-14). The parameters, the fields and the dashboard's name are not given and are not under Deferred (gap L-2) |
| E-9 How many data loads the health view lists (E l.1177) | A number and names | **Missing.** AD-12 names two loads plus the recorded sample; AD-20 records feed attempts only for the weather feed. Nothing says a data load is recorded, or that the records survive a reset (gap M-7) |
| E-10 How a session ends and when its place is free (E l.1178) | A refused sign-in told apart from a wrong password; the place freed | **Provided for sign-in and sign-out:** AD-16 (own 401, a distinct answer when every unit is in use, sign-out frees the unit at once). **Missing:** the session's timeout and the gate's answer for a session that ended (gap L-1) |
| D-1 Generate tokens from the front matter, fail on drift (D l.1147) | A generator that accepts eight-digit hex, `transparent`, seconds, an easing word, `extends`, and a key naming another component | **Provided:** AD-18 (three generators, fail on drift). With outputs never committed there is nothing to drift from; what can drift is a literal in a style sheet (gap L-5) |
| D-2 Sizes in a unit that follows the browser's text size (D l.1148) | rem or em; heights as minimums | **Provided:** Consistency Conventions, "Sizes in rem". Minimum heights follow from "binds DESIGN in full" (AD-18) |
| D-3 Serve the fonts with license texts, the marks, icons and favicon; preload Montserrat Bold (D l.1149) | Files served by the instance | **Provided in general:** AD-16 (dispatch class), AD-17 (bundle in the package), AD-18 (bundled, nothing from another site). License texts, the preload and the Stack entries for the fonts and Lucide are not stated (gap L-6) |
| D-4 Rebuild `favicon.ico` (D l.1150) | A build task and a check in four browsers | **Missing** (gap L-3). Not an invariant; it needs a story, not a rule |
| D-5 Say whether a web app manifest is used (D l.1151) | Yes or no | **Closed: no**, under Deferred ("A web app manifest … build step 7"). D l.615 still says the home-screen icons "are declared with the purpose `any`", which presumes a manifest (gap L-4) |

## 2. The other rules checked

| UX rule | Verdict |
| --- | --- |
| Reads and acts only through the API; checks every 5 seconds in view and once on return (E l.69) | Provided: AD-14 (generated client only; poll the status call; refetch when the version moved). The interval stays in EXPERIENCE. What the status call carries is gap H-3 |
| Every part loads when only the instance can be reached (E l.70) | Provided: AD-18 |
| All strings in one keyed catalog (E l.71) | Provided: AD-15, AD-18, Conventions |
| Live updates never move focus or scroll (E l.597, l.796) | Provided: candidates and rows key on a stable uid (AD-6, AD-13). The rest is the screen's |
| The changed-figure highlight; "Updating…" (E l.457, l.693) | Missing: gap H-4 |
| Server actions: progress in 1 second, no second press, result in place (E l.795) | Provided: AD-9 (press record, outcome from the log entry), AD-10 (the version seen). The progress sentence must come with the option, before the press; AD-15 covers it |
| What the screen is told on a failure (E l.660) | Provided: AD-11 (put back, logged as failed), AD-14 (one error shape). Contradicted on "Approve returns": gap H-2. A put-back that itself fails: gap L-8 |
| "No answer" (E l.656, l.661) | Provided in part: gap M-5 |
| Every view has an address (E l.794) | Provided: AD-18, hash routes. See gap L-7 |
| The guide keeps its progress in the browser and nothing on the server (E l.173, l.243) | Provided: the spine has no guide area (map row 4.14). What the guide reads from the server: the entry of its own Approve (AD-9, the answer comes from the log entry), the issue of task 3 (AD-6, area `humidity`), the next reset (area `demo`), and a reset newer than the one it recorded (gap H-3) |
| The warning before a timed reset (E l.206, l.619, l.620) | The screen works it from the reset time. It needs the raw time and the server's clock: gaps H-1 and H-3 |
| Online demo against local install (E l.898 to l.911) | Provided row by row by AD-16, AD-24 and area `demo`, except: how the screen learns the two settings (gap H-3), the dashboard on a local install (gap M-8), the session that ended (gap L-1) |
| A surface from a later step is absent (E l.915) | Provided: AD-14. Granularity: gap M-10 |
| Task checks (E l.707 to l.732) | Expected answer: AD-21. Figure at the last reset: AD-12, area `baseline`. Figure now: area `kpis`. The action that changed it, and when: missing (gap H-4). Other data: gap M-6. Guide hidden: the screen's |
| The decision log (E l.533 to l.550) | Undo on the most recent action: AD-11, AD-10. Who decided and the channel: AD-9, AD-16. The settled decision as it stood: missing (gap M-1) |
| Number, date and time formats (E l.312 to l.325) | Contradicted for clock times and lengths of time: gap H-1. The rest fits AD-15 |
| Text size, color mode in the browser, reduced motion (E l.347, l.837, l.838) | Provided: rem; the rest is the screen's. See gap L-12 for the color mode before the first paint |

## 3. The "getting ready" state

### What the spine says

AD-7: a decision whose issue the product has not yet stamped as waiting is "getting ready"; the API says so on each decision; Approve is offered only when it is ready; the stamp comes once a minute. Ask 2 names four moments: after an install, a reset, a date switch or an Undo. Ask 3 asks EXPERIENCE and DESIGN for "one new state". The measurement behind it (memlog): ready between a few seconds and about 68 seconds after the trigger.

### It reaches further than the spine's asks say

| Moment | Source in the spine | In ask 2? |
| --- | --- | --- |
| After an install, a reset, a date switch, an Undo | AD-7, AD-12 | Yes |
| After a failed Approve | AD-6: the candidate returns as a new record with a new uid, so a new issue | **No.** It contradicts E l.660 ("Approve returns"), E l.191 ("Not done. Approve it again.", marker above Approve), E l.451, D l.1002 and PRD FR-10 |
| The new decision for the remainder of a cautious order | AD-6 | **No.** Touches E l.639 and PRD FR-12 |
| Any time the reconciler replaces an issue the product failed, timed out or closed | AD-7 | **No.** A decision that was ready goes back to getting ready, possibly while it is open with Approve showing |
| A decision whose figures move after another action or a change to the minimum days | Not stated. AD-6 does not say whether the candidate keeps its uid and its issue | **Open.** If it gets a new issue, UJ-1 (three Approves in a row, E l.979 to l.984) waits a minute between them |

Jobs and warnings are never getting ready (AD-19: Confirm does not use the decision call). The spine implies it and should say it, so that no lane draws the state on a `job-row`.

### How it sits with the existing rules

| Existing rule | Finding |
| --- | --- |
| "A disabled control that stands for a feature not yet built" is forbidden (E l.600, l.817) | No conflict in the letter: the rule is about unbuilt features. The UX's own pattern for "you cannot act yet, wait" is that the button gives way to a line (E l.598 for an instance that does not answer; E l.349 for a refused reset). `button-primary-disabled` is used only where the reader can fix it (E l.472, "Select at least one."). AD-7's "Approve is offered only when it is ready" matches the first pattern. A grayed Approve with no words would break E l.260 ("a state is a word") |
| Every wait longer than 1 second shows progress (PRD §5; E l.587) | The state must carry a `progress-line`. DESIGN already has the form: a wait that no button started, standing where the awaited content will be (D l.1000, used for "the issue is being raised" in task check 3, E l.728) |
| The first view rule (D l.776; E l.863) | Holds as long as the state adds no height above or inside the first row. The must-ship state has 72 px to spare (D l.843): a two-line banner already overruns it by 5 (D l.850), and after a reset the banner slot is in use anyway. So the state should not take a banner or add a line to a `decision-row`. It belongs in the opened decision, and at most as a pill inside an existing line of the row |
| The guide's route and its time targets (E l.1070 to l.1083; PRD FR-47) | The budget reaches Approve at about 1:15 after the first view. A decision that began getting ready when the list appeared is ready by about 1:08, so the clean route and the route with a reset keep their 5 and 7 minutes, **provided the screen learns "ready" within a few seconds of the stamp** (gap H-2). The same holds on a fresh local install, where the sign-in comes after the ready marker. Only a reader faster than the budget waits, by the difference. The wait is in full view in three places: a second Approve after a failure, a decision brought back by Undo, and a reader who taps straight through after a reset |
| The demo script names a decision (E l.162 to l.167) | No rule says what the guide names when "Stop buying" is getting ready and another decision is ready (after its own failed Approve or Undo). Step 3's marker "above the Approve button" (E l.151) has no place while there is no button |
| The reset flow (E l.614, l.641, l.1121) | Banner 1 says "The screen will be ready again within a minute." After it, each decision is getting ready for up to a further 68 seconds. The word "ready" then has two meanings on one screen |
| Undo brings a decision back (E l.748; PRD FR-45) | "The decision is back on the decision list." is true at once; "can be approved again" is true about a minute later |
| A press in the gap | A reader can press Approve, or agree in the large-amount step, in the seconds after the reconciler replaced the issue. The spine has no refusal for it and the UX has no state (gap M-4) |

### Every place in the UX documents it touches

**EXPERIENCE.md**

| Place | What has to change |
| --- | --- |
| "Where the mockups differ" (l.46 to l.54) | One row: the mockups do not draw the state |
| Surfaces, S11 (l.105) | "Approve" becomes "Approve, once the decision is ready" |
| The eight steps, steps 2 and 3 (l.150, l.151) | Where the marker sits and what "Next" reads while there is no Approve |
| Which decision the guide names (l.162 to l.167) | A case for a named decision that is getting ready while another is ready |
| Other states of the "Next" line (l.186 to l.198) | A new row, within about 45 characters. The row "The Approve failed" (l.191) changes: Approve is not back at once. The rows for a reset (l.194, l.197) gain the wait |
| On the shared online demo (l.206) | The 6-minute threshold was set from Part 1's budget; check it with the wait |
| The finish, "More to try: Undo" (l.232) | "Look for: the figure going back." still holds; the returned decision is getting ready |
| Voice and Tone (l.253 to l.264, l.329 to l.336) | The state's word and its sentence; a "write this, not that" pair |
| `status-pill` (l.352) | "Getting ready", if the row or the option carries a pill |
| `button-primary` (l.353) | Say that the state is not "unavailable, with the reason beside it" (or that it is) |
| `decision-row` (l.380) | A state "getting ready", or a statement that the row does not show it; its accessible name (l.834) |
| An opened decision, intro (l.394) and `decision-detail` (l.398) | Two states: "Getting ready", and "Became ready while open". Options stay readable and selectable |
| `option-block` (l.399) | What stands in the selected block in place of Approve |
| `large-amount-step` (l.426) | It cannot open while the decision is not ready; what happens if the decision stops being ready while it is open |
| `progress-line` (l.441) | A new place and wording, and the line for a wait past about 70 seconds |
| `result-notice`, "After a failure" (l.451) | "the button returns" becomes "the button returns when the decision is ready again" |
| `log-entry`, "A press of Undo" (l.550) | The returned decision is getting ready |
| The whole screen (l.598) | Which line wins when OcuDocket cannot be reached and the decision is also getting ready |
| The banner slot (l.614, l.616, l.617) | "ready again within a minute"; "The decision is open again." |
| The decision count and list (l.635 to l.639) | "Fresh" after an install or a reset; "A new decision arrives" |
| An opened decision, states (l.649 to l.665) | A row "Getting ready" between "Loading" and "Open". "Failed" (l.660): "you can approve it again" gains "in about a minute", or AD-6 changes. A row for a press refused because the decision is not ready |
| The decision log, "Undone" (l.748) | The sentence after "The decision is back on the decision list." |
| Settings, "changed" (l.762) | Only if a change to the minimum days sends decisions back to getting ready |
| Interaction Primitives, keys (l.808) | "Approve is the next" Tab stop: what is next while there is none |
| Accessibility, announcements (l.836) and "Where focus goes" (l.852, l.857) | Announce that a decision can now be approved; focus stays. "After a failure the button is the next stop" changes |
| Upright tablet layout, `option-block` (l.877) | "Approve last" |
| Online Demo and Local Install, "No decision left" (l.904) | The wait after the visitor's own reset |
| Build-Step States (l.923, l.924, l.933) | The state is part of the must-ship column; "A decision that was undone returns" |
| UJ-1 failure paths (l.990, l.991) | "Approve returns"; Undo |
| UJ-3 (l.1016) and the local total (l.1083) | A fresh install opened at once: say that the reading time covers the wait |
| UJ-4 failure path (l.1044) | Reset, then the wait |
| The judge's route (l.1075, l.1083, l.1090, l.1091) | The reserve; the route with a reset; a failed Approve |
| "Sam works on either date", step 5 (l.1122) | "Approve, Confirm and Undo work as before" |
| Open items | Record the state as the architecture's ask, with the owner's ruling "Keep the rule, show getting ready" |

**DESIGN.md**

| Place | What has to change |
| --- | --- |
| Front matter, `option-block`, `decision-row`, `progress-line`, `status-pill` | State keys, only if the state has a look of its own. Reusing `progress-line` and the neutral pill needs none |
| The first view rule (l.776) and "Measured at 1024" (l.822 to l.864) | Re-measure if the row gains a pill: the named decision's title already wraps (121 px, l.935) |
| The parts of `guide-strip` (l.926) and the "Next" line widths (l.863) | The new "Next" line must fit 393 px beside a button |
| The "Next step" marker, "On Approve" (l.937) | Where the marker sits when Approve is absent |
| `decision-row` (l.949) | The state, or that the row does not show it |
| `option-block` (l.977, l.979) | "The selected block ends with a large `button-primary`" |
| "Where `progress-line` and `result-notice` stand" (l.998 to l.1011) | A row for the wait in the option's action row; l.1002, "with the button back under it" |
| `button-primary`, "Cannot be used" (l.1097) | Whether it is used here |
| The tones of `status-pill` (l.1107) | "Getting ready" in the neutral tone, if used |
| Upright tablet layout, `option-block` (l.813) | "Approve under the reason" |
| Gaps, "Not drawn" (l.1142) | Add the state |

The PRD is outside this pair, but ask 2 of the spine should also name FR-10 ("can be approved again") and FR-12 (the remainder).

## 4. AD-15 against "Number, date and time formats", "Voice and Tone" and the fixed wordings

| Point | Finding |
| --- | --- |
| Clock times "in the browser's time zone, followed by the zone's short name" (E l.322); "Times are in your time zone ({zone})" (E l.533) | **Contradiction.** The server does not know the browser's zone. Gap H-1 |
| "in {n} min", rounded up (E l.349); "{n} hours ago" (E l.696); "{time}, {n} min ago" (E l.765) | **Contradiction.** These change with time alone. The state version does not move, so a server-written length of time goes stale on the screen; and AD-3 gives the formatter no clock. Gap H-1 |
| "The figures on this screen are from {time}." (E l.615) | **Contradiction.** It is shown when the server cannot be reached, so only the screen can fill it. Gap H-1 |
| Figures inside a sentence at weight 600 (D l.966, l.996, l.1021); the dotted underline on the words a note affects (D l.959); tabular numerals for figures only (D l.747); the arrow read "from … to …" (E l.834) | **Missing.** A server-written sentence needs parts, not one string. Gap M-2 |
| Fixed strings with a value filled in by the screen: "Step {n} of 8", "Resets in {n} min.", "Task checks: {n} of 4 match…" (E l.136, l.206, l.219) | AD-15's "never formats a number" is too wide for these. Gap M-2 |
| A job's figures "always state the current selection" (E l.471); "Agree to remove {the value of the selected lots}" (E l.433) | **Missing.** The selection lives in the browser; the screen may not add money. Gap M-3 |
| Dollars, counts, shares, dates, "Today," before a date, the year rule (E l.316 to l.321) | Fits. Context rules (cents beside an amount that shows cents; the year) are the formatter's |
| Fixed wordings ("5 decisions", "Demo visitor", "confirmed", "undone", "stale", "To do and watch") | Fits: catalog entries. AD-16 uses "Demo visitor" as EXPERIENCE does |
| "Nothing was changed." only when known to be true (E l.259) | Fits AD-11, except after a put-back that fails (gap L-8) |
| Strings shown when the server does not answer (E l.596, l.598, l.615) | Fits: "the screen's fixed strings are generated from the same catalogs". The first-load message differs by install (E l.596), so the screen must know the demo setting before the API answers (gap H-3) |
| Text cut to the product's field sizes (AD-15) against "never cut short" (E l.821) | No conflict: AD-6 has every title, figure and option read from the candidate. Task check 3 must read the candidate too, not the issue's fields |

## 5. Gaps, ranked

### High

**H-1. Clock times and lengths of time cannot be the server's.**
- UX: E l.322, l.323, l.349, l.533, l.615, l.616, l.642, l.696, l.712, l.765.
- Contradicted: AD-15 ("the screen … never formats a number or a date"; every time "is produced there") and the Conventions row "Dates and times". The server has no browser zone; a length of time counted from now changes with no change of the state version; one sentence is shown only when the server is unreachable. AD-3 also allows three readers of the clock, and "now" for a reading under 3 hours old, "stale", the five-minute rule and "in 16 min" each need one more.
- Line for AD-15: "Clock times are the one exception. The API carries a clock time as a UTC time, and a sentence that names one carries a slot for it. One function in the screen fills the slot in the browser's time zone, in the form the catalog gives, and works every length of time counted from now from the raw time, once a minute."
- Line for AD-3: "A fourth reader: the areas Humidity, Feeds and Demo read the clock to flag a reading as live or stale and to apply the five-minute rule. Every feed attempt moves the state version, so the flags are refreshed."
- Alternative, if the server is to keep every time: each call carries the browser's zone name. It needs zone data in the image (not tested) and does not fix the lengths of time.

**H-2. "Getting ready" is wider than the asks, and nothing says how the screen learns that a decision is ready.**
- UX: section 3 above; E l.660, l.191, l.639, l.748, l.1083.
- Missing or contradicted: (a) AD-6 makes a decision getting ready after a failed Approve and for a cautious remainder, and AD-7 at any replacement; ask 2 names neither, and E l.660 and PRD FR-10 say Approve returns. (b) The screen refetches only when the state version moves (AD-14), and the stamp is the product's. No rule moves the version at the stamp, and the reconciler's timer has no interval, so "ready" can reach the screen a further minute late. (c) No refusal exists for an Approve on a decision that is not ready. (d) Whether a decision whose figures moved keeps its issue is not stated.
- Lines for AD-7:
  - "A decision is also getting ready after a failed action, as the remainder of a cautious order, and after the reconciler replaces its issue. A job and a warning are never getting ready."
  - "While any decision is getting ready, the reconciler checks every 5 seconds. The state version moves when a decision becomes ready or stops being ready."
  - "An Approve for a decision that is not ready is refused with its own code, and nothing is applied."
  - "A candidate whose figures move keeps its uid and its issue." (Or the opposite; one of the two must be written.)
- Line for AD-14: "For any candidate uid, open or not, the API states which it is: getting ready, ready, settled, withdrawn, or replaced, with the new uid."
- Option for AD-17, so that a juror never meets the state straight after an install: "The start hook writes the ready marker when every decision is ready." It adds up to about a minute to the install, inside FR-32's 5 minutes. Or defer, and revisit if the rehearsal on a fresh local install shows a wait at step 3.
- Ask 2 gains FR-10 and FR-12. Ask 3 gains the list of section 3.

**H-3. What the status call carries is not fixed, and the skeleton creates it with its final name.**
- UX: E l.245 (a reset newer than the one this browser recorded), l.219 ("as of the install"), l.596 (first-load wording by install), l.614 and l.196 (a reset in progress, for every open screen), l.616 (open across a reset), l.778 (the session ended), l.780 (no mention of signing in on the demo), l.898 to l.911, l.602 and l.620 (countdowns against the server's clock).
- Missing: AD-14 says only that the status call lists the build steps, inside an envelope of as-of date, dataset and state version. The screen cannot tell from that: whether sign-in is on; whether this caller is signed in and as whom (status is exempt from the gate, and with no version change the screen never calls anything else); whether the install is the demo; whether a reset is running; which reset is the latest and whether it was the install; what time the server thinks it is. AD-17 makes sign-in and demo two settings, and EXPERIENCE has two columns for four combinations. A state version that restarts after a reset or a container restart can equal the one a browser last saw.
- Lines for AD-14:
  - "The status call also states: the sign-in setting and the demo setting, separately; whether this caller is signed in, and the account's name; whether a reset is in progress; the id, the time and the kind (install or reset) of the latest reset; and the server's time."
  - "The state version never repeats across a reset or a restart."
  - "No later step adds a field to the status call. A later step adds its own area."
  - "The screen keys each difference in EXPERIENCE's 'Online Demo and Local Install' on the one setting it depends on: who decided, 'Your choice' and 'Sign out' on sign-in; the next reset, the reset offer and the demo's wordings on the demo setting."
- Line for AD-16: "The dispatch class writes the two settings into the page it serves, so the screen has them before the API answers."

**H-4. Nothing records which figures an action changed, or which action changed a figure.**
- UX: the changed-figure highlight, for the reader's own action and for one made elsewhere (E l.457); "Updating…" on "a tile whose figure the action affects" (E l.693); the task check's mark "Now: {figure}, changed at {time} by "{action}"" (E l.712; PRD FR-48); the finish's "{Figure} went from {before} to {after}" (E l.218).
- Missing: AD-12 records baseline figures and area `kpis` gives the figure now. No decision keeps the last action that moved a figure, and "After every change" has no step for it. A comparison in the screen would also mark a humidity figure that a feed moved, and loses the answer on a reload.
- Line for AD-4, and one box in "After every change" between the rebuild and the recompute: "After every change the change item compares each KPI value and each task-check figure with its value before the change, and stamps the ones that moved with the log entry's id and time. The API carries the stamp with the figure, and the answer to a change lists the figures it moved, each with its value before and after. The highlight, 'Updating…' and the task check's 'changed by' read the stamp. The screen never compares figures."

### Medium

**M-1. A settled decision "as it stood when it was approved" has no home.**
- UX: E l.410, l.665, l.547; the first "More to try" item opens it "with the marker on its first `figure-link`" (E l.229); must-ship (E l.930). PRD FR-23.
- Missing: AD-13's third home lists the decision log, the journal and the press records. Candidates are recomputed after every change, and the rows behind a figure are gone once the action ran.
- Line for AD-9 and the AD-13 table: "On a good Approve the log entry keeps the decision as the API served it: its figures, its options with their effects and notes, and the rows behind each figure. A settled decision is served from that copy and never worked out again."

**M-2. A server-written sentence needs a shape.**
- UX: D l.747, l.959, l.966, l.996, l.1021; E l.834, l.165 ("the option's effect names a figure before and after"), l.218.
- Missing: AD-15 says the API carries "the raw value and the display text". Without one shape for a sentence that holds figures, marked words and times, each area invents its own, or sets HTML from the API.
- Lines for AD-15: "Display text is a list of parts: plain words, a figure (display text and raw value), words that an assumption note marks, and a slot for a clock time. A before-and-after pair is two figures. The screen styles the parts and builds the spoken form. It never parses a sentence and never sets HTML from the API." "A fixed string may have slots. The screen fills a slot with display text from the API, with a whole number it counted, or with a clock time."

**M-3. A job's figures for the current selection.**
- UX: E l.471, l.433, l.675, l.677; must-ship ("remove expired stock", E l.925).
- Missing: the selection is in the browser, the amount to agree depends on it, AD-9 records "the amount agreed", and the screen may not add decimal strings (AD-15).
- Line for AD-19: "A job's figures for a selection come from a read call that takes the selection and answers with the figures, the selection sentence and the amount to agree. The screen never adds amounts."

**M-4. Two refusals the spine creates have no UX state and are not among the asks.**
- UX: the conflict states E l.662 to l.664, l.682, l.750 cover "approved elsewhere", "no longer needed" and "a newer action". None covers AD-10's "the figures it rests on have moved", nor "not ready" (H-2), nor the answer to a press that a reset removed (banner E l.617).
- Line for "Asks of the upstream documents": "EXPERIENCE: three more outcomes of a press, each with its words: refused because the figures moved (AD-10), refused because the decision is not ready (AD-7), and applied but removed by a reset (AD-10)." Line for AD-14: "The codes that a state of EXPERIENCE depends on are listed once, in `contract/`, beside the error shape."

**M-5. The outcome of a press whose answer was lost.**
- UX: E l.661 ("This screen will show the result as soon as OcuDocket answers."), l.656 ("Nothing will be applied twice."), guide step 4 ("the `log-entry` of that Approve", E l.152).
- Missing: AD-9 writes a press record and AD-10 refuses a stale repeat, which covers "not twice". Nothing lets the screen find the outcome of one press. On a local install two sessions share an account and there is no "Your choice", so the log alone cannot tell.
- Line for AD-9: "Each press carries an id made by the client. The press record and the log entry keep it. A second call with the same id changes nothing and answers with the first one's outcome, and the log can be read by press id."

**M-6. The task checks would compare on other data.**
- UX: E l.722, l.219, l.935; PRD FR-48.
- Contradicted in effect: AD-21 has "one file per dataset and as-of date" and says the task checks read it. The UX compares only on the supplied dataset on the snapshot date.
- Line for AD-21: "The task checks compare only on the supplied dataset on the default as-of date. On any other, the API says that nothing is compared, whatever `expected/` holds." And for AD-17's list of what the package holds: "the dataset files and the expected-answers files" (neither is listed there today).

**M-7. The health view's data loads, and what a reset does to feed records.**
- UX: E l.537, l.765 ("Last load", "Errors in the last 24 hours"), item E-9.
- Missing: AD-20 records weather attempts only. AD-12 clears "OcuDocket's custom-object rows", which would empty `OcuFeedEvent` and the live `OcuHumidityReading` rows at every reset, every 30 minutes on a used demo; "Errors in the last 24 hours" would then mean "since the last reset", and the humidity tile would fall back to "The weather source has not answered yet."
- Lines for AD-20: "A data load is recorded as a feed event: the dataset, the bill of materials and the recorded sample, one each." "A reset keeps feed events and live readings. They are real-time records, not as-of state."

**M-8. The dashboard on a local install, and no forced password change.**
- UX: E l.526, l.731 ("It may ask you to sign in. Use the account {name}."), item E-6.
- Missing or contradicted: AD-16 gives Sam's account "no role of its own", and AD-24 describes the viewer-only path for the online demo only. With no role the account cannot open a dashboard through the product's own application.
- Lines for AD-16: "The install's account is created with no password change required and no expiry." "On every install the dashboards open through one viewer application under one viewer-only role. On a local install it accepts the install's account."

**M-9. A client without a browser, with sign-in on.**
- UX: "Copy the address" in task check 2, and UJ-3 step 4, "makes the same call from a terminal, as the README shows" (E l.524, l.1018).
- Missing: with sign-in on, the copied address answers 401 from a terminal. AD-16 names only the JSON sign-in call.
- Line for AD-16, one of: "A client without a browser signs in with the same call and keeps the cookie; the README's example shows both lines." Or: "Basic credentials on a call count as a sign-in for that call; the gate never sends a `WWW-Authenticate` header."

**M-10. "Which build steps are present" is too coarse.**
- UX: E l.915 ("build step 2b may arrive after build step 3, or not at all"); settings that arrive one by one (E l.931); the spine's own plan builds "Undo, then the date switch" as separate lanes.
- Missing: a release with Undo and no date switch cannot be stated in step numbers.
- Line for AD-14: "The status call lists features, each declared by the area that brings it (`undo`, `date-switch`, `health-view`, `storm-warning`, `assistant-link`), not step numbers."

### Low

| # | UX reference | What is missing | Line for the spine, or deferral |
| --- | --- | --- | --- |
| L-1 | E l.778, item E-10 | The session's timeout, and the gate's answer for a session that ended as against one never opened | AD-16: "A session with no call for 15 minutes ends. The gate answers a session that ended with its own code." (Pick the number.) |
| L-2 | Item E-8; E l.516, l.731 | The parameters and fields of the next-expiring-lot call; the dashboard's name; no naming rule for dashboards | Deferred row: "The call's parameters and fields, and the dashboard's name: owned by step 1, tasks 2 and 4. The name is a catalog entry, so the README and the screen agree." |
| L-3 | Item D-4 | Rebuild `favicon.ico` and check it in four browsers | Defer to the skeleton's screen-shell story. No rule needed |
| L-4 | Item D-5; D l.615 | The spine says no manifest; DESIGN still declares home-screen icons | Ask of DESIGN: "Without a manifest only `apple-touch-icon.png` and the favicons are linked." |
| L-5 | Item D-1 | Generated tokens cannot drift from themselves; a literal in a style sheet can | AD-18: "A lint fails a color or a size literal outside the generated tokens." |
| L-6 | Item D-3; D l.624, l.722 | Font license texts, the preload, and Stack entries for Inter, Montserrat and Lucide | Stack: three rows. AD-18: "The bundle carries the fonts' license texts." |
| L-7 | E l.794, l.806, l.525, l.230 | Hash routes take the fragment, so the skip link and "See it in To do and watch" cannot be fragment links; what an address is made of | AD-18: "A view's address carries the uid of what it shows and nothing else. A jump inside a page is a focus call, not a fragment." |
| L-8 | E l.259, l.660 | A put-back that fails leaves a part-applied action; "Nothing was changed." would be false, and no wording exists | AD-11: "If putting back fails, the action is logged as failed and not restored, the answer says so, and no further change is accepted until a reset." Ask of EXPERIENCE for the words |
| L-9 | E l.598, l.615 | A busy or maintenance page sent for an API path would reach the generated client as a page | AD-24: "For API paths the proxy passes the error status through and serves no page." |
| L-10 | E l.693; item E-3 | "Updating…" was written for a KPI that lags; under AD-5 it lasts under a second | Ask of EXPERIENCE: keep it for the refetch only, or drop it |
| L-11 | E l.489 ("in the README's words"), item E-5 | KPI definitions are said twice, in the README and in the catalog | AD-21: "The README check also compares the README's KPI definitions with the catalog." |
| L-12 | E l.347 ("applied before the first paint") | It needs a small script in the page itself, before the bundle | AD-18: "The page the dispatch class serves may hold one inline script, for the color mode." Or defer to the skeleton |

Also noted, with no line asked for: the assistant link needs the demonstration's address and whether it is switched on (AD-25's off switch), which belongs to build step 6 and is deferred with it; the banner slot arrives with build step 2a in EXPERIENCE (l.97) and with the skeleton in the spine, which is harmless.

## 6. UX open items: closed, closed differently, not closed

| UX open item | State after the spine |
| --- | --- |
| The framework (E l.65; D l.622) | Closed: AD-18, Angular with the CDK |
| An action in flight at a reset (E l.617, item E-4) | Closed: AD-10, as the UX assumes |
| One catalog, one expected-answers place (item E-5) | Closed: AD-15, AD-21 |
| The plain page for a stopped demo (item E-7) | Closed: AD-24 |
| The web app manifest (item D-5) | Closed as "not used"; DESIGN assumes one at l.615 (L-4) |
| How soon KPIs follow (item E-3) | Closed, faster than assumed; the UX state is now nearly unreachable (L-10) |
| The recorded sample's values (E Gaps 1) | Deferred with a revisit condition: "The sample is recorded in step 1" |
| No forced password change (item E-6) | **Not closed** in the spine's text (M-8) |
| The number of data loads (item E-9) | **Not closed** (M-7) |
| How a session ends (item E-10) | Closed for sign-in and sign-out; **not closed** for the timeout (L-1) |
| The next-expiring-lot call and the dashboard's name (item E-8) | Path closed; the rest **not closed and not deferred** (L-2) |
| The favicon (item D-4) | **Not closed** (L-3) |
| "Whether Sam can choose the part is not decided" (E l.1164) | Open, the owner's. The call takes a part either way; no gap |
