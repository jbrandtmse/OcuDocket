"""Tests helper (never shipped): writes the second dataset's expected files and its review sheets.

The rules core works the figures over data/second's CSV files at the declared default settings; files() writes them to
expected/second/<snapshotDate>/<owner>.json, one file per owner the install compares for STEPS, and sheet() builds a review sheet
from those committed files (expected.read), not from worked values. S-7 is recorded: both sheets are approved, the main sheet as at
a678ddda and the delta sheet as at 22189351 (the Spec Change Logs of the specs of Stories 21.5 and 21.6). The approved owners' PINS
entries and both sheets change only with a recorded new review, noted in a story spec's Spec Change Log. The commands:

    cd python && python3.12 -B -m tests.second_expected files
    cd python && python3.12 -B -m tests.second_expected sheet
    cd python && python3.12 -B -m tests.second_expected sheet delta

`sheet` writes the main sheet, which covers the owners of SHEET_OWNERS. `sheet delta` writes the delta sheet, in the same format, for
every other owner of the files. Neither command ever rewrites a sheet: with no file at the sheet's path it writes one; with a file whose
bytes equal the text built now it writes nothing; with a file whose bytes differ it raises ValueError and writes nothing. The sheets
group the figures by the rule that produces them. For 2 or 3 spot figures of each group a sheet gives where Sam sees the number
and the CSV rows of data/second that produce it, which the helper derives from the data. A spot whose rows give its number (a count,
a sum, a share, a date) is checked against the figure's value; the rows of a simulation figure are its inputs and are not checked, and
the compare command is the check for it. The sheet's wording lives in GROUPS (main) and DELTA_GROUPS (delta), the tables of rule groups:
a figure that no group of its sheet claims stops the sheet. One command prints every figure with the engine's own value beside the file's value, a mark on each line, and
exits 0 only when all match (root, for the tests, is a folder holding a copy of expected/second; the data and the rules core are always
this checkout's):

    cd python && python3.12 -B -m tests.second_expected compare [root]

The pins of test_second_expected hold the sha256 of each written file and are updated from `pins`:

    cd python && python3.12 -B -m tests.second_expected pins

Recipe for a change to the owners or their files (a changed rule, a new owner or a dropped one). `files` writes over the approved
files, so it runs only as a step of this recipe. Nothing the recipe changes is committed until the owner's new review of each changed
sheet is recorded in a story spec's Spec Change Log. The steps, in this order:

  1. A dropped owner: `files` never removes a file, so remove its file with `git rm` and its literal path, for example
     `git rm expected/second/2026-12-11/<owner>.json` written out in full. An owner of the main sheet also leaves SHEET_OWNERS, and
     its groups leave GROUPS.
  2. A new owner gets its own sheet and its own review. The delta sheet covers every owner outside SHEET_OWNERS, so a new owner makes
     `sheet delta` refuse until the helper gives that owner its own sheet: a path, its owners (taken out of the delta sheet's share
     in committed()), a group table like DELTA_GROUPS (its rule line and 2 or 3 spots, each with its place and a derivation that
     names CSV rows), a command in main, a pin like DELTA_SHEET_PIN, and its place in SHEETS and in
     test_each_sheet_stays_the_bytes_s7_approved of test_second_expected.
  3. A changed rule: change its group's rule line and spots in GROUPS or DELTA_GROUPS when they no longer hold (a spot whose rows no
     longer give its value stops the sheet).
  4. `files`; then `pins`, pasted into PINS of test_second_expected.
  5. To change an approved sheet, `git rm` its file first, then run its command to write the new one. The owner reviews the new sheet.
  6. Once that review is recorded: SHEET_PIN and DELTA_SHEET_PIN of test_second_expected, set to the sha256 of each new sheet.
  7. In test_second_expected: the ten-owner count and the delta-owner list ["chase-overdue-shipments"] in
     test_the_main_sheet_owners_are_the_ten_pinned_ones_and_the_delta_owners_are_the_rest, and the delta figure count (7) in
     test_each_sheet_lists_the_figures_of_its_owners_only.
  8. The file names in OcuDocket.Test.Ops.FigureSkipTest (TestTheSecondDatasetWithItsExpectedFolderGetsNoLine).
  9. End with `compare` (exit 0), then the tier 2 FigureSkipTest and the --second install-tier case.
"""
import collections
import hashlib
import json
import os
import re
import sys
from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal
from fractions import Fraction

from ocudocket import plugins
from ocudocket.engine import deliveries, figures_2a, need, ordering, sales, stock, supply, today
from ocudocket.jobs import chase_overdue_shipments, pack_first_list, remove_expired_stock
from ocudocket.kinds import move_suppliers, order_short_parts, stop_buying
from ocudocket_io import csv_files, expected, manifest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATASET = "second"
DATASET_FOLDER = os.path.join(ROOT, "data", DATASET)
EXPECTED = os.path.join(ROOT, "expected")
SHEET = os.path.join(ROOT, "_bmad-output", "implementation-artifacts", "review-sheet-second-dataset.md")
DELTA_SHEET = os.path.join(ROOT, "_bmad-output", "implementation-artifacts", "review-sheet-second-dataset-delta-chase.md")
# The owners of the main sheet, approved with it (S-7). Any other owner of the files goes on the delta sheet, never on this one.
SHEET_OWNERS = (
    "move-suppliers",
    "order-short-parts",
    "pack-first-list",
    "remove-expired-stock",
    "shipping-rule",
    "short-today",
    "step-1-engine",
    "step-2a-engine",
    "step-3-engine",
    "stop-buying",
)
STEPS = ("0", "1", "2a", "second-dataset", "3")
SETTINGS = {"minimum-days": "21"}
PART_SEGMENT = re.compile(r"^(?:part|prod)\d+$")
DATE_SEGMENT = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def context():
    """The figures' context: the dataset, the manifest's snapshot date and horizon, and the declared default settings."""
    found = manifest.load(DATASET_FOLDER)
    return {"dataset": DATASET, "asOf": found["snapshotDate"], "horizon": found["horizon"], "settings": dict(SETTINGS)}


def as_of():
    return manifest.load(DATASET_FOLDER)["snapshotDate"]


def folder(root=ROOT):
    """The folder of the files: <root>/expected/second/<snapshotDate>."""
    return os.path.join(root, "expected", DATASET, as_of())


def engine_owners():
    """The engine owners the install compares for STEPS, sorted: each expected.ENGINES owner that expected.owners gives."""
    given = expected.owners(plugins.scan(STEPS), STEPS)
    return sorted(engine.OWNER for engine in expected.ENGINES if engine.OWNER in given)


