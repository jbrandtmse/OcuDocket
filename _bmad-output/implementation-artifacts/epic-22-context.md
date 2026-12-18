# Epic 22 Context: Step 3 contract: order lead time, order-by date, supplier choice (gate)

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 22 is the contract story (gate) for build step 3. It puts every quantity the step 3 decisions and job need in one place before they fan out. The rules core gains the order lead time, the order-by date, the supplier choice, the estimated arrival and "part short today". The API contract gains the pack-list block, carried as a log entry's `record`, and the row fields for a shipment on the way. The `ocuChasedTime` attribute is declared on supplier shipments. The screen gets the `pack-list` component, so Sam can open a recorded pack list and pack by the plan he approved. With this merged, the "short today", "order short parts" and "move suppliers" decisions and the "chase overdue shipments" job (Epics 23 to 26) each add only a plug-in and never touch the engine, the contract, `OcuDocket.Api` or `web/`.

## Stories

- Story 22.1: Add the step 3 engine functions (done)
- Story 22.2: Add the pack-list block to the contract and declare `ocuChasedTime` (done)
- Story 22.3: Build the pack-list display (next)

## Requirements & Constraints

- **One function per quantity (22.1, done).** Each step 3 quantity is one function in `python/ocudocket/engine/`; kinds, jobs, tools and API calls take it from there and never recompute it. The overdue-shipment rule stays Epic 2's. Frozen figures live only in the step 3 engine's own `expected/` files and are reproduced by Epic 2's reference-figure harness.
- **Estimated arrival:** ship date plus 3 days, or the as-of date if later. An overdue shipment has no estimated arrival and shows the fixed text "longer than any delivery on record".
- **Pack list (FR-15):** two groups, ship and wait, each with a name, a count and revenue. Each sales order line carries ships or waits, store, basket, quantity, requested ship date, units of the part, revenue and revenue per unit, in the order the approved option packs them. It is a plan: stock on hand does not change. It is kept with its decision log entry, never as product records. For the supplied dataset's fixture: 131 lines ship, 8 wait.
- **Chased mark (FR-21, 22.2 done):** `ocuChasedTime` on supplier shipments; after the installer's load only the executor writes it.
- **Screen floor (NFR-4/5/6):** designed for 1024 px and wider; sentences and figures at least 18 px, short labels at least 16 px; touch targets at least 44 px; WCAG 2.1 AA contrast; light and dark both ship and follow the device setting; plain words, every date shows its year.
- **Carry-over items now in Story 22.3 (Epic 17 has merged, so these files are free):**
  - The `keep-21` option example in `contract/decisions.json` carries the labels the server actually serves (reported as recommended, cautious, leave-as-is; confirm on the supplied dataset), with the matching pills and tones in `web/src/app/decisions/decision-detail.spec.ts` (chosen, recommended, `decision-detail.option.cautious`, leave-as-is; tones success, recommended, neutral, neutral).
  - The settled decision's read (`Flow/Lists.cls` `Settled`) serves the entry's `record` under the key `record` only when the entry has one. Story 22.2 already added the key to the contract's `SettledDecision`.
  - DW-569: a row cell can carry a catalog key that the formatter renders (`Flow/Shape.cls` `FigureOf`), so a kind listing an overdue shipment states "longer than any delivery on record" from the catalog, never as free text from the rules core (AD-15). Today a cell is only a figure or `{text}`.
- **Platform:** a deployed (stub) product class's behavior is confirmed on a running instance before a story relies on it. Product data changes only through the documented data API.

## Technical Decisions

