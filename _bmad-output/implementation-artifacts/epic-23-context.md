# Epic 23 Context: The "short today" decision and the pack list

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 23 adds the first build step 3 decision kind, `short-today`. A part is short today when its shippable stock is less than what the sales order lines already due need. Sam then chooses how to share the part out. One option packs first the lines that earn the most per unit of the part. The other, the leave-as-is option, packs the oldest lines first. Approving records a pack list with the decision log entry and marks the listed late shipment as chased. Stock does not change. Sam can open the pack list from the log, pack by it, and print it to pack from paper. This is the decision that sits alone under "Today" on the five-decision list, and it is step 3 of the UJ-1 journey. Epic 22 already built the shared parts (engine functions, the pack-list block, `ocuChasedTime`, the `pack-list` component), so this epic adds only the kind's own files plus the shared changes that rulings allow.

## Stories

- Story 23.1: Raise "short today" with its two packing options (done)
- Story 23.2: Approve "short today": record the pack list and mark the late shipment chased
- Story 23.3: Print the pack list

## Requirements & Constraints

- **Detection:** one candidate per part short today, uid `short-today__<part uid>`, and none when no part is short. On the supplied dataset as of December 11 that is candy canes alone (PART001): 70 on hand, all shippable, 86 needed, 139 lines due. As of December 14: 133 needed, 202 lines due.
- **Deadline and money at risk:** the deadline is the as-of date. Money at risk is the value of the lines that wait under the leave-as-is option ($499.90 on December 11).
- **Options:** "pack by revenue per candy cane" ships 131 lines ($6,733.69) and 8 wait ($279.92). "Pack the oldest first" (leave as is) ships 129 ($6,513.71) and 10 wait on 9 sales orders ($499.90). As of December 14: by revenue, 170 ship ($8,898.30) and 32 wait ($1,119.68); oldest first, 166 ship ($8,228.34) and 36 wait ($1,789.64).
  - A line ships whole or waits, first fit: a line that does not fit waits and the walk goes on.
  - By revenue: revenue per unit, highest first, then the older requested ship date, then the sales order uid, then the line uid.
  - Oldest first: the older requested ship date, then the sales order uid, then the line uid. This tie-break was measured and settles Epic 22's open $444.90 figure.
  - Neither option has an amount, so the decision never asks for the large-amount step.
- **Leave-as-is with a plan:** the leave-as-is option changes no stock and never asks first, but it may still keep a record and mark what it names. Approving oldest first records its pack list and marks the late shipment as chased, the same way the recommended option does. A leave-as-is option with no operations and no record still changes nothing, so every other kind's leave-as-is behaves as before.
- **Recommended option:** pack by revenue when it ships more revenue than oldest first. Otherwise oldest first, which then carries both recommended and leave-as-is. The reason states the gap ($219.98 on December 11, $669.96 on December 14).
- **Facts:** list the shipments on the way that carry the part, each with its estimated arrival, or "longer than any delivery on record" for an overdue one. On December 11 that is ten shipments with 2,448 candy canes, one of them overdue (440). On December 14 four are overdue (1,047). The facts also say that ordering more cannot help today.
- **Plan (23.2):** for either option, return a record holding the pack list. It lists every due line in packing order, each with ships or waits, store, basket and quantity, requested ship date, units of the part, revenue, and revenue per unit. The plan sets `ocuChasedTime` to `@now` once for each listed shipment past its requested delivery date. On December 11 that is one shipment of 440, SUP-0003. It changes no lot.
- **Failure (23.2):** a tier 2 test forces a failure partway through. Every changed row is put back, no chased mark remains, no pack list is kept, and the action is logged as failed.
- **DW-570 (23.2):** add Approve and Confirm tests where the plan's record holds a malformed pack list. The expected result is a failed entry with no record, and nothing applied.
- **Settled:** once approved, the candidate is not raised again before a reset (AD-27). Story 23.1 covered DW-420: a second part that becomes short today raises a new uid and its own issue.
- **Result wording:** "Done. You chose to pack first the orders that earn the most per candy cane. The pack list is recorded: 131 lines ship, 8 wait. 1 shipment is marked as chased. 4 decisions left.", followed by "See it in the decision log" and then "See the pack list". The count follows the decisions open at the time.
- **Print (23.3):** extend Story 17.1's print stylesheet to the pack list.
  - No navigation, guide strip or buttons. Black on white.
  - The as-of date, the dataset and the page number on every page. No row split across pages. Money and counts stay right-aligned.
  - A browser test prints to PDF and checks that the rows and the header line are present.
  - No new public text, except "Page {n} of {m}" if the browser cannot number the pages.
- **README (23.2):** add one file under `docs/readme/` that describes the decision, its options and the pack list, using the `expected/` figures. It says the pack list is a plan that changes no stock, and the README check must pass.

## Technical Decisions