def _plain_name(name):
    """Whether a step 2a figure name has no part id segment and no date segment."""
    return not any(PART_SEGMENT.fullmatch(part) or DATE_SEGMENT.fullmatch(part) for part in name.split("."))


def worked():
    """{owner: {name: value}} in the order of the figures each owner works: the listed plug-ins that have a figures function in full,
    then each engine owner of STEPS: step 1's figures with no next-expiring case, step 2a's need and supply figures that name no part
    and no day, and step 3's worked figures in full. Owners come out sorted."""
    tables = csv_files.read(DATASET_FOLDER)
    where = context()
    found = plugins.figures(plugins.scan(STEPS), tables, where)
    for engine in expected.ENGINES:
        if engine.OWNER not in engine_owners():
            continue
        if engine.OWNER == figures_2a.OWNER:
            given = {figures_2a.NEED + "case": 0, figures_2a.SUPPLY + "case": 0}
            found[engine.OWNER] = {name: value for name, value in engine.worked(tables, where, given).items() if _plain_name(name)}
        else:
            found[engine.OWNER] = engine.worked(tables, where, {})
    return {owner: found[owner] for owner in sorted(found)}


def text(figures):
    """The bytes of one file as text: the form of the supplied files."""
    return json.dumps({"figures": figures}, indent=2) + "\n"


def files(root=ROOT):
    """Writes expected/second/<snapshotDate>/<owner>.json for each owner of worked(); returns the relative paths written."""
    target = folder(root)
    os.makedirs(target, exist_ok=True)
    written = []
    for owner, figures in worked().items():
        with open(os.path.join(target, owner + ".json"), "w", encoding="ascii", newline="\n") as handle:
            handle.write(text(figures))
        written.append(os.path.relpath(os.path.join(target, owner + ".json"), root))
    return written


def digest(path):
    with open(path, "rb") as handle:
        return hashlib.sha256(handle.read()).hexdigest()


def pins(root=ROOT):
    """{owner: sha256 of the committed file}, for the S-7 pin table of test_second_expected."""
    target = folder(root)
    return {name[: -len(".json")]: digest(os.path.join(target, name)) for name in sorted(os.listdir(target)) if name.endswith(".json")}




COMPARE_COMMAND = "cd python && python3.12 -B -m tests.second_expected compare"
SHOWN_KEYS = 3
SHOWN_ALL = 12

Source = collections.namedtuple("Source", "file column keys how")


class Data:
    """The dataset read once, for the derivations of the sheet's input rows: the CSV tables, the context, the engine's lots and prices,
    and the committed figures ({"<owner>/<name>": value}) the derivations check themselves against."""

    def __init__(self, figs):
        self.tables = csv_files.read(DATASET_FOLDER)
        self.context = context()
        self.as_of = self.context["asOf"]
        self.horizon = self.context["horizon"]
        self.figs = figs
        self.lots = stock.inventory_lots(self.tables)
        self.prices = stock.unit_prices(self.tables)
        self.files = {entry["table"]: entry["file"] for entry in manifest.load(DATASET_FOLDER)["files"]}
        self._supplied = None
        self._on_order = None

    def source(self, table, column, keys, how):
        return Source(self.files[table], column, list(keys), how)

    def supplied(self):
        if self._supplied is None:
            self._supplied = supply.supply(self.tables, self.as_of, self.horizon, int(SETTINGS["minimum-days"]))
        return self._supplied

    def on_order(self):
        """The purchase order lines on order whose arrival counts in the window, as the supply figures read them."""
        if self._on_order is None:
            lines = deliveries.on_order(
                deliveries.purchase_orders(self.tables), deliveries.purchase_order_lines(self.tables), deliveries.supply_shipments(self.tables)
            )
            self._on_order = supply._on_order_in_window(lines, self.as_of, self.horizon)
        return self._on_order


def _day(text):
    return date.fromisoformat(text)


def _decimal(exact):
    return exact if isinstance(exact, Decimal) else Decimal(exact.numerator) / Decimal(exact.denominator)


def agrees(value, measured):
    """Whether the number the derived rows give is the figure's value: text compares as text, a number rounded half up to the places
    the figure writes. A derivation that measured nothing (None) is an error, never a match."""
    if measured is None:
        raise ValueError("a spot derivation measured nothing for the value %s" % (value,))
    if isinstance(measured, str):
        return measured == value
    want = Decimal(str(value))
    places = max(0, -want.as_tuple().exponent)
    return _decimal(measured).quantize(Decimal(1).scaleb(-places), rounding=ROUND_HALF_UP) == want


def _kind_of(kind, units, value, count):
    return {"lots": count, "lines": count, "shipments": count, "units": units, "value": value}[kind]


def lot_rows(d, owner, name):
    found = re.fullmatch(r"stock\.(on-hand|expired|expiring\.(\d+)|shippable\.(\d+))\.(lots|units|value)", name)
    if found is None:
        raise ValueError("%s/%s is not a stock figure of lots" % (owner, name))
    stocked = [lot for lot in d.lots if lot["units"] > 0]
    kind = found.group(1).split(".")[0]
    if kind == "on-hand":
        chosen, how = stocked, "every lot of quantity above 0"
    elif kind == "expired":
        chosen = [lot for lot in stocked if lot["expiry"] < d.as_of]
        how = "the lots of quantity above 0 whose ExpirationDate is before the as-of date"
    elif kind == "expiring":
        last = (_day(d.as_of) + timedelta(days=int(found.group(2)))).isoformat()
        chosen = [lot for lot in stocked if d.as_of <= lot["expiry"] <= last]
        how = "the lots of quantity above 0 not yet expired whose ExpirationDate is on or before the as-of date plus %s days" % found.group(2)
    else:
        chosen = [lot for lot in stocked if stock.can_ship(lot["expiry"], d.as_of, int(found.group(3)))]
        how = "the lots of quantity above 0 whose ExpirationDate is after the as-of date plus %s days" % found.group(3)
    units = sum((lot["units"] for lot in chosen), Decimal(0))
    value = stock.value_of([(lot["part"], lot["units"]) for lot in chosen], d.prices)
    return [d.source(stock.INVENTORY, "id", [lot["uid"] for lot in chosen], how)], _kind_of(found.group(4), units, value, len(chosen))


def rule_deadline(d, owner, name):
    minimum = int(SETTINGS["minimum-days"])
    shippable = [lot for lot in d.lots if lot["units"] > 0 and stock.can_ship(lot["expiry"], d.as_of, minimum)]
    earliest = min(lot["expiry"] for lot in shippable)
    first = [lot["uid"] for lot in shippable if lot["expiry"] == earliest]
    how = (
        "the lot or lots that can still ship at the minimum days and expire first: the deadline is their ExpirationDate less the minimum days"
    )
    return [d.source(stock.INVENTORY, "id", first, how)], (_day(earliest) - timedelta(days=minimum)).isoformat()


