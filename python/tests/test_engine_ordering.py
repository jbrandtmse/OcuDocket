"""Tier 1: step 3's engine functions (Story 22.1): the order lead time, the supplier choice, the order-by date, the estimated arrival
of a shipment on the way and the parts short today. The edge rows run on synthetic data; the acceptance figures run over the supplied
dataset through the CSV reader (the host cache that `python3 -I ci/dataset.py fetch` fills), for both as-of dates, and are read from
expected/supplied/<as-of>/step-3-engine.json and, for the chosen supplier's share, step-1-engine.json, never restated here."""
import ast
import os
import unittest
from datetime import date, timedelta
from decimal import Decimal
from fractions import Fraction

from ocudocket.engine import deliveries, figures, figures_3, need, ordering, sales, stock, supply, today
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache

DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
EXPECTED = os.path.join(dataset_cache.ROOT, "expected")
ENGINE = os.path.join(dataset_cache.ROOT, "python", "ocudocket", "engine")
DATA = {}


def tables():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def horizon():
    return manifest.load(dataset_cache.SUPPLIED)["horizon"]


def figures_of(owner, as_of):
    """The figures of the owner's expected file of the as-of date."""
    return expected.read(EXPECTED, DATASET, as_of, [owner])[0]["figures"]


def delivered(uid, *order_lines, on="2026-12-10"):
    """A delivered shipment of the given purchase order lines, as deliveries.supply_shipments gives it."""
    return {"uid": uid, "supplier": "S1", "shipped": "2026-12-01", "delivered": on, "requested": on, "lines": [{"part": "P1", "units": Decimal(1), "orderLine": each} for each in order_lines]}


def order_line(uid, order):
    return {"uid": uid, "order": order, "part": "P1", "units": Decimal(1), "cancelled": False, "requested": None}


def on_the_way(uid, shipped):
    return {"uid": uid, "supplier": "S1", "shipped": shipped, "delivered": None, "requested": None, "lines": []}


class LeadTimeTest(unittest.TestCase):
    def worked(self, days):
        """The lead time of one delivered shipment for each of the given days from placing to delivery, one order each."""
        shipments = [delivered("s%d" % place, "l%d" % place, on="2026-12-%02d" % (10 + each)) for place, each in enumerate(days)]
        lines = [order_line("l%d" % place, "o%d" % place) for place in range(len(days))]
        placed = {"o%d" % place: "2026-12-10" for place in range(len(days))}
        return ordering.order_lead_time(shipments, placed, lines)

    def test_it_is_the_days_within_which_9_in_10_were_delivered(self):
        self.assertEqual(self.worked(range(1, 11)), 9)
        self.assertEqual(self.worked(range(1, 10)), 9)
        self.assertEqual(self.worked([1] * 9 + [20]), 1)
        self.assertEqual(self.worked([1] * 8 + [2, 20]), 2)
        self.assertEqual(self.worked(range(1, 12)), 10)
        self.assertEqual(self.worked([5]), 5)

    def test_the_supplied_dataset_gives_the_figure_of_the_file_on_both_dates(self):
        shipments = deliveries.supply_shipments(tables())
        found = ordering.order_lead_time(shipments, deliveries.placed_dates(tables()), deliveries.purchase_order_lines(tables()))
        for as_of in DATES:
            with self.subTest(as_of):
                self.assertEqual(found, figures_of(figures_3.OWNER, as_of)["order-lead-time.days"])
                self.assertEqual(figures_3.worked(tables(), {"asOf": as_of, "horizon": horizon()}, {})["order-lead-time.days"], found)

    def test_with_nothing_delivered_it_is_none(self):
        self.assertIsNone(ordering.order_lead_time([], {}, []))
        self.assertIsNone(ordering.order_lead_time([on_the_way("away", "2026-12-01")], {}, []))
        self.assertIsNone(ordering.order_lead_time([delivered("no-lines")], {}, []))

    def test_a_shipment_counts_once_for_each_order_it_ships_and_an_order_once_for_each_shipment(self):
        lines = [order_line("a1", "a"), order_line("a2", "a"), order_line("b1", "b")]
        placed = {"a": "2026-12-09", "b": "2026-12-01"}
        # Shipment one ships two lines of a (one count) and one of b (one count): 1 day and 9 days.
        # Shipment two ships a again: 3 days. Three counts: the 9 in 10 point is the largest.
        shipments = [delivered("one", "a1", "a2", "b1", on="2026-12-10"), delivered("two", "a1", on="2026-12-12")]
        self.assertEqual(ordering.order_lead_time(shipments, placed, lines), 9)
        self.assertEqual(ordering.order_lead_time(shipments[1:], placed, lines), 3)

    def test_two_lines_of_one_order_in_one_shipment_count_once(self):
        # Ten counts, 9 days once and 1 day nine times, give 1; counted per line it would be eleven counts and 9.
        lines = [order_line("a1", "a"), order_line("a2", "a")] + [order_line("l%d" % each, "o%d" % each) for each in range(9)]
        placed = {"a": "2026-12-01", **{"o%d" % each: "2026-12-09" for each in range(9)}}
        shipments = [delivered("one", "a1", "a2")] + [delivered("s%d" % each, "l%d" % each) for each in range(9)]
        self.assertEqual(ordering.order_lead_time(shipments, placed, lines), 1)

    def test_a_delivered_shipment_with_no_placed_date_raises_naming_the_shipment_and_the_order(self):
        with self.assertRaisesRegex(ValueError, "s0.*o0"):
            ordering.order_lead_time([delivered("s0", "l0")], {"o0": None}, [order_line("l0", "o0")])
        with self.assertRaisesRegex(ValueError, "s0.*o0"):
            ordering.order_lead_time([delivered("s0", "l0")], {}, [order_line("l0", "o0")])

    def test_a_delivered_shipment_of_an_unknown_order_line_raises_naming_the_shipment_and_the_line(self):
        with self.assertRaisesRegex(ValueError, "s0.*nowhere"):
            ordering.order_lead_time([delivered("s0", "nowhere")], {}, [])

    def test_a_shipment_on_the_way_is_not_read(self):
        away = on_the_way("away", "2026-12-01")
        away["lines"] = [{"part": "P1", "units": Decimal(1), "orderLine": "nowhere"}]
        self.assertIsNone(ordering.order_lead_time([away], {}, []))


