"""Tier 1: step 2a's supply against need (engine.supply) on hand-built tables, one test per row of the story's matrix, and over the
supplied dataset against expected/supplied/<as-of>/step-2a-engine.json. The dataset's supply figures are read from expected/ and
never stated here (AD-21)."""
import os
import re
import shutil
import tempfile
import unittest
from datetime import date, timedelta
from decimal import Decimal
from fractions import Fraction

from ocudocket.engine import deliveries, figures_2a, need, sales, stock, supply
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache
from tests.test_engine_deliveries import line_row, shipment_row
from tests.test_engine_need import bom_row, forecast_row, tables_of
from tests.test_engine_stock import lot, plain

EXPECTED = os.path.join(dataset_cache.ROOT, "expected")
DATES = ("2026-12-11", "2026-12-14")
AS_OF = "2026-12-14"
HORIZON = "2026-12-20"
FAR = "2027-06-01"


def after(day, count):
    return (date.fromisoformat(day) + timedelta(days=count)).isoformat()


def flat(part, per_day, as_of=AS_OF, horizon=HORIZON):
    """{part: day map} of per_day units needed every day of the window."""
    return {part: {day: Fraction(per_day) for day in need.days(as_of, horizon)}}


def shipment(uid, requested):
    """A supply shipment row on the way, as the table holds it."""
    return shipment_row(uid, "S1", "2026-12-10 09:00:00", "", requested)


def on_the_way(uid, requested, part, units):
    return {
        "uid": uid, "supplier": "S1", "shipped": "2026-12-10", "delivered": None, "requested": requested,
        "lines": [{"part": part, "units": Decimal(units), "orderLine": "x"}],
    }


def ordered(uid, requested, part, units):
    return {"uid": uid, "order": "o", "part": part, "units": Decimal(units), "requested": requested}


def simulate(lots, needs, arriving=None, minimum=0, as_of=AS_OF, horizon=HORIZON):
    return supply.simulate(lots, needs, arriving or {}, as_of, horizon, minimum)


def short_of(found, part, day):
    return found[part]["days"][day]["short"]


class ArrivalsTest(unittest.TestCase):
    def test_a_delivery_counts_on_its_requested_day_or_on_the_as_of_day_when_that_is_before_it_or_none_is_recorded_and_not_after_the_horizon(self):
        shipments = [
            on_the_way("on-day-3", after(AS_OF, 3), "A", 1),
            on_the_way("past-due", after(AS_OF, -2), "A", 10),
            on_the_way("no-date", None, "A", 100),
        ]
        orders = [ordered("late-order", after(HORIZON, 1), "A", 1000), ordered("on-the-horizon", HORIZON, "B", 7)]
        found = supply.arrivals(shipments, orders, AS_OF, HORIZON)
        self.assertEqual(sorted(found), ["A", "B"])
        self.assertEqual(found["A"][after(AS_OF, 3)], 1)
        self.assertEqual(found["A"][AS_OF], 110)
        self.assertEqual(sum(found["A"].values()), 111, "the order requested after the horizon is not counted")
        self.assertEqual(found["B"][HORIZON], 7)
        self.assertEqual(list(found["A"]), need.days(AS_OF, HORIZON))

    def test_a_shipment_with_a_delivery_date_is_not_on_the_way(self):
        delivered = on_the_way("done", AS_OF, "A", 5)
        delivered["delivered"] = AS_OF
        self.assertEqual(supply.arrivals([delivered], [], AS_OF, HORIZON), {})

    def test_the_arrivals_are_exact_fractions(self):
        found = supply.arrivals([on_the_way("a", AS_OF, "A", "2.5")], [], AS_OF, HORIZON)
        self.assertEqual(found["A"][AS_OF], Fraction(5, 2))