def supplier_share(d, owner, name):
    supplier = name.split(".")[1].upper()
    mine = [one for one in deliveries.supply_shipments(d.tables) if one["supplier"] == supplier and one["delivered"] is not None]
    on_time = sum(1 for one in mine if _day(one["delivered"]) <= _day(one["requested"]))
    how = "the delivered shipments of %s (DeliveryDate recorded); on time is a DeliveryDate on or before RequestedDeliveryDate" % supplier
    return [d.source(deliveries.SHIPMENTS, "ID", [one["uid"] for one in mine], how)], stock.share(on_time, len(mine))


def longest_delivery(d, owner, name):
    shipments = deliveries.supply_shipments(d.tables)
    longest = deliveries.longest_delivery_days(shipments)
    rows = [one["uid"] for one in shipments if one["delivered"] is not None and (_day(one["delivered"]) - _day(one["shipped"])).days == longest]
    how = "the delivered supplier shipments with the most days from ShipDate to DeliveryDate"
    return [d.source(deliveries.SHIPMENTS, "ID", rows, how)], longest


def late_orders(d, owner, name):
    orders = sales.sales_orders(d.tables)
    unshipped = sales.unshipped_lines(orders, sales.sales_lines(d.tables), sales.shipped_line_uids(d.tables))
    late = sales.late_sales_orders(orders, unshipped, d.as_of)
    how = "the open or part-shipped orders that have a line no shipment line ships and a RequestShipDate before the as-of date"
    return [d.source(sales.ORDERS, "ID", [one["uid"] for one in late], how)], len(late)


def basket_revenue(d, owner, name):
    basket = name.split(".")[-1].upper()
    lines = [line for line in sales.sales_lines(d.tables) if line["basket"] == basket]
    return [d.source(sales.LINES, "ID", [line["uid"] for line in lines], "every sales order line of %s, shipped or not" % basket)], sum(
        (line["value"] for line in lines), Decimal(0)
    )


def forecast_need(d, owner, name):
    first, last = _day(d.as_of), _day(d.horizon)
    total, keys = Fraction(0), []
    for row in need.demand_forecast(d.tables):
        start = _day(row["start"])
        end = start + timedelta(days=row["days"] - 1)
        overlap = (min(end, last) - max(start, first)).days + 1
        if overlap > 0:
            keys.append(row["uid"])
            total += Fraction(row["quantity"]) * overlap / row["days"]
    how = "the forecast rows whose period reaches the window; each is spread evenly over its days and only the days from the as-of date through the horizon count"
    return [d.source(need.FORECAST, "ID", keys, how)], total


def open_order_need(d, owner, name):
    orders = sales.sales_orders(d.tables)
    by_uid = {order["uid"]: order for order in orders}
    unshipped = sales.unshipped_lines(orders, sales.sales_lines(d.tables), sales.shipped_line_uids(d.tables))
    kept = []
    for line in unshipped:
        requested = by_uid[line["order"]]["requested"]
        needed = d.as_of if requested is None or requested < d.as_of else requested
        if needed <= d.horizon:
            kept.append(line)
    how = "the lines of open or part-shipped orders that no shipment line ships and that are needed by the horizon (RequestShipDate, or the as-of date when it is earlier)"
    return [d.source(sales.LINES, "ID", [line["uid"] for line in kept], how)], sum((line["quantity"] for line in kept), Decimal(0))


def covered_on_order(d, owner, name):
    covered = set(d.supplied()["covered"])
    lines = [line for line in d.on_order() if line["part"] in covered]
    units = sum((line["units"] for line in lines), Decimal(0))
    value = stock.value_of([(line["part"], line["units"]) for line in lines], d.prices)
    kind = name.rsplit(".", 1)[-1]
    how = (
        "the lines on order of the covered parts: open or part-shipped order, line not Cancelled, quantity not yet on a supply shipment line, "
        "and a requested delivery inside the window"
    )
    return [d.source(deliveries.ORDER_LINES, "ID", [line["uid"] for line in lines], how)], _kind_of(kind, units, value, len(lines))


def stopped_lines(d, owner, name):
    worked = stop_buying._worked(d.tables, d.context)
    lines = worked["stoppable"]
    units = sum((line["units"] for line in lines), Decimal(0))
    value = stop_buying._value(lines, worked["prices"])
    kind = name.rsplit(".", 1)[-1]
    how = (
        "the lines on order of the covered parts that nothing has shipped, on an Open order whose requested ship date is after the as-of date"
    )
    return [d.source(deliveries.ORDER_LINES, "ID", [line["uid"] for line in lines], how)], _kind_of(kind, units, value, len(lines))


def expired_lots(d, owner, name):
    removed, left_out, prices = remove_expired_stock._worked(d.tables, d.context)
    kind = name.split(".")[0]
    chosen, how = {
        "removed": (removed, "the expired lots (ExpirationDate before the as-of date) whose product Category in products.csv is not Packaging"),
        "left-out": (left_out, "the expired lots whose product Category in products.csv is Packaging"),
        "listed": (removed + left_out, "every expired lot of quantity above 0"),
    }[kind]
    units = sum((lot["units"] for lot in chosen), Decimal(0))
    value = stock.value_of([(lot["part"], Decimal(lot["units"])) for lot in chosen], prices)
    return [d.source(stock.INVENTORY, "id", [lot["uid"] for lot in chosen], how)], _kind_of(name.rsplit(".", 1)[-1], units, value, len(chosen))


def pack_first(d, owner, name):
    found = re.fullmatch(r"pack-first-list\.(?:(\d+)\.)?(lots|units|value)", name)
    minimum = int(found.group(1)) if found.group(1) else int(SETTINGS["minimum-days"])
    listed = pack_first_list.listed(d.tables, d.as_of, d.horizon, minimum)
    how = (
        "the lots of quantity above 0 that can ship on the as-of date at the minimum days and can no longer ship a week later "
        "(ExpirationDate after the as-of date plus the minimum days, and not after that day plus a week)"
    )
    return [d.source(stock.INVENTORY, "id", [row["uid"] for row in listed["rows"]], how)], _kind_of(
        found.group(2), listed["units"], listed["value"], listed["lots"]
    )


def unreliable_suppliers(d, owner, name):
    worked = move_suppliers._worked(d.tables, d.context)
    how = "the suppliers whose on-time share, worked from their supply shipments, is below the plug-in's line"
    return [d.source(deliveries.SUPPLIERS, "ID", worked["suppliers"], how)], " ".join(worked["suppliers"])