def share(delivered_count, on_time):
    return {"delivered": delivered_count, "onTime": on_time, "share": stock.share(on_time, delivered_count)}


class SupplierChoiceTest(unittest.TestCase):
    def test_the_highest_share_wins(self):
        self.assertEqual(ordering.supplier_choice({"S1": share(10, 9), "S2": share(10, 10), "S3": share(10, 8)}), "S2")

    def test_two_suppliers_at_one_share_go_to_the_one_with_more_delivered_shipments_then_the_smaller_uid(self):
        self.assertEqual(ordering.supplier_choice({"S1": share(10, 9), "S2": share(20, 18)}), "S2")
        self.assertEqual(ordering.supplier_choice({"S2": share(20, 18), "S1": share(10, 9)}), "S2")
        self.assertEqual(ordering.supplier_choice({"S3": share(20, 18), "S2": share(20, 18), "S9": share(20, 18)}), "S2")

    def test_a_supplier_with_no_delivery_is_skipped_and_with_none_at_all_there_is_no_choice(self):
        self.assertEqual(ordering.supplier_choice({"S1": share(0, 0), "S2": share(1, 0)}), "S2")
        self.assertIsNone(ordering.supplier_choice({"S1": share(0, 0), "S2": share(0, 0)}))
        self.assertIsNone(ordering.supplier_choice({}))

    def test_the_supplied_dataset_gives_the_supplier_of_the_file_with_the_highest_share_of_the_step_1_file(self):
        shares = deliveries.on_time_share(deliveries.supply_shipments(tables()), deliveries.suppliers(tables()))
        chosen = ordering.supplier_choice(shares)
        for as_of in DATES:
            with self.subTest(as_of):
                self.assertEqual(chosen, figures_of(figures_3.OWNER, as_of)["supplier-choice.supplier"])
                self.assertEqual(format(shares[chosen]["share"], "f"), figures_of(figures.OWNER, as_of)["on-time.%s.share" % chosen.lower()])
        self.assertEqual(shares[chosen]["share"], max(each["share"] for each in shares.values()))