class SimulateTest(unittest.TestCase):
    def test_a_lot_that_can_no_longer_ship_on_a_day_is_dropped_before_that_days_need_and_a_delivery_of_the_day_serves_it(self):
        day = after(AS_OF, 2)
        found = simulate([lot("l", "A", 5, day)], flat("A", 1), {"A": {day: Fraction(10)}})
        days = found["A"]["days"]
        self.assertEqual(days[after(AS_OF, 1)]["stock"], 3, "the lot still ships the day before it expires")
        self.assertEqual(days[day]["short"], 0, "the delivery serves the day's need although the lot is dropped")
        self.assertEqual(days[day]["stock"], 9)
        self.assertEqual(found["A"]["expiresUnused"], 3, "the three units left expire unused")

    def test_a_delivery_of_the_day_is_added_before_its_need_is_taken(self):
        found = simulate([], flat("A", 4), {"A": {after(AS_OF, 1): Fraction(10)}})
        self.assertEqual(found["A"]["days"][AS_OF]["short"], 4)
        day = found["A"]["days"][after(AS_OF, 1)]
        self.assertEqual((day["delivered"], day["short"], day["stock"]), (10, 0, 2), "10 arrive, 4 + 4 owed, 2 left")

    def test_the_lot_that_expires_first_is_taken_first_and_the_received_goods_last(self):
        lots = [lot("later", "A", 10, FAR), lot("earlier", "A", 10, after(AS_OF, 3))]
        found = simulate(lots, {"A": {**flat("A", 0)["A"], AS_OF: Fraction(15)}}, {"A": {AS_OF: Fraction(10)}})
        self.assertEqual(found["A"]["days"][AS_OF]["stock"], 15, "5 left of the later lot and the 10 received")
        self.assertEqual(found["A"]["expiresUnused"], 0, "the earlier lot was used up, not dropped with units left")

    def test_unmet_need_is_short_for_the_day_it_is_packed_and_carries_forward(self):
        next_day = after(AS_OF, 1)
        needs = {"A": {**flat("A", 0)["A"], AS_OF: Fraction(10), next_day: Fraction(5)}}
        found = simulate([lot("l", "A", 4, FAR)], needs, {"A": {next_day: Fraction(20)}})
        self.assertEqual(found["A"]["days"][AS_OF]["short"], 6, "stock 4 against need 10 on the as-of date")
        day = found["A"]["days"][next_day]
        self.assertEqual((day["short"], day["stock"]), (0, 9), "11 are taken, 9 of the 20 are left")
        self.assertEqual(found["A"]["shortDays"], [AS_OF])
        self.assertEqual(found["A"]["short"], 0)

    def test_the_short_at_the_horizon_is_the_unmet_need_that_carried_to_the_end(self):
        found = simulate([], flat("A", 2))
        self.assertEqual(found["A"]["short"], 14)
        self.assertEqual(found["A"]["shortDays"], need.days(AS_OF, HORIZON))

    def test_a_lot_expired_before_the_as_of_date_is_not_stock_and_a_lot_expiring_on_it_is_dropped_and_counted_at_any_minimum_days(self):
        lots = [lot("expired", "A", 7, after(AS_OF, -1)), lot("today", "A", 3, AS_OF)]
        for minimum in (0, 21):
            with self.subTest(minimum=minimum):
                found = simulate(lots, {}, minimum=minimum)
                self.assertEqual(found["A"]["expiresUnused"], 3)
                self.assertEqual(found["A"]["days"][AS_OF]["stock"], 0)

    def test_a_lot_of_no_units_is_not_stock(self):
        self.assertEqual(simulate([lot("zero", "A", 0, after(AS_OF, 2))], {}), {}, "a part with only an empty lot has nothing to simulate")

    def test_stock_that_expires_unused_is_a_lot_dropped_by_the_horizon_with_units_left(self):
        lots = [
            lot("b-gone", "A", 4, after(AS_OF, 3)),
            lot("kept", "A", 6, after(AS_OF, 40)),
            lot("a-used", "A", 5, after(AS_OF, 3)),
        ]
        needs = {"A": {**flat("A", 0)["A"], AS_OF: Fraction(5)}}
        found = simulate(lots, needs)
        self.assertEqual(found["A"]["expiresUnused"], 4, "the used lot and the lot that ships after the horizon are not counted")

    def test_a_lot_that_can_ship_after_the_horizon_at_one_minimum_days_and_not_at_another(self):
        lots = [lot("l", "A", 8, after(AS_OF, 18))]
        self.assertEqual(simulate(lots, {}, minimum=0)["A"]["expiresUnused"], 0)
        self.assertEqual(simulate(lots, {}, minimum=21)["A"]["expiresUnused"], 8)

    def test_a_part_with_a_lot_or_a_delivery_and_no_need_is_simulated_with_need_zero(self):
        found = simulate([lot("l", "A", 1, FAR)], {"B": flat("B", 1)["B"]}, {"C": {AS_OF: Fraction(3)}})
        self.assertEqual(sorted(found), ["A", "B", "C"])
        self.assertEqual(found["C"]["days"][AS_OF], {"need": 0, "delivered": 3, "stock": 3, "short": 0})

    def test_every_day_of_the_window_is_in_every_part(self):
        found = simulate([lot("l", "A", 1, FAR)], {})
        self.assertEqual(list(found["A"]["days"]), need.days(AS_OF, HORIZON))

    def test_a_bad_minimum_days_raises(self):
        for bad in (-1, 1.5, "21", True):
            with self.subTest(minimum=bad):
                with self.assertRaises(ValueError):
                    simulate([], {}, minimum=bad)

    def test_the_result_is_exact_and_the_same_twice(self):
        lots = [lot("l", "A", "2.5", after(AS_OF, 2))]
        needs = {"A": {**flat("A", 0)["A"], AS_OF: Fraction(1, 3)}}
        first, second = simulate(lots, needs), simulate(lots, needs)
        self.assertEqual(first, second)
        self.assertEqual(first["A"]["days"][AS_OF]["stock"], Fraction(5, 2) - Fraction(1, 3))


