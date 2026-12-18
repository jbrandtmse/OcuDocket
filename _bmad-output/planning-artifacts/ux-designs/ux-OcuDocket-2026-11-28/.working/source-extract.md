# OcuDocket: UX source extract (2026-11-28)

Citation short names. All five files were read in full.

| Short name | File | Standing |
| --- | --- | --- |
| PRD | `prds/prd-OcuDocket-2026-11-28/prd.md` | Newest. Wins. |
| PRD-Add | `prds/prd-OcuDocket-2026-11-28/addendum.md` | Newest. Wins. Section 7 is "Notes for the UX work". |
| Brief | `briefs/brief-OcuDocket-2026-11-28/brief.md` | Earlier. |
| Brief-Add | `briefs/brief-OcuDocket-2026-11-28/addendum.md` | Earlier. |
| Handoff | `docs/handoff/ocudocket-bmad-handoff.md` | 2026-11-27, with tests on a running instance. Says "where the brief and this handoff differ, the brief wins". |

Markers used below: **Decided** = owner decision on record. **[A-n]** = a PRD default the owner has not reviewed one by one. **Vague** = stated but not specific enough to design from. Figures are for the supplied dataset on the default as-of date unless a date is named.

---

## 1. Product in three sentences

- **What.** OcuDocket is "a Monday-morning decision list": it finds the problems in the warehouse data and turns each into a decision (what is at risk, the options, a recommended option with its reason and numbers, a record of what Sam chose), and when Sam approves an option the data changes and the decision list updates. (PRD §1; Brief "Executive Summary"; Handoff §2)
- **Who.** It is for Sam, the non-technical warehouse manager of CrunchCo Distribution's one warehouse, and it is also met by the expert jury and contest team, visitors to the online demo, and developers or people who use an AI assistant. (PRD §2.1; Brief "Who This Serves")
- **Context.** It is one entry in the InterSystems Programming Contest: Holiday Rush Supply Chain, built on InterSystems Supply Chain Orchestrator Community Edition ("the product"), judged on the question "would Sam use this on a Monday morning in December?", with a public release on December 17 or 18, a feature freeze on December 16, a code freeze on Sunday, December 20, 2026, 11:59 PM Eastern Time with no releases after it, and voting December 21 to 27. (PRD §1, §6.2, §9; Handoff §1)

Other framing the sources repeat:

- OcuDocket holds no AI model and needs no model, key, or sign-up. Analysis is by stated rules. (PRD §1, §5 "No model, no key")
- The bet: "the step after the chart is the one Sam needs". A dashboard shows what is wrong and leaves Sam to work out what to do. (PRD §1)
- Differs from large supply chain tools "in fit and in decision quality": a small warehouse, a non-technical user, nothing to configure, real numbers, an action that visibly changes the data, plain statements of doubt. (PRD §1; Brief "What Makes This Different")
- Target: top three of the Experts nomination. (PRD SM-1)
- What the data supports (PRD §1.1): expiring stock is the dominant problem; late suppliers are real as a measurement and small as a cause; the supply gap exists only against the demand forecast; humidity has no data behind it.

## 2. People

| Name or role | What the sources say | Skill | Device or setting | Source |
| --- | --- | --- | --- | --- |
| **Sam** | Warehouse manager at CrunchCo Distribution; runs its one warehouse; "the one user of Sam's screen"; decides everything, nothing is passed on. Jobs: "On Monday morning, tell me what needs my decision today, what each choice costs, and what you are not sure of, so I can decide and get on with the day." and "Show me afterward what I decided, and when, so I can answer for it." | "not technical" | Tablet; Monday morning; signs in on a local install | PRD §2.1, §2.3 UJ-1, §3; Brief "Who This Serves"; Handoff §2 |
| **Jordan** (a juror) | On the expert jury. Job: "Let me install it exactly as the README says, see it work the first time, and check each of the four tasks without guessing." Jury scores Complexity, Clarity of Instructions, Developer Experience, Applicability, Usability. | Not stated (has Docker) | Laptop with Docker, "about fifteen minutes" | PRD §2.1, UJ-3; Brief "Who This Serves" |
| **The contest team** | Runs the install as the README states it. | Not stated | Machines "are not known" | PRD §6.2; PRD-Add §5.2 (A-19) |
| **Alex** (a visitor to the online demo) | Developer Community member who follows the link on the Open Exchange listing. Job: "Let me see the point in two minutes, with no sign-in." | Not stated | Not stated; no sign-in | PRD §2.1, UJ-4 |
| **Riley** (a developer, or a person who uses an AI assistant) | Job: "Let me read the same decisions from my own tool, through a contract I can rely on." | Developer | Own machine, README, an AI assistant | PRD §2.1, UJ-5 |
| **Voters** | "Jurors and voters meet OcuDocket here first" (the online demo). Community nomination is by votes. | Not stated | Online demo | PRD §4.10; Brief-Add "Contest facts" |
| **A stranger at the release rehearsal** | "a person who has not seen OcuDocket before"; must finish the demo script in 3 minutes or less and say what was recommended, why, and one thing the data could not show. | None assumed | Online demo | PRD FR-36, SM-3 |
| **"A person running OcuDocket"** | Role named for the health view and the reset. Not described further. **Vague.** | Not stated | Not stated | PRD FR-31, FR-34 |
| **"Demo visitor"** | Name written as "who decided" in the decision log on the online demo. [A-38] | n/a | Online demo | PRD FR-23 |
| **An AI assistant / MCP client** | Reads the decision list and can approve when the request states the option and its amount. Cannot undo. | n/a | Through the MCP server | PRD FR-42, FR-43, FR-45 |
| **The owner** | Builds it to gain working experience with the product's issue flow, cubes, and KPIs. The video, the articles, and the survey are the owner's. Is told when the online demo does not answer. Time "limited by contract work". | n/a | n/a | PRD §2.1, §7, FR-38; Handoff §7 |