- **Kind files (AD-2, AD-28):** Story 23.1 delivered the following. Story 23.2 adds `plan`, the `.option.<id>.result` keys and the README.
  - The module `python/ocudocket/kinds/short_today.py` (`KIND`, `STEP = "3"`, `detect`, `figures`, a private first-fit `_pack`).
  - The catalog `OcuDocket.Text.ShortToday`.
  - The KPI declaration `OcuDocket.Ops.ShortTodayKpi`.
  - `expected/supplied/<2026-12-11|2026-12-14>/short-today.json`, with names under `short-today.part001.*`. Figures the step 3 engine file owns are not repeated there.
  - Nothing goes in `contract/`, `OcuDocket.Api` or `web/`.
- **Own-kind key parameter (U-194, amended convention):** a stored parameter may be `{"key": "<kind>.<thing>.<part>"}`, a key of the item's own kind and never free text. `items.py` checks the prefix and the three segments. `Flow/Shape.cls` (`Lay`/`KeyText`) renders the key through the kind's catalog, in this order:
  - a known own key renders as itself;
  - a missing `.one`/`.many` word falls back to the kind's `unit.one`/`unit.many`;
  - any other missing or other-kind key renders `<kind>.subject.fallback`;
  - with no fallback in the catalog, the item is refused. A raw key is never served.

  The catalog holds `<part>.title`, `.one` and `.many` for all 16 supplied parts.
- **One implementation per quantity (AD-4):** take stock, the can-ship rule, "part short today", the due lines, the estimated arrival and the overdue rule from `python/ocudocket/engine/`. Add no engine function. The rules core stays pure (AD-1): no `iris` import, no clock, file, network or environment read. Money is a `Decimal`, and a two-place decimal string at every boundary.
- **Text (AD-15):** the rules core returns keys and numbers, never prose. The overdue arrival is the key cell `short-today.row.overdue`, which `Shape` renders. The chased time is the row's `chasedAt` field (a UTC instant), never part of a sentence.
- **Plan and executor (AD-11, AD-13):** `plan` returns ordered single-row operations plus an optional record, checked by `items.check_plan`. The executor alone applies them, substitutes `@now`, and journals each change for the put-back. `Text.PackList` renders the pack list's display text once, at `Flow/Action.cls` `EntryOf`. `OcuDocket.Store.DecisionLog` keeps it as an opaque `record` and serves it from the log and, under `record`, with the settled decision.
- **DW-576:** pin (e) of `ci/tests/contract-step-3.test.sh` allows `ocuChasedTime` in `python/` only in `ocudocket_io/tables.py`. Story 23.2's plan must add `short_today.py` to its ALLOWED list.
- **Approve and leave-as-is (Story 23.2):** Approve asks for the plan of every option, including leave-as-is. A leave-as-is plan goes through the executor (all or nothing) only when it has operations or a record; otherwise the existing "nothing was changed" path stays. `src/OcuDocket/Flow/Approve.cls` is touched for this.
- **Print (Story 23.3):** a display story with no kind file. It extends `web/src/styles/print.css` (Story 17.1's stylesheet), so the kind stories' rule of no `web/` changes does not bind it.
- **Step switch:** step `3` runs only when instance configuration (`OCUDOCKET_STEPS`) switches it on. No story edits `release/steps`. Tier 2 tests set steps `0 1 2a 3` and run `Installer.RunDeclarations()`. The tier 3 test approves through `completeissueworkflow` on a stack with step 3 on.
- **Known gap (DW-602, deferred):** a part that `plugins._set_aside` removes for breaking the one-price rule keeps its due lines, so it reads as short. The supplied dataset has no such part.

## UX & Interaction Patterns

- The title comes from the part's catalog key, for example "Candy canes are short today". The recommended short form on the decision row reads "Pack first the orders that earn the most per candy cane: 131 lines ship, 8 wait".
- Approve opens no dialog. The result notice keeps both links, the log link first. "See the pack list" opens the decision log at the new entry with the `pack-list` open in place. On the log, short-today entries carry the "See the pack list" link.
- Epic 22's component fixes the pack list's columns and groups: "Ship: 131 lines", "Wait: 8 lines", seven columns, and "This is a plan. Stock on hand does not change." This epic only feeds it data.

## Cross-Story Dependencies

- Story 23.3 does not depend on 23.2. It needs Story 22.3's pack-list display and Story 17.1's print stylesheet, and it stages its log entry the way `PackListEntryTest` does.
- Story 23.2 builds on 23.1's module (its pack order and first-fit `_pack`), its catalog (adding the `.result` keys), its expected files, and `ShortTodayListTest` as the tier 2 base.
- Both stories use the following earlier work:
  - Epic 22's engine functions, pack-list block, `Text.PackList`, `ocuChasedTime` and `pack-list` component.
  - Epic 10's executor and log.
  - Epic 17's log views and print stylesheet.
- Later epics depend on this one:
  - Epic 26's chase job expects short today's single chased shipment of 440, leaving 17 listed.
  - Epics 25 and 26 read "part short today" from the engine, not from this kind.
  - Epics 24 and 26 may reuse the own-kind key parameter to name parts.
  - The step 3 journey checks expect short today alone under "Today" at $499.90. The guide names it second, after stop buying.