def inventory_row(uid, part, units, expiry):
    return {"id": uid, "ProductId": part, "Quantity": str(units), "ExpirationDate": expiry}


def order_row(uid, status, requested):
    return {"ID": uid, "Status": status, "RequestedDeliveryDate": requested}


def order_line_row(uid, order, part, units, price=2, status="Active"):
    return {"ID": uid, "OrderId": order, "ProductId": part, "Quantity": str(units), "Value": str(Decimal(units) * price), "Status": status}


def supply_tables(forecast=(), bom=(), lots=(), orders=(), order_lines=(), shipments=(), shipment_lines=(), store_shipments=()):
    tables = tables_of(forecast=forecast, bom=bom)
    tables[sales.SHIPMENTS] = list(store_shipments)
    tables[stock.INVENTORY] = list(lots)
    tables[deliveries.ORDERS] = list(orders)
    tables[deliveries.ORDER_LINES] = list(order_lines)
    tables[deliveries.SHIPMENTS] = list(shipments)
    tables[deliveries.LINES] = list(shipment_lines)
    return tables


def week_of_need(*parts, per_day=10):
    """A forecast of the as-of week that needs per_day of each part on each day, and the bill of materials of the parts."""
    return {
        "forecast": [forecast_row("f", "B1", AS_OF, 7, per_day * 7)],
        "bom": [bom_row("b-" + part, "B1", part, 1) for part in parts],
    }