def moved_lines(d, owner, name):
    worked = move_suppliers._worked(d.tables, d.context)
    lines = worked["lines"]
    units = sum((line["units"] for line in lines), Decimal(0))
    value = stock.value_of([(line["part"], line["units"]) for line in lines], worked["prices"])
    how = "every line on order with those suppliers (open or part-shipped order, line not Cancelled, quantity not yet on a supply shipment line)"
    return [d.source(deliveries.ORDER_LINES, "ID", [line["uid"] for line in lines], how)], _kind_of(
        name.rsplit(".", 1)[-1], units, value, len(lines)
    )


def part_on_hand(d, owner, name):
    part = name.split(".")[1].upper()
    mine = [lot for lot in d.lots if lot["part"] == part and lot["units"] > 0]
    how = "the lots of %s with quantity above 0 (the part that is short today)" % part
    return [d.source(stock.INVENTORY, "id", [lot["uid"] for lot in mine], how)], sum((lot["units"] for lot in mine), Decimal(0))


def due_lines(d, owner, name):
    lines = today.parts_short_today(d.tables, d.as_of)["lines"]
    how = "the unshipped sales order lines needed on the as-of date: the order is open or part-shipped and its RequestShipDate is that day, earlier, or empty"
    return [d.source(sales.LINES, "ID", [line["uid"] for line in lines], how)], len(lines)


def short_part(d, owner, name):
    part = name.split(".")[1].upper()
    mine = [lot["uid"] for lot in d.lots if lot["part"] == part and lot["units"] > 0]
    rows = [row for row in need.bill_of_materials(d.tables) if row["part"] == part and not row["alternate"]]
    baskets = {row["basket"] for row in rows}
    first, last = _day(d.as_of), _day(d.horizon)
    forecast = [
        row["uid"]
        for row in need.demand_forecast(d.tables)
        if row["basket"] in baskets and min(_day(row["start"]) + timedelta(days=row["days"] - 1), last) >= max(_day(row["start"]), first)
    ]
    orders = sales.sales_orders(d.tables)
    requested = {order["uid"]: order["requested"] for order in orders}
    booked = [
        line["uid"]
        for line in sales.unshipped_lines(orders, sales.sales_lines(d.tables), sales.shipped_line_uids(d.tables))
        if line["basket"] in baskets
        and (d.as_of if requested[line["order"]] is None or requested[line["order"]] < d.as_of else requested[line["order"]]) <= d.horizon
    ]
    arriving = [line["uid"] for line in d.on_order() if line["part"] == part]
    on_the_way = {one["uid"] for one in deliveries.on_the_way(deliveries.supply_shipments(d.tables))}
    shipping = [row["ID"] for row in d.tables[deliveries.LINES] if row["ProductId"] == part and row["ShipmentId"] in on_the_way]
    ordered = {one["part"]: one for one in order_short_parts._worked(d.tables, d.context)["parts"]}
    measured = Decimal(ordered[part]["full"])
    if name.endswith(".full-cost"):
        measured = stock.value_of([(part, measured)], d.prices)
    return [
        d.source(stock.INVENTORY, "id", mine, "the lots of %s on hand" % part),
        d.source(need.BILL, "bomid", [row["uid"] for row in rows], "the bill of materials rows that put %s in a basket (not alternates)" % part),
        d.source(need.FORECAST, "ID", forecast, "the forecast rows of those baskets that reach the window"),
        d.source(sales.LINES, "ID", booked, "the unshipped sales order lines of those baskets needed by the horizon"),
        d.source(deliveries.ORDER_LINES, "ID", arriving, "the lines on order of %s that arrive in the window" % part),
        d.source(deliveries.LINES, "ID", shipping, "the shipment lines of %s on shipments that have no DeliveryDate" % part),
    ], measured


def order_lead_time(d, owner, name):
    shipments = deliveries.supply_shipments(d.tables)
    placed = deliveries.placed_dates(d.tables)
    order_of = {line["uid"]: line["order"] for line in deliveries.purchase_order_lines(d.tables)}
    pairs = []
    for one in shipments:
        if one["delivered"] is None:
            continue
        for order in dict.fromkeys(order_of[line["orderLine"]] for line in one["lines"]):
            pairs.append(((_day(one["delivered"]) - _day(placed[order])).days, one["uid"], order))
    pairs.sort(key=lambda pair: pair[0])
    at = (len(pairs) * ordering.SHARE_TENTHS + 9) // 10 - 1
    pivot = pairs[at]
    delivered = [one["uid"] for one in shipments if one["delivered"] is not None]
    return [
        d.source(
            deliveries.SHIPMENTS,
            "ID",
            [pivot[1]],
            "the delivered shipment at the 9-in-10 place of the %d (order, shipment) pairs, sorted by days from PlacedDate to DeliveryDate" % len(pairs),
        ),
        d.source(deliveries.ORDERS, "ID", [pivot[2]], "the purchase order of that pair"),
        d.source(deliveries.SHIPMENTS, "ID", delivered, "the sample: every delivered supply shipment, paired with the purchase orders its lines ship"),
    ], pivot[0]


def chosen_supplier(d, owner, name):
    shipments = deliveries.supply_shipments(d.tables)
    chosen = ordering.supplier_choice(deliveries.on_time_share(shipments, deliveries.suppliers(d.tables)))
    mine = [one["uid"] for one in shipments if one["supplier"] == chosen and one["delivered"] is not None]
    return [
        d.source(deliveries.SUPPLIERS, "ID", [chosen], "the supplier with the highest on-time share (then the most deliveries, then the smaller id)"),
        d.source(deliveries.SHIPMENTS, "ID", mine, "its delivered shipments, which give that share"),
    ], chosen


