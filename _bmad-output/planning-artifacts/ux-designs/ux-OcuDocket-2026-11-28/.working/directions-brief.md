# Design directions brief: OcuDocket (round 1, 2026-11-28)

Shared brief for four renderers. Each renderer produces ONE direction as one self-contained HTML file. The owner will compare the four side by side and pick, so the content below must be identical in all four. Only the visual personality changes.

## What OcuDocket is

A "Monday-morning decision list" for Sam, the non-technical manager of one warehouse (CrunchCo Distribution). It finds the problems in the warehouse data and turns each into a decision: what is at risk, the options, one recommended option with its reason and numbers. When Sam approves an option the data changes and the list updates. It holds no AI model; the analysis is by stated rules. It is an entry in an InterSystems programming contest.

## What the owner has said about the look and the audience

- "The UI is fine-tuned for the contest judges. They should be able to see the main features of the product and run the tests in 5 minutes or less."
- "It should have a sleek, modern-looking UI."
- Tablet first, by touch: 1024 by 768 (on its side) and 768 by 1024 (upright). On a laptop the same layout sits wider or centered.
- A guide strip on Sam's screen carries the judge's route: the four demo script steps, then the four contest tasks, about 5 minutes in all. It has a switch to hide it and see the screen as Sam would.
- The owner's two earlier products, OcuPilot and OcuTalon, were offered "for ideas", not as something to copy. Their survey is in `reference-uis.md` in this folder.

No colors, typeface, logo or imagery have been chosen. There is no OcuDocket logo yet: typeset the name as a wordmark and do not invent a pictorial logo.

## Hard constraints (every direction)

- Body text at least 18 pixels. Touch targets at least 44 pixels high. Text contrast WCAG 2.1 AA (4.5:1 for text, 3:1 for control boundaries).
- First view rule: at 1024 by 768, without scrolling, a person must see the as-of date, the number of open decisions, and the first decision with its deadline, its money at risk and its recommended option in one line. The guide strip is on, so it takes part of that height.
- Plain words, large type. Use the vocabulary below exactly. No internal identifiers, no jargon, no exclamation marks, no emoji.
- Assumption notes sit beside the numbers they affect, never in a footnote.
- Color is never the only signal: every state has a text label.
- Nothing that imitates InterSystems branding or any other company's.
- Must not look like a dashboard-first screen. The decision list is the point; the KPIs come after it.

## Fixed information order (top to bottom)