class SupplyTest(unittest.TestCase):
    def compare(self, tables, minimum=None, as_of=AS_OF, horizon=HORIZON):
        return supply.supply(tables, as_of, horizon, minimum)

    def test_a_part_covered_without_what_is_on_order_is_covered_and_one_short_only_without_it_is_neither_and_one_short_with_it_is_short(self):
        tables = supply_tables(
            **week_of_need("A", "B", "C"),
            lots=[inventory_row("la", "A", 70, FAR)],
            orders=[order_row("po", "Open", AS_OF)],
            order_lines=[order_line_row("pa", "po", "A", 5), order_line_row("pb", "po", "B", 70), order_line_row("pc", "po", "C", 30)],
        )
        found = self.compare(tables)
        self.assertEqual(found["covered"], ["A"], "B needs the order to be covered")
        self.assertEqual(found["short"], ["C"])
        self.assertEqual(found["parts"]["B"]["shortDays"], [])
        self.assertEqual(found["parts"]["C"]["short"], 40)
        self.assertEqual(found["coveredOnOrder"]["lines"], 1)
        self.assertEqual(found["coveredOnOrder"]["units"], 5)
        self.assertEqual(found["coveredOnOrder"]["value"], 10, "5 units at the part's price of 2")

    def test_a_part_with_only_a_line_on_order_and_no_need_is_covered_and_its_line_counts(self):
        tables = supply_tables(
            **week_of_need("A", per_day=0),
            orders=[order_row("po", "Open", AS_OF)],
            order_lines=[order_line_row("pc", "po", "C", 5)],
        )
        found = self.compare(tables)
        self.assertEqual(found["covered"], ["A", "C"])
        self.assertEqual(found["short"], [])
        self.assertEqual(found["coveredOnOrder"]["lines"], 1)
        self.assertEqual(found["coveredOnOrder"]["units"], 5)
        self.assertEqual(found["coveredOnOrder"]["value"], 10)

    def test_the_stock_and_the_on_the_way_and_on_order_units_of_a_part_are_counted_in_the_window(self):
        tables = supply_tables(
            **week_of_need("A"),
            lots=[inventory_row("soon", "A", 4, after(AS_OF, 5)), inventory_row("far", "A", 9, FAR), inventory_row("old", "A", 100, after(AS_OF, -1))],
            orders=[order_row("po", "Open", after(AS_OF, 2)), order_row("late", "Open", after(HORIZON, 3))],
            order_lines=[order_line_row("p1", "po", "A", 100), order_line_row("p2", "late", "A", 1000)],
            shipments=[shipment("s1", after(AS_OF, 1))],
            shipment_lines=[line_row("s1", "A", 6, "p1")],
        )
        found = self.compare(tables, 0)["parts"]["A"]
        self.assertEqual(found["stock"], 13, "the lot that expires in 5 days ships at 0 days; the expired one is not stock")
        self.assertEqual(found["onTheWay"], 6)
        self.assertEqual(found["onOrder"], 94, "the line of 100 less the 6 the shipment ships, and not the order after the horizon")
        self.assertEqual(self.compare(tables, 21)["parts"]["A"]["stock"], 9)

    def test_the_default_minimum_days_is_21(self):
        tables = supply_tables(
            **week_of_need("A", per_day=0), lots=[inventory_row("l", "A", 8, after(AS_OF, 22))], order_lines=[order_line_row("p", "po", "A", 1)], orders=[order_row("po", "Closed", "")]
        )
        self.assertEqual(self.compare(tables)["expiresUnused"]["units"], self.compare(tables, stock.DEFAULT_MINIMUM_DAYS)["expiresUnused"]["units"])
        self.assertEqual(self.compare(tables)["expiresUnused"]["units"], 8, "the lot is dropped on the second day at 21 days")
        self.assertEqual(self.compare(tables, 14)["expiresUnused"]["units"], 0, "and not before the horizon at 14 days")

    def test_the_stock_that_expires_unused_is_valued_at_the_parts_one_price_and_a_part_with_none_needs_no_price(self):
        tables = supply_tables(
            **week_of_need("A", "B", per_day=0),
            lots=[inventory_row("l", "A", 8, after(AS_OF, 2))],
            orders=[order_row("po", "Closed", "")],
            order_lines=[order_line_row("p", "po", "A", 3, price=Decimal("1.5"))],
        )
        found = self.compare(tables, 0)["expiresUnused"]
        self.assertEqual((found["units"], found["value"]), (8, Decimal(12)))

    def test_what_is_closed_cancelled_or_fully_shipped_is_not_on_order(self):
        tables = supply_tables(
            **week_of_need("A"),
            orders=[order_row("open", "Open", AS_OF), order_row("closed", "Closed", AS_OF)],
            order_lines=[
                order_line_row("o1", "open", "A", 100), order_line_row("o2", "open", "A", 50), order_line_row("c1", "closed", "A", 1000),
                order_line_row("x1", "open", "A", 500, status="Cancelled"),
            ],
            shipments=[shipment("s", AS_OF)],
            shipment_lines=[line_row("s", "A", 30, "o1"), line_row("s", "A", 50, "o2")],
        )
        self.assertEqual(self.compare(tables)["parts"]["A"]["onOrder"], 70)

    def test_a_delivery_after_the_horizon_leaves_the_on_the_way_and_the_covered_on_order_figures(self):
        tables = supply_tables(
            **week_of_need("A"),
            lots=[inventory_row("l", "A", 70, FAR)],
            orders=[order_row("po", "Open", after(HORIZON, 1))],
            order_lines=[order_line_row("p", "po", "A", 9)],
            shipments=[shipment("s", after(HORIZON, 2))],
            shipment_lines=[line_row("s", "A", 4, "none")],
        )
        found = self.compare(tables)
        self.assertEqual(found["covered"], ["A"])
        self.assertEqual((found["parts"]["A"]["onTheWay"], found["parts"]["A"]["onOrder"]), (0, 0))
        self.assertEqual(found["coveredOnOrder"], {"lines": 0, "units": 0, "value": Decimal(0)})

    def test_a_horizon_before_the_as_of_date_raises(self):
        with self.assertRaises(ValueError):
            self.compare(supply_tables(), horizon=after(AS_OF, -1))

    def test_bad_rows_raise_naming_the_row(self):
        base = week_of_need("A")
        cases = {
            "orphan-line": dict(order_lines=[order_line_row("orphan-line", "missing-order", "A", 1)]),
            "bad-date-order": dict(orders=[order_row("bad-date-order", "Open", "soon")]),
            "bad-quantity-line": dict(
                orders=[order_row("po", "Open", AS_OF)],
                order_lines=[dict(order_line_row("bad-quantity-line", "po", "A", 1), Quantity="many")],
            ),
        }
        for name, rows in cases.items():
            with self.subTest(row=name):
                with self.assertRaisesRegex(ValueError, name):
                    self.compare(supply_tables(**base, **rows))

    def test_the_result_is_plain_exact_data_and_the_same_twice(self):
        tables = supply_tables(**week_of_need("A"), lots=[inventory_row("l", "A", 9, FAR)], orders=[order_row("po", "Open", AS_OF)], order_lines=[order_line_row("p", "po", "A", 5)])
        first = self.compare(tables)
        self.assertEqual(first["days"], need.days(AS_OF, HORIZON))
        self.assertEqual(first, self.compare(tables))
        plain(self, {"short": first["short"], "covered": first["covered"]})
        for spread in first["parts"]["A"]["days"].values():
            self.assertTrue(all(isinstance(units, Fraction) for units in spread.values()))