- **Rules core is pure (AD-1):** engine code imports nothing from `iris` and reads no clock, file, network or environment value; money is a `Decimal`, a two-place decimal string at every boundary.
- **Log entry record:** a record a plan attaches to a log entry (the pack list) is kept by `OcuDocket.Store.DecisionLog` and served by the `Log` area, and with a settled decision, under the key `record`, only when the entry has one. It is an opaque block, stored and served unchanged and unread. Its display text is rendered once, before storage, by `OcuDocket.Text.PackList` at `Flow/Action.cls` `EntryOf`, through the one formatter. The optional `record` is in the contract's `LogEntry` and `SettledDecision`, not `PressAnswer` (the result notice links to the log entry).
- **Contract formats (AD-14, AD-28):** JSON OpenAPI under `contract/`, checked and bundled by `ci/contract.py`; the screen's API types are generated from it with no drift. Money is a two-place decimal string, units and lines integers, dates `YYYY-MM-DD`, instants ISO 8601 UTC. Every displayed figure carries its display text from the formatter; sentences come from catalogs through the renderer. A clock time is always its own field (`chasedAt` on `Row`), never inside a sentence (AD-15).
- **Catalog keys** follow `<kind>.<thing>.<part>`; row cells may hold `text`, which is never stored. A DW-569 key cell must be rendered server-side by the formatter, so the screen still formats nothing.
- **Owned files (AD-23):** a contract story lists every owned file it edits. Only a contract story changes `ci/seams.txt`; add a line for any new public member of an open seam.
- **Tests:** tier 1 is the engine (`unittest`) and component tests (Vitest, light and dark). Tier 2 classes are `OcuDocket.Test.<Layer>.<Name>Test`; `ci/tier2/pack-list.test.sh` and `ci/tier2/log.test.sh` already validate a served `record` over HTTP.

## UX & Interaction Patterns

- **`pack-list` (UX-DR104),** built under `web/` against the contract, with fixtures:
  - Opens in place under its `log-entry`, in the pack-list slot Epic 17 left.
  - One container, two groups ("Ship: 131 lines", "Wait: 8 lines" for the fixture). Each group has a heading row on `canvas`: name in body-strong, count and revenue muted. Its tokens extend `decision-log` (group background canvas, row height, body-strong, muted figures).
  - Rows as in `figure-rows`, seven columns with headings from the API: "Store", "Basket", "Quantity", "Requested ship date", "Candy canes needed", "Revenue", "Revenue per candy cane". The group name carries the eighth field (ships or waits). Every line shows, no paging; money and counts right-aligned in tabular numerals.
  - Ends with "This is a plan. Stock on hand does not change."
- **Narrow layout:** if seven columns do not fit at 1024 px, each row stacks with no head row: the first cell in body-strong, then each other cell after its heading as a label.
- **Links:** the result notice (UX-DR28) shows "See it in the decision log" first, then "See the pack list" where one was recorded; pressing it opens the decision log at the new entry with its pack list open. On the log, "See the pack list" is a standalone link on short-today entries (UX-DR102).
- **In-place states:** "Loading…", or the shared failure notice with "Try again".
- **Rules:** groups told apart by words, not color; WCAG 2.1 AA in light and dark; the component sets no HTML from the API, formats no number and adds no amount. Use the shell's shared components and generated tokens; selectors start with `ocu-`, sizes in rem.

## Cross-Story Dependencies

- Stories run in order; 22.1 and 22.2 are merged on this branch, and Story 22.3 builds on 22.2's contract block, `Text.PackList` display text and the generated API types.
- Epic 17 (decision log views, `log-entry` and its pack-list slot) is merged into this branch, so 22.3 may now edit `web/src/app/log/*`, `web/src/app/decisions/decision-detail.spec.ts`, `Flow/Lists.cls` `Settled` and `Flow/Shape.cls` `FigureOf`. Reuse Epic 17's slot; do not add a second one.
- Reused, not re-added: Epic 10's executor, log store and `Log` area; Epic 11's `figure-rows` and `chasedAt`; the shell's `result-notice`, failure notice and clock helper.
- Epics 23 (short today and the pack list), 24, 25 and 26 open after Epic 22 and add nothing to `contract/`, `OcuDocket.Api` or `web/`; Stories 23.1 and 26.1 rely on the DW-569 key cell for the overdue text.