# The rule groups of the review sheet, in sheet order: (title, the rule in one plain line, the patterns of "<owner>/<name>" the group
# takes, the spot figures). The first group whose pattern matches a figure takes it, so a figure that no group takes stops the sheet. A spot is (pattern of the figure, where Sam sees it, the derivation of its input rows): the first
# committed figure that matches is the spot, and the derivation reads its CSV rows from data/second and gives the number they
# measure, which must be the figure's value; for a simulation figure that number is the engine's own and the rows are its inputs.
# The authored text holds no figure value.
GROUPS = (
    (
        "Expired and expiring stock",
        "A lot is expired when its expiry date is before the as-of date; it is expiring when it is not expired and expires within the window "
        "(step 1 engine: stock.expired_stock, stock.expiring_within). The share figures are those units over the units on hand; the "
        "share-with-expired figures add the expired units to them first.",
        (r"step-1-engine/stock\.(expired|expiring)\..*",),
        (
            (
                r"step-1-engine/stock\.expired\.units",
                "KPI tile \"Expired stock\" (its units and lots). REST: GET /v1/kpis, the item named \"Expired stock\", field figure.text.",
                lot_rows,
            ),
            (
                r"step-1-engine/stock\.expiring\.21\.units",
                "KPI tile \"Stock expiring within 3 weeks\", its counts line (\"... of ... units.\"). REST: GET /v1/kpis, the item named \"Stock expiring within 3 weeks\", field setting.",
                lot_rows,
            ),
        ),
    ),
    (
        "Stock on hand, shippable stock and the shipping rule",
        "A lot can ship only if it expires after the as-of date plus the minimum days (stock.can_ship). The shipping rule's deadline is the "
        "earliest shippable expiry less the minimum days. The expires-unused, saves and shelf-life figures are the step 2a supply "
        "simulation at each minimum days; the store-delivery figure is the longest warehouse-to-store delivery on record.",
        (
            r"step-1-engine/stock\.(on-hand|shippable)\..*",
            r"shipping-rule/.*",
            r"step-2a-engine/supply\.(expires-unused|saves|store-delivery|shelf-life-left)\..*",
        ),
        (
            (
                r"step-1-engine/stock\.on-hand\.units",
                "KPI tile \"Stock expiring within 3 weeks\", the total of its counts line (\"... of ... units.\"). REST: GET /v1/kpis, the item named \"Stock expiring within 3 weeks\", field setting.",
                lot_rows,
            ),
            (
                r"step-1-engine/stock\.shippable\.21\.units",
                "KPI tile \"Shippable stock\" at the default minimum days. REST: GET /v1/kpis, the item named \"Shippable stock\", field figure.text.",
                lot_rows,
            ),
            (
                r"shipping-rule/shipping-rule\.deadline",
                "Decision list row \"Keep or relax the 3-week shipping rule\". REST: GET /v1/decisions, groups[].decisions[] of that title, field deadline.",
                rule_deadline,
            ),
        ),
    ),
    (
        "Supplier deliveries",
        "On-time share is the shipments delivered on or before the requested delivery date over those delivered, for each supplier "
        "(deliveries.on_time_share); the longest delivery is the most days from ship date to delivery date (deliveries.longest_delivery_days). "
        "A shipment is on the way while it has no delivery date, and overdue once it has been on the way at least as long as the longest "
        "delivery (deliveries.on_the_way, deliveries.overdue_shipments); those figures count their shipments, units and value.",
        (r"step-1-engine/(on-time|delivery|shipments)\..*",),
        (
            (
                r"step-1-engine/on-time\..*\.share",
                "Task check 1, \"Supplier performance KPI\": the supplier's row. REST: GET /v1/kpis/task-checks, task 1, rows[] of that supplier, field now.",
                supplier_share,
            ),
            (
                r"step-1-engine/delivery\.longest-days",
                "Install output only: its CHECK line.",
                longest_delivery,
            ),
        ),
    ),
    (
        "Sales orders",
        "A sales order is late when it is open, has a line no shipment ships and has a requested ship date before the as-of date "
        "(sales.late_sales_orders); the on-or-before figure counts a requested ship date on the as-of date as late too; a basket's revenue "
        "is the value of every line of that product (sales.ordered_revenue_by_basket).",
        (r"step-1-engine/sales\..*",),
        (
            (
                r"step-1-engine/sales\.late-orders",
                "KPI tile \"Late sales orders\". REST: GET /v1/kpis, the item named \"Late sales orders\", field figure.value.",
                late_orders,
            ),
            (
                r"step-1-engine/sales\.revenue\.ordered\.prod\d+",
                "KPI tile \"Revenue by basket\": that basket's line. REST: GET /v1/kpis, the item named \"Revenue by basket\", rows[] of that basket, field value.",
                basket_revenue,
            ),
        ),
    ),
    (
        "Need",
        "The baskets needed through the horizon: the demand forecast spread over its days, plus the open sales order lines on their requested "
        "days, by week (need.need).",
        (r"step-2a-engine/need\..*",),
        (
            (
                r"step-2a-engine/need\.forecast\.baskets",
                "Decision \"Order the parts that will run short\", the fact \"Baskets needed through\", its forecast count. REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.",
                forecast_need,
            ),
            (
                r"step-2a-engine/need\.open-orders\.baskets",
                "The same fact, its count on open sales orders. REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.",
                open_order_need,
            ),
        ),
    ),
    (
        "Supply against need",
        "The supply simulation (supply.supply): which parts run short against need and which are covered, and what is on order for the "
        "covered parts.",
        (r"step-2a-engine/supply\..*",),
        (
            (
                r"step-2a-engine/supply\.covered\.on-order\.lines",
                "Decision \"Stop buying parts that are already covered\", the fact \"On order for ... that are already covered\". REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.",
                covered_on_order,
            ),
            (
                r"step-2a-engine/supply\.covered\.on-order\.units",
                "The same fact. REST: as above, facts[], field sentence.",
                covered_on_order,
            ),
        ),
    ),
    (
        "Stop buying",
        "The covered parts, their purchase order lines that can still be stopped (nothing shipped, the order open, its ship date ahead) "
        "with their units and value, what stays on order, and the decision's deadline (kinds.stop_buying).",
        (r"stop-buying/.*",),
        (
            (
                r"stop-buying/stop-buying\.stoppable\.lines",
                "Decision \"Stop buying parts that are already covered\", the fact on the lines that can still be stopped. REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.",
                stopped_lines,
            ),
            (
                r"stop-buying/stop-buying\.stoppable\.value",
                "The same decision, the value of those lines. REST: GET /v1/decisions/{uid}, options[], field amount.",
                stopped_lines,
            ),
        ),
    ),
    (
        "Remove expired stock",
        "The expired lots in stock, split into those Confirm removes and the packaging lots it leaves out (jobs.remove_expired_stock).",
        (r"remove-expired-stock/.*",),
        (
            (
                r"remove-expired-stock/removed\.units",
                "Jobs strip, \"Remove expired stock\": its figures and \"See the lots\". REST: GET /v1/strip, jobs[] of that kind, field figures; GET /v1/strip/{uid}/rows.",
                expired_lots,
            ),
            (
                r"remove-expired-stock/left-out\.units",
                "The same job, the left-out rows with the packaging note. REST: GET /v1/strip/{uid}/rows, rows[] of kind left-out.",
                expired_lots,
            ),
        ),
    ),
    (
        "Pack first",
        "The lots that ship now at the minimum days but could no longer ship a week later, and the units this week's need uses of them "
        "(jobs.pack_first_list).",
        (r"pack-first-list/.*",),
        (
            (
                r"pack-first-list/pack-first-list\.lots",
                "Jobs strip, \"Pack these lots first this week\": its figures line and \"See the lots\". REST: GET /v1/strip, jobs[] of that kind, field figures; GET /v1/strip/{uid}/rows.",
                pack_first,
            ),
            (
                r"pack-first-list/pack-first-list\.units",
                "The same job, its units. REST: GET /v1/strip, jobs[] of that kind, field sentence.",
                pack_first,
            ),
        ),
    ),
    (
        "Move suppliers",
        "The suppliers below the on-time line, the lines on order with them (and those past their requested ship date), what moving those "
        "lines to the chosen supplier does to lateness, and the decision's deadline, money at risk and recommendation (kinds.move_suppliers).",
        (r"move-suppliers/.*",),
        (
            (
                r"move-suppliers/move-suppliers\.unreliable",
                "Decision \"Move orders away from unreliable suppliers\", its supplier facts, one per supplier, which name each supplier (suppliers.csv gives the name of each id). REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.",
                unreliable_suppliers,
            ),
            (
                r"move-suppliers/move-suppliers\.move-all\.lines",
                "The same decision, the option \"Move all lines\". REST: GET /v1/decisions/{uid}, options[] with that id, field name and notes.",
                moved_lines,
            ),
        ),
    ),
    (
        "Short today",
        "The part that is short today against the lines due today, the two ways to pack what is on hand (by revenue per unit and oldest "
        "order first) with what ships and what waits under each, the part's shipments on the way, overdue and already chased, and the "
        "decision's deadline, money at risk and recommendation (today.parts_short_today, kinds.short_today).",
        (r"short-today/.*", r"step-3-engine/short-today\..*"),
        (
            (
                r"short-today/short-today\.part\d+\.on-hand",
                "Decision on the short-today part, the fact on its stock (\"... on hand\"). REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.",
                part_on_hand,
            ),
            (
                r"step-3-engine/short-today\.lines",
                "The same decision, the fact on the lines due today. REST: GET /v1/decisions/{uid}, facts[], field sentence.",
                due_lines,
            ),
        ),
    ),
    (
        "Order short parts",
        "For each part that runs short: the units and cost of ordering the whole shortfall and of ordering through the cautious date, its "
        "delivery and the day to order by, the baskets it leaves unbuilt and their revenue, and whether it is too soon to order; for the "
        "decision, what each option leaves at risk, its deadline, money at risk and recommendation (kinds.order_short_parts, "
        "ordering.order_by_date).",
        (r"order-short-parts/.*", r"step-3-engine/order-by\..*"),
        (
            (
                r"order-short-parts/order-short-parts\.part\d+\.full",
                "Decision \"Order the parts that will run short\", the fact on that part. REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.",
                short_part,
            ),
            (
                r"order-short-parts/order-short-parts\.part\d+\.full-cost",
                "The same decision, the option \"Order the full shortfall\". REST: GET /v1/decisions/{uid}, options[] with that id, field amount.",
                short_part,
            ),
        ),
    ),
    (
        "Order lead time and supplier choice",
        "The order lead time is the days from an order's placed date to its delivery, read at the 9-in-10 place over every pair of a "
        "delivered shipment and a purchase order it ships (ordering.order_lead_time); the order goes to the supplier most often on time "
        "(ordering.supplier_choice).",
        (r"step-3-engine/(order-lead-time|supplier-choice)\..*",),
        (
            (
                r"step-3-engine/order-lead-time\.days",
                "Install output only: its CHECK line.",
                order_lead_time,
            ),
            (
                r"step-3-engine/supplier-choice\.supplier",
                "Decision \"Order the parts that will run short\", the fact \"Orders go to\", which names the supplier (suppliers.csv gives its name). REST: GET /v1/decisions/{uid} of that decision, facts[], field sentence.",
                chosen_supplier,
            ),
        ),
    ),
)


