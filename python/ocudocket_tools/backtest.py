"""The back-test of the arrival estimates: how far three estimates are from the actual delivery date, over every delivered supplier
shipment of the dataset.

A delivered shipment is a row of SC_Data.SupplyShipment (supplyShipments.csv) whose DeliveryDate is recorded. Each estimate is
compared with the DeliveryDate by date part (YYYY-MM-DD), as the absolute difference in whole days:

  ship date plus 3 days   the ShipDate plus 3 days, with no as-of date and no clock
  ETA field               the ETA column
  requested delivery date the RequestedDeliveryDate column

The mean is the sum of the differences over the count, a Decimal rounded to two places half up and returned as a string; the count
is an int, so no float crosses the bridge. This is the back-test's own measure: it is not the engine's estimated arrival, which
the as-of date clamps.

The module imports the standard library and ocudocket_io only. main(args) takes [dataset_folder, files_folder], both text, reads
the dataset through ocudocket_io.csv_files and returns measure of it. A problem in the data is a ValueError with plain text;
an unreadable dataset raises what ocudocket_io.csv_files raises.
"""
import re
from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal

from ocudocket_io import csv_files

STEP = "back-test"

SHIPMENTS = "SC_Data.SupplyShipment"
DELIVERY = "DeliveryDate"
# The estimates in the order they are published: the figure of the expected file, the label, and the column the estimate is read
# from; the first estimate adds SHIP_DAYS to its column.
ESTIMATES = (
    ("backtest.ship-date-plus-3", "Ship date plus 3 days", "ShipDate"),
    ("backtest.eta", "ETA field", "ETA"),
    ("backtest.requested", "Requested delivery date", "RequestedDeliveryDate"),
)
SHIP_DAYS = 3
DATE_PART = re.compile(r"^\d{4}-\d{2}-\d{2}(?:$|[T ])")
TWO_PLACES = Decimal("0.01")


def _day(row, column):
    """The date part of the shipment's column as a date, or a ValueError naming the shipment and the column."""
    text = (row.get(column) or "").strip()
    if text == "":
        raise ValueError("the shipment %s has no %s" % (row.get("ID"), column))
    if DATE_PART.match(text) is None:
        raise ValueError("the shipment %s has an unreadable %s (not a date: %s)" % (row.get("ID"), column, text))
    try:
        return date.fromisoformat(text[:10])
    except ValueError:
        raise ValueError("the shipment %s has an unreadable %s (not a date: %s)" % (row.get("ID"), column, text)) from None


def _mean(total, count):
    """The mean of a whole number of days over a count, as text of two places, rounded half up."""
    return str((Decimal(total) / Decimal(count)).quantize(TWO_PLACES, rounding=ROUND_HALF_UP))


def measure(tables):
    """{"shipments": <int>, "estimates": [{"figure", "label", "error"}, ...]} for the tables, {table: [row dict]}: the number of
    delivered shipments and, for each estimate in ESTIMATES order, the mean absolute error in days as text of two places.
    A delivered shipment with no date in a column an estimate needs, a date that is not YYYY-MM-DD (optionally followed by a time) and
    tables with no delivered shipment raise a ValueError."""
    if SHIPMENTS not in tables:
        raise ValueError("the dataset has no table %s" % SHIPMENTS)
    totals = [0] * len(ESTIMATES)
    count = 0
    for row in tables[SHIPMENTS]:
        if (row.get(DELIVERY) or "").strip() == "":
            continue
        delivered = _day(row, DELIVERY)
        for index, (_figure, _label, column) in enumerate(ESTIMATES):
            estimate = _day(row, column)
            if index == 0:
                estimate += timedelta(days=SHIP_DAYS)
            totals[index] += abs((delivered - estimate).days)
        count += 1
    if count == 0:
        raise ValueError("the dataset has no delivered shipment")
    return {
        "shipments": count,
        "estimates": [{"figure": figure, "label": label, "error": _mean(total, count)} for (figure, label, _column), total in zip(ESTIMATES, totals)],
    }


def main(args):
    """The tool entry point: args is [dataset_folder, files_folder], two strings."""
    if not isinstance(args, (list, tuple)) or len(args) != 2 or not all(isinstance(item, str) for item in args):
        raise ValueError("the back-test takes exactly two arguments, the dataset folder and the folder of its files, both text")
    return measure(csv_files.read(args[0], args[1]))