class OrderByDateTest(unittest.TestCase):
    def test_an_earlier_short_day_sets_no_date_and_is_listed_as_too_soon(self):
        found = ordering.order_by_date(["2026-11-05", "2026-11-13", "2026-11-15"], "2026-11-02", 8)
        self.assertEqual(found, {"orderBy": "2026-11-05", "workedFrom": "2026-11-13", "tooSoon": ["2026-11-05"]})

    def test_a_short_day_on_the_as_of_date_plus_the_lead_is_the_one_the_date_is_worked_from(self):
        found = ordering.order_by_date(["2026-12-19", "2026-12-20"], "2026-12-11", 8)
        self.assertEqual(found, {"orderBy": "2026-12-11", "workedFrom": "2026-12-19", "tooSoon": []})

    def test_a_short_day_one_day_before_that_is_too_soon(self):
        found = ordering.order_by_date(["2026-12-18", "2026-12-27"], "2026-12-11", 8)
        self.assertEqual(found, {"orderBy": "2026-12-19", "workedFrom": "2026-12-27", "tooSoon": ["2026-12-18"]})

    def test_with_no_preventable_short_day_there_is_no_date_and_every_short_day_is_too_soon(self):
        found = ordering.order_by_date(["2026-12-12", "2026-12-18"], "2026-12-11", 8)
        self.assertEqual(found, {"orderBy": None, "workedFrom": None, "tooSoon": ["2026-12-12", "2026-12-18"]})
        self.assertEqual(ordering.order_by_date([], "2026-12-11", 8), {"orderBy": None, "workedFrom": None, "tooSoon": []})

    def test_a_lead_of_0_works_from_the_first_short_day_on_or_after_the_as_of_date(self):
        self.assertEqual(ordering.order_by_date(["2026-12-11"], "2026-12-11", 0)["orderBy"], "2026-12-11")

    def test_a_lead_that_is_not_a_whole_number_of_days_raises(self):
        for bad in (-1, 1.5, "8", None, True):
            with self.subTest(bad), self.assertRaises(ValueError):
                ordering.order_by_date(["2026-12-22"], "2026-12-11", bad)

    def test_the_supplied_dataset_gives_the_figures_of_the_file_for_each_short_part(self):
        lead = figures_of(figures_3.OWNER, DATES[0])["order-lead-time.days"]
        for as_of in DATES:
            with self.subTest(as_of):
                worked = supply.supply(tables(), as_of, horizon())
                self.assertTrue(worked["short"])
                given = figures_of(figures_3.OWNER, as_of)
                for part in worked["short"]:
                    found = ordering.order_by_date(worked["parts"][part]["shortDays"], as_of, lead)
                    name = "order-by.%s." % part.lower()
                    self.assertEqual(found["orderBy"], given.get(name + "date"))
                    self.assertEqual(found["workedFrom"], given.get(name + "worked-from"))
                    self.assertEqual(" ".join(found["tooSoon"]), given.get(name + "too-soon", ""))
        first = supply.supply(tables(), DATES[0], horizon())
        late = [part for part in first["short"] if ordering.order_by_date(first["parts"][part]["shortDays"], DATES[0], lead)["tooSoon"]]
        self.assertTrue(late, "the supplied dataset has a part whose first short day is too soon for any order")


def shipment(uid, shipped, delivered_on=None):
    return {"uid": uid, "supplier": "S1", "shipped": shipped, "delivered": delivered_on, "requested": None, "lines": []}


