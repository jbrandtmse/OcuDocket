"""Tier 1: with no shipment chased yet, the chase of the short today decision is the set of shipments its rows flag overdue (DW-608;
a shipment already chased is left out, test_short_today_chased_first), at both as-of dates and for both options, over the supplied
dataset through the CSV reader. The rows are what detect returns (row i is the i-th shipment on the way that carries the part, by
ship date and uid, checked by its supplier and ship date cells), the chase is the operations of plan, and the counts and units are
read from expected/. Shipment uids are no expected figure, so the two dates' flagged shipments are named here."""
import unittest

from ocudocket.engine import deliveries
from ocudocket.kinds import short_today, stop_buying
from tests.test_short_today import DATES, candidate, changed, context, named, tables, the_part
from tests.test_short_today_plan import OPTIONS, planned

SHIPMENT = "SC_Data.SupplyShipment"
FRIDAY = ("d9882c88-e199-4d8b-a7c6-42243814230c",)
MONDAY = (
    "d9882c88-e199-4d8b-a7c6-42243814230c",
    "cbe56f78-404e-4c9c-9dae-1df0fc329629",
    "5b2b1e26-e10d-48fc-90d2-22e30e4f4551",
    "a91f55ee-528e-43a5-9dfc-97b445ea05e6",
)
PAST_REQUESTED = "a4d7b9fc-95b6-4c94-b1f9-dbc8a34f44d0"


def listed(part, data):
    """The shipments on the way that carry the part, sorted by ship date and uid, as the rows list them."""
    found = [
        one
        for one in deliveries.on_the_way(deliveries.supply_shipments(data))
        if sum(line["units"] for line in one["lines"] if line["part"] == part) > 0
    ]
    return sorted(found, key=lambda one: (one["shipped"], one["uid"]))


def flagged(as_of, data=None):
    """The uids of the shipments whose rows show the overdue key, in row order, each row matched to its shipment by its supplier and ship
    date cells."""
    data = data or tables()
    rows = candidate(as_of, data)["rows"]["rows"]
    shipments = listed(the_part(as_of), data)
    assert rows[0]["kind"] == "total" and len(rows) == len(shipments) + 1, (len(rows), len(shipments))
    suppliers = stop_buying._names(data, stop_buying.SUPPLIER)
    uids = []
    for row, shipment in zip(rows[1:], shipments):
        assert row["cells"][0] == {"text": suppliers.get(shipment["supplier"], shipment["supplier"])}, shipment["uid"]
        assert row["cells"][1] == {"date": shipment["shipped"]}, shipment["uid"]
        if row["cells"][3] == {"key": short_today.OVERDUE}:
            uids.append(shipment["uid"])
    return uids


def chased(as_of, option_id, data=None):
    """The uids the operations of the plan of the option set the chased time on, in order."""
    return [operation["uid"] for operation in planned(as_of, option_id, data)["operations"]]


class ChaseTest(unittest.TestCase):
    AS_OF = DATES[0]
    OVERDUE = FRIDAY

    def test_the_plan_of_each_option_chases_exactly_the_shipments_the_rows_flag_overdue_in_row_order(self):
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertEqual(chased(self.AS_OF, option_id), flagged(self.AS_OF))

    def test_the_flagged_shipments_are_the_dates_overdue_shipments(self):
        self.assertEqual(tuple(flagged(self.AS_OF)), self.OVERDUE)
        for option_id in OPTIONS:
            self.assertEqual(tuple(chased(self.AS_OF, option_id)), self.OVERDUE)

    def test_the_chase_figures_are_the_overdue_figures(self):
        self.assertEqual(len(flagged(self.AS_OF)), named(self.AS_OF, "overdue.shipments"))
        self.assertEqual(len(flagged(self.AS_OF)), named(self.AS_OF, "chased.shipments"))
        self.assertEqual(named(self.AS_OF, "chased.shipments"), named(self.AS_OF, "overdue.shipments"))
        self.assertEqual(named(self.AS_OF, "chased.units"), named(self.AS_OF, "overdue.units"))
        made = short_today.figures(tables(), context(self.AS_OF))
        prefix = "short-today.%s." % the_part(self.AS_OF).lower()
        for name in ("shipments", "units"):
            self.assertEqual(made[prefix + "chased." + name], made[prefix + "overdue." + name])

    def test_each_option_names_the_count_of_the_chase_as_its_chased_parameter(self):
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                chosen = [one for one in candidate(self.AS_OF)["options"] if one["id"] == option_id][0]
                self.assertEqual(chosen["params"]["chased"]["count"], named(self.AS_OF, "chased.shipments"))

    def test_no_delivery_on_record_flags_no_row_and_chases_nothing(self):
        data = changed(SHIPMENT, lambda row: dict(row, DeliveryDate=""))
        self.assertEqual(flagged(self.AS_OF, data), [])
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertEqual(planned(self.AS_OF, option_id, data)["operations"], [])


class MondayChaseTest(ChaseTest):
    AS_OF = DATES[1]
    OVERDUE = MONDAY

    def test_a_shipment_past_its_requested_date_but_not_overdue_is_not_chased(self):
        past = [one for one in listed(the_part(self.AS_OF), tables()) if one["uid"] == PAST_REQUESTED][0]
        self.assertLess(past["requested"], self.AS_OF)
        self.assertNotIn(PAST_REQUESTED, flagged(self.AS_OF))
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertNotIn(PAST_REQUESTED, chased(self.AS_OF, option_id))


if __name__ == "__main__":
    unittest.main()