class SavingsTest(unittest.TestCase):
    EXPIRING = {21: {"units": Fraction(10), "value": Decimal(20)}, 14: {"units": Fraction(6), "value": Decimal(12)}, 7: {"units": Fraction(1), "value": Decimal("2.5")}}

    def test_the_saving_at_a_minimum_days_is_what_expires_at_the_current_one_less_what_expires_at_that_one(self):
        found = supply.savings(self.EXPIRING, 21)
        self.assertEqual(list(found), [14, 7])
        self.assertEqual(found[14], {"units": 4, "value": 8})
        self.assertEqual(found[7], {"units": 9, "value": Decimal("17.5")})

    def test_a_current_minimum_days_that_was_not_worked_raises(self):
        with self.assertRaisesRegex(ValueError, "28"):
            supply.savings(self.EXPIRING, 28)

    def test_the_savings_follow_the_simulation_at_each_minimum_days(self):
        lots = [lot("l", "A", 10, after(AS_OF, 18))]
        needs = flat("A", 1)
        at = {minimum: simulate(lots, needs, minimum=minimum)["A"]["expiresUnused"] for minimum in (21, 14)}
        self.assertEqual(at[21], 10, "dropped on the as-of date")
        self.assertEqual(at[14], 6, "four days of need are packed before it can no longer ship")
        found = supply.savings({m: {"units": u, "value": Decimal(int(u))} for m, u in at.items()}, 21)
        self.assertEqual(found[14]["units"], 4)


class ShelfLifeTest(unittest.TestCase):
    def test_the_shelf_life_left_is_the_minimum_days_less_the_longest_store_delivery_and_not_below_none(self):
        self.assertEqual([supply.shelf_life_left(minimum, 4) for minimum in (21, 14, 7, 0)], [17, 10, 3, 0])
        self.assertEqual(supply.shelf_life_left(4, 4), 0)
        self.assertEqual(supply.shelf_life_left(3, 4), 0)

    def test_with_no_delivery_on_record_there_is_none(self):
        self.assertIsNone(supply.shelf_life_left(21, None))

    def test_a_bad_minimum_days_raises(self):
        for bad in (-1, 2.5, None):
            with self.assertRaises(ValueError):
                supply.shelf_life_left(bad, 4)