def _chase(d):
    """(supplier shipments, the longest delivery in days, the overdue shipments that are not chased): the job's own rule
    (deliveries.overdue_shipments and the chased mark chase_overdue_shipments.chased_times reads; the CSV files carry none)."""
    shipments = deliveries.supply_shipments(d.tables)
    longest = deliveries.longest_delivery_days(shipments)
    chased = chase_overdue_shipments.chased_times(d.tables)
    return shipments, longest, [one for one in deliveries.overdue_shipments(shipments, d.as_of, longest) if one["uid"] not in chased]


def chase_listed(d, owner, name):
    shipments, longest, overdue = _chase(d)
    way = deliveries.on_the_way(shipments)
    days = [deliveries._days_on_the_way(one, d.as_of) for one in way]
    reaching = len(deliveries.overdue_shipments(shipments, d.as_of, longest))
    delivered = longest_delivery(d, owner, name)[0][0]
    return [
        d.source(
            deliveries.SHIPMENTS,
            "ID",
            delivered.keys,
            "the delivered supplier shipments with the most days from ShipDate to DeliveryDate: that is the longest delivery, %s days, and a "
            "shipment is overdue once it has been on the way that many days" % longest,
        ),
        d.source(
            deliveries.SHIPMENTS,
            "ID",
            [one["uid"] for one in way],
            "every supplier shipment with no DeliveryDate (%d): the most days any of them has been on the way at the as-of date (the as-of date "
            "less ShipDate) is %d, and %d of them reach the longest delivery; the CSV files carry no chased mark"
            % (len(way), max(days, default=0), reaching),
        ),
    ], len(overdue)


def chase_units(d, owner, name):
    shipments, longest, overdue = _chase(d)
    way = {one["uid"] for one in deliveries.on_the_way(shipments)}
    keys = [row["ID"] for row in d.tables[deliveries.LINES] if row["ShipmentId"] in way]
    lines = sum(len(one["lines"]) for one in overdue)
    how = (
        "the lines of the shipments on the way (a ShipmentId whose shipment has no DeliveryDate): %d lines in all, of which %d are on an "
        "overdue shipment, and the units are the Quantity of those" % (len(keys), lines)
    )
    return [d.source(deliveries.LINES, "ID", keys, how)], deliveries.shipment_totals(overdue, d.prices)["units"]


def chase_first(d, owner, name):
    shipments, longest, overdue = _chase(d)
    flagged = sorted(chase_overdue_shipments._flagged(d.tables, d.context))
    way = {one["uid"] for one in deliveries.on_the_way(shipments)}
    keys = [row["ID"] for row in d.tables[deliveries.LINES] if row["ShipmentId"] in way and row["ProductId"] in flagged]
    carrying = sum(1 for one in overdue if chase_overdue_shipments._short_part(one, flagged)[0] is not None)
    return [
        d.source(
            stop_buying.PRODUCT,
            "ID",
            flagged,
            "the parts that are short or short today at the minimum days, the job's own rule (a flagged shipment carries one of them)",
        ),
        d.source(
            deliveries.LINES,
            "ID",
            keys,
            "the lines of those parts on the shipments on the way (%d), which give the flagged shipments among the overdue ones" % len(keys),
        ),
    ], carrying