class EstimatedArrivalTest(unittest.TestCase):
    def test_a_shipment_on_the_way_arrives_3_days_after_it_shipped(self):
        self.assertEqual(deliveries.estimated_arrival(shipment("a", "2026-12-10"), "2026-12-11", 7), "2026-12-13")
        self.assertEqual(deliveries.estimated_arrival(shipment("a", "2026-12-08"), "2026-12-11", 7), "2026-12-11")

    def test_a_shipment_whose_estimate_is_before_the_as_of_date_arrives_on_the_as_of_date(self):
        self.assertEqual(deliveries.estimated_arrival(shipment("a", "2026-12-07"), "2026-12-11", 7), "2026-12-11")
        self.assertEqual(deliveries.estimated_arrival(shipment("a", "2026-12-06"), "2026-12-08", 7), "2026-12-09")

    def test_an_overdue_shipment_has_none(self):
        self.assertIsNone(deliveries.estimated_arrival(shipment("a", "2026-12-04"), "2026-12-11", 7))
        self.assertIsNone(deliveries.estimated_arrival(shipment("a", "2026-12-01"), "2026-12-11", 7))

    def test_a_shipment_on_the_way_exactly_the_longest_days_is_overdue_and_one_day_less_is_not(self):
        self.assertTrue(deliveries.is_overdue(shipment("a", "2026-12-04"), "2026-12-11", 7))
        self.assertIsNone(deliveries.estimated_arrival(shipment("a", "2026-12-04"), "2026-12-11", 7))
        self.assertFalse(deliveries.is_overdue(shipment("a", "2026-12-05"), "2026-12-11", 7))
        self.assertEqual(deliveries.estimated_arrival(shipment("a", "2026-12-05"), "2026-12-11", 7), "2026-12-11")

    def test_with_no_delivery_on_record_nothing_is_overdue(self):
        self.assertFalse(deliveries.is_overdue(shipment("a", "2020-01-01"), "2026-12-11", None))
        self.assertEqual(deliveries.estimated_arrival(shipment("a", "2020-01-01"), "2026-12-11", None), "2026-12-11")

    def test_a_delivered_shipment_is_not_overdue_and_has_no_estimate_so_it_raises_naming_it(self):
        done = shipment("done-one", "2026-12-01", "2026-12-05")
        self.assertFalse(deliveries.is_overdue(done, "2026-12-11", 1))
        with self.assertRaisesRegex(ValueError, "done-one"):
            deliveries.estimated_arrival(done, "2026-12-11", 7)

    def test_the_supplied_dataset_gives_none_for_every_overdue_shipment_and_the_later_of_ship_plus_3_and_as_of_for_the_rest(self):
        shipments = deliveries.supply_shipments(tables())
        longest = deliveries.longest_delivery_days(shipments)
        for as_of in DATES:
            with self.subTest(as_of):
                overdue = {each["uid"] for each in deliveries.overdue_shipments(shipments, as_of, longest)}
                self.assertTrue(overdue)
                away = deliveries.on_the_way(shipments)
                self.assertTrue(len(away) > len(overdue))
                for each in away:
                    found = deliveries.estimated_arrival(each, as_of, longest)
                    if each["uid"] in overdue:
                        self.assertIsNone(found, each["uid"])
                    else:
                        self.assertEqual(found, max(date.fromisoformat(each["shipped"]) + timedelta(days=3), date.fromisoformat(as_of)).isoformat(), each["uid"])

    def test_the_overdue_rule_is_is_overdue_in_both_callers(self):
        shipments = [shipment("a", "2026-12-04"), shipment("b", "2026-12-05"), shipment("c", "2026-12-01", "2026-12-02")]
        self.assertEqual([each["uid"] for each in deliveries.overdue_shipments(shipments, "2026-12-11", 7)], ["a"])
        self.assertEqual([each["uid"] for each in shipments if deliveries.is_overdue(each, "2026-12-11", 7)], ["a"])


def called_names(path, function):
    """The names of the functions that the module-level function of the module at path calls."""
    with open(path, encoding="utf-8") as handle:
        tree = ast.parse(handle.read())
    for node in tree.body:
        if isinstance(node, ast.FunctionDef) and node.name == function:
            return {call.func.id for call in ast.walk(node) if isinstance(call, ast.Call) and isinstance(call.func, ast.Name)} | {
                call.func.attr for call in ast.walk(node) if isinstance(call, ast.Call) and isinstance(call.func, ast.Attribute)
            }
    raise AssertionError("no function %s in %s" % (function, path))


def order_row(uid, requested, status="Open"):
    return {"ID": uid, "Status": status, "RequestShipDate": requested}


def sales_line(uid, order, basket, quantity):
    return {"ID": uid, "OrderId": order, "ProductId": basket, "Quantity": str(quantity), "Value": "10"}


def bill(uid, basket, part, quantity, alternate="0"):
    return {"bomid": uid, "ProductId": basket, "ItemId": part, "Quantity": str(quantity), "IsAlternate": alternate}


def lot_row(uid, part, quantity, expiry):
    return {"id": uid, "ProductId": part, "Quantity": str(quantity), "ExpirationDate": expiry}


def priced(part):
    return {"ID": "price-" + part, "OrderId": "o", "ProductId": part, "Quantity": "1", "Value": "1"}


