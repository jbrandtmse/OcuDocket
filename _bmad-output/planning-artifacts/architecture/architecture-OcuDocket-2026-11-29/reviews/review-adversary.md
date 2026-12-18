# Adversarial review: ARCHITECTURE-SPINE.md

Reviewed on 2026-11-29: the spine as saved at 22:00, against the PRD (final), its addendum, EXPERIENCE.md, DESIGN.md and the spine's `.memlog.md`. Read-only. Nothing was run on an instance. One fact was looked up in the reference source and is cited by class name (M18).

## Verdict

The spine fixes who may call what, and it names almost every shared thing. It fixes few shapes and almost no life cycles. Shapes are handed to "the contract story", which works only where that story merges before the first user and stays the only editor. I found 32 pairs of units that obey every AD and still collide. Five are hit by the first fan-out and are costly.

Method: each unit was given the spine, the PRD and the UX documents and nothing else, and made the most natural choice the ADs allow.

| Severity | Meaning | Count |
| --- | --- | --- |
| Critical | Two real lanes hit it almost for certain. It gives wrong figures, a wrong or lost action, or a permanent name chosen by a story | 5 |
| High | Likely. A wrong behavior, or rework across lanes | 5 |
| Medium | Likely merge conflicts, or an inconsistency a juror can see | 15 |
| Low | One lane decides, or cheap to fix late | 7 |

## Where each shared shape is fixed

"Named" is not "fixed". This table answers "which story fixes it, and is that before its first user".

| Shape | Named in | Fixed by | First user | Gap |
| --- | --- | --- | --- | --- |
| The engine's shared quantities (need, covered, short, the chosen supplier) | Design table, source tree | Nobody | Both 2a kinds, on the same day | C1 |
| A candidate's uid, subject and state | Conventions, AD-6 | Nobody | Undo, step 3, step 4 | C2 |
| What `detect` returns | AD-2, AD-6 | Step 2a contract story ("Candidates") | The skeleton's pinned example, then task 3's warning module in step 1 | The users come first (C4) |
| `OcuHumidityReading`, `OcuHumidPeriod` | AD-6, AD-20 | "Step 1, task 3" (ownership table) or "its owning epic's contract story" (AD-13) | The step 1 contract story's reconciler, task 4's humidity KPI, step 4 | Two answers (C4) |
| `OcuCandidate` | AD-6 | Step 2a contract story | Step 3 (several of one kind), step 4 | No subject (C2) |
| Per-part results of the rules, as rows a cube can read | Nowhere | Nobody | Stop buying's KPI in 2a | C5 |
| State version | AD-10, AD-14 | Skeleton | Everything | H6 |
| Press record | AD-9 | Step 2a contract story | Confirm, settings, Undo, the demo | Approve only (H7) |
| The caller: who, channel, visitor | AD-16 | Nobody | Step 2a contract story, the log's views, the demo, the MCP server | H7 |
| A change plan | AD-11 | Step 2a contract story | 2a kinds, then step 3 and Undo side by side | "Set" only (H8) |
| An option, an amount, a reason, a note, a job's selection | Design table | By implication the step 2a contract story | 2a kinds | No rule that one shape serves every kind (H9) |
| The rows behind a figure | AD-4, the API areas note | Nobody | 2a kinds and jobs | Path, paging, frozen copy (H9, M16, M19) |
| A displayed figure (raw value and text) | AD-15 | By implication the skeleton | Step 1 | Field pattern (M19); times (H10) |
| A message key | AD-15, Conventions | Nobody | Every kind | M12 |
| `OcuSetting` | Ownership table | Skeleton | Task 3, 2a, the Settings area | No type, no declaration (M13) |
| What the status call lists | AD-14 | Skeleton | Every screen story | Steps, not capabilities (M14) |
| Decision log entry | AD-9, AD-13 | Step 2a contract story | The demo, the log's views, Undo, the task checks | H6, H7, M17 |
| Baseline figures | Seams table | Step 1 contract story | Tasks 1 to 4, then the change item | M17, L28 |
| `expected/` | AD-21 | Step 1 contract story | Every lane | One file (M11) |
| The dataset the core reads | AD-1 | Skeleton (readers) | Every kind | No owner afterward (M22) |
| `OcuPackListLine` | Ownership table | Step 3 | Short today, the log's pack list, Undo | No area serves it (M19); create and delete (H8) |
| `OcuFeedEvent` | AD-20 | Step 1, task 3 | The reset's data loads, step 4 | No writer for loads (L29) |

---

## Critical

### C1. The shared engine has no owner