# The rule groups of the delta sheet, in the form of GROUPS: the owners that are not in SHEET_OWNERS. A new owner of the files does not
# get an entry here: it gets its own sheet and its own review (the recipe in the module docstring).
DELTA_GROUPS = (
    (
        "Chase overdue shipments",
        "The supplier shipments with no delivery date that have been on the way, from the ship date to the as-of date, at least as long as "
        "the longest delivery on record and are not chased (the CSV files carry no chased mark), with those that carry a short part or a "
        "part short today listed first (jobs.chase_overdue_shipments, deliveries.overdue_shipments).",
        (r"chase-overdue-shipments/.*",),
        (
            (
                r"chase-overdue-shipments/listed\.shipments",
                "Jobs strip: no job \"Chase overdue shipments\", because the job is listed only while an overdue shipment is not chased. "
                "REST: GET /v1/strip, jobs[] holds no item of kind chase-overdue-shipments. The KPI tile \"Overdue shipments\" counts the overdue "
                "shipments by the same days rule, without the chased mark. REST: GET /v1/kpis, the item named \"Overdue shipments\", field figure.value.",
                chase_listed,
            ),
            (
                r"chase-overdue-shipments/listed\.units",
                "The same job: its figures line, which carries the units of the listed shipments. REST: GET /v1/strip, jobs[] of that kind, "
                "field figures. Both show only while the job is listed: with no job listed (the spot above) there is no figures line, and the "
                "0 shows in the figure's CHECK line of the install output.",
                chase_units,
            ),
            (
                r"chase-overdue-shipments/first\.shipments",
                "The same job: the shipments that carry a short part or a part short today come first in its rows. REST: GET "
                "/v1/strip/{uid}/rows, rows[] of that job. Both show only while the job is listed: with no job listed (the first spot) there "
                "are no rows, and the 0 shows in the figure's CHECK line of the install output.",
                chase_first,
            ),
        ),
    ),
)


def render(value):
    """A figure's value as the sheet writes it: a whole number as it is, a string in double quotes."""
    return json.dumps(value)


def item(owner, name, value):
    """One figure of the sheet: `<owner>/<name>` = <value>."""
    return "`%s/%s` = %s" % (owner, name, render(value))


def committed(root=ROOT, delta=None):
    """[(owner, name, value)] of the committed files of root, owners sorted, then file order (expected.read). delta None gives every
    owner; False the owners of the main sheet (SHEET_OWNERS); True every other owner (the delta sheet's)."""
    target = folder(root)
    owners = sorted(name[: -len(".json")] for name in os.listdir(target) if name.endswith(".json"))
    if delta is not None:
        owners = [owner for owner in owners if (owner not in SHEET_OWNERS) == delta]
    found = []
    for entry in expected.read(os.path.join(root, "expected"), DATASET, as_of(), owners):
        found += [(entry["owner"], name, value) for name, value in entry["figures"].items()]
    return found


def grouped(root=ROOT, delta=False):
    """[(group, [(owner, name, value)])] in the order of GROUPS (DELTA_GROUPS when delta): each committed figure of the sheet's owners
    under the first group that takes it. A figure that no group takes stops the sheet."""
    table = DELTA_GROUPS if delta else GROUPS
    rows = [[] for _ in table]
    compiled = [[re.compile(pattern) for pattern in group[2]] for group in table]
    for owner, name, value in committed(root, delta):
        for at, patterns in enumerate(compiled):
            if any(pattern.fullmatch("%s/%s" % (owner, name)) for pattern in patterns):
                rows[at].append((owner, name, value))
                break
        else:
            advice = "add it to GROUPS"
            if delta:
                advice = ("a new figure of an owner already on the delta sheet goes in DELTA_GROUPS, and a new owner gets its own sheet "
                          "(the recipe in python/tests/second_expected.py)")
            raise ValueError("no rule group takes %s/%s: %s" % (owner, name, advice))
    return list(zip(table, rows))


def spots(root=ROOT, delta=False):
    """[(group title, owner, name, value, place, [Source])]: the spot figures of each group, with the input rows read from data/second.
    A derivation whose measured number is not the figure's value stops the sheet (for a simulation figure it is the engine's own)."""
    figures = {"%s/%s" % (owner, name): value for owner, name, value in committed(root, delta)}
    d = Data(figures)
    found = []
    for group, rows in grouped(root, delta):
        chosen = 0
        for pattern, place, derive in group[3]:
            compiled = re.compile(pattern)
            match = next(((owner, name, value) for owner, name, value in rows if compiled.fullmatch("%s/%s" % (owner, name))), None)
            if match is None:
                raise ValueError("the group %s has no figure for the spot %s" % (group[0], pattern))
            owner, name, value = match
            sources, measured = derive(d, owner, name)
            if not agrees(value, measured):
                raise ValueError("the rows of the spot %s/%s give %s, and the file says %s" % (owner, name, measured, value))
            found.append((group[0], owner, name, value, place, sources))
            chosen += 1
        if chosen not in (2, 3):
            raise ValueError("the group %s has %d spot figures: 2 or 3 are wanted" % (group[0], chosen))
    return found


def shown(keys):
    """The keys of one source as the sheet writes them: all of them up to SHOWN_ALL, else the first SHOWN_KEYS and the rest counted."""
    if not keys:
        return "none"
    if len(keys) <= SHOWN_ALL:
        return ", ".join("`%s`" % key for key in keys)
    return "%s, and %d more" % (", ".join("`%s`" % key for key in keys[:SHOWN_KEYS]), len(keys) - SHOWN_KEYS)