def made(lots=(), extra_lines=()):
    """Synthetic tables of one basket B1 (2 of part P1 and 1 of part P2, and an alternate P3) and the sales orders of the as-of
    date 2026-12-11: o1, o2 and o3 are due (requested before, on, and with no date), o4 is requested the day after, o5 is closed and
    l5 is shipped."""
    return {
        sales.ORDERS: [order_row("o1", "2026-12-10"), order_row("o2", "2026-12-11"), order_row("o3", ""), order_row("o4", "2026-12-12"), order_row("o5", "2026-12-01", "Closed")],
        sales.LINES: [
            sales_line("l1", "o1", "B1", 3), sales_line("l2", "o2", "B1", 5), sales_line("l3", "o3", "B1", 1), sales_line("l4", "o4", "B1", 100),
            sales_line("l5", "o1", "B1", 4), sales_line("l6", "o5", "B1", 7), sales_line("l7", "o1", "B2", 6),
        ],
        sales.SHIPPED: [{"ID": "sl5", "OrderLineId": "l5", "Quantity": "4"}, {"ID": "sl7", "OrderLineId": "l7", "Quantity": "0"}],
        need.BILL: [bill("b1", "B1", "P1", 2), bill("b2", "B1", "P2", 1), bill("b3", "B1", "P3", 1, "1")] + list(extra_lines),
        stock.INVENTORY: list(lots),
        stock.ORDER_LINES: [priced("P1"), priced("P2"), priced("P3")],
    }


FAR = "2027-06-01"