- **Units:** the shipping-rule kind story and the stop-buying kind story (step 2a, two lanes, both free to start when the 2a contract story merges). Also: order short parts and move suppliers (step 3); task 2's lot call (step 1) and the pack-first list (2a).
- **What each builds:** shipping rule needs "stock that expires unused by the horizon" at four minimum days, which is the whole day-by-day comparison of PRD 4.4. Stop buying needs "covered part", the same comparison without the quantity on order. Each lane owns one file under `kinds/`, so each writes the comparison where it can: one as `engine/supply.py`, the other as `engine/cover.py` or inside its own module. Both are pure, both pass the import scan (AD-1), both add files (AD-2), and each reproduces its own addendum figures (AD-21, check a).
- **Clash:** two codings of need (the week's proration, lines past due, first-expiring-first, the week that holds the as-of date), with two signatures. The lanes collide in `engine/` on merge, or both survive and one part has two answers. Step 3's kinds then pick one each. The same holds for "the supplier FR-16 would choose" (FR-16 and FR-17 both need it), "short part" and "part short today" (short today, move suppliers' first option, the chase job's order), the next-expiring lot (FR-20 requires the list and the API to share one rule) and on-time share.
- **Slips past:** AD-1 (it demands purity, not one home per rule), AD-2 (kinds are plug-ins; shared rules are not mentioned), AD-23 (the seams table has no engine row, and "each decision kind" may start together).
- **Fix:**
  - AD-1, add: "A quantity that PRD section 3 or 4.4 defines is one function in `ocudocket/engine/`. A kind, job or warning module holds its condition, its options, its recommendation and its plan, and defines no such quantity. A kind story adds nothing to `engine/`."
  - Seams, add: "Engine, what exists on a date: expired and shippable stock, the next-expiring lot, on-time share, overdue, estimated arrival | Step 1 contract story".
  - Seams, add: "Engine, looking forward: need, the day-by-day comparison, short and covered parts, part short today, order lead time, the chosen supplier, each with its frozen figures from addendum sections 1 to 4 (check a) | Step 2a contract story".

### C2. A candidate has no fixed identity and no fixed life

- **Units (a):** the stop-buying kind story and the Undo story. **Units (b):** the step 2a contract story (shape of `OcuCandidate`) and the short-today story (step 3).
- **What each builds (a):** stop buying's `detect` is pure, so it returns its candidate whenever covered parts have lines that can be stopped. Sam approves "keep everything": an empty plan, an empty journal, one log entry. On the next recompute `detect` returns the candidate again, and FR-12 says it must not come back. The spine does not say who holds it back. The stop-buying lane leaves that to whoever writes candidates. The shipping-rule lane, which may not read the log from the core, puts a row "shipping rule settled" in its plan so that `detect` can see it in the settings: a legal single-row change, journaled. The Undo story replays the journal backward and expects the recompute to bring the decision back (AD-6, AD-11).
- **Clash (a):** for shipping rule the journal restores the flag, and the decision returns. For stop buying's leave-as-is the journal is empty, the replay does nothing, and the decision never returns (FR-45), unless the Undo lane adds a write of its own to reopen the old record, which AD-6 forbids. The pack-first list's "confirmed until a reset" and "settled for the as-of date" have the same missing home.
- **What each builds (b):** the uid is "its kind id and a generation number". The four kinds of 2a are one-of-a-kind, so the contract story's shape has no subject. Short today is one decision per part ("{Part} are short today"), storm warnings come one per humid period, and the second dataset can have two parts short today. The pure core cannot count generations, so the short-today lane numbers its candidates in the order `detect` returns them.
- **Clash (b):** the order flips after an action, and `short-today-1` now means the other part. A press on the old uid applies the pack list for the wrong part. The amount check cannot catch it, because a short-today option has no amount (FR-15). The reconciler also needs a new record when it "replaces" a dead issue, so a third party mints generations.
- **Slips past:** AD-6 (a returning candidate "is a new record", but nobody decides that it returns), AD-7, AD-11 (Undo is the journal and nothing else), Conventions "Ids".
- **Fix, a new AD, "A candidate's identity and life":**
  - "A candidate's uid is `<kind id>:<subject>:<generation>`. The module gives the subject: `all` for a kind that has one candidate, otherwise the uid of the part or of the humid period. Only the candidate writer gives the generation."
  - "One class in `OcuDocket.Flow`, the candidate writer, is the only writer of a candidate's state. It runs inside the change item, after the recompute, and matches what `detect` returned to records by kind and subject."
  - "A state is open, settled, confirmed or withdrawn. The change item sets it. It is never a row of a plan, never in the journal, and never an input of `detect`."
  - "Returned and open: the record is updated in place and keeps its uid and its issue. Returned and settled or confirmed: nothing is written, unless the log entry that settled it is now undone, or its plan named a remainder; then a new generation is written. Not returned and open: withdrawn."
  - "The screen and the MCP server follow kind and subject. A new generation of an open decision is the same decision, refreshed."

### C3. The weather feed and the reconciler's timer write outside the change item

- **Units:** the task 3 humidity story (step 1) and the step 2a contract story (the change item's pipeline). Also: the step 1 contract story (the reconciler on a timer, its own production item) and the 2a change item (the reconciler inside every change).
- **What each builds:** task 3 obeys AD-20, AD-5 and AD-7. Its service fetches, stores readings through `OcuDocket.Product`, has the rules core work the humid periods, writes `OcuHumidPeriod`, calls the one cube-build method so that the humidity KPI follows the reading, and leaves raising to the reconciler. As a legal reader of the clock it passes the time to decide that a period "has passed" (FR-22). In step 1 nothing else writes, so it is correct. The 2a contract story then builds AD-9's pipeline: after every change, a full build of every OcuDocket cube, a recompute of every candidate including warnings, and the reconciler in line.
- **Clash:**
  1. Two full builds of one cube can run at once, which nothing has tested. If the second fails inside a change, an Approve becomes a failed action at random.
  2. The same humid periods are worked by two paths with two ideas of "now". A warning the feed withdrew as passed comes back after the next Approve, whose recompute has no clock.
  3. The timer's reconciler and the in-change reconciler both see "an open candidate with no live issue" and both start its analysis. The spikes saw one doubled dispatch, by another route, and the product marked it failed and left its task and process behind.
  4. A reading changes what a reader sees, and no rule says it moves the state version. If it does, see H6.
- **Slips past:** AD-10 (it lists commands only), AD-5 (its three moments for a rebuild have no feed arrival), AD-7 ("inside every change and on a timer"), AD-20, AD-3.
- **Fix:**
  - AD-10, add: "A feed arrival and a reconciler tick are changes too. The weather service fetches and parses, then sends one message with the readings to `OcuDocket Changes`. The reconciler's timer sends a tick to the same item. Nothing outside that item writes a reading, a humid period or a candidate, builds a cube, or calls `kpiissues`, `runissueanalysis` or `closeissue`. The service's own `OcuFeedEvent` is the one exception."
  - AD-10, add: "A feed message and a tick have no log entry and no journal, are never 'the most recent action', and do not count as acting on the online demo."
  - AD-20, add: "For weather rules, now is the time of the newest stored forecast of that source. It travels with the readings. The clock is never passed to the rules core."
  - AD-7, add: "The tick runs every 5 seconds while an open decision is not ready, and every minute otherwise." (A withdrawal holds the queue for the 5 seconds the close call takes. FR-10's budget has to allow for it.)

### C4. Two kinds of issue-raising record, fixed by two owners at two times

- **Units:** the task 3 humidity story (step 1) and the storm warning story (step 4), with the Strip area of the 2a contract story between them. Also: task 3 and task 4 (side by side in step 1); the step 1 contract story's reconciler and task 3.
- **What each builds:**
  - The step 1 contract story builds the reconciler, which needs a state and an issue uid on "each open candidate". The only such record in step 1 is `OcuHumidPeriod`, which the ownership table gives to "Step 1, task 3", a later story.
  - Task 3 fixes the shapes of `OcuHumidityReading` and `OcuHumidPeriod` in its own lane, and writes the warning module whose `detect` returns humid periods. The candidate shape does not exist yet. Its objects are permanent (AD-13).
  - Task 4 owes the tile "humidity now with the forecast peak" (FR-27, step 1), a KPI over a cube of `OcuHumidityReading`, whose shape the task 3 lane is still choosing.
  - The 2a contract story builds the strip over "the candidate records", which to it are `OcuCandidate` in its new shape.
  - The storm warning story must put a warning with its soft goods in the strip, and its record "is an `OcuHumidPeriod`" (AD-6).
- **Clash:** the Strip area cannot list a record it does not know. Step 4 edits the Strip area and the reconciler (two other epics' classes), or writes a twin `OcuCandidate` against AD-6, or changes a permanent shape, which "needs a fresh instance". In step 1, task 4 and the reconciler are built on a shape that a parallel lane has not merged. The MCP server's storm warning tool (FR-42) wraps either the humidity call or the strip, and step 4, built beside it, moves the answer.
- **Slips past:** AD-6, AD-13 against the ownership table, AD-20, AD-23 ("exactly one owning epic", but the owner column mixes epics and stories).
- **Fix:**
  - Ownership table: "`OcuHumidityReading`, `OcuHumidPeriod`, `OcuFeedEvent`: the shape is fixed by the step 1 contract story, and task 3 fills them. The humidity KPI and its cube are task 3's. Task 4 owns no cube over a custom object."
  - AD-6, add: "Every record that raises an issue starts with one head, fixed here: `uid`, `kind`, `subject`, `generation`, `state`, `issueUid`, `ready`. `OcuHumidPeriod` carries it from step 1. The reconciler reads and writes the head and nothing else. `detect` returns the head's first three fields from the skeleton's example on. A contract story adds beside the head and never changes it."
  - AD-6, add: "The strip and the list are built over every object that carries the head, as the declarations name them, never over `OcuCandidate` by name."
  - API areas, add: "The humid period's issue and the storm warning are one call in the Humidity area from step 1 on. Step 4 adds the soft goods block, which the step 1 contract declares as optional. The strip refers to it, and the MCP tool wraps it."

### C5. A KPI that rests on the rules has no route, and the pipeline builds cubes too early

- **Units:** the stop-buying kind story and the KPI plug-in of the step 1 contract story. Also: task 3 and the skeleton's reset.
- **What each builds:** stop buying owes the tile "value on order for covered parts" (FR-27, with 2a). It is the figure in the guide's result notice. AD-4 and AD-5 say a tile reads the product's KPI over an OcuDocket cube. A cube cannot run the day-by-day comparison, so the lane needs "covered" per part as rows. No named object holds them. The lane creates a custom object of its own, a permanent name the spine never gave, or an unlisted table as the cube's source. Order short parts does the same for short parts in step 3, under another name.
- **Clash:**
  1. Two owners and two names for one fact, one of them permanent on every instance.
  2. AD-9 and "After every change" rebuild the cubes before the recompute, so any cube over what the rules wrote is one change behind. A tile fed from those rows still shows $415,894.50 after "cancel".
  3. AD-12 builds the cubes before it loads the recorded sample and before the recompute. The humidity KPI is read from an empty cube until the first change, and the baseline of any KPI over the rules' rows is recorded from an empty cube. A task check row that sits on such a KPI shows "Differs from the README" on a fresh install.
- **Slips past:** AD-4, AD-5, AD-9 and AD-12 (the stated order), AD-13 (the list of custom objects).
- **Fix:**
  - Product-side things, add: "`OcuPartFigure` | Custom object: one record per part with what the rules core worked for it (need, covered, short, short today, value on order that can be stopped) | Step 2a contract story".
  - AD-5, add: "A KPI that rests on the day-by-day comparison is defined over a cube of `OcuPartFigure`. The candidate writer writes those records after each recompute."
  - AD-9 and the diagram: "After every change: execute, log entry, recompute and write, rebuild the cubes, reconcile, new state version."
  - AD-12: "…loads the dataset, the bill of materials and the recorded sample; sets the context and the default settings; recomputes and writes; builds the cubes; reconciles; records the baseline figures."

---

## High

### H6. The state version: who moves it, what a press compares, and whether it repeats

- **Units (a):** the Decisions API story and the decision-list screen story. **(b):** the settings story and a kind story. **(c):** the online demo story and the reset. **(d):** the MCP server story.
- **What each builds, and the clash:**
  - (a) The API works `ready` at read time from the issue's status (AD-7: "The API says so on each decision"). The stamp comes from the product's own task, so nothing in OcuDocket changed and the version stays. The screen "refetches an area only when the version moved" (AD-14). Approve never appears until some other change.
  - (b) AD-10: a command "carries the state version the person saw. If the figures it rests on have moved, the item refuses it". The settings lane refuses unless the version seen equals the current one. A kind lane refuses only when its own candidate changed. On the shared demo, with a weather feed and several visitors, the first reading makes every open press stale under one reading of the rule and none under the other.
  - (c) The version is a counter in instance state. AD-12 clears "OcuDocket's … tables", so it starts again. A tab open across a timed reset holds version 5 and log entry 1. Five actions later the server is at 5 again: the tab's poll sees no change, and its Undo of entry 1 can undo another visitor's action. Candidate uids repeat the same way.
  - (d) The MCP tool has no "seen" version. FR-43 gives it the option and the amount.
- **Slips past:** AD-10, AD-14, AD-7, AD-12.
- **Fix:**
  - AD-14: "The state version is `<reset number>.<change number>`, compared only for equality. The reset number is kept outside what a reset clears and never repeats on an instance. Every id OcuDocket gives (log entry, press, generation) carries it."
  - AD-14: "The version moves at the end of every change's write step, before the reconcile; at every feed message; at every tick that changed a `ready` flag or an issue; and at the end of a reset. `ready` is read from the record's head, never worked at read time."
  - AD-10, replace the third bullet: "A command names what it rests on: the candidate's uid and the amount shown (Approve, Confirm), the log entry (Undo), the old value (a settings change), the reset number (a reset or a switch). The change item refuses it when that no longer holds. The state version is for refetching and is no ground for refusal."
  - AD-14: "What depends on time alone (minutes to a reset, a reset offer that returns, the age of a reading) is not behind the version. The API gives the instants, and the screen's clock helper (H10) does the rest."

### H7. Commands other than Approve: the press record, the outcome, who refuses, and who is calling

- **Units:** the online demo story, the settings story, the remove-expired-stock job story and the decision log's views story (all side by side after the 2a contract story). Also: the date switch story (2b) and the online demo story.
- **What each builds:** AD-9 defines the press record for a decision. The job lane's Confirm is a message that carries who and channel itself, with no press record. The settings lane sends a synchronous request and returns the reply. The demo lane reads the five-minute rule and the timer's start from press records, the only place AD-9 puts `visitor`. The log's views lane marks "Your choice" by comparing an entry's visitor with the caller's cookie. The cookie is issued by the demo lane, in parallel, and no seam says who is calling. The date switch lane sends `Reset(date)` to the change item.
- **Clash:**
  1. The five-minute rule and the 30-minute timer miss every Confirm and every settings change (FR-37 counts both).
  2. "Your choice" never matches: two lanes, two cookie names, two hashes.
  3. The five-minute refusal lives in the Demo area's handler, so "Change date" walks around it.
  4. "The API answers the screen from the log entry", but a refusal has no log entry, and a reset clears the press record under a press in flight, so the screen cannot say "your choice was not kept".
  5. Every new command (settings, Undo, switch, a visitor's reset) is a branch added to the one change item class by a different lane.
- **Slips past:** AD-9 (binds a decision only), AD-10, AD-16 (names the cookie, gives it no owner), AD-2 (a command is not in the plug-in table).
- **Fix:**
  - Seams, skeleton row "API router, gate…": add "the caller (who, channel, visitor)". AD-16, add: "The gate builds the caller once per request and puts it in the context. It issues the visitor cookie when sign-in is off. Nothing else reads a cookie or a session."
  - AD-9, widen: "Every command starts with a press record written by one helper: the caller, the command, what it rests on, the amount agreed. The change item writes the outcome on it: applied or failed, with the log entry, or refused, with a code. The API answers from the press record. The log entry copies who, channel and visitor from it."
  - AD-12, add: "A reset keeps press records and marks each unfinished one as dropped."
  - AD-10, add: "A command is one message class extending `OcuDocket.Flow.Command`, with its own `Run`. The change item takes it from the queue, runs the common steps and calls it. A story adds a command by adding a class."
  - AD-10, add: "Every refusal is decided inside the change item: not ready, already settled, amount moved, a newer action, the five-minute rule. A check in the API is a courtesy. Who acted, and when, is read from the decision log only."

### H8. A change plan knows only "set"

- **Units:** the Undo story (2b) and the order-short-parts story (step 3), which the side-by-side table runs together. Also: short today and the chase job (step 3), which both write `ocuChasedTime`.
- **What each builds:** AD-11's plan is "single-row changes, each naming the object, the row's uid and the new values". The actions of 2a fit: a status, two dates, a setting, a quantity. The Undo lane builds the backward replay for those. Order short parts must create a purchase order with its lines. Short today creates about 139 `OcuPackListLine` rows. Each lane widens the executor and the journal (a 2a class) for "create", and needs a uid that a pure core cannot draw at random.
- **Clash:** Undo of an order leaves the order in place, or two step 3 lanes and the Undo lane all edit the executor. The chased mark needs a real time, and a plan is pure: short today writes the as-of date, the chase job writes the log entry's time. One attribute, two meanings, shown in the same rows. "Remove" is a quantity of 0 in one reading and a delete in another, and the step 1 cube of expired stock counts lots.
- **Slips past:** AD-11, AD-3, AD-1.
- **Fix:**
  - AD-11: "A plan row is one of three operations: set (object, uid, new values), create (object, uid, values), delete (object, uid). The executor and the journal handle all three from the step 2a contract story on, and that story tests the backward replay of each."
  - AD-11: "The uid of a created row is worked from the candidate's uid and the row's place in the plan. An order and its lines are separate rows, the order first."
  - AD-11: "A plan may hold the token `@now`. The executor puts the log entry's time in its place."
  - AD-4, add: "A lot of quantity 0 is not stock: every cube, KPI and rule leaves it out."

### H9. No rule says a decision's payload is the same for every kind

- **Units:** the short-today story and the order-short-parts story (step 3, two lanes). Also: remove expired stock (2a) and chase overdue shipments (step 3).
- **What each builds:** short today adds `packList` and `shipmentsOnTheWay` to the Decisions contract file, a route to the Decisions area class and a `pack-list` component to the decisions folder. Order short parts adds `shortParts`, the fact apart from the options and a supplier block to the same three files. Both write the contract first (AD-14). A job's Confirm acts on a selection, and the agree step needs the amount of that selection ("Agree to remove $19,302.50"), which the screen may not add up (AD-15), so each job lane adds its own call to price a selection.
- **Clash:** parallel lanes edit one contract file, one area class and the shared components of another epic. Two idioms for "a block of facts". The MCP server's types are regenerated under it. Two preview calls for one need.
- **Slips past:** AD-2 (its table makes a kind "one module" and is silent on the kind's contract and screen), AD-14, AD-23.
- **Fix, a new AD, "One shape for every decision, job and warning":**
  - "The step 2a contract story fixes it: the head (C4); facts, each a figure with its notes and a handle for its rows; options, each with an id that is a name, never a position, its labels, name, effect before and after, amount or none, reason and notes; for a job, its rows and which are selected to start. Block types: rows, two figures, a table by week, a plan list."
  - "A kind story adds a module, catalog keys, a KPI declaration and tests. It adds nothing to `contract/`, `OcuDocket.Api` or `web/`. A new block type is added only by a step's contract story."
  - "The rows behind a figure are one call per area, `…/{uid}/rows/{figure}`, paged by `offset` and `limit`. A job read with a selection returns the figures, the selection sentence and the amount for that selection. A pack list is the plan list block of its log entry."

### H10. Clock times and "in 16 min" against AD-15

- **Units:** the decision log's views story, the online demo story (the header's next reset, the banners) and the humidity tile's story.
- **What each builds:** EXPERIENCE requires clock times "in the browser's time zone, followed by the zone's short name", and "in 16 min", "3 hours ago". AD-15 says the server formats every date and time and the screen never formats. Conventions send times as UTC. The log lane sends the zone as a query value so that the server can format. The demo lane formats in the browser, because the minutes must count down with no refetch. The humidity lane has the server write "{n} hours ago" at fetch time.
- **Clash:** three renderings of time on one screen ("10:14 AM EST", "10:14 AM GMT-5", a stale "2 hours ago"). Sentences that hold a time ("Approved at {time} by {who}") arrive in the server's zone. The MCP server has no zone to send.
- **Slips past:** AD-15, AD-14, Conventions "Dates and times".
- **Fix:** AD-15, add: "A clock time, and a length of time measured from now, are the one exception. The API carries the instant in UTC, and a sentence that holds one carries a named slot for it. One helper in the screen shell, made by the skeleton, fills slots in the browser's zone and keeps relative times current. No other screen code formats, and the server never guesses a zone. A text for the MCP server carries the instant in UTC."

---

## Medium

### M11. One `expected/` file for every lane

- **Units:** the task 1, 2, 3 and 4 stories (step 1, side by side); later every kind story.
- **What each builds:** each adds its figures to the one file for the supplied dataset on December 11 (AD-21: "nothing else states an expected figure").
- **Clash:** four lanes append to one file in the same days. The prior project's "shared test data" conflict, brought back by AD-21 against AD-2.
- **Slips past:** AD-21, AD-2.
- **Fix:** AD-21: "Expected answers live in `expected/<dataset>/<as-of date>/<owner>.json`, one file per owner: a task, a kind id or an area. A key is `<owner>.<figure>`. The reader merges the files and fails on a key held twice."

### M12. Text: one catalog per "area", and keys with no shape

- **Units:** the shipping-rule and stop-buying stories (2a). Also: a kind story and the string generator.
- **What each builds:** "one catalog class per area" puts both kinds' strings in the Decisions catalog class. Or each lane makes a catalog of its own and both hold "This rests on the demand forecast." under two keys, or under one key twice. One lane writes `stop-buying.title`, the other `decisions.shippingRule.title`. A key that a Python module returns meets its catalog only at render time, on an instance.
- **Clash:** the catalog was among the most-conflicted files of the prior project. A doubled key breaks the generated strings or lets the last one win. A missing key passes tier 1.
- **Slips past:** AD-2 ("one catalog class per area"), AD-15, Conventions "Kind ids".
- **Fix:**
  - AD-15: "A catalog has one owner: an API area, a screen area or a kind id. A key is `<owner>.<name>`, lower case with hyphens, and a catalog holds only its owner's keys. Phrases that more than one owner uses live in `common`, added by a contract story."
  - AD-15: "Each module lists the keys it can return in `KEYS`. The string generator fails on a key held twice and writes the key list that tier 1 reads. Tier 1 fails on a key no catalog holds."
  - AD-15: "Keys do not cross the API. Texts and flags do. The formatter formats the money figures of one sentence or one row together."

### M13. Settings have a table and no declaration

- **Units:** the task 3 story (humidity threshold, shortest period), the settings story (2a) and the move-suppliers story (step 3, the unreliable share).
- **What each builds:** the skeleton fixes `OcuSetting` as "one record per setting" before any setting is used. Task 3 stores `90`, step 3 stores `0.75`, step 4 stores a list as text. The Settings area must show seven rows with their units ("90% relative humidity", "$10,000", "Cookies and Candy") and holds a format per key. Each later setting edits that class, and adds an `OCUDOCKET_` value to the one configuration class.
- **Clash:** value encodings differ per lane. The Settings area and the configuration class are edited by four steps.
- **Slips past:** AD-2 (a setting is not in the table), AD-13, AD-17, Conventions "Configuration".
- **Fix:** AD-2 table, add: "Setting | In the owner's declaration class: key, type (days, hours, percent, share, money, list), default, name key, the key of its line | The same". AD-13, add: "`OcuSetting` holds the key and the value as text in the type's one form: percent and share as whole percent, money as a decimal string, a list as JSON. The Settings area lists the declared settings and formats by type. It names no setting. An install-time value is `OCUDOCKET_SETTING_<KEY>`, read by rule. After a reset, only the plan for the minimum days writes a setting."

### M14. The home view, the header, and "which build steps are present"

- **Units:** the online demo story, the settings story and the decision log's views story (2a), which each add to the home view or the header. Also: the Undo story and the date switch story, which share "2b".
- **What each builds:** AD-2 makes routes pluggable. The home view is not a route: it is one page with regions from five epics, plus "Other views" entries, header items (the next reset, "Change date") and banners. Each lane edits the shell's home view or header, or another epic's component: the demo's reset offer sits inside the decision list's empty state. For presence, the Undo lane reports step "2b", and the header, keyed on "2b", shows "Change date" before the switch exists (PRD 9.2 lets Undo ship alone).
- **Clash:** the shell and shared components are edited by parallel lanes, the cause of three of the prior project's four reworks. Step numbers cannot say what the screen needs to know.
- **Slips past:** AD-2, AD-14 ("lists which build steps are present"), AD-18, AD-23.
- **Fix:**
  - AD-14: "The status call lists capabilities, not step numbers. The names are fixed here: `tasks`, `decisions`, `settings`, `log`, `demo`, `undo`, `date-switch`, `supply-decisions`, `storm-warning`, `health-view`, `assistant`. A capability is declared by its owner's declaration class."
  - AD-18: "The shell owns the frame and the home view as named slots in EXPERIENCE's fixed order, with slots for header items, banners, 'Other views' and an empty decision list. A screen area fills a slot from a `slots` file beside its routes file, and the generator collects both. No story edits the shell or another area's folder. A form of a component that waits on a later capability is built with the component, keyed on that capability's name."

### M15. AD-3's three readers of the clock are too few

- **Units:** the chase job and short today (the chased time); the step 1 contract story (the time of the last reset, FR-48); the online demo story (the five-minute rule); tasks 3 and 4 (a reading 3 hours old).
- **What each builds:** each needs the time, is not on AD-3's list, and fails the CI check. Each gets through its own way: by editing the check's list, by calling its value a log time or a feed time, or by leaving the time to the browser.
- **Clash:** four lanes, four answers for "now", and one shared allow-list edited by all of them.
- **Slips past:** AD-3.
- **Fix:** AD-3, third bullet: "The clock is read in four places, each one class: the gate, once per request, into the caller (press records, the five-minute rule, the age of a reading); the change item, once per change (the log entry's time, `@now`, the time of a reset); the weather service; the demo timer. The CI check names these four, and no story edits its list."

### M16. A settled decision is shown "as it stood", from an unnamed copy

- **Units:** the decision log's views story and the stop-buying kind story.
- **What each builds:** the log's view shows the settled decision from its old candidate record (AD-6 keeps it "as history"). The rows behind its figures come "from the rules core" (AD-4), worked now.
- **Clash:** after "cancel", the read-only decision says 172 lines and $343,457.50, and "See the lines" returns none. The guide's finish sends the judge to exactly that link when no decision is open (FR-7: the rows add up to the figure).
- **Slips past:** AD-4, AD-6.
- **Fix:** AD-6, add: "When a decision is settled or a job confirmed, the change item stores its payload and the rows behind each of its figures with the log entry. A settled decision is served from that copy and from nothing else."

### M17. "Changed since the last reset, by {action}" has no owner

- **Units:** the task check stories (step 1) and the change item of the step 2a contract story.
- **What each builds:** step 1 fixes the baseline table and the Kpi area's answer as expected, at reset, now. FR-48 also wants the action that changed a figure and its time. That link between a figure and a log entry exists only from 2a on, in another epic's table.
- **Clash:** the 2a contract story edits step 1's table, area class and contract file, or the mark "Changed since the last reset" names no action.
- **Slips past:** AD-13 ("the one class that owns the table"), the ownership tables.
- **Fix:** Product-side things, baseline row: "Baseline figures, each with `lastChangedBy` (a log entry) and `lastChangedAt`, empty until step 2a | Step 1 contract story". AD-10, add: "After the cubes are rebuilt, the change item compares each baseline figure with its value before the change and writes the log entry on those that moved, through the baseline's own class."

### M18. The installer runs declarations in no stated order

- **Units:** a kind story's KPI declaration and the 2a contract story's cube; the step 4 health view's cube and task 3's `OcuFeedEvent`; any cube over a custom object and the package load.
- **What each builds:** AD-17 orders one thing: roles before applications. A declaration class "of the owning area" holds several kinds of thing, and a subclass query returns classes in no useful order. A KPI declared in one class sits on a cube declared in another.
- **Clash:** with class-by-class running, a KPI is defined before its cube is built, or a cube before its object exists. The cube compiler (`%DeepSee.CubeDefinition`) refuses a cube whose source class is not defined. A custom object's class exists only after the installer creates the object, and in the spikes the installer's calls ran after the package's compile step. A cube over a custom object was never loaded as part of one package.
- **Slips past:** AD-17, AD-2.
- **Fix:**
  - AD-17: "A declaration class declares by kind through fixed methods. The installer runs every class's roles and accounts, then custom objects and attributes, then production items, then cubes, then KPI definitions, then settings, then dashboards. Inside a kind, the order must not matter."
  - AD-17: "A cube whose source is a custom object is compiled by the installer after its object exists, not by the package's compile step."
  - "Confirm on a running instance", add: "One package load on a clean instance with a cube over a custom object | Step 1 contract story".

### M19. Calls with no area, and calls placed in another epic's class

- **Units:** the Undo story (2b) and the short-today story (step 3), both editing the Decisions area class; the date switch story and the skeleton's Core area class; the online demo's proxy and the API's error writer.
- **What each builds:** the API table puts `undo` in Decisions and `as-of` in Core, classes that earlier epics own. The pack list, the rows behind a figure and the dashboard's address have no line. Paging, the pattern for a figure's two forms and the shared error codes are not fixed, so each area picks. The proxy "serves a busy page when the instance answers 503", and the API may answer 503 with its JSON error during a reset.
- **Clash:** two parallel lanes edit one area class. Two shapes of a figure meet in the shared `kpi-tile` and `figure-rows`. The shell's handling of "stale", "signed out" and "resetting" keys on codes that differ by area. On the demo, a screen call during a reset gets an HTML page.
- **Slips past:** AD-2 ("one class per area"), AD-14, AD-24.
- **Fix:**
  - AD-2: "An area class is edited only by its owning epic. A later step's call gets an area class and a prefix of its own." API table: "`undo` Undo, step 2b; `as-of` AsOf, step 2b."
  - AD-14: "`contract/common` is the skeleton's. It holds the envelope, the error, the figure (`value`, `text`), a row table and paging (`offset`, `limit`, `total`), and the shared codes `signed-out`, `places-full`, `stale`, `not-ready`, `resetting`, `not-found`, `invalid`. An area defines none of these again and puts its own codes under its prefix. An error carries the envelope."
  - AD-24: "The proxy swaps in a page only for the screen's own document. Under `/ocudocket/api` it passes every answer through. The API itself never answers 503."

### M20. The channel, and the MCP server's session

- **Units:** the MCP server story (step 6, built on the contract alone) and the step 2a contract story (press records with a channel).
- **What each builds:** AD-16 says the server sets the channel "from the client that called". Both clients use the same generated client and, on a local install, the same account. The 2a story has no MCP server to tell apart, and writes "Sam's screen". The MCP lane adds a header, and edits the press helper to read it.
- **Clash:** a cross-epic edit late in the build, or every MCP choice is logged as Sam's screen (FR-43). With sign-in off the MCP server has no account, so "who decided" (FR-23) has no value. Without a cookie jar each tool call is a new visitor, and with sign-in on a session it never ends holds one of the 8 places.
- **Slips past:** AD-16, AD-25.
- **Fix:** AD-16: "A caller names its client once, when its session or its visitor record is made: `screen` or `mcp`, in the sign-in body or on the first call with no cookie. The server keeps it there and never reads it from a later request. With sign-in off, who decided is 'Demo visitor' for both, and the channel tells them apart." AD-25: "The MCP server keeps its cookie for as long as it runs, and signs out when it stops."

### M21. The dashboard's way in has two owners

- **Units:** the task 4 story with the dashboards (step 1) and the online demo story (2a). The spine names both for "the viewer-only path".
- **What each builds:** task 4 turns on the IRIS BI setting of the product's web application and needs an account that can open the viewer. AD-16 says Sam's account "holds no role of its own", and EXPERIENCE says "Use the account {name}". The lane grants Sam's account a viewer role, or makes a second account. The demo lane needs the viewer with no sign-in and changes the same web application's access. The answer to "can one be opened" belongs in a call that step 1's task check 4 already shows (FR-38's state).
- **Clash:** two declarations set one web application's access two ways. A field of the Kpi area is worked by demo logic from another epic.
- **Slips past:** AD-16, AD-24, "Confirm on a running instance" (two stories named for one thing).
- **Fix:** AD-16: "The role `OcuDocket_Viewer`, the IRIS BI setting on the product's web application and the call `kpis/dashboard` (`address`, `canOpen`, `account`) belong to step 1, task 4. With sign-in on, the dashboard is opened by Sam's account, which holds that role and no other. The online demo story adds the entry with no sign-in and the working of `canOpen`, behind the same call and through a declaration of its own."

### M22. A dataset has no manifest, and its readers have no owner after the skeleton

- **Units:** the second dataset story (step 5) and the skeleton's configuration and reset. Also: any two kind stories that need a table the readers do not load yet.
- **What each builds:** the skeleton reads "the dataset" and "the default as-of date" as two configuration values, with the horizon and the row counts wherever the supplied dataset made natural. FR-39 allows one configuration value to choose the second dataset, whose snapshot date, horizon and counts differ. Meanwhile each kind lane adds its table to both readers and to the dataset's Python shape.
- **Clash:** installing the second dataset opens on December 11, 2026, with the supplied horizon and failing row-count checks, until the skeleton's classes are edited. Parallel lanes edit both readers.
- **Slips past:** AD-3, AD-12, AD-17, AD-1.
- **Fix:**
  - AD-12: "Each folder under `data/` holds a manifest: snapshot date, horizon, warehouse coordinates, and the row count of each file. The default as-of date is the manifest's snapshot date unless the as-of configuration value is set. The reset's checks read the manifest. No class holds a date or a count of a dataset."
  - AD-1: "The skeleton's readers load every file of the dataset in full, under the product's own field names. A story adds no table and no column to a reader. Custom data a rule needs reaches the core as a named input beside the dataset, added by a contract story."

### M23. "SQL in the owning area" against "only `OcuDocket.Product` names a product table"

- **Units:** the task 1 story and the task 4 story (step 1, side by side).
- **What each builds:** AD-4 lets the rows behind a figure come "from SQL in the owning area". AD-1 says no other code names a product class or writes a product table, and a CI check enforces it. Task 1 puts its query in the Kpi area and loosens the check. Task 4 puts its queries in `OcuDocket.Product`.
- **Clash:** two layerings, and two edits to one CI rule. The spine's own cubes (their source classes), the instance reader in `ocudocket_io` and the analysis process's SQL (AD-9) already cross the same line.
- **Slips past:** AD-1 against AD-4, AD-5 and AD-9.
- **Fix:** AD-1, third bullet: "A product table is read by SQL in three places only: `OcuDocket.Product`, the instance reader in `ocudocket_io`, and as the source class of a cube in `OcuDocket.BI`. 'SQL in the owning area' (AD-4) means a query class that the area adds under `OcuDocket.Product.Query`. The analysis process reads through such a class."

### M24. Tier 3 on one instance, Undo's tests, and the cross-route check after an action

- **Units:** the tier 3 tests of two kind stories; the Undo story and the step 3 kind stories; a KPI story and a job story.
- **What each builds:** each kind adds "one Approve" to tier 3 and asserts fresh figures. FR-45 wants, for each action, every changed row compared before the action and after the Undo; Undo is built beside step 3, so neither lane has the other's code. Check (b) compares cube and rules on a fresh instance.
- **Clash:** on one instance the second Approve test runs on data the first one changed. With a reset each, tier 3 grows by about 70 seconds per kind. Step 3's actions ship with no Undo test. A cube and the rules that agree at reset part ways after an action (H8's lot of quantity 0), and no test looks.
- **Slips past:** AD-22, AD-21.
- **Fix:**
  - AD-22: "Tier 3 is one suite on one instance: one reset, then each kind's test approves its leave-as-is option, which changes no figure. The tests that change data (one action, Undo, the reset) are one file of the step 2a contract story and run last."
  - AD-22: "The step 2a contract story adds one tier 2 test that, for every kind found and every option, applies the plan, forces a failure at each row in turn, replays the journal backward and compares every changed row. A kind story adds no test of failure or of Undo."
  - AD-21, check (b): "…on a live instance, after a reset and again after each plan that tier 2 applies."

### M25. An as-of date on a KPI read, against cubes fixed at build time

- **Units:** the task 1 story and the task 4 story (both serve KPI reads).
- **What each builds:** FR-1 says KPI reads accept an as-of date. AD-5's cubes hold one as-of date, set at build. One lane answers another date from the rules core. The other rebuilds the cubes for the read, or refuses the date.
- **Clash:** one area, three behaviors. A rebuild for a read changes every other reader's figures and breaks "reads never change data".
- **Slips past:** AD-4, AD-5 against FR-1.
- **Fix:** AD-4: "A read that names an as-of date or a minimum days other than the active one is answered by the rules core alone, and its envelope states the values used. Where only a cube works a KPI, the read is refused with `invalid`. A cube is never built for a read."

---

## Low

### L26. "Getting ready" has no name, wording, key or code

- **Units:** the 2a contract story (list and opened decision), Part 1 of the guide, the MCP server.
- **Clash:** the UX documents do not hold the state yet, and "this spine wins" without saying what it is. Three lanes invent a label, the guide's "Approve it." points at a button that is not there, and the MCP tool invents an error.
- **Slips past:** AD-7, "Asks of the upstream documents" item 3.
- **Fix:** AD-7: "Until EXPERIENCE holds it: the state is named 'Getting ready'; its text is the key `common.getting-ready`, 'Getting ready. You can approve this within about a minute.'; it stands where Approve would; a press on it is refused with `not-ready`; the guide's line at steps 2 and 3 is the same text."

### L27. Shared files the spine does not mention

- **Units:** any two lanes.
- **Clash:** `README.md` (every task's answer, every call's example), `.env.example`, the one configuration class in `OcuDocket.Core`, `web/package.json` and the start hook (the demo's reset at every start) are each edited by several lanes. The owner listed the README among the shared files to settle; the spine has no rule for it.
- **Slips past:** AD-2.
- **Fix:** AD-2: "The README is assembled from one file per owner under `docs/readme/`, and its figures are read from `expected/`. Configuration values are declared in the owner's declaration class and read by rule, and `.env.example` is generated. What runs at each start is declared the same way. A dependency of `web/` is added only by a contract story."

### L28. How a task registers a baseline figure

- **Units:** task 2 (an API answer) and task 3 (an issue's rows), beside tasks 1 and 4 (KPI values).
- **Clash:** a recorder that walks the KPIs covers tasks 1 and 4 only. The other two lanes edit the recorder.
- **Slips past:** AD-2.
- **Fix:** AD-2 table: "Baseline figure | In the owner's declaration class: its key in `expected/` and what reads it (a KPI, or a function of the bridge) | The same".

### L29. A data load is a feed, and nobody writes its event

- **Units:** the health view story (step 4) and the skeleton's reset.
- **Clash:** FR-31 covers "each data load". `OcuFeedEvent` arrives in step 1, after the loader exists, so step 4 must edit the skeleton's loader, or the health view shows no load.
- **Slips past:** AD-20, AD-12.
- **Fix:** AD-12: "From step 1 on, the reset writes one `OcuFeedEvent` for each file it loads, after it has cleared the object's rows. The step 1 contract story adds that write."

### L30. Arrows that the spine's own rules cross

- **Units:** the skeleton lane alone, so this is a silent choice more than a collision.
- **Clash:** the change item (Flow) is "the only caller of the reset" (Ops), and no arrow runs from Flow to Ops. Declaration classes "of the owning area" extend `OcuDocket.Ops.Declaration`, and no area may refer to Ops. The CI check on class references will fail on both, and the fix will not be recorded.
- **Slips past:** the paradigm diagram against AD-10 and AD-2.
- **Fix:** Diagram: add `flow --> ops`, or move the reset's body to Flow. AD-2: "A declaration class lives in `OcuDocket.Ops.Declare`, one per owner. It holds data, and the installer does the work."

### L31. The service account cannot reach the data model API

- **Units:** the skeleton (`OcuSetting`) first, then every story that declares a custom object.
- **Clash:** AD-8 lists the data model API among the documented calls, AD-13 has the installer create custom objects, and AD-16 allows one service account with two roles. The memlog's test record says that account cannot reach the data model API. A lane that finds this adds a role in its own declaration.
- **Slips past:** AD-8, AD-13, AD-16.
- **Fix:** AD-16: "The installer creates custom objects and attributes as the installing user, through one method in `OcuDocket.Product`. The service account's roles are fixed here, and no declaration adds to them."

### L32. "Loaded once per change" against a change to the minimum days

- **Units:** the step 2a contract story, and any kind story that copies its pattern.
- **Clash:** AD-3 loads the context once per change, and "nothing below the entry point looks them up again". A change to the minimum days must be seen by its own cube build and recompute. Cube source expressions cannot be handed a context at all: they must look it up.
- **Slips past:** AD-3 against AD-5.
- **Fix:** AD-3: "A change holds two contexts: the one it was planned in and, after the executor, the one it left. The recompute and the cube build use the second. A cube's source expressions read it through one method in `OcuDocket.Core`, which the cube-build method sets."

---

## Checked and not reported

These looked like holes and are fixed by the PRD or the UX documents: which decision the guide names; the order of the list and of the options ("the order comes from the API"); what counts as acting on the demo; that task checks compare nothing on other data; the scope and order of Undo; the default selection of each job; an action in flight when a reset arrives (AD-10); what the MCP Approve must state.