def sheet(root=ROOT, delta=False):
    """The review sheet text, built from the committed files: the one compare command, then each rule group with its rule, its spot
    figures, where Sam sees each and the CSV rows that give it. Every figure of the sheet's owners is in exactly one group, and the
    compare command lists every figure of the folder. The main sheet (delta False) covers SHEET_OWNERS; the delta sheet every other
    owner, and says so in its opening lines."""
    by_title = {}
    for title, owner, name, value, place, sources in spots(root, delta):
        by_title.setdefault(title, []).append((owner, name, value, place, sources))
    groups = grouped(root, delta)
    total = sum(len(rows) for _, rows in groups)
    owners = sorted({owner for _, rows in groups for owner, _, _ in rows})
    compare_lines = [
        "Check every figure with one command. It works each figure again with the rules core over `data/second` (Python only, no instance), "
        "prints it with that value beside the value in the expected file and a mark, and exits with 0 only when all of them match:",
        "",
        "    " + COMPARE_COMMAND,
        "",
    ]
    each = "each of the %d rule groups says" % len(groups) if len(groups) != 1 else "the one rule group says"
    reading = (
        "Below, " + each + " in one line what the rule computes and how many of the figures it makes, then shows 2 or 3 spot figures. For each spot you get "
        "where you see the same number after installing with `OCUDOCKET_DATASET=second` (the screen place and the REST call with its field), "
        "and the rows of `data/second/` that produce it, so that you can check it by hand from the CSV files. A figure marked install output "
        "only has no screen: it is the line the install prints for it. A key list that is cut shows its first keys and counts the rest."
    )
    if delta:
        everything = committed(root)
        lines = [
            "# Review sheet, delta: expected figures of the generated data for the owners added after the main sheet",
            "",
            (
                "This sheet adds the owners that are not on `review-sheet-second-dataset.md`: %s. Its files are those of `expected/second/%s/` "
                "that the main sheet does not cover (%d %s, %d figures), written by `cd python && python3.12 -B -m tests.second_expected files` "
                "from the rules core over `data/second` (seed 1) at the default settings. This sheet is built from them by "
                "`... second_expected sheet delta`; regenerate it with that command and never edit it. It holds no review record: the lead "
                "records the owner's answer in the story spec."
            )
            % (", ".join("`%s`" % owner for owner in owners), as_of(), len(owners), "file" if len(owners) == 1 else "files", total),
            "",
        ] + compare_lines + [
            (
                "That one command lists every figure of the folder, the main sheet's and this sheet's (%d files, %d figures in all), so you need "
                "no second command for these."
            )
            % (len({owner for owner, _, _ in everything}), len(everything)),
            "",
            reading,
            "",
            "The figures are worked for the as-of date %s, the horizon %s and the default minimum days %s. Where a figure is 0 or empty, its "
            "rows show from the CSV files, with the job's own rule, why nothing is listed." % (as_of(), context()["horizon"], SETTINGS["minimum-days"]),
        ]
    else:
        lines = (
            [
                "# Review sheet: expected figures of the generated data",
                "",
            ]
            + compare_lines
            + [
                (
                    "The files are `expected/second/%s/` (%d files, %d figures), written by `cd python && python3.12 -B -m tests.second_expected files` "
                    "from the rules core over `data/second` (seed 1) at the default settings. This sheet is built from those files by "
                    "`... second_expected sheet`; regenerate it with that command and never edit it. It holds no review record: the lead records "
                    "the owner's answer in the story spec."
                )
                % (as_of(), len(owners), total),
                "",
                reading,
                "",
                "The figures are worked for the as-of date %s, the horizon %s and the default minimum days %s. For a figure of a simulation (the "
                "need, supply and short-part groups) the listed rows are the inputs of a week-by-week simulation that the rules core works: they are "
                "what it reads, not numbers you add up by hand, so use the compare command for those." % (as_of(), context()["horizon"], SETTINGS["minimum-days"]),
            ]
        )
    for number, (group, rows) in enumerate(groups, 1):
        lines += ["", "## %d. %s" % (number, group[0]), "", "Rule: %s" % group[1], "", "Figures in the group: %d." % len(rows), ""]
        before = None
        for owner, name, value, place, sources in by_title[group[0]]:
            lines.append("- %s" % item(owner, name, value))
            lines.append("  - You see it: %s" % place)
            if sources == before:
                lines.append("  - Rows: the same as the figure above.")
                continue
            before = sources
            for source in sources:
                lines.append(
                    "  - Rows of `data/second/%s` (column `%s`, %d in all): %s. Keys: %s." % (
                        source.file, source.column, len(source.keys), source.how, shown(source.keys)
                    )
                )
    return "\n".join(lines) + "\n"


def write_sheet(root=ROOT, delta=False):
    """Writes the main sheet (the delta sheet when delta) to its place and returns the path. The text is built before the file is opened.
    Both sheets are approved (S-7), so an existing sheet is never opened for writing: with no file at the path the sheet is written;
    with a file whose bytes equal the text built now nothing is written; with a file whose bytes differ, ValueError names it and
    nothing is written."""
    path = os.path.join(root, os.path.relpath(DELTA_SHEET if delta else SHEET, ROOT))
    text = sheet(root, delta)
    if os.path.exists(path):
        with open(path, "rb") as handle:
            if handle.read() != text.encode("ascii"):
                raise ValueError(
                    "%s is approved (S-7) and the text built now differs from it: nothing is written. A change needs a recorded new "
                    "review: follow the recipe in python/tests/second_expected.py." % os.path.relpath(path, root)
                )
        return os.path.relpath(path, root)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="ascii", newline="\n") as handle:
        handle.write(text)
    return os.path.relpath(path, root)


def compare(root=ROOT):
    """(lines, differing): one line for each figure of the files of root, owners sorted, then file order, with the engine's value
    (worked()) beside the file's value and a mark, then the figures the engine works that the files do not hold. differing is the
    list of <owner>/<name> whose two values are not exactly the same (expected.same)."""
    made = worked()
    lines, differing = [], []
    for owner, name, value in committed(root):
        mine = made.get(owner, {})
        if name in mine and expected.same(value, mine[name]):
            mark = "match"
        else:
            mark = "DIFFERENT"
            differing.append("%s/%s" % (owner, name))
        lines.append("%s/%s: engine %s, file %s: %s" % (owner, name, render(mine[name]) if name in mine else "(not worked)", render(value), mark))
    held = {(owner, name) for owner, name, _ in committed(root)}
    for owner, figures in made.items():
        for name, value in figures.items():
            if (owner, name) not in held:
                lines.append("%s/%s: engine %s, file (not in the file): DIFFERENT" % (owner, name, render(value)))
                differing.append("%s/%s" % (owner, name))
    total = len(lines)
    lines.append("%d of %d match" % (total - len(differing), total))
    return lines, differing


def run_compare(argv):
    root = os.path.abspath(argv[0]) if argv else ROOT
    lines, differing = compare(root)
    print("\n".join(lines))
    if differing:
        print("DIFFERENT: %s" % ", ".join(differing), file=sys.stderr)
    return 1 if differing else 0


def main(argv):
    simple = {"files": lambda: print("\n".join(files())), "sheet": lambda: print(write_sheet()), "pins": lambda: print(json.dumps(pins(), indent=4))}
    if argv and argv[0] == "compare" and len(argv) <= 2:
        return run_compare(argv[1:])
    if argv == ["sheet", "delta"]:
        print(write_sheet(delta=True))
        return 0
    if len(argv) != 1 or argv[0] not in simple:
        print("usage: python3.12 -B -m tests.second_expected files|sheet|sheet delta|pins|compare [root]", file=sys.stderr)
        return 2
    simple[argv[0]]()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