class FiguresTest(unittest.TestCase):
    CONTEXT = {"asOf": AS_OF, "horizon": HORIZON}
    STORE = [
        {"ID": "t1", "ShipDate": "2026-12-01 09:00:00", "DeliveryDate": "2026-12-05 09:00:00"},
        {"ID": "t2", "ShipDate": "2026-12-01 09:00:00", "DeliveryDate": ""},
    ]
    TABLES = supply_tables(
        **week_of_need("A", "B", per_day=10),
        lots=[inventory_row("l", "A", 70, FAR), inventory_row("m", "B", 5, after(AS_OF, 40))],
        orders=[order_row("po", "Open", after(AS_OF, 4))],
        order_lines=[order_line_row("p", "po", "A", 100), order_line_row("q", "po", "B", 1)],
        store_shipments=STORE,
    )

    def worked(self, names=("supply.x",), context=CONTEXT, tables=None):
        return figures_2a.worked(tables or self.TABLES, context, {name: 0 for name in names})

    def test_the_part_figures_are_whole_units_named_by_the_lowercase_part_and_the_days_of_the_window(self):
        found = self.worked()
        self.assertEqual((found["supply.a.stock"], found["supply.a.on-order"], found["supply.a.on-the-way"]), (70, 100, 0))
        self.assertEqual(found["supply.a.short"], 0)
        self.assertEqual(found["supply.b.short"], 64, "70 needed, 5 in stock and 1 delivered")
        self.assertEqual(found["supply.a.%s.delivered" % after(AS_OF, 4)], 100)
        self.assertEqual(found["supply.b.%s.delivered" % after(AS_OF, 4)], 1)
        self.assertEqual(found["supply.b.%s.short" % AS_OF], 5)
        self.assertEqual(found["supply.b.%s.stock" % AS_OF], 0)
        self.assertEqual(found["supply.b.first-short-day"], AS_OF)
        self.assertEqual(found["supply.b.short-every-day-from"], AS_OF, "short on every day through the horizon")
        self.assertNotIn("supply.a.first-short-day", found)
        self.assertNotIn("supply.a.short-every-day-from", found)

    def test_short_every_day_from_is_the_start_of_the_run_that_ends_on_the_horizon(self):
        tables = supply_tables(
            **week_of_need("A", per_day=10),
            lots=[inventory_row("l", "A", 25, FAR)],
            orders=[order_row("po", "Open", after(AS_OF, 4))],
            order_lines=[order_line_row("p", "po", "A", 30)],
            store_shipments=self.STORE,
        )
        found = figures_2a.worked(tables, self.CONTEXT, {"supply.x": 0})
        self.assertEqual(found["supply.a.first-short-day"], after(AS_OF, 2))
        self.assertEqual(found["supply.a.%s.short" % after(AS_OF, 4)], 0, "the delivery closes the short days")
        self.assertEqual(found["supply.a.%s.short" % after(AS_OF, 3)], 15)
        self.assertEqual(found["supply.a.short-every-day-from"], after(AS_OF, 5), "the earlier run of short days ended before the horizon")

    def test_the_part_lists_and_the_covered_on_order_figures_are_text_and_money(self):
        found = self.worked()
        self.assertEqual(found["supply.short.parts"], "B")
        self.assertEqual(found["supply.covered.parts"], "A")
        self.assertEqual(
            (found["supply.covered.on-order.lines"], found["supply.covered.on-order.units"], found["supply.covered.on-order.value"]), (1, 100, "200.00")
        )

    def test_the_covered_value_is_a_two_place_string_and_the_expiring_value_is_rounded_to_a_whole_dollar_with_two_places(self):
        tables = supply_tables(
            **week_of_need("A", per_day=0),
            lots=[inventory_row("l", "A", 10, after(AS_OF, 2))],
            orders=[order_row("po", "Open", AS_OF)],
            order_lines=[order_line_row("p", "po", "A", 3, price=Decimal("0.25")), order_line_row("q", "po", "A", 5, price=Decimal("0.25"))],
        )
        found = figures_2a.worked(tables, self.CONTEXT, {"supply.x": 0})
        self.assertEqual(found["supply.covered.on-order.value"], "2.00")
        self.assertEqual(found["supply.expires-unused.0.value"], "3.00", "2.50 rounds half up to 3 dollars, not to the even 2")
        self.assertEqual(found["supply.expires-unused.0.units"], 10)

    def test_the_expiring_and_saving_figures_cover_the_four_minimum_days_and_the_three_savings(self):
        found = self.worked()
        for minimum in (21, 14, 7, 0):
            self.assertIn("supply.expires-unused.%d.units" % minimum, found)
            self.assertIn("supply.expires-unused.%d.value" % minimum, found)
        self.assertEqual(sorted(name for name in found if name.startswith("supply.saves.")), sorted("supply.saves.%d.%s" % (m, kind) for m in (14, 7, 0) for kind in ("units", "value")))

    def test_the_longest_store_delivery_and_the_shelf_life_left_come_from_the_sales_shipments(self):
        found = self.worked()
        self.assertEqual(found["supply.store-delivery.longest-days"], 4)
        self.assertEqual([found["supply.shelf-life-left.%d" % minimum] for minimum in (21, 14, 7, 0)], [17, 10, 3, 0])

    def test_with_no_delivery_on_record_there_is_no_longest_delivery_and_no_shelf_life_figure(self):
        tables = supply_tables(**week_of_need("A"), store_shipments=[{"ID": "t", "ShipDate": "2026-12-01", "DeliveryDate": ""}])
        found = figures_2a.worked(tables, self.CONTEXT, {"supply.x": 0})
        self.assertNotIn("supply.store-delivery.longest-days", found)
        self.assertEqual([name for name in found if name.startswith("supply.shelf-life-left.")], [])

    def test_a_sales_shipment_with_no_ship_date_raises_naming_it(self):
        tables = supply_tables(**week_of_need("A"), store_shipments=[{"ID": "no-ship-date", "ShipDate": "", "DeliveryDate": ""}])
        with self.assertRaisesRegex(ValueError, "no-ship-date"):
            figures_2a.worked(tables, self.CONTEXT, {"supply.x": 0})

    def test_nothing_is_worked_unless_the_file_names_a_supply_figure(self):
        for names in ((), ("decision-order.as-of",), ("need.x",)):
            self.assertEqual([name for name in self.worked(names) if name.startswith("supply.")], [])

    def test_no_supply_figure_is_worked_without_a_horizon_or_with_one_before_the_as_of_date(self):
        for context in ({"asOf": AS_OF}, {"asOf": AS_OF, "horizon": ""}, {"asOf": AS_OF, "horizon": after(AS_OF, -1)}, {"horizon": HORIZON}, None):
            with self.subTest(context=context):
                self.assertEqual(self.worked(context=context), {})

    def test_a_part_that_does_not_make_a_figure_name_raises(self):
        tables = supply_tables(**week_of_need("PART 1"))
        with self.assertRaisesRegex(ValueError, "PART 1"):
            figures_2a.worked(tables, self.CONTEXT, {"supply.x": 0})

    def test_the_rounded_names_are_the_fractional_ones_and_no_other(self):
        for name in (
            "supply.expires-unused.21.units", "supply.expires-unused.0.value", "supply.saves.14.units", "supply.saves.7.value",
            "supply.part008.short", "supply.part008.2026-12-14.short", "supply.part008.2026-12-14.stock",
        ):
            self.assertIsNotNone(figures_2a.ROUNDED.fullmatch(name), name)
        for name in (
            "supply.part008.2026-12-14.delivered", "supply.part008.stock", "supply.part008.on-order", "supply.part008.on-the-way",
            "supply.covered.on-order.lines", "supply.covered.on-order.units", "supply.covered.on-order.value", "supply.short.parts",
            "supply.shelf-life-left.21", "supply.store-delivery.longest-days", "supply.part008.first-short-day", "need.part008.units",
            "need.forecast.baskets", "supply.part008.short-every-day-from", "supply.expires-unused.21",
        ):
            self.assertIsNone(figures_2a.ROUNDED.fullmatch(name), name)


class SuppliedDatasetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tables = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())
        cls.horizon = manifest.load(dataset_cache.SUPPLIED)["horizon"]

    def found(self, folder=EXPECTED, as_of=DATES[0]):
        return expected.read(folder, "supplied", as_of, [figures_2a.OWNER])

    def worked(self, found, as_of):
        return {figures_2a.OWNER: figures_2a.worked(self.tables, {"asOf": as_of, "horizon": self.horizon}, found[0]["figures"])}

    def supply_names(self, found):
        return [name for name in found[0]["figures"] if name.startswith(figures_2a.SUPPLY)]

    def test_every_supply_figure_of_each_file_equals_the_worked_one_within_one_for_the_rounded_names_only(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                found = self.found(as_of=as_of)
                self.assertTrue(self.supply_names(found))
                worked = self.worked(found, as_of)
                self.assertIsNone(expected.check(found, worked)["difference"])
                for name in self.supply_names(found):
                    if figures_2a.ROUNDED.fullmatch(name) is None:
                        self.assertTrue(expected.same(found[0]["figures"][name], worked[figures_2a.OWNER][name]), name)

    # Owner answer U-134 (2026-12-08): the expected files state the engine's own figures, as the screen shows them, so no
    # rounded name differs from its worked value on either date.
    ROUNDED_OFF = {DATES[0]: [], DATES[1]: []}

    def test_the_names_a_file_rounds_are_the_only_ones_that_differ_and_they_are_these(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                found = self.found(as_of=as_of)
                worked = self.worked(found, as_of)[figures_2a.OWNER]
                off = [name for name, value in found[0]["figures"].items() if not expected.same(value, worked.get(name))]
                self.assertEqual(off, self.ROUNDED_OFF[as_of], "a figure that moves into or out of the allowance is a change to review")
                self.assertEqual([name for name in off if figures_2a.ROUNDED.fullmatch(name) is None], [])

    def test_the_second_date_holds_the_savings_the_expiring_stock_and_what_is_on_order_for_covered_parts(self):
        names = set(self.found(as_of=DATES[1])[0]["figures"])
        self.assertLessEqual(
            {"supply.expires-unused.21.units", "supply.saves.0.value", "supply.covered.on-order.lines", "supply.part008.first-short-day"}, names
        )

    def test_the_first_date_holds_the_day_by_day_figures_of_the_short_part(self):
        names = set(self.found()[0]["figures"])
        day = DATES[0]
        self.assertLessEqual({"supply.part008.%s.%s" % (day, kind) for kind in ("delivered", "stock", "short")}, names)

    def test_the_part_lists_are_the_worked_ones(self):
        found = self.found()[0]["figures"]
        result = supply.supply(self.tables, DATES[0], self.horizon)
        self.assertEqual(found["supply.short.parts"].split(), result["short"])
        self.assertEqual(found["supply.covered.parts"].split(), result["covered"])

    def test_a_short_part_is_never_covered_and_the_files_savings_are_its_expiring_stock_at_21_less_at_each_minimum(self):
        result = supply.supply(self.tables, DATES[0], self.horizon)
        self.assertTrue(result["short"] and result["covered"])
        self.assertFalse(set(result["short"]) & set(result["covered"]))
        found = self.found()[0]["figures"]
        for minimum in (14, 7, 0):
            self.assertLessEqual(
                abs(found["supply.expires-unused.21.units"] - found["supply.expires-unused.%d.units" % minimum] - found["supply.saves.%d.units" % minimum]), 1
            )

    def test_the_longest_store_delivery_of_the_file_is_the_one_of_the_sales_shipments(self):
        found = self.found()[0]["figures"]
        self.assertEqual(found["supply.store-delivery.longest-days"], deliveries.longest_delivery_days(sales.sales_shipments(self.tables)))
        for minimum in (21, 14, 7, 0):
            self.assertEqual(found["supply.shelf-life-left.%d" % minimum], supply.shelf_life_left(minimum, found["supply.store-delivery.longest-days"]))

    def test_counting_the_whole_order_line_when_nothing_ships_it_would_change_what_is_on_order(self):
        shipments = deliveries.supply_shipments(self.tables)
        orders, lines = deliveries.purchase_orders(self.tables), deliveries.purchase_order_lines(self.tables)
        right = deliveries.on_order(orders, lines, shipments)
        whole = deliveries.on_order(orders, lines, [])
        self.assertLess(sum(line["units"] for line in right), sum(line["units"] for line in whole))

    def test_an_all_alike_run_is_the_same_twice(self):
        found = self.found()
        first = self.worked(found, DATES[0])
        self.assertTrue(any(name.startswith(figures_2a.SUPPLY) for name in first[figures_2a.OWNER]))
        self.assertEqual(first, self.worked(found, DATES[0]))

    def copy_with(self, replace):
        folder = tempfile.mkdtemp(prefix="ocd-supply-")
        self.addCleanup(shutil.rmtree, folder)
        copy = os.path.join(folder, "expected")
        shutil.copytree(EXPECTED, copy)
        path = os.path.join(copy, "supplied", DATES[0], figures_2a.OWNER + ".json")
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        changed = replace(text)
        self.assertNotEqual(text, changed)
        with open(path, "w", encoding="utf-8", newline="\n") as handle:
            handle.write(changed)
        return copy

    def check_changed(self, name, change):
        value = self.found()[0]["figures"][name]
        pattern = re.compile(r'("%s": )("?)([0-9.]+)("?)' % re.escape(name))
        copy = self.copy_with(lambda text: pattern.sub(lambda m: "%s%s%s%s" % (m.group(1), m.group(2), change(m.group(3)), m.group(4)), text, count=1))
        found = self.found(copy)
        self.assertNotEqual(found[0]["figures"][name], value)
        return expected.check(found, self.worked(found, DATES[0]))["difference"]

    def test_a_rounded_figure_off_by_one_is_no_difference_and_off_by_two_is_one_naming_the_figure_and_the_file(self):
        name = "supply.part008.short"
        self.assertIsNone(self.check_changed(name, lambda text: str(int(text) + 1)))
        self.assertIsNone(self.check_changed(name, lambda text: str(int(text) - 1)))
        difference = self.check_changed(name, lambda text: str(int(text) + 2))
        self.assertEqual(difference["figure"], "step-2a-engine/" + name)
        self.assertEqual(difference["file"], "expected/supplied/%s/step-2a-engine.json" % DATES[0])
        self.assertEqual(difference["expected"] - difference["worked"], 2)

    def test_a_rounded_dollar_value_is_allowed_one_dollar_and_not_two(self):
        name = "supply.expires-unused.21.value"
        self.assertIsNone(self.check_changed(name, lambda text: str(Decimal(text) + 1)))
        self.assertEqual(self.check_changed(name, lambda text: str(Decimal(text) + 2))["figure"], "step-2a-engine/" + name)

    def test_an_exact_figure_off_by_one_is_a_difference(self):
        for name in ("supply.covered.on-order.lines", "supply.part008.%s.delivered" % DATES[0], "supply.part008.stock", "need.forecast.baskets", "supply.shelf-life-left.14"):
            with self.subTest(name=name):
                difference = self.check_changed(name, lambda text: str(int(text) + 1))
                self.assertEqual(difference["figure"], "step-2a-engine/" + name)

    def test_the_allowance_is_not_a_tolerance_on_a_date_or_a_list(self):
        found = self.found()
        worked = self.worked(found, DATES[0])
        worked[figures_2a.OWNER]["supply.part008.first-short-day"] = after(found[0]["figures"]["supply.part008.first-short-day"], 1)
        self.assertEqual(expected.check(found, worked)["difference"]["figure"], "step-2a-engine/supply.part008.first-short-day")
        worked = self.worked(found, DATES[0])
        worked[figures_2a.OWNER]["supply.short.parts"] = found[0]["figures"]["supply.short.parts"].split()[0]
        self.assertEqual(expected.check(found, worked)["difference"]["figure"], "step-2a-engine/supply.short.parts")


if __name__ == "__main__":
    unittest.main()