class ShortTodayTest(unittest.TestCase):
    def test_a_part_is_short_when_its_shippable_stock_is_below_what_the_due_lines_need(self):
        found = today.parts_short_today(made([lot_row("a", "P1", 17, FAR), lot_row("b", "P2", 9, FAR)]), "2026-12-11")
        self.assertEqual(found["asOf"], "2026-12-11")
        self.assertEqual([each["uid"] for each in found["lines"]], ["l1", "l2", "l3", "l7"])
        self.assertEqual(
            found["parts"],
            [{"part": "P1", "shippable": Decimal(17), "needed": Decimal(18), "lines": [{"line": "l1", "units": Decimal(6)}, {"line": "l2", "units": Decimal(10)}, {"line": "l3", "units": Decimal(2)}]}],
        )

    def test_a_part_whose_stock_equals_what_is_needed_is_not_short(self):
        found = today.parts_short_today(made([lot_row("a", "P1", 18, FAR), lot_row("b", "P2", 9, FAR)]), "2026-12-11")
        self.assertEqual(found["parts"], [])
        self.assertEqual(len(found["lines"]), 4, "the due lines are listed when no part is short")

    def test_lines_due_are_unshipped_and_requested_on_or_before_the_as_of_date_or_with_no_date(self):
        found = today.parts_short_today(made([lot_row("a", "P1", 99, FAR), lot_row("b", "P2", 99, FAR)]), "2026-12-11")
        self.assertEqual([each["uid"] for each in found["lines"]], ["l1", "l2", "l3", "l7"])
        later = today.parts_short_today(made([lot_row("a", "P1", 99, FAR), lot_row("b", "P2", 99, FAR)]), "2026-12-12")
        self.assertEqual([each["uid"] for each in later["lines"]], ["l1", "l2", "l3", "l4", "l7"])

    def test_only_the_stock_that_can_ship_counts_at_the_minimum_days(self):
        data = made([lot_row("a", "P1", 17, FAR), lot_row("soon", "P1", 100, "2026-12-20"), lot_row("b", "P2", 9, FAR)])
        self.assertEqual([each["part"] for each in today.parts_short_today(data, "2026-12-11")["parts"]], ["P1"])
        self.assertEqual(today.parts_short_today(data, "2026-12-11", 0)["parts"], [])
        self.assertEqual([each["part"] for each in today.parts_short_today(data, "2026-12-11", 21)["parts"]], ["P1"])
        with self.assertRaises(ValueError):
            today.parts_short_today(data, "2026-12-11", -1)

    def test_an_alternate_row_adds_no_need_and_a_part_no_due_line_needs_is_never_short(self):
        found = today.parts_short_today(made([lot_row("a", "P1", 99, FAR), lot_row("b", "P2", 99, FAR), lot_row("c", "P3", 0, FAR)]), "2026-12-11")
        self.assertEqual(found["parts"], [])
        data = made([lot_row("a", "P1", 99, FAR), lot_row("b", "P2", 99, FAR)])
        data[sales.ORDERS] = [order_row(each["ID"], "2027-01-01") for each in data[sales.ORDERS]]
        self.assertEqual(today.parts_short_today(data, "2026-12-11"), {"asOf": "2026-12-11", "lines": [], "parts": []})

    def test_parts_are_sorted_and_a_basket_with_two_rows_of_a_part_adds_them(self):
        data = made([lot_row("a", "P1", 1, FAR), lot_row("b", "P2", 1, FAR)], [bill("b4", "B1", "P2", 3)])
        found = today.parts_short_today(data, "2026-12-11")
        self.assertEqual([each["part"] for each in found["parts"]], ["P1", "P2"])
        self.assertEqual(found["parts"][1]["needed"], Decimal(36))
        self.assertEqual([each["units"] for each in found["parts"][1]["lines"]], [Decimal(12), Decimal(20), Decimal(4)])

    def test_the_supplied_dataset_gives_the_figures_of_the_file_on_both_dates(self):
        for as_of in DATES:
            with self.subTest(as_of):
                given = figures_of(figures_3.OWNER, as_of)
                found = today.parts_short_today(tables(), as_of)
                self.assertEqual(len(found["lines"]), given["short-today.lines"])
                self.assertEqual(" ".join(each["part"] for each in found["parts"]), given["short-today.parts"])
                for each in found["parts"]:
                    self.assertEqual(each["shippable"], given["short-today.%s.shippable" % each["part"].lower()])
                    self.assertEqual(each["needed"], given["short-today.%s.needed" % each["part"].lower()])
                    self.assertEqual(sum((one["units"] for one in each["lines"]), Decimal(0)), each["needed"])

    def test_the_needed_units_equal_the_part_need_of_the_as_of_day(self):
        orders = sales.sales_orders(tables())
        unshipped = sales.unshipped_lines(orders, sales.sales_lines(tables()), sales.shipped_line_uids(tables()))
        bom = need.bill_of_materials(tables())
        for as_of in DATES:
            with self.subTest(as_of):
                days = need.part_need(need.orders_by_day(orders, unshipped, as_of, as_of), bom)
                found = today.parts_short_today(tables(), as_of)
                self.assertTrue(found["parts"])
                for each in found["parts"]:
                    self.assertEqual(Fraction(each["needed"]), days[each["part"]][as_of])

    def test_the_synthetic_needed_units_equal_the_part_need_of_the_as_of_day(self):
        data = made([lot_row("a", "P1", 1, FAR), lot_row("b", "P2", 1, FAR)])
        orders = sales.sales_orders(data)
        unshipped = sales.unshipped_lines(orders, sales.sales_lines(data), sales.shipped_line_uids(data))
        days = need.part_need(need.orders_by_day(orders, unshipped, "2026-12-11", "2026-12-11"), need.bill_of_materials(data))
        short = today.parts_short_today(data, "2026-12-11")["parts"]
        self.assertEqual([each["part"] for each in short], ["P1", "P2"])
        for each in short:
            self.assertEqual(Fraction(each["needed"]), days[each["part"]]["2026-12-11"])


class PlacedDatesTest(unittest.TestCase):
    def test_a_blank_date_is_none_a_timestamp_keeps_its_date_part_and_a_text_that_is_not_a_date_raises_naming_the_order(self):
        rows = [{"ID": "o1", "PlacedDate": ""}, {"ID": "o2", "PlacedDate": "2026-12-03 10:15:00"}, {"ID": "o3", "PlacedDate": "2026-12-04"}, {"ID": "o4"}]
        self.assertEqual(deliveries.placed_dates({deliveries.ORDERS: rows}), {"o1": None, "o2": "2026-12-03", "o3": "2026-12-04", "o4": None})
        with self.assertRaisesRegex(ValueError, "o9"):
            deliveries.placed_dates({deliveries.ORDERS: [{"ID": "o9", "PlacedDate": "soon"}]})