1. Header: the wordmark "OcuDocket"; "Data as of Friday, December 11, 2026"; the guide switch; on the online demo, "Next reset 10:30 AM · in 12 min".
2. Guide strip (judge's route).
3. "5 decisions" and one line saying Sam decides everything.
4. Decision list, grouped "Today", "This week", "Later" (a group with nothing in it is hidden).
5. The strip, titled "To do and watch": jobs and warnings.
6. Warehouse KPIs, with a way into each of the four contest tasks.
7. Ways to open the decision log and the settings.

On the 1024 by 768 frame a direction may place the "To do and watch" strip beside the decision list or below it. Say which you chose in your rationale. The order above is the order on an upright tablet.

## Content (use these strings and figures; do not invent others)

### Guide strip

- Label: "Guide" · "About 5 minutes" · a control to hide the guide.
- Part 1, "Try a decision": 1 Open the first decision · 2 Read the recommended option · 3 Approve it · 4 Open the decision log.
- Part 2, "Check the four tasks": 5 Supplier on-time · 6 Next-expiring lot · 7 Storm warning · 8 Warehouse KPIs.
- Show step 1 as the current step, steps 2 to 8 as upcoming. A line reading: Next: "Open the first decision." with one button, "Show me".

### Decision list (5 decisions)

Each decision in the list shows, in one line or one compact row: its title, its deadline, its money at risk, and its recommended option.

**Today**

| Title | Deadline | Money at risk | Recommended option |
| --- | --- | --- | --- |
| Candy canes are short today | Today, Friday, December 11 | $499.90 | Pack first the orders that earn the most per candy cane: 131 lines ship, 8 wait |

**This week**

| Title | Deadline | Money at risk | Recommended option |
| --- | --- | --- | --- |
| Stop buying parts that are already covered | Sunday, December 13 | $343,457.50 | Cancel 172 purchase order lines |
| Order the parts that will run short | Monday, December 14 | $145,315.20 | Order the full shortfall: $55,322.50 |
| Move orders away from unreliable suppliers | Saturday, December 12 | $131,166.50 | Move 12 lines: $8,233 |
| Keep or relax the 3-week shipping rule | Saturday, December 12 | $96,135 | Keep the 3-week rule |

(No decision falls under "Later", so that group is hidden.)

### "To do and watch" strip

| Kind | Title | Figures | Action |
| --- | --- | --- | --- |
| Job | Remove expired stock | 8 lots · 5,091 units · $24,600.50 | Confirm |
| Job | Pack these lots first this week | 5 lots · 4,457 units | Confirm |
| Job | Chase overdue shipments | 18 shipments · 9,507 units · $50,882.50 | Confirm |
| Warning | Storm warning: humid period starts tomorrow morning | 16,823 units of Cookies and Candy worth $91,446 are exposed | None (a warning has no action) |

The storm warning carries an assumption note: "The forecast is for outdoor air. The data has no reading from inside the warehouse." and its source and time: "Recorded sample · Friday, December 11, 6:00 AM".

### Warehouse KPIs

| KPI | Figure |
| --- | --- |
| Stock expiring within 3 weeks | 52.6% of stock on hand |
| Expired stock | 8 lots · 5,091 units |
| Late sales orders | 94 |
| Overdue shipments | 18 |
| On-time share by supplier | Golden Oven Bakery 63.7% (186 of 292) · Prairie Crunch Snacks 59.6% (159 of 267) |
| Value on order for covered parts | $415,894.50 |
| Revenue by basket | $361,968.39 in all |
| Humidity now | Show a figure labeled with its source and time, for example "Recorded sample · 6:00 AM" |

Each KPI has a small way to open its definition. Ways into the four tasks, each one step: "Supplier on-time", "Next-expiring lot", "Storm warning", "Warehouse KPIs and dashboards".

### An opened decision: "Stop buying parts that are already covered"

Order of importance: what is at risk, the deadline, the recommended option and its reason, the other options with their effects, the assumption notes beside the numbers.

- At risk: $415,894.50 is on order for ten parts that are already covered through January 31, 2027. 172 purchase order lines (48,640 units, $343,457.50) can still be stopped.
- Deadline: Sunday, December 13.
- Options:
  1. **Recommended.** Cancel the 172 lines. Effect: value on order for covered parts falls from $415,894.50 to $72,437.00. Reason: "These ten parts are covered through January 31 by stock on hand and what is already on the way. Canceling the 172 lines that have not shipped keeps $343,457.50 from being spent on stock that would expire."
  2. **Cautious.** Defer the 172 lines until after January 31, 2027. Effect: nothing is canceled; the orders arrive later.
  3. **Leave as is.** Keep everything. Effect: $343,457.50 more stock arrives for parts that are already covered.
- Assumption notes, each beside the number it affects:
  - Beside "already covered": "This rests on the demand forecast."
  - Beside "Cancel": "Nothing in the data says an order can be canceled, or at what cost."
- A way to open what is behind a figure (for example "172 lines": "See the lines").
- The action button: "Approve". Because the amount is large, show the step that follows as a second small state: the option's name and its amount, and a button to agree ("Agree to cancel $343,457.50") beside one to go back.

### State variant: after Approve

1. A progress line for a few seconds: "Canceling 172 purchase order lines…"
2. Then what changed, in numbers: "Done. Value on order for covered parts: $415,894.50 → $72,437.00. 4 decisions left." The decision has left the list.

## Vocabulary (use exactly)

decision · option · recommended option · cautious option · leave as is · assumption note · decision list · deadline · money at risk · Approve (a decision) · Confirm (a job) · job · warning · "To do and watch" · decision log · settings · stock on hand · expired stock · on the way · on order · sales order line · purchase order line · lot · part · basket. Never say "card", "ticket", "alert", "dashboard" for Sam's screen, "AI" or "smart".

## The four directions (registers)

All four must be a credible reading of "sleek, modern" for a non-technical warehouse manager on a tablet and a contest judge with five minutes. They must differ in register, not just hue: type weight and scale, density, shape, depth, how color is used, and brand character.

| Slug | Register |
| --- | --- |
| `ocu-family` | The owner's family look, adapted. Navy ink, teal as the single action color, one more hue reserved for one meaning, flat surfaces divided by thin lines, Inter-like type. Take the tokens and rules from OcuTalon in `reference-uis.md` (section "OcuTalon", part 3) as the starting point, then loosen them to meet the 18-pixel and 44-pixel floors. It should read as a sibling of OcuTalon, not a copy. |
| `quiet-paper` | Light, near-monochrome and editorial. Generous white space, large confident type, the numbers as the heroes in tabular figures, one restrained accent used sparingly. Calm and exact. |
| `control-room` | Dark first. A deep canvas with crisp, luminous accents and strong contrast; precise and technical without being cramped. Its "other mode" is light. |
| `warm-tactile` | Warm neutrals, rounded shapes and soft depth. Friendly and approachable for someone who is not technical; one confident accent; still exact with numbers. |

Choose your own hex values, type scale, radii and spacing inside your register. Do not borrow another direction's register.

## Deliverable (per direction)

One file: `direction-{slug}.html` in this folder. Self-contained: inline CSS only, no JavaScript, no network requests, no external fonts or images. Font stacks may name an intended face first (for example Inter) but must fall back to system fonts. Record every hex value in a CSS comment at the top of the `<style>` block, grouped by role, for both modes.

Page sections, in this order, on a neutral page background that is not part of the direction:

1. **Name and rationale.** The direction's name and two or three sentences: the personality, what it does for Sam, what it does for a judge. One sentence on where you placed the "To do and watch" strip at 1024 by 768 and why.
2. **Tokens.** Color chips for each role with hex values (main mode and other mode), the type scale (face, sizes, weights), radii, spacing base.
3. **First view.** Sam's screen in a frame exactly 1024 by 768 pixels with overflow hidden, so the fold is honest. Guide on, step 1 current, online demo (next reset time shown). It must satisfy the first view rule.
4. **Below the fold.** The rest of the same screen in a second frame 1024 wide and as tall as needed: the remaining decisions, the "To do and watch" strip (if it is not beside the list), the warehouse KPIs, the ways into the four tasks, the decision log and settings entries.
5. **An opened decision.** "Stop buying parts that are already covered", at 1024 wide, with its options, the recommended option and reason, the assumption notes beside their numbers, Approve, and the large-amount step shown as a small second state.
6. **After Approve.** The progress line, then the "what changed, in numbers" result.
7. **Other mode.** The top 420 pixels of the first view in the other color mode (dark if your main mode is light, light if it is dark).

Do not add content that is not in this brief. Do not add decorative illustrations. Use US spelling.

## What to send back

A reply of at most 150 words: the file path; the direction's personality in one line; the main hex values by role; the type face and body size; where the "To do and watch" strip sits at 1024 by 768; and whether the first view rule holds at 1024 by 768 (say what is visible above the fold). Do not paste HTML into the reply.