- Only Sam is the scenario's own character. "The other three names, and the details of Sam's morning, are illustration" [A-33]. (PRD §2.3)
- "The scenario does not say how Sam decides now." (PRD §2.1; Brief "The Problem")
- **Non-users** (PRD §2.2): a purchasing or finance role; an administrator who configures rules or thresholds before first use; an analyst who wants to explore the data freely ("The IRIS BI dashboards serve that need in passing. Sam's screen does not.").
- Market note: small operators mostly use spreadsheets (85% of 400 in the United States, one vendor's survey). (Brief-Add "Comparable products")

## 3. Journeys and scenarios

### UJ-1. Sam works the decision list on Monday morning (PRD §2.3)

1. Sam opens Sam's screen on a tablet and signs in.
2. The top line reads "Data as of Friday, December 11, 2026" and "5 decisions".
3. Under "Today" there is one decision: candy canes, 70 on hand, 86 needed for sales order lines already due. Recommended option: pack first the sales order lines that earn the most per candy cane. The decision lists the shipments on the way.
4. Sam reads the reason and approves. "A progress line shows for a few seconds." The decision leaves the decision list, and the pack list shows which sales order lines ship and which wait.
5. Sam opens the largest decision: $415,894.50 on order for ten parts already covered; 172 purchase order lines worth $343,457.50 can still be stopped. Recommended option: cancel them. Assumption notes: the cover rests on the demand forecast; nothing in the data says an order can be canceled.
6. Sam approves, agrees to the amount, and sees the value on order for covered parts fall to $72,437.00.
7. Shipping rule: 64,569 units, 52.6% of stock on hand, are not expired but expire within 21 days. OcuDocket recommends keeping the 3-week rule and shows what 14, 7, and 0 days would save. Sam keeps it; that choice is recorded too.
8. All three are in the decision log with Sam's name and the time.

- **Edge case:** Sam approves the wrong option, opens the decision log and undoes it; the data returns to what it was and the decision is back on the decision list.
- **Payoff moments:** the decision leaves the list and a figure changes (steps 4 and 6); the record with name and time (step 8).
- **Build-step dependence:** steps 2 to 4 need build step 3 (candy canes); the edge case needs build step 2b. With the must-ship set only (0, 1, 2a) the list is 2 decisions and nothing is due today (PRD FR-4; PRD-Add §4, §7).

### UJ-2. Sam hears about the storm before the candy canes get sticky (PRD §2.3)

1. The weather forecast for the warehouse's location shows a humid period starting the next morning.
2. A storm warning appears in the strip on Sam's screen.
3. It says when the humid period starts, how long it lasts, and how much shippable stock of soft goods is exposed: 16,823 units of Cookies and Candy worth $91,446.
4. It says what it cannot tell: the forecast is for outdoor air; no reading from inside the warehouse; no storage zones, so it cannot say which stock is where and cannot cost the options.
5. Sam has the cookies wrapped (off screen; a warning has no action).

- **Edge case:** the weather source cannot be reached: Sam's screen shows the last good reading with its time and says how old it is. "It never shows an error in place of the strip."
- Needs build step 4.

### UJ-3. Jordan installs OcuDocket and checks the four tasks (PRD §2.3)

1. Jordan follows the README from the top: one command.
2. The command reports each check as it passes and ends by printing the address of Sam's screen.
3. Jordan opens it, signs in with the account the README states, and sees the decision list with the as-of date.
4. A README section named for the four tasks gives one step for each: open the supplier on-time KPI; call the next-expiring-lot API with the example given; see the storm warning raised from the recorded sample of humidity data; open the warehouse KPIs and the IRIS BI dashboards.
5. Each answer matches the figure the README states.
6. Jordan reads the bonus table.

- **Edge case:** a port is already in use: the install uses a free one and prints the address it chose.

### UJ-4. Alex completes one decision on the online demo (PRD §2.3)

1. Alex follows the link on the Open Exchange listing.
2. Sam's screen opens with no sign-in.
3. A demo script on Sam's screen gives four steps: open the first decision, read the recommended option and its reason, approve it, open the decision log.
4. Alex does so in about two minutes and "sees the decision list get shorter and a figure change".
5. Sam's screen shows when the online demo will next reset, and links to the assistant demonstration.

- **Edge case:** an earlier visitor has already decided everything: Sam's screen says so and offers a reset. If another visitor has acted in the last five minutes, it shows the time of the next timed reset instead.
- **Payoff moment:** the list gets shorter and a figure changes.

### UJ-5. Riley's assistant reads the decision list (PRD §2.3)

1. Riley runs the canned request from the README: one command, no model. It starts the MCP server, lists its tools, calls one, and prints the decision list, which matches Sam's screen.
2. Riley connects an assistant and asks what needs deciding.
3. The assistant reads the decision list and one decision in detail.
4. Riley asks it to approve an option; the MCP server requires the option and its amount to be stated first.
5. The decision log shows that the choice came through the MCP server.

- **Edge case:** the decision was already approved on Sam's screen: the MCP server says so and returns the current decision list.

### Other scripts and walkthroughs

| Script | Steps or content | Source |
| --- | --- | --- |
| **Demo script** (on Sam's screen, online demo) | Open the first decision; read the recommended option; approve it; open the decision log. "Where the recommended option of the first decision has a large amount, the demo script includes agreeing to it." Pass: 3 minutes or less against a target of about two [A-34]. Must not mention signing in. | PRD FR-36; PRD-Add §7 |
| **Which decision is "first"** | Build steps 0 to 2a: stop buying ($343,457.50), then shipping rule, both under "this week". Build steps 0 to 3: short today (candy canes) under "Today", then stop buying, order short parts, move suppliers, shipping rule. | PRD FR-4; PRD-Add §4 |
| **"The Monday story"** | Called "the two-minute demo and the spine of the PRD". The screen opens with the data's date in view and a short ranked list of nine items, later sorted into five decisions, three jobs, and one warning. Its forward-looking figures are for December 14 and are superseded. | Handoff §3; Brief-Add "How the nine items ... sort" |
| **README check of the four tasks** | One step and one expected answer per task. Task 3's check runs on the recorded sample and also shows the latest live reading with its time. | PRD §7, FR-24 to FR-29, FR-26 |
| **Release rehearsal** | A stranger follows the demo script, completes one decision, then says what was recommended, why, and one thing the data could not show. | PRD FR-36, SM-3 |
| **Switching the as-of date** (build step 2b) | Sam's screen says the data, the decisions, and the decision log will be cleared, waits for Sam to agree, then everything is recomputed for the chosen date. | PRD FR-2 |
| **Cautious option follow-on** (build step 3) | After the cautious option of "order short parts", a new decision for the remaining shortfall appears with its own deadline and figures; the decision log keeps both choices. | PRD FR-12 |
| **Video** | Five minutes or less "showing what Sam does on a Monday morning". A model may appear in it only to demonstrate the MCP server. | PRD §7, §6.3 |

## 4. Surfaces

### 4A. Named in the sources: Sam's screen and its named parts

Order from the top, as stated: the as-of date, the decision list, the strip, the warehouse KPIs with a way into each of the four tasks. (PRD §4.2)

| # | Surface | Must show or let the person do | Requirement |
| --- | --- | --- | --- |
| N1 | **Sam's screen** ("OcuDocket's one web screen") | Plain words, large type, works on a tablet; opens on the decision list; one line saying Sam decides everything; each of the four tasks reachable in one step. | PRD §3, §4.2, FR-3 |
| N2 | **Decision list** | Open decisions only, grouped "today", "this week", "later", most money at risk first in each group. Empty groups hidden, except "today", which says nothing is due. | PRD FR-4 |
| N3 | **Decision** (Handoff: "the card") | What is at risk, deadline, every option with its effect, exactly one recommended option with a one-or-two-sentence reason that includes its numbers, a leave-as-is option, assumption notes beside the numbers they affect, a way to open what is behind a figure, Approve. | PRD FR-5, FR-6, FR-7, FR-8 |
| N4 | **Strip** ("to do and watch") | Open jobs and warnings, apart from the decision list. Each job: what to do, units and dollars involved, its one action (Confirm). A warning has no action. | PRD FR-18, §3 |
| N5 | **Remove expired stock** (job) | Each lot of expired stock with part, units, value, expiry date (8 lots, 5,091 units, $24,600.50). Packaging lot carries an assumption note and is not selected unless Sam selects it [A-28]. Removes the selected lots. Stays while any expired stock remains. | PRD FR-19 |
| N6 | **Pack-first list** (job) | Lots whose last day to ship is the as-of date or one of the next 6 days, in that order, with part, units, value (5 lots, 4,457 units). Says how many of its units this week's need is expected to use (308). Confirm logs it and changes no stock; stays, marked as confirmed, until a reset. | PRD FR-20; PRD-Add §3 |
| N7 | **Chase overdue shipments** (job, build step 3) | Each overdue shipment with supplier, parts, units, value, days on the way (18 shipments, 9,507 units, $50,882.50). Those carrying a short part or a part short today first. Marks the selected shipments as chased, with the time. Leaves when none is unchased. | PRD FR-21 |
| N8 | **Storm warning** (warning, build step 4) | One per humid period starting within 48 hours. Start (a real date and time), duration, highest forecast humidity; shippable stock of soft goods in units and dollars by category; source (the weather source or the recorded sample) and the time of the data; assumption note (outdoor air, no reading from inside). Names no place in the warehouse, costs no option. | PRD FR-22 |
| N9 | **Pack list** (build step 3) | The plan a "short today" decision produces: which sales order lines get the part and which wait. Opens from the decision log entry. It is a plan; stock on hand does not change. | PRD §3, FR-15, UJ-1 |
| N10 | **Decision log** | Every approved decision and confirmed job, newest first. Per entry: clock time, as-of date, who decided, channel (Sam's screen or the MCP server), the decision or job, option chosen, the option's stated effect at the time, whether the action succeeded. Also entries for a settings change to the minimum days, a failed action, and an Undo. Undo of the most recent action lives here (build step 2b). Kept until a reset. | PRD FR-23, FR-45 |
| N11 | **Warehouse KPIs** | Beneath the decision list. Build step 1: share of stock expiring within 3 weeks; expired stock; late sales orders; revenue by basket; on-time share by supplier; overdue shipments; humidity now with the forecast peak. Build step 2a adds shippable stock under the current minimum days and the value on order for covered parts [A-27]. Each KPI's definition one step away. | PRD FR-24, FR-27, FR-28 |
| N12 | **Settings** | Seven settings with current values, "beside the figures it affects": Minimum days 21; Soft goods categories Cookies and Candy [A-22]; Humidity threshold 90% relative humidity; Shortest humid period 12 hours in a row; How far ahead a storm warning looks 48 hours [A-23]; Large amount $10,000 [A-20]; On-time share below which a supplier is unreliable 75% [A-21]. Only the minimum days can be changed on Sam's screen [A-26]. Each setting appears with the build step that brings its figures. | PRD FR-33 |
| N13 | **Health view** (build step 4) | "The part of Sam's screen that shows the state of each data feed": per feed (the weather feed and each data load) the time of the last good reading or load and errors over the last 24 hours by type (no answer, a refused connection, an answer that could not be read). "For Sam, the health view shows one label": stale after 3 hours, beside the humidity figures [A-36]. | PRD §3, FR-31 |
| N14 | **Demo script** (online demo) | The short list of steps shown on Sam's screen. | PRD §3, FR-36 |

### 4B. Named in the sources: other touchpoints

| # | Surface | Must show or let the person do | Requirement |
| --- | --- | --- | --- |
| N15 | **IRIS BI dashboards and pivot tables** | Opened from Sam's screen, over the same cubes. At least one dashboard shows supplier, expiry, and sales figures that agree with the KPIs. No manual setup. Viewing only on the online demo. | PRD FR-29, FR-38 |
| N16 | **Assistant demonstration** (online demo only, build step 6) | A separate piece beside OcuDocket where a visitor asks an AI assistant about the decision list. Reached by a link from Sam's screen, labeled as a demonstration of the MCP server. Says in plain words when the cap is reached, the model does not answer, or a limit is hit. Each visitor limited to a stated number of messages [A-39]. "Must not look like a part of Sam's screen." | PRD FR-46; PRD-Add §7 |
| N17 | **OcuDocket's REST API** (API only) | Everything Sam's screen shows and does: the decision list, one decision with its options, Approve, the strip, Confirm, the decision log, Undo, the KPIs with definitions, the settings, the next-expiring-lot call. Errors: a plain message and a code. | PRD FR-41, FR-25 |
| N18 | **MCP server** (API only, build step 6) | Tools: the decision list; one decision; the next-expiring lot; on-time share by supplier; the storm warning; Approve (only when the request names the option and repeats its amount). No Undo. | PRD FR-42, FR-43, FR-45 |
| N19 | **Canned request** (terminal) | One command: starts the MCP server, lists its tools, calls the decision list tool, prints the answer. | PRD FR-44 |
| N20 | **Install** (terminal) | One command. Reports each check as it passes; a failed check stops with a plain message naming the check; prints the address of Sam's screen and the account's name. | PRD FR-32 |
| N21 | **Reset** (one command; also offered on Sam's screen on the online demo) | Returns OcuDocket to its state just after the install, on the as-of date given. | PRD FR-34, FR-37 |
| N22 | **README** | TL;DR; install steps; a section for the four tasks with one step and one expected answer each; what the data supports; the bonus table; "Why I built this"; KPI definitions; the back-test; how to generate a dataset. | PRD §7, FR-28, FR-40 |
| N23 | **Open Exchange listing** | TL;DR identical to the README's; the link to the online demo. | PRD §7, UJ-4 |
| N24 | **Video and articles** | Video of five minutes or less; two articles. The owner's. | PRD §7 |
| N25 | **Printable Monday briefing** (build step 7, only if time allows) | Not specified. | PRD §9, §9.3 |

### 4C. Implied by a requirement but not named

| # | Implied surface or state | What the requirement asks | Requirement |
| --- | --- | --- | --- |
| I1 | Sign-in on a local install | Sam signs in once with an account the install creates; Sam's screen then opens on the decision list. None on the online demo. | PRD FR-3; PRD-Add §7 |
| I2 | Top line | "Data as of Friday, December 11, 2026" and the number of open decisions, visible without scrolling at 1024 by 768. On the Monday date, an assumption note that the dataset cannot know what arrived after the snapshot date. | PRD FR-1, FR-2, FR-3, UJ-1 |
| I3 | A decision in one line, and a decision opened | "The first decision with its deadline, its money at risk, and its recommended option in one line" without scrolling; journeys say Sam "opens" a decision. | PRD FR-3, UJ-1, UJ-4 |
| I4 | What is behind a figure | For a count or sum, the rows (lots, sales order lines, purchase order lines, shipments) that add up to it; for a share, its two figures; for a forecast figure, supply against need week by week through the horizon. Rows in plain words with the as-of date [A-35]. | PRD FR-7 |
| I5 | Large-amount step | Shows the option's or job's name and amount and waits for Sam to agree. Not agreeing changes nothing and logs nothing. A leave-as-is option never asks. An Undo of a large amount asks too. | PRD FR-9 |
| I6 | Progress indication | Within 1 second of Approve; the product's decision call "always takes about 5 seconds". UJ-1 calls it "a progress line". | PRD FR-10, §4.3 |
| I7 | Failure message | Plain words, with what to do next; the decision stays and can be approved again; never a raw error. | PRD FR-10, §5 |
| I8 | "Already approved elsewhere" refusal | A second Approve is refused with a plain message and the decision list refreshes. | PRD FR-11 |
| I9 | Empty states | Nothing due today: Sam's screen says so. No decision left (online demo): says so and offers a reset. | PRD FR-4, FR-37 |
| I10 | KPI definition | What is counted, against which date, what is left out, one step from the KPI. | PRD FR-28 |
| I11 | Ways into the four tasks | One step each from Sam's screen. Task 1: per supplier the delivered count, on-time count, on-time share to one decimal place, with the definition. Task 3 before build step 4: the issue shown with the humidity figures "among the four tasks", no soft goods figure. What stands for task 2 (an API) on Sam's screen is not said. | PRD FR-3, FR-24, FR-25, FR-26 |
| I12 | As-of date switch (build step 2b) | Switch between the snapshot date and the Monday date; a message that the data, the decisions, and the decision log will be cleared; on the online demo it must say the switch resets the demo for everyone. | PRD FR-2, FR-37; PRD-Add §7 |
| I13 | Undo control (build step 2b) | On the most recent action only, in the decision log; the undone entry stays visible, marked as undone. | PRD FR-45; PRD-Add §7 |
| I14 | "Sam decides everything" line | One line on Sam's screen. | PRD FR-3 |
| I15 | Online demo reset information | Time of the next timed reset (every 30 minutes); the reset offer; when a reset or switch is refused, the time of the next timed reset "in place of the control, with a plain reason". | PRD FR-37; PRD-Add §7 |
| I16 | Reset messages | "A reset is in progress" for up to 60 seconds; a plain message that the online demo was reset, for a visitor who had the screen open across a reset. | PRD FR-34, FR-37 |
| I17 | Link to the assistant demonstration | On Sam's screen on the online demo. | PRD FR-46, UJ-4 |
| I18 | Humidity source and age labeling | Every humidity figure carries its source and its time; recorded sample figures labeled as recorded with that time; last good reading with its time and age when the source fails. | PRD FR-30, §4.8; PRD-Add §7 |
| I19 | Dashboard unavailable message | A visitor who cannot get a dashboard (license used up) sees a plain message; Sam's screen still opens. | PRD FR-38 |
| I20 | Password gate before the release | "Until the release, the online demo can be reached only with a password." | PRD FR-36 |
| I21 | Owner's alert when the demo is down | "A check outside the server tells the owner when the online demo does not answer." Channel not stated. | PRD FR-38 |
| I22 | Shipment rows | Wherever a shipment on the way is shown: its estimated arrival; an overdue shipment shows "longer than any delivery on record"; a chased shipment shows as chased, with the time. | PRD FR-21 |

## 5. Requirements with UI consequences

### 5A. By requirement

| ID | One-line paraphrase | Build step |
| --- | --- | --- |
| FR-1 | The as-of date is visible behind every figure; every part of Sam's screen shows "Data as of Friday, December 11, 2026" on a fresh install. | 0 |
| FR-2 | Sam can switch between the snapshot date and the Monday date; the switch is a reset and asks first; the Monday date carries an assumption note. | 2b |
| FR-3 | One screen, nothing to configure; as-of date and count of open decisions above the fold at 1024 by 768; first decision in one line; no internal identifiers; one line that Sam decides everything; four tasks one step away. | 0, 2a, 1 |
| FR-4 | Decision list grouped today / this week / later, then by money at risk, ties by earlier deadline; jobs and warnings never in it; empty groups hidden except "today". | 2a |
| FR-5 | A decision shows what is at risk, the deadline, every option with its effect in dollars and units or lines (and a date where one applies), one recommended option with reason and numbers, and always a leave-as-is option. | 2a |
| FR-6 | Assumption notes sit beside the numbers they affect, "not in a footnote or in another part of Sam's screen"; forecast-based decisions say so and offer a cautious option; no substitute part. | 2a |
| FR-7 | Sam can open what is behind any figure in a decision or a job. | 2a |
| FR-8 | After Approve the decision leaves the list and every affected figure shows its new value without a reload. | 2a |
| FR-9 | A large amount shows the name and the amount and waits for Sam to agree. | 2a |
| FR-10 | Progress within 1 second; result within 10 seconds in 9 of 10 cases [A-25]; a failure is said in plain words, the decision stays, the log records it. | 2a |
| FR-11 | All open decisions, jobs, and KPIs are recomputed after any action; a second Approve is refused plainly; items whose condition no longer holds leave Sam's screen. | 2a |
| FR-12 | A settled decision does not come back (unless undone); the cautious option of "order short parts" raises a new decision for the remainder; a warning whose condition returns is raised again. | 2a, 3, 4 |
| FR-45 | Undo of the most recent action from the decision log; the decision or job returns open; entries marked as undone; newest first only; Sam's screen only. | 2b |
| FR-13 to FR-17 | The content of the five decisions (table 5B). | 2a, 3 |
| FR-18 | The strip holds jobs and warnings apart from the list: 2 jobs (2a), 3 jobs (3), 3 jobs and 1 storm warning (4). | 2a to 4 |
| FR-19 | Remove expired stock: lot list, selection, packaging exception. | 2a |
| FR-20 | Pack-first list: lots in order of last day to ship; confirmed list stays, marked as confirmed. | 2a |
| FR-21 | Chase overdue shipments: list, priority order, selection, chased mark with time; estimated arrival wherever a shipment is shown. | 3 |
| FR-22 | Storm warning content, source and time, assumption note, and when it leaves. | 4 |
| FR-23 | Decision log fields; "who decided" is the signed-in user, "Demo visitor", or the MCP server's account. | 2a |
| FR-24 | Supplier on-time KPI: delivered count, on-time count, share to one decimal place, definition shown. | 1 |
| FR-26 | Task 3's check shows the recorded sample's issue and the latest live reading with its time, or says the source has not answered yet. | 1 |
| FR-27 | The KPI set beneath the decision list; late sales orders definition shown "because another reading gives 113". | 1, 2a |
| FR-28 | Every KPI's definition is one step away. | 1 |
| FR-29 | IRIS BI dashboards and pivots open from Sam's screen. | 1 |
| FR-30 | Humidity always shown with source and age; every part of Sam's screen loads with the network disconnected. | 1 |
| FR-31 | Health view; for Sam one "stale" label beside the humidity figures. | 4 |
| FR-33 | Every setting that changes a figure is visible with its current value beside the figures it affects; only the minimum days is changeable. | 2a |
| FR-34 | During a reset Sam's screen says a reset is in progress, usable again within 60 seconds. | 2a |
| FR-36 | Online demo: no sign-in, demo script on Sam's screen. | 2a |
| FR-37 | Online demo: next reset time shown; reset offered when no decision is left; a visitor's reset or switch refused within five minutes of another visitor's action; plain message after a reset. | 2a |
| FR-38 | A visitor reaches only Sam's screen, the REST API, IRIS BI for viewing, and the assistant demonstration. | 2a |
| FR-41 | Sam's screen uses no call outside the documented contract; on a local install every call needs the sign-in. | 1, 2a |
| FR-46 | Assistant demonstration: link, label, plain messages on limits. | 6 |

### 5B. What each decision must show

| Kind (deadline, money at risk) | Shows | Options | Assumption notes | After Approve |
| --- | --- | --- | --- | --- |
| **Shipping rule** (Dec 12; $96,135) FR-13 | Stock not expired but expiring within the current minimum days: 54 lots, 64,569 units, 52.6% of stock on hand. | Keep the current minimum days (21): recommended, leave-as-is, and cautious. 14 days saves 5,906 units, $31,661, leaves stores 10 days. 7 days saves 11,689 units, $61,855, leaves 3. 0 "pack until expiry" saves 18,129 units, $96,135, leaves none. | Savings rest on the demand forecast; the contest states the 3-week rule as given; no minimum days saves the rest of the expiring stock. | Minimum days changes and stays until Sam changes it. Shippable stock, the pack-first list, and dependent decisions update (14 days: 53,123 to 70,248 units). |
| **Stop buying** (Dec 13; $343,457.50) FR-14 | The ten covered parts by name; 212 lines and $415,894.50 on order; 172 lines, 48,640 units, $343,457.50 can still be stopped. | Cancel those lines (recommended). Defer them to after the horizon (cautious). Keep everything (leave-as-is). | Cover rests on the demand forecast; received goods carry no expiry date in the data; nothing in the data says an order can be canceled or deferred, or at what cost. | Value on order for covered parts falls by the amount (to $72,437.00). |
| **Short today** (Dec 11; $499.90) FR-15 | Candy canes: 70 on hand, 86 needed; 139 sales order lines due. Shipments on the way carrying the part, each with its estimated arrival. Says ordering more cannot help today. | By revenue per unit: 131 ship, 8 wait ($279.92), recommended. Oldest first (leave-as-is): 129 ship, 10 wait ($499.90). Each shows lines that ship, lines that wait, revenue of each group. | (Pack list is a plan; stock on hand does not change.) | Pack list recorded; listed shipments past their requested delivery date marked as chased (one, 440 candy canes). |
| **Order short parts** (Dec 14; $145,315.20) FR-16 | One decision for all short parts. Per part: shortfall through the horizon, order-by date, the short day it is worked from. Dark Chocolate Santas (order-by December 14) and Gingerbread Cookies (December 27). A short day no order can prevent shown as a fact: Santas short by 212 on Monday, December 14, for one day; deliveries due December 15 close it. Supplier named with its on-time share. | Order the full shortfall ($55,322.50). Order only through the end of the current month (cautious; figure to be established by tests). Order nothing (leave-as-is; shows the forecast revenue not built). Recommended: the full order when it costs less than the forecast revenue it protects, otherwise the cautious option. | Shortfall exists only against the demand forecast, shown beside the open sales orders (10,152 baskets forecast against 916); every supplier supplies every part at the same price; ordering cannot help the unpreventable short day. | One purchase order per part. A short day before the delivery date remains shown. After the cautious option, a new decision for the remainder. |
| **Move suppliers** (Dec 12; $131,166.50) FR-17 | Unreliable suppliers with their records: Golden Oven Bakery, on time for 186 of 292; Prairie Crunch Snacks, 159 of 267. | Move the lines for short parts and parts short today: 12 lines, $8,233 (recommended). Move all lines with unreliable suppliers: 80 lines, $131,166.50. Leave as is. Each shows lines, units, dollars moved, and lines expected late. | Price and parts are identical across suppliers; nothing in the data says an order can be moved; the move only reduces a risk and closes no shortfall. | Value on order with unreliable suppliers falls by the amount. |

Order of importance inside a decision: what is at risk, the deadline, the recommended option and its reason, the other options with their effects, the assumption notes beside the numbers. (PRD-Add §7)

### 5C. States

| State | What the sources require | Source |
| --- | --- | --- |
| Loading | The decision list visible within 3 seconds of opening [A-25]. "Every wait longer than 1 second shows progress." | PRD §5 |
| In progress | Progress within 1 second of Approve; the decision call always takes about 5 seconds. | PRD FR-10, §4.3 |
| Empty | "Today" empty: say so. No decision left on the online demo: say so and offer a reset. Other empty groups hidden. | PRD FR-4, FR-37 |
| Error | Never a raw error; plain words with what to do next. A failed action leaves the data as it was and the decision open. | PRD §5, FR-10 |
| Stale or offline data | Last good reading with its time and age; "stale" label after 3 hours; recorded sample labeled as recorded; every part loads with no network. | PRD FR-30, FR-31 |
| Conflict | Already approved from another session or through the MCP server: refused plainly, list refreshes. | PRD FR-11 |
| Risky action | Large amount ($10,000 or more) asks first, also on Undo; switching the as-of date asks first. | PRD FR-9, FR-2 |
| Permissions | None: "no second user, and no roles or permissions". One account on a local install; no sign-in on the online demo. | PRD §8, FR-3 |
| Reset | "A reset is in progress" for up to 60 seconds; "the online demo was reset" message. | PRD FR-34, FR-37 |
| Feature not yet built | No control, call, or message for Undo or the switch before build step 2b works. | PRD §9.2; PRD-Add §6, §7 |

### 5D. Non-functional requirements a person would notice (PRD §5)

- **Same answer everywhere:** figures identical on every machine and day; weather is the exception and carries its source and time.
- **Works without the weather source:** every part of Sam's screen loads with no network.
- **Tablet first:** touch; 768 by 1024 upright and 1024 by 768 on its side; also a laptop; body text at least 18 pixels; touch targets at least 44 pixels; text contrast WCAG 2.1 AA; current Safari, Chrome, Edge, Firefox [A-30].
- **Plain language:** English only; plain words; no internal identifiers; the glossary's vocabulary everywhere on Sam's screen.
- **Never looks frozen or broken.**
- **Speed targets:** progress 1 second; Approve result 10 seconds (9 in 10); decision list 3 seconds; reset 60 seconds; task 3's issue 2 minutes; install 5 minutes with the image present; demo script 3 minutes or less.
- **License:** 8 concurrent users; each signed-in session on a local install uses one.
- **Counter-metrics:** more decisions is not better (SM-C1); time to decide must not be shortened by hiding the reason, the numbers, or an assumption note (SM-C2). (PRD §10)

## 6. Platform and technology constraints on the UI

| Topic | What the sources state | Source |
| --- | --- | --- |
| Form factor | One web screen. Tablet first, by touch, upright and on its side; also a laptop. A phone layout is build step 7, "only if time allows", not specified. | PRD §5, §9 |
| Browsers | Current Safari, Chrome, Edge, Firefox [A-30]. | PRD §5 |
| Front-end framework or UI library | **Not stated in any source.** | — |
| How the screen is served | Open, for the architecture. Contest Planner's recommendation: static files served by the instance's own web server (the image has one, on port 52773), no extra container. The IPM package must be able to install the screen. | PRD §11 Q8, FR-35; Handoff §6, §9 Q4 |
| Data access | Sam's screen uses only OcuDocket's REST API, and "no call that is not in the contract". Figures update "without a reload". | PRD FR-41, FR-8 |
| Authentication | Local install: one account the install creates, stated in the README, name and password changeable at install [A-38]. Online demo: no sign-in; behind a password until the release. Which roles the account needs is open. | PRD FR-3, FR-36, §11 Q10 |
| Hosting | A public instance shared by all visitors, on a 4 GB server, reset every 30 minutes, measured with 10 visitors at once. Whether a public demo is allowed under the license is unanswered. | PRD FR-37, FR-38, §11 Q2 |
| Telling visitors apart | Needed for the five-minute rule with no sign-in; open, for the architecture. | PRD §11 Q12 |
| License | Community Edition: 8 concurrent users. Anonymous REST calls used none in testing. An IRIS BI page opens a session of its own, so dashboards can use up the license. | PRD §5, §11 Q9; PRD-Add §6; Handoff §6 |
| IRIS BI | The product's own pages; need one setting enabled on the namespace's web application. On a local install a sign-in may stand between Sam's screen and the dashboards. How they open is open. | Handoff §4; PRD FR-29, §11 Q9 |
| The Workbench tool | Never used at run time and never exposed (in testing it gave its access token to any visitor). | PRD FR-29; Handoff §4 |
| The product's own UI | "It ships empty: no data, no KPIs, no screens. The product has no end-user interface of its own." | Handoff §6 |
| Node.js | The image has none; the MCP server runs outside the product's container. | PRD §6.1; Handoff §6 |
| Assistant demonstration | Separate piece on the demo server; model Claude Sonnet 5.5; $10 a day cap; the model can decline a request (same plain message as an unavailable model). | PRD FR-46; PRD-Add §6 |

Tested facts that limit what the UI can show or how it behaves:

- The decision call always takes 5 seconds. (Handoff §5)
- By default the product is slow: the production polls every 30 seconds and the status is stamped once a minute; tuned, an analysis completed in 1.6 seconds. How soon the product's cubes and KPIs show a change was not measured (the scheduled task runs every minute; FR-10 allows 10 seconds). (Handoff §5; PRD §11 Q1)
- A single data change took 5 to 9 milliseconds; canceling 172 lines took 1.1 seconds. (PRD-Add §8)
- The product does not record who decided or when; the decision log is OcuDocket's own. (Handoff §5; PRD §4.6)
- The product's option record is small (cost, time, 512 characters of text); richer detail is kept by OcuDocket. (Handoff §5)
- The product raises one issue per KPI and record, once; how an undone decision comes back is an open design. (Handoff §5; PRD §11 Q7)
- The product's KPI API returns whole percentages rounded up; OcuDocket computes its own ratio from the counts. (Handoff §4)
- The product's shipped analytics use the wall clock; hence the as-of date. (Handoff §6; PRD §4.1)
- The weather source failed on about a third of calls; one call returns the current humidity and 72 hourly values for three days ahead. At the 90% and 12-hour default, the live feed "may show no storm warning for weeks". (Handoff §4; PRD-Add §5.4, §6)
- What the data does not hold: lot numbers (a lot is an inventory row), storage zones, a humidity sensitivity flag, readings from inside the warehouse, substitute parts, expiry dates on received goods, whether an order can be canceled, deferred, or moved, or at what cost. The "committed" dates and the ETA field carry no information. (PRD §1.1, §3; Handoff §3, §6)
- The product's inventory prediction is unusable for this data. The what-if works but "reaches the issue in a thin form". (Handoff §5, §8)
- Not tested: calls as an account other than the superuser; two writers changing the same row. (PRD-Add §8)

## 7. Visual or brand statements

**The sources give no visual or brand direction beyond size, contrast, and "plain".** There is no statement on color, typeface, logo, icons, imagery, layout style, or any existing styling to match.

What they do say:

- **Name:** OcuDocket ("The name is OcuDocket."). No meaning, logo, or tagline is given. (Handoff §2)
- **Look and feel:** "one screen, in plain words and large type, that works on a tablet". (PRD §4.2; Brief "The Solution"; Handoff §2)
- **Measurable targets:** body text at least 18 pixels; touch targets at least 44 pixels; text contrast WCAG 2.1 AA [A-30]. Visual targets are checked "by rehearsal or by reading", not by automated tests. (PRD §5)
- **Things to avoid, as stated:**
  - A dashboard-first screen: "A dashboard shows Sam what is wrong and leaves Sam to work out what to do." (PRD §1)
  - A long list: "nine equal rows weaken the short list"; jobs and warnings sit apart "so the list stays short". (Brief-Add "Options considered"; PRD §4.5)
  - Assumption notes in a footnote or in another part of Sam's screen. (PRD FR-6)
  - Anything that looks frozen or broken; a raw error; an error in place of the strip. (PRD §5, UJ-2)
  - Internal identifiers on Sam's screen. (PRD FR-3)
  - The assistant demonstration looking like a part of Sam's screen. (PRD-Add §7)
  - A recorded-sample figure reading as today's weather. (PRD-Add §7)
  - The unpreventable short day reading "as a reason to hurry the order". (PRD-Add §7)
- **Existing styling:** the product has no end-user interface of its own; IRIS BI dashboards are the product's pages. Whether Sam's screen should match either is not addressed. (Handoff §6)

## 8. Voice and terminology

- **Rule:** the PRD's glossary "fixes the vocabulary"; "the vocabulary of section 3 everywhere on Sam's screen". (PRD §0, §3, §5)
- **Tone stated:** plain words; "plain statements of doubt"; a failure "in plain words with what to do next"; English only. (PRD §1, §5)
- **Words to keep:** "decision", "job", "warning", "to do and watch". (PRD-Add §7)

### Product vocabulary (PRD §3)

| Term | Meaning |
| --- | --- |
| Sam's screen | OcuDocket's one web screen. |
| Decision | A real choice for Sam: a problem with two or more options. Five kinds. |
| Option | One course of action, with its effect in money, units, and dates. |
| Recommended option | The one option OcuDocket's rules select, shown with its reason. |
| Leave-as-is option | The option that changes nothing, with its consequence stated. |
| Cautious option | In a forecast-based decision, an option that commits less in case the forecast is wrong. |
| Assumption note | A plain sentence beside a number that says what the data cannot show or what was assumed. |
| Decision list | The open decisions, in order. |
| Deadline; deadline group | The date a decision must be made by; today, this week, or later. |
| Money at risk | The dollar value a decision puts in play; orders decisions inside a deadline group. |
| Amount; large amount | The dollar effect of an option or a job; an amount at or above a set figure ($10,000). |
| Approve | Choosing one option of a decision. |
| Confirm | Completing a job, which applies its action. |
| Action | The change an approved option or confirmed job makes to the data. |
| Settled | Said of a decision once an option is approved. |
| Undo | Reversing the most recent action, from the decision log. |
| Strip | The "to do and watch" part of Sam's screen; holds jobs and warnings. |
| Job | Work with little to choose; one action. |
| Warning | A condition to watch; no action. |
| Pack-first list | The job that lists the lots to pack first this week. |
| Pack list | The plan a "short today" decision produces. |
| Storm warning; humid period | The warning raised for a humid period; a run of hours at or above the humidity threshold (default 90% for 12 hours). |
| Soft goods | The part categories treated as sensitive to humidity (default Cookies and Candy). |
| Decision log; channel | The record of each approved decision and confirmed job; where an entry came from (Sam's screen or the MCP server). |
| Health view; data feed | The part of Sam's screen showing the state of each data feed; the weather feed and each data load. |
| Snapshot date; as-of date; Monday date; horizon | The date the dataset calls "now" (Friday, December 11, 2026); the date OcuDocket treats as today; the first Monday after (December 14, 2026); the date through which supply is compared with need (January 31, 2027). |
| Part; basket; lot | Something CrunchCo buys and stocks; something CrunchCo packs from parts and ships to stores; one inventory row (no lot numbers). |
| Sales order line; purchase order line | A line of a store's order for a basket; a line of CrunchCo's order to a supplier for a part. |
| Stock on hand; expired stock; shippable stock | All lots including expired; lots whose expiry date is before the as-of date; lots not expired that can ship under the minimum days. |
| Minimum days; 3-week rule | A lot can ship only if it expires later than that day plus the minimum days; the default of 21. |
| On the way; on order | Shipped by the supplier and not yet received; on a purchase order line not yet shipped. |
| Need; short part; short day; part short today; covered part | See PRD §3; each definition is a binding rule. |
| Order-by date; order lead time | The last day an order still arrives in time; 8 days. |
| Overdue shipment; estimated arrival; chased | On the way at least as long as the longest delivery on record (7 days); ship date plus 3 days; marked by Sam as followed up, with the time. |
| On-time share; unreliable supplier | Delivered shipments on or before the requested delivery date as a share of delivered; below 75%. |
| Reset; online demo; demo script; assistant demonstration; canned request | See PRD §3. |

### Literal on-screen wording the sources quote

- "Data as of Friday, December 11, 2026" (PRD FR-1, UJ-1)
- "5 decisions" (PRD UJ-1)
- "Today" (PRD UJ-1); deadline groups "today", "this week", "later" (PRD FR-4)
- "to do and watch" (PRD §3)
- "longer than any delivery on record" (PRD FR-21)
- "Demo visitor" (PRD FR-23)
- Marks: "chased", "confirmed", "undone", "stale", "recorded" (PRD FR-21, FR-20, FR-45, FR-31, FR-30)
- "pack until expiry" for a minimum days of 0 (PRD FR-13)
- Kind names used in the PRD: Shipping rule, Stop buying, Short today, Order short parts, Move suppliers (PRD §4.4). Whether these are on-screen titles is not said.

### Formats seen in the sources' figures (not stated as rules, except FR-24)

- Dates with weekday in long US form; dollars with and without cents ($415,894.50, $91,446); units with thousands separators; percentages to one decimal place (FR-24 requires this for the on-time share).
- Figures are rounded from fractional units: "a difference of one unit or one dollar is not an error". (PRD-Add §1)
- Weather uses a real date and time; every other figure uses the as-of date. (PRD FR-22, §4.8)

### Sensitive wording

No legal or regulatory regime is named. The sources do set rules for public text, which cover the repository, the README, the listing, the articles, and the video (PRD §6.3; Brief-Add "Cautions for anything we publish"; Handoff §10):

- OcuDocket is never said to contain a model. A model appears only in demonstrations of the MCP server.
- The MCP server is never called the first; the wording is "we found none as of November 28, 2026".
- When "Human-in-the-loop decision support" is quoted, the same sentence says OcuDocket's analysis is rule-based.
- No other contest entry or entrant is named; OcuDocket is never said to be the only entry with a decision step.
- No claim that people trust rule-based recommendations more than a model's. Alert-fatigue figures are left out or sourced. "Last mile" is not attributed to the vendor.
- InterSystems source is never quoted or pasted; a class or method is cited by name.
- The build method is stated as the BMAD Method, with Claude Code as the development agents.
- On screen: no option suggests a substitute part (FR-6); the storm warning "claims nothing more" than the exposure (FR-22).
- Vendor phrases recorded for reuse as written: "Human-in-the-loop decision support", "See, understand, optimize, and act.", severity "How big an impact is it for the business?", urgency "How time-critical is the issue?" (Brief-Add "The vendor's own wording")

## 9. Concern scan

| Concern | What the sources state |
| --- | --- |
| Accessibility | Body text at least 18 pixels, touch targets at least 44 pixels, text contrast WCAG 2.1 AA, "large type" [A-30]. Keyboard use, screen readers, focus, zoom, and color independence: not mentioned. (PRD §5) |
| Platforms | Web. Tablet first (768 by 1024 and 1024 by 768) and a laptop. Current Safari, Chrome, Edge, Firefox. Phone layout only in build step 7. Install runs on macOS, Linux, and Windows through WSL 2. (PRD §5, §9, FR-32) |
| Brand | The name OcuDocket only. Otherwise not mentioned. |
| Regulated language | No regulation named. Public-text rules in PRD §6.3 and Brief-Add "Cautions" (section 8 above). |
| Motion | Not mentioned, beyond progress within 1 second and "a progress line shows for a few seconds". (PRD FR-10, UJ-1) |
| Internationalization | "English only." "No ... language other than English." Dollars and US-form dates in every example. Time zone for displayed clock times: not mentioned. (PRD §5, §8) |
| Dark mode | Not mentioned. |
| Offline | "Once OcuDocket is installed, every part of Sam's screen loads with no network. Only fresh readings from the weather source are missing." Recorded sample loaded at install and reset. Use with the browser cut off from the instance: not mentioned. (PRD §5, FR-30) |
| Content density | One screen; a short list is the point (SM-C1); as-of date and decision count without scrolling at 1024 by 768; first decision in one line; jobs and warnings apart; KPIs beneath; nothing hidden to save time (SM-C2). (PRD FR-3, §4.5, §10) |
| Input modalities | Touch on a tablet; a laptop (pointer and keyboard not discussed). No voice. An AI assistant through the MCP server is a second channel. (PRD §5, §4.13) |
| Notifications | "No messages outside Sam's screen. No email, text message, or push notification" [A-32]. Warnings appear in the strip. The owner alone gets an outside check when the demo is down; channel not stated. (PRD §8, FR-38) |

## 10. Scope boundaries

Explicitly out (PRD §8, §2.2; Brief "Scope and Cut Line"; Handoff §8 "Won't"):

- No AI model or chat inside OcuDocket. The assistant demonstration is a separate piece and "is not part of OcuDocket".
- No hand-off to another role: no purchasing approval, no second user, no roles or permissions.
- No administrator setup; nothing to configure before first use.
- No free exploration of the data on Sam's screen (IRIS BI serves that "in passing").
- No substitute parts.
- No redo, and no Undo out of order. No Undo through the MCP server.
- No record of packing, shipping, or receiving [A-32]. The pack list is a plan.
- No forecast of its own; no use of the product's inventory prediction.
- No costing of storm options; the storm warning names no place in the warehouse.
- No messages outside Sam's screen [A-32].
- No dependence on the Workbench tool; it is never exposed. No product administration pages, free queries, or cube changes for a demo visitor.
- No live connection to a business system. No second warehouse. No language other than English.
- Only the minimum days can be changed on Sam's screen; the other six settings are set at install [A-26].
- No sign-in on the online demo.

Planned, and cut from the end if time runs out (PRD §9):

| Build step | Contents | Standing |
| --- | --- | --- |
| 0, 1, 2a | Shell of Sam's screen, as-of date, the four tasks, deciding on expiring stock (shipping rule, stop buying, remove expired stock, pack-first list), decision log, settings, reset, online demo | **Must ship** |
| 2b | Undo, then switching the as-of date | Planned; may ship after build step 3 or not at all; Sam's screen shows no control for either before it works |
| 3 | Short today, order short parts, move suppliers, chasing overdue shipments, the IPM package | Planned |
| 4 | Storm warning, health view | Planned |
| 5 | Second dataset, back-test, "polish from a full walk of the demo script" | Planned |
| 6 | MCP server, canned request, assistant demonstration | Planned; cut first |
| 7 | One what-if, a printable Monday briefing, a phone layout | "Only if time allows"; not specified; each needs its own short specification |

- With the must-ship set alone, Sam's screen has 2 decisions (both "this week"), nothing due today, 2 jobs, no storm warning, and no Undo. (PRD FR-4, FR-18; PRD-Add §4, §7)
- The dates: build steps 0 and 1 by about December 6; build step 2a by December 10; feature freeze December 16. "The real limit is how soon the UX work, the architecture, and the epics are done." (PRD §9)

## 11. Open items aimed at UX

53 items: 17 notes for the UX work, 18 tagged assumptions, 13 open questions, 5 deferred or unworked items.

### 11A. Notes for the UX work (PRD-Add §7). These are instructions, not questions.

1. The first part of Sam's screen must answer "what needs me today" without a scroll. (FR-3)
2. With build steps 0 to 2a only, nothing is due today; Sam's screen must say so plainly and lead to the two decisions under "this week". (FR-4)
3. A local install opens on a sign-in; the online demo does not; the demo script must not mention signing in. (FR-3, FR-36)
4. A decision shows, in order of importance: what is at risk, the deadline, the recommended option and its reason, the other options with their effects, the assumption notes beside the numbers.
5. The decision call takes about 5 seconds: show progress, "and then show what changed, in numbers". (FR-10)
6. The shipping rule decision recommends keeping 21 days; the lower options still need "the clearest reasoning on Sam's screen": what each saves and the shelf life it leaves stores. Relaxing it is "the boldest choice OcuDocket offers". (FR-13)
7. The order for Dark Chocolate Santas goes to Ribbon & Box Packaging; the assumption note must make plain why, "or it will look like an error". (FR-16)
8. The short day no order can prevent is shown as a fact, apart from the options, and "must not read as a reason to hurry the order". (FR-16)
9. Undo and the switch arrive with build step 2b; Sam's screen must be complete without them and shows no control for either before it works. (PRD §9.2)
10. Undo lives in the decision log, on the most recent action only; an undone entry stays visible, marked as undone. (FR-45)
11. The message before switching the as-of date "must be unmistakable"; on the online demo it must say the switch resets the demo for everyone. (FR-2, FR-37)
12. When a reset or switch is refused on the online demo, Sam's screen shows the time of the next timed reset in place of the control, with a plain reason. (FR-37)
13. The as-of date is visible everywhere on Sam's screen. (FR-1)
14. Words to keep: "decision", "job", "warning", "to do and watch". No internal identifiers. (FR-3)
15. Humidity figures carry their source and time; a recorded-sample figure must not read as today's weather. (FR-30)
16. The storm warning says its forecast is for outdoor air and that the data has no reading from inside the warehouse. (FR-22)
17. The assistant demonstration is reached by a link, is labeled as a demonstration of the MCP server, and must not look like a part of Sam's screen. (FR-46)

### 11B. Tagged assumptions that touch the interface (PRD §12, "Defaults that can change later")

| # | Tag | Assumption | Where |
| --- | --- | --- | --- |
| 18 | A-18 | The online demo goes public unless the organizers say no; resets every 30 minutes; offers a reset when no decision is left. | FR-37, §11 |
| 19 | A-20 | A large amount is $10,000 or more, for decisions, jobs, and an Undo. (Turned down: asking on every decision, which "slows the demo script".) | FR-33; PRD-Add §5.3 |
| 20 | A-21 | An unreliable supplier has an on-time share below 75%. | FR-33 |
| 21 | A-22 | Soft goods default to Cookies and Candy. | FR-33 |
| 22 | A-23 | A storm warning looks 48 hours ahead. | FR-33 |
| 23 | A-25 | The speed targets (1 second, 10 seconds, 3 seconds, 60 seconds, 2 minutes). | FR-10, FR-26, FR-34, §5 |
| 24 | A-26 | Only the minimum days can be changed on Sam's screen. (Turned down: soft goods and the threshold too, since a demo visitor could hide the storm warning.) | FR-33; PRD-Add §5.3 |
| 25 | A-27 | The set of warehouse KPIs and two of their definitions. | FR-27 |
| 26 | A-28 | An expired lot of packaging is not selected for removal unless Sam selects it. | FR-19 |
| 27 | A-30 | The tablet, browser, and accessibility targets. | §5 |
| 28 | A-32 | No messages outside Sam's screen; no record of packing, shipping, or receiving. | §8 |
| 29 | A-33 | The names Jordan, Alex, and Riley, and the details of Sam's morning, are illustration. | §2.3 |
| 30 | A-34 | The demo script passes at 3 minutes or less with one person; 10 visitors at once. | FR-36, FR-38 |
| 31 | A-35 | "Can be checked" means rows behind a count or sum, two figures behind a share, weekly supply against need behind a forecast figure. | FR-7 |
| 32 | A-36 | The health view counts errors over 24 hours in three types; a weather feed is stale after 3 hours. | FR-31 |
| 33 | A-38 | The account's name and password are in the README and changeable at install; the online demo logs "Demo visitor". | FR-3, FR-23 |
| 34 | A-39 | The assistant demonstration can Approve like any MCP client and limits each visitor's messages (number not stated). | FR-46 |
| 35 | A-40 | The install and the online demo's timed reset start on the default as-of date. | FR-2 |

### 11C. Open questions that touch the interface (PRD §11)

| # | Question | Who answers | Bearing on the interface |
| --- | --- | --- | --- |
| 36 | Q1. How fast do the product's cubes and KPIs show a change? | Architecture | Whether KPIs and figures can update within FR-10's 10 seconds. |
| 37 | Q2. Is a public demo allowed under the license? | Organizers (unanswered) | If no, there is no online demo and "the video carries SM-3". |
| 38 | Q3. Which date is "today"? | Organizers (unanswered) | The default as-of date, and every figure on a fresh install, may change. |
| 39 | Q4. How are the bonuses defined? | Organizers | FR-29 (IRIS BI dashboards) is re-read. |
| 40 | Q5. Is a recorded feed acceptable for task 3? | Organizers | Whether the recorded sample's storm warning is shown, or kept for tests only. |
| 41 | Q6. May a model be used in a demonstration? | Organizers (unanswered) | Whether the assistant demonstration and its link exist. |
| 42 | Q7. How does an undone decision come back as an issue? | Architecture | Undo's behavior and timing. |
| 43 | Q8. How is Sam's screen served? | Architecture | Front-end technology choices. |
| 44 | Q9. How do the IRIS BI dashboards open, and what happens when they use up the license? | Architecture | How dashboards are reached, a second sign-in, the unavailable message. |
| 45 | Q10. Which roles does the local account need? | Architecture | Slight: the sign-in. |
| 46 | Q11. Can the online demo also show the canned request's output? | Architecture | A possible extra element on the online demo. |
| 47 | Q12. How does the online demo tell one visitor from another? | Architecture | The five-minute refusal and its message. |
| 48 | Q13. How is a humid period raised as one issue, and do humid hours already past count? | Architecture | What the storm warning gives as start and duration. |

### 11D. Deferred or unworked items

49. Build step 7 (one what-if, a printable Monday briefing, a phone layout): "Each needs its own short specification before work on it starts." (PRD §9.3)
50. Build step 2b may ship late or not at all, so two versions of Sam's screen exist: with and without Undo and the as-of date switch. (PRD §9.2)
51. The per-visitor message limit of the assistant demonstration is not set; the cost per question is to be measured first. (PRD FR-46; PRD-Add §6)
52. Figures a decision must show that are not yet worked: the cautious option of "order short parts" (2,014 Santas, about $6,545, "the tests establish it"); revenue by basket; "lines expected late" for the first move-suppliers option ("Not worked"); several December 14 figures ("Not worked"). (PRD-Add §1.3, §2.2, §2.3, §2.5)
53. The expired Gift Basket & Wrap Set lot (1,766 units, $5,298) is packaging with an expiry date, "which may be a data error worth asking about". (PRD-Add §3)

## 12. Conflicts

### 12A. Between documents (13). The PRD and its addendum are newer and win in every row.

| # | Topic | Earlier version | PRD version |
| --- | --- | --- | --- |
| 1 | Storm warning and pack-first plan | "two of its decision types" (Handoff §2, owner decisions of 2026-11-27) | A warning and a job in the strip, never in the decision list (Brief "The Solution"; PRD FR-4, FR-18) |
| 2 | The Monday date | "the list can also show Monday, December 14" (Brief "Limits and Defaults"; Handoff §6) | Sam can switch to it and decide on it; switching is a reset (PRD FR-2; PRD-Add §5.1, "Changed") |
| 3 | The shipping rule | "Keep or relax the 3-week shipping rule for the peak weeks"; the data study recommended 14 days (Handoff §3; PRD-Add §2.4) | Recommended option is to keep 21 days; a relaxed rule stays until Sam changes it and "does not end by itself after the peak weeks" (PRD FR-13) |
| 4 | Candy cane shipments | "six overdue shipments carry 1,737 more" (Brief "The Problem"; Handoff §3) | That is the December 14 figure. As of December 11: ten shipments carry 2,448; one, with 440, is the only overdue one (PRD-Add §2.1) |
| 5 | Order-by dates and the Santas shortfall | "Order Dark Chocolate Santas by Fri Dec 18" and gingerbread cookies by Dec 29; short "from about Dec 25"; shortfall about 9,500 to 10,200 (Handoff §3) | As of December 11: order-by December 14 and December 27; a one-day short day on December 14; shortfall 10,570 (PRD FR-16; PRD-Add §2.2) |
| 6 | Order of the list | A "short ranked list" numbered 1 to 9 with ordering Santas second (Handoff §3) | Short today; stop buying; order short parts; move suppliers; shipping rule, by deadline group then money at risk (PRD FR-4; PRD-Add §4) |
| 7 | A model on the online demo | "Keep the public online demo free of any model"; "judges cannot try it in the online demo"; "the online demo cannot reach it directly" (Handoff §9 Q10; Brief-Add "Options considered"; Brief "Limits and Defaults") | The assistant demonstration on the online demo, linked from Sam's screen (PRD FR-46; PRD-Add §5.1, "Changed") |
| 8 | Fixing a wrong choice | Only "the demo's timed reset restores the data" (Brief "The Solution"; Handoff §3) | Undo of the most recent action from the decision log, build step 2b (PRD FR-45; PRD-Add §5.1, "Changed") |
| 9 | The must-ship set | Steps 0 to 2 (Brief "Scope and Cut Line") | Build steps 0, 1, and 2a; 2b is planned (PRD §9.1) |
| 10 | Word for the large-amount step | "asks for a confirmation that shows the amount" (Brief "The Solution"; Handoff §2, §8) | "Confirm" is reserved for completing a job; a large amount "waits for Sam to agree" (PRD §3, FR-9) |
| 11 | Word for the strip's action | "What Approve does": write off expired lots, mark a shipment as chased (Handoff §3) | Approve is for decisions; jobs are confirmed (PRD §3) |
| 12 | "Card" | "The card must state two things"; the health view "as a cube, a KPI and a card" (Handoff §7, §8, §9) | The PRD never says "card": "decision"; "a part of Sam's screen" (PRD §3, FR-31) |
| 13 | Domain words | "pickable inventory", "write off", "on the road", "in transit", "store order", "order lines", "good units", "firm order book" (Handoff §3; Brief) | "stock on hand", "remove", "on the way", "sales order", "sales order line", "open sales orders" (PRD §3) |

Resolved by the PRD, not conflicts: how Sam signs in (open in the Brief and Handoff; now a sign-in on a local install and none on the online demo, PRD FR-3); whether the strip goes through the issue flow (now yes, PRD FR-18); soft goods categories (now Cookies and Candy [A-22]).

### 12B. Tensions inside the PRD (5)

1. **Where the settings are.** "Beside the figures it affects" (FR-33) against "Sam can change the minimum days later in the settings" (§4.4) and "a change Sam makes to the minimum days in the settings" (FR-23).
2. **Who the health view is for.** "A person running OcuDocket can see, for each data feed..." (FR-31), "the part of Sam's screen that shows the state of each data feed" (§3), and "For Sam, the health view shows one label" (FR-31).
3. **The lead journey against the must-ship set.** UJ-1 shows "5 decisions" with candy canes under "Today" (needs build step 3) and an Undo (build step 2b). The must-ship screen has 2 decisions and nothing due today (FR-4).
4. **Steps in the demo script.** Four steps (UJ-4, FR-36), plus agreeing to a large amount where the first decision's recommended option has one (FR-36). With build steps 0 to 2a the first decision is stop buying, $343,457.50.
5. **Tag A-23.** Listed as "A storm warning looks 48 hours ahead" and also as the retired "80%, with any run of hours" (§12, two tables).

## 13. Gaps

### 13A. Stated but vague

- "One screen": is it one scrolling page, or one screen from which a decision, the decision log, the pack list, the rows behind a figure, a KPI definition, and the settings open? The sources say "opens" without saying into what.
- "In one line" (FR-3) for the first decision: what else, if anything, shows before a decision is opened?
- "Beside the figures it affects" (FR-33) and "beside the numbers they affect" (FR-6): how close, and what happens on a narrow upright tablet?
- "One step away" (FR-28) and "in one step" (FR-3): what counts as a step?
- "Shows progress" and "a progress line": what does it say during the 5 seconds, and can Sam do anything else meanwhile?
- "Show what changed, in numbers" (PRD-Add §7): where, in what form, and for how long?
- "Plain words with what to do next": the sources give no failure cases or wording.
- "Large type": only the 18-pixel floor for body text is given.
- "A person running OcuDocket": who is this, and is it Sam?
- "Offers a reset" (FR-37): only on the online demo, or also on a local install, where the reset is "one command"?
- "Selected lots" and "selected shipments" (FR-19, FR-21): what is selected to begin with, apart from the packaging lot?

### 13B. Not addressed by any source (questions for the owner)

**Look and brand**

1. What should OcuDocket look and feel like? There is no direction on color, typeface, logo or wordmark, icons, imagery, or overall character, and no reference product.
2. Should Sam's screen relate visually to InterSystems, to the IRIS BI dashboards it opens, or to CrunchCo, or stand on its own?
3. Does the name OcuDocket carry a meaning that the screen should express? Is there a tagline?
4. Is a dark mode wanted? What are the lighting and handling conditions where Sam uses the tablet?
5. How should urgency, money at risk, the recommended option, the cautious option, the leave-as-is option, and an assumption note be told apart at a glance? Is color meant to carry any of it?

**Structure**

6. How does a decision open, and how does Sam get back to the decision list?
7. Where does the decision log sit, and how is it reached? The demo script only says "open the decision log".
8. Where do the strip, the KPIs, the settings, and the health view sit on an upright tablet (768 by 1024)? FR-3 sets the first view only for a tablet on its side.
9. What represents each of the four tasks on Sam's screen, in particular task 2, which is an API?
10. How do the IRIS BI dashboards open: in the same window, a new one, or inside Sam's screen?
11. In what order do jobs and warnings appear in the strip?
12. What does the decision log look like when it is long, and how are a failed entry, an undone entry, and an MCP server entry told apart?
13. How wide does Sam's screen get on a laptop, and what is the narrowest width it must serve before the phone layout of build step 7?

**Behavior**

14. What words name the large-amount step, given that "Confirm" belongs to jobs?
15. Can a settings change to the minimum days be undone, and does it ask first like a large amount?
16. Does Sam's screen update by itself when the MCP server or another session acts, or only when Sam next acts?
17. What does Sam see when the timed reset fires in the middle of an Approve?
18. What do the empty strip, the empty decision log, and "no storm warning" look like? The live feed may show no storm warning for weeks.
19. How are two storm warnings at once (one from the recorded sample, one live) told apart beyond their source and time?
20. What happens at sign-in failure, at sign-out, and when a ninth person signs in on a local install?
21. What are the labels for the two as-of dates on the switch? "Snapshot date" and "Monday date" are glossary terms, not stated as on-screen wording.

**Content**

22. What is each decision called on Sam's screen? Are the PRD's kind names (for example "Stop buying", "Short today") the titles Sam reads?
23. Are "recommended option", "cautious option", "leave-as-is option", and "assumption note" on-screen labels, or vocabulary for the documents only?
24. What is the wording of the "Sam decides everything" line and of the demo script's steps?
25. Is the screen addressed to Sam by name, and what is its title or header?
26. How are numbers and dates formatted (cents or whole dollars, weekday or not), and in which time zone are clock times shown in the decision log, the storm warning, and the next reset?

**Accessibility**

27. Beyond contrast and size, are keyboard operation, screen reader support, zoom, and reduced motion targets for this release?

**Technology**

28. Is there a preferred front-end framework or UI library, or a constraint such as no build step or no files loaded from outside the instance (given "every part of Sam's screen loads with no network")?
29. Which tablet is meant (device, operating system, browser), or is "a tablet" generic?

**Online demo and scope of the UX work**

30. Where does the demo script sit on Sam's screen, does it follow the visitor's progress, and can it be dismissed? Is it shown on a local install?
31. Which other elements differ between the online demo and a local install (next reset time, reset offer, link to the assistant demonstration)?
32. Is the assistant demonstration's own interface part of this UX work? The sources describe only its link, its label, and its limit messages.
33. Which build step should the UX documents describe as the main case: the must-ship screen (2 decisions, nothing due today, no Undo) or the full plan (5 decisions, Undo, storm warning)?
34. Are the install's terminal output, the README, the listing, the video, the printable Monday briefing, and the phone layout inside or outside this UX work?
35. Does the password gate before the release need any design?