class FiguresThreeContextTest(unittest.TestCase):
    """figures_3.worked works only the figures the tables and the context allow."""

    def data(self):
        data = made([lot_row("a", "P1", 17, FAR), lot_row("b", "P2", 9, FAR)])
        data[deliveries.ORDERS] = [{"ID": "o", "Status": "Open", "PlacedDate": "2026-12-01", "RequestedDeliveryDate": ""}]
        data[stock.ORDER_LINES] = [{**each, "Status": "Open"} for each in data[stock.ORDER_LINES]] + [{"ID": "pl", "OrderId": "o", "ProductId": "P1", "Quantity": "1", "Value": "1", "Status": "Open"}]
        data[deliveries.SUPPLIERS] = [{"ID": "S1"}]
        data[deliveries.SHIPMENTS] = [{"ID": "s", "SupplierId": "S1", "ShipDate": "2026-12-02", "DeliveryDate": "2026-12-05", "RequestedDeliveryDate": "2026-12-05"}]
        data[deliveries.LINES] = [{"ShipmentId": "s", "ProductId": "P1", "Quantity": "1", "OrderLineId": "pl"}]
        return data

    def test_without_a_context_only_the_lead_time_and_the_supplier_are_worked(self):
        self.assertEqual(figures_3.worked(self.data(), None, {}), {"order-lead-time.days": 4, "supplier-choice.supplier": "S1"})
        self.assertEqual(figures_3.worked(self.data(), {"asOf": "not a date"}, {}), {"order-lead-time.days": 4, "supplier-choice.supplier": "S1"})

    def test_with_an_as_of_date_and_no_usable_horizon_short_today_is_added_and_no_order_by_figure(self):
        for context in ({"asOf": "2026-12-11"}, {"asOf": "2026-12-11", "horizon": ""}, {"asOf": "2026-12-11", "horizon": "2026-12-10"}):
            with self.subTest(context):
                found = figures_3.worked(self.data(), context, {})
                self.assertEqual(found["short-today.parts"], "P1")
                self.assertEqual(found["short-today.lines"], 4)
                self.assertFalse([name for name in found if name.startswith("order-by.")])

    def test_with_no_delivery_there_is_no_lead_time_no_supplier_and_no_order_by_figure(self):
        data = self.data()
        data[deliveries.SHIPMENTS] = []
        data[deliveries.LINES] = []
        found = figures_3.worked(data, {"asOf": "2026-12-11", "horizon": "2027-01-31"}, {})
        self.assertNotIn("order-lead-time.days", found)
        self.assertNotIn("supplier-choice.supplier", found)
        self.assertFalse([name for name in found if name.startswith("order-by.")])
        self.assertEqual(found["short-today.parts"], "P1")


class OneFunctionEachTest(unittest.TestCase):
    QUANTITIES = ("lead_time", "order_by", "supplier_choice", "estimated_arrival", "short_today")

    def test_the_engine_has_exactly_one_function_for_each_quantity(self):
        found = {name: [] for name in self.QUANTITIES}
        for name in sorted(os.listdir(ENGINE)):
            if not name.endswith(".py"):
                continue
            with open(os.path.join(ENGINE, name), encoding="utf-8") as handle:
                tree = ast.parse(handle.read())
            for node in tree.body:
                if isinstance(node, ast.FunctionDef) and not node.name.startswith("_"):
                    for quantity in self.QUANTITIES:
                        if quantity in node.name:
                            found[quantity].append("%s.%s" % (name, node.name))
        self.assertEqual(
            found,
            {
                "lead_time": ["ordering.py.order_lead_time"],
                "order_by": ["ordering.py.order_by_date"],
                "supplier_choice": ["ordering.py.supplier_choice"],
                "estimated_arrival": ["deliveries.py.estimated_arrival"],
                "short_today": ["today.py.parts_short_today"],
            },
        )

    def test_the_overdue_test_inside_the_estimated_arrival_is_the_one_overdue_shipments_uses(self):
        path = os.path.join(ENGINE, "deliveries.py")
        self.assertIn("is_overdue", called_names(path, "estimated_arrival"))
        self.assertIn("is_overdue", called_names(path, "overdue_shipments"))
        for function in ("estimated_arrival", "overdue_shipments"):
            with open(path, encoding="utf-8") as handle:
                node = [each for each in ast.parse(handle.read()).body if isinstance(each, ast.FunctionDef) and each.name == function][0]
            compared = [each for each in ast.walk(node) if isinstance(each, ast.Compare) and any(isinstance(op, (ast.GtE, ast.Gt, ast.LtE, ast.Lt)) for op in each.ops)]
            self.assertEqual(compared, [], "%s works no overdue comparison of its own" % function)


if __name__ == "__main__":
    unittest.main()
