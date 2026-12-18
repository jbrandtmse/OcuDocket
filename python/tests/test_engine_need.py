"""Tier 1: step 2a's need (engine.need) on hand-built tables, one test per rule of PRD section 4.4, and over the supplied dataset against
expected/supplied/<as-of>/step-2a-engine.json. The dataset's need figures are read from expected/ and never stated here (AD-21)."""
import os
import shutil
import tempfile
import unittest
from datetime import date, timedelta
from fractions import Fraction

from ocudocket.engine import figures_2a, need, sales
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache
from tests.test_engine_sales import line_row, order_row, sales_tables, shipped_row

EXPECTED = os.path.join(dataset_cache.ROOT, "expected")
DATES = ("2026-12-11", "2026-12-14")
MONDAY = "2026-12-14"
FRIDAY = "2026-12-11"
HORIZON = "2026-12-27"


def after(day, count):
    return (date.fromisoformat(day) + timedelta(days=count)).isoformat()


def forecast_row(uid, basket, start, period, quantity):
    return {"ID": uid, "Product": basket, "StartDate": start + " 09:00:00", "PeriodLength": str(period), "Quantity": str(quantity)}


def bom_row(uid, basket, part, quantity, alternate="0"):
    return {"bomid": uid, "ProductId": basket, "ItemId": part, "Quantity": str(quantity), "IsAlternate": alternate}


def tables_of(forecast=(), orders=(), lines=(), shipped=(), bom=()):
    tables = sales_tables(orders, lines, shipped)
    tables[need.FORECAST] = list(forecast)
    tables[need.BILL] = list(bom)
    return tables


def baskets_of(tables, as_of=MONDAY, horizon=HORIZON):
    return need.need(tables, as_of, horizon)["baskets"]


def total(spread):
    return sum(spread.values(), Fraction(0))


class RowReadersTest(unittest.TestCase):
    def test_a_forecast_row_reads_its_date_part_period_and_quantity(self):
        found = need.demand_forecast(tables_of(forecast=[forecast_row("f", "P1", MONDAY, 30, "12.5")]))
        self.assertEqual(found[0]["start"], MONDAY)
        self.assertEqual((found[0]["uid"], found[0]["basket"], found[0]["days"]), ("f", "P1", 30))
        self.assertEqual(str(found[0]["quantity"]), "12.5")

    def test_a_bad_forecast_row_raises_naming_the_row_and_never_divides_by_zero(self):
        bad = (
            forecast_row("bad-period-0", "P1", MONDAY, 0, 5),
            forecast_row("bad-period-half", "P1", MONDAY, "7.5", 5),
            forecast_row("bad-period-text", "P1", MONDAY, "week", 5),
            forecast_row("bad-period-negative", "P1", MONDAY, -7, 5),
            forecast_row("bad-quantity", "P1", MONDAY, 7, "lots"),
            forecast_row("bad-quantity-nan", "P1", MONDAY, 7, "NaN"),
            dict(forecast_row("bad-start", "P1", MONDAY, 7, 5), StartDate="next monday"),
            dict(forecast_row("bad-start-empty", "P1", MONDAY, 7, 5), StartDate=""),
        )
        for row in bad:
            with self.subTest(row=row["ID"]):
                tables = tables_of(forecast=[row])
                with self.assertRaisesRegex(ValueError, row["ID"]):
                    need.demand_forecast(tables)
                with self.assertRaisesRegex(ValueError, row["ID"]):
                    need.need(tables, MONDAY, HORIZON)

    def test_a_bill_of_materials_row_reads_its_part_quantity_and_alternate_flag(self):
        found = need.bill_of_materials(tables_of(bom=[bom_row("b1", "P1", "A", 2), bom_row("b2", "P1", "B", "0.5", "1"), bom_row("b3", "P1", "C", 1, "")]))
        self.assertEqual(
            [(row["uid"], row["basket"], row["part"], str(row["quantity"]), row["alternate"]) for row in found],
            [("b1", "P1", "A", "2", False), ("b2", "P1", "B", "0.5", True), ("b3", "P1", "C", "1", False)],
            "an empty flag (a NULL on the instance) is not alternate",
        )

    def test_a_bad_bill_of_materials_row_raises_naming_the_row(self):
        for row in (bom_row("bad-flag", "P1", "A", 1, "maybe"), bom_row("bad-quantity", "P1", "A", "many")):
            with self.subTest(row=row["bomid"]):
                with self.assertRaisesRegex(ValueError, row["bomid"]):
                    need.bill_of_materials(tables_of(bom=[row]))


class DaysTest(unittest.TestCase):
    def test_the_days_run_from_the_as_of_date_through_the_horizon(self):
        found = need.days(MONDAY, after(MONDAY, 6))
        self.assertEqual((found[0], found[-1], len(found)), (MONDAY, after(MONDAY, 6), 7))
        self.assertEqual(need.days(MONDAY, MONDAY), [MONDAY])

    def test_a_horizon_before_the_as_of_date_or_empty_is_refused(self):
        for horizon in (after(MONDAY, -1), "", None, "soon"):
            with self.subTest(horizon=horizon):
                with self.assertRaises(ValueError):
                    need.days(MONDAY, horizon)
                with self.assertRaises(ValueError):
                    need.need(tables_of(), MONDAY, horizon)


class WeeksTest(unittest.TestCase):
    def test_a_window_from_a_friday_through_the_horizon_gives_eight_groups_each_after_the_first_a_monday_of_seven_days(self):
        window = need.days(FRIDAY, "2027-01-31")
        found = need.weeks(window)
        self.assertEqual(len(found), 8)
        self.assertEqual(found[0], [FRIDAY, after(FRIDAY, 1), after(FRIDAY, 2)])
        for group in found[1:]:
            with self.subTest(first=group[0]):
                self.assertEqual(date.fromisoformat(group[0]).weekday(), 0)
                self.assertEqual(len(group), 7)
        self.assertEqual(found[-1][-1], "2027-01-31")

    def test_a_window_ending_mid_week_has_a_short_last_group(self):
        window = need.days(MONDAY, after(MONDAY, 9))
        found = need.weeks(window)
        self.assertEqual([len(group) for group in found], [7, 3])
        self.assertEqual(found[1][0], after(MONDAY, 7))

    def test_the_groups_joined_are_the_window(self):
        for first, last in ((FRIDAY, "2027-01-31"), (MONDAY, MONDAY), (after(MONDAY, 2), after(MONDAY, 16))):
            with self.subTest(first=first, last=last):
                window = need.days(first, last)
                self.assertEqual([day for group in need.weeks(window) for day in group], window)

    def test_no_day_gives_no_group(self):
        self.assertEqual(need.weeks([]), [])


class ForecastTest(unittest.TestCase):
    def spread(self, rows, as_of=MONDAY, horizon=HORIZON):
        return need.forecast_by_day(need.demand_forecast(tables_of(forecast=rows)), as_of, horizon)

    def test_a_row_is_spread_evenly_over_its_period(self):
        found = self.spread([forecast_row("f", "P1", MONDAY, 7, 70)])["P1"]
        self.assertEqual([found[after(MONDAY, offset)] for offset in range(7)], [10] * 7)
        self.assertEqual(found[after(MONDAY, 7)], 0)
        self.assertEqual(len(found), len(need.days(MONDAY, HORIZON)))

    def test_a_row_cut_by_the_window_counts_only_its_days_inside_each_quantity_over_the_period(self):
        started = after(MONDAY, -5)
        found = self.spread([forecast_row("f", "P1", started, 30, 90)], horizon=after(MONDAY, 60))["P1"]
        self.assertEqual(total(found), 25 * 3)
        self.assertEqual(found[MONDAY], 3)
        self.assertEqual(found[after(MONDAY, 24)], 3)
        self.assertEqual(found[after(MONDAY, 25)], 0)
        late = self.spread([forecast_row("g", "P1", after(MONDAY, 10), 30, 90)])["P1"]
        self.assertEqual(total(late), 4 * 3, "only the days up to the horizon count")
        self.assertEqual(late[HORIZON], 3)

    def test_a_row_entirely_outside_the_window_adds_nothing(self):
        found = self.spread([forecast_row("old", "P1", after(MONDAY, -40), 30, 90), forecast_row("far", "P1", after(HORIZON, 60), 7, 70)])["P1"]
        self.assertEqual(total(found), 0)

    def test_quantities_stay_exact_and_rows_of_a_basket_add(self):
        found = self.spread([forecast_row("a", "P1", MONDAY, 3, 1), forecast_row("b", "P1", MONDAY, 3, 2), forecast_row("c", "P2", MONDAY, 7, 7)])
        self.assertEqual(found["P1"][MONDAY], 1)
        self.assertEqual(self.spread([forecast_row("a", "P1", MONDAY, 3, 1)])["P1"][MONDAY], Fraction(1, 3))
        self.assertEqual(list(found), ["P1", "P2"])


class OrdersTest(unittest.TestCase):
    def booked(self, orders, lines, shipped=(), as_of=MONDAY, horizon=HORIZON):
        tables = tables_of(orders=orders, lines=lines, shipped=shipped)
        parsed = sales.sales_orders(tables)
        unshipped = sales.unshipped_lines(parsed, sales.sales_lines(tables), sales.shipped_line_uids(tables))
        return need.orders_by_day(parsed, unshipped, as_of, horizon)

    def test_a_line_is_needed_on_its_requested_ship_date(self):
        found = self.booked([order_row("o", "Open", after(MONDAY, 3))], [line_row("l", "o", quantity="4")])["P1"]
        self.assertEqual(found[after(MONDAY, 3)], 4)
        self.assertEqual(total(found), 4)

    def test_a_past_due_line_is_needed_on_the_as_of_date(self):
        found = self.booked([order_row("o", "Open", after(MONDAY, -3))], [line_row("l", "o", quantity="4")])["P1"]
        self.assertEqual(found[MONDAY], 4)
        self.assertEqual(total(found), 4)

    def test_a_line_requested_after_the_horizon_is_not_in_need(self):
        found = self.booked([order_row("o", "Open", after(HORIZON, 1))], [line_row("l", "o", quantity="4")])["P1"]
        self.assertEqual(total(found), 0)
        self.assertEqual(self.booked([order_row("o", "Open", HORIZON)], [line_row("l", "o", quantity="4")])["P1"][HORIZON], 4)

    def test_a_line_whose_order_has_no_requested_ship_date_is_needed_on_the_as_of_date(self):
        found = self.booked([order_row("o", "Open", "")], [line_row("l", "o", quantity="4")])["P1"]
        self.assertEqual(found[MONDAY], 4)

    def test_a_line_the_unshipped_rule_leaves_out_adds_no_need(self):
        orders = [order_row("closed", "Closed", MONDAY), order_row("open", "PartialShip", MONDAY)]
        lines = [line_row("closed-line", "closed", quantity="1"), line_row("shipped", "open", quantity="2"), line_row("zero", "open", quantity="4"), line_row("waiting", "open", quantity="8")]
        shipped = [shipped_row("shipped", "3"), shipped_row("zero", "0")]
        found = self.booked(orders, lines, shipped)["P1"]
        self.assertEqual(found[MONDAY], 4 + 8, "the line of the closed order and the line shipped above 0 are not needed; the line whose only shipment line is 0 is")

    def test_quantities_of_lines_of_a_basket_on_a_day_add_and_baskets_stay_apart(self):
        orders = [order_row("o", "Open", MONDAY)]
        found = self.booked(orders, [line_row("a", "o", "P1", quantity="1.5"), line_row("b", "o", "P1", quantity="2"), line_row("c", "o", "P2", quantity="5")])
        self.assertEqual((found["P1"][MONDAY], found["P2"][MONDAY]), (Fraction(7, 2), 5))


class BasketNeedTest(unittest.TestCase):
    def week_need(self, forecast, orders, lines, as_of=MONDAY, horizon=after(MONDAY, 6)):
        return baskets_of(tables_of(forecast=forecast, orders=orders, lines=lines), as_of, horizon)["P1"]

    def test_orders_below_the_forecast_get_their_day_plus_the_excess_in_proportion_to_the_forecast(self):
        forecast = [forecast_row("f%d" % offset, "P1", after(MONDAY, offset), 1, quantity) for offset, quantity in ((0, 0), (1, 10), (2, 20), (4, 40))]
        found = self.week_need(forecast, [order_row("o", "Open", after(MONDAY, 2))], [line_row("l", "o", quantity="20")])
        self.assertEqual(found[MONDAY], 0)
        self.assertEqual(found[after(MONDAY, 1)], Fraction(50 * 10, 70))
        self.assertEqual(found[after(MONDAY, 2)], 20 + Fraction(50 * 20, 70))
        self.assertEqual(found[after(MONDAY, 4)], Fraction(50 * 40, 70))
        self.assertEqual(total(found), 70)

    def test_orders_above_the_forecast_are_needed_on_their_days_and_nothing_is_added(self):
        forecast = [forecast_row("f", "P1", MONDAY, 1, 10)]
        found = self.week_need(forecast, [order_row("o", "Open", after(MONDAY, 3))], [line_row("l", "o", quantity="30")])
        self.assertEqual(found[after(MONDAY, 3)], 30)
        self.assertEqual(found[MONDAY], 0)
        self.assertEqual(total(found), 30)

    def test_the_week_of_the_as_of_date_counts_from_the_as_of_date_only(self):
        window_end = after(FRIDAY, 9)
        forecast = [forecast_row("f", "P1", after(FRIDAY, -4), 7, 70)]
        found = self.week_need(forecast, [], [], FRIDAY, window_end)
        self.assertEqual(total({day: units for day, units in found.items() if day <= after(FRIDAY, 2)}), 30)
        self.assertEqual(found[FRIDAY], 10)
        self.assertEqual(found[after(FRIDAY, 3)], 0, "the next Monday is outside the row")
        booked = self.week_need(forecast, [order_row("o", "Open", after(FRIDAY, -3))], [line_row("l", "o", quantity="50")], FRIDAY, window_end)
        self.assertEqual(booked[FRIDAY], 50, "a past-due order is needed on the as-of date, inside the first week")
        self.assertEqual(total(booked), 50, "the forecast of the days before the as-of date is not counted against the orders")
        nextweek = forecast + [forecast_row("g", "P1", MONDAY, 7, 70)]
        split = self.week_need(nextweek, [order_row("m", "Open", MONDAY)], [line_row("l", "m", quantity="20")], FRIDAY, window_end)
        self.assertEqual(split[FRIDAY], 10, "the order of the next Monday is in the next week, so Friday to Sunday keep their forecast")
        self.assertEqual(split[MONDAY], 20 + Fraction(50, 7))

    def test_each_week_works_alone(self):
        forecast = [forecast_row("f", "P1", MONDAY, 14, 140)]
        orders = [order_row("o", "Open", after(MONDAY, 9))]
        found = self.week_need(forecast, orders, [line_row("l", "o", quantity="200")], MONDAY, after(MONDAY, 13))
        self.assertEqual(total({day: units for day, units in found.items() if day < after(MONDAY, 7)}), 70)
        self.assertEqual(total({day: units for day, units in found.items() if day >= after(MONDAY, 7)}), 200)
        self.assertEqual(found[after(MONDAY, 9)], 200)

    def test_a_week_that_starts_on_sunday_would_not_split_where_monday_does(self):
        # Sunday 2026-12-20 ends one week and Monday 2026-12-21 starts the next: orders on Sunday and a forecast on Monday are in two weeks.
        sunday, monday = "2026-12-20", "2026-12-21"
        forecast = [forecast_row("f", "P1", monday, 1, 30)]
        found = self.week_need(forecast, [order_row("o", "Open", sunday)], [line_row("l", "o", quantity="50")], "2026-12-14", "2026-12-27")
        self.assertEqual((found[sunday], found[monday]), (50, 30))

    def test_a_week_cut_by_the_horizon_counts_only_its_days_inside_and_an_order_past_the_horizon_does_not_reduce_it(self):
        # The window ends on a Wednesday: the row's last four days and a later order of the same week are outside it. (QA)
        horizon = after(MONDAY, 2)
        forecast = [forecast_row("f", "P1", MONDAY, 7, 70)]
        alone = self.week_need(forecast, [], [], MONDAY, horizon)
        self.assertEqual(list(alone), need.days(MONDAY, horizon))
        self.assertEqual((total(alone), alone[horizon]), (30, 10))
        late = self.week_need(forecast, [order_row("o", "Open", after(MONDAY, 4))], [line_row("l", "o", quantity="100")], MONDAY, horizon)
        self.assertEqual(late, alone, "an order needed after the horizon is not in need and takes nothing from the forecast of the days inside")

    def test_a_basket_with_orders_and_no_forecast_needs_its_orders(self):
        found = self.week_need([], [order_row("o", "Open", after(MONDAY, 1))], [line_row("l", "o", quantity="6")])
        self.assertEqual(found[after(MONDAY, 1)], 6)
        self.assertEqual(total(found), 6)

    def test_every_day_of_the_window_is_in_every_basket(self):
        found = need.need(tables_of(forecast=[forecast_row("f", "P1", MONDAY, 1, 1)], orders=[order_row("o", "Open", "")], lines=[line_row("l", "o", "P2")]), MONDAY, HORIZON)
        for part in ("forecast", "orders", "baskets"):
            for spread in found[part].values():
                self.assertEqual(list(spread), found["days"], part)

    def test_every_day_of_the_window_is_in_every_part_even_with_no_basket_need(self):
        for tables in (tables_of(bom=[bom_row("a", "P1", "A", 2)]), tables_of(forecast=[forecast_row("f", "P1", MONDAY, 1, 1)], bom=[bom_row("a", "P1", "A", 2), bom_row("b", "P1", "B", 1, "1")])):
            found = need.need(tables, MONDAY, HORIZON)
            self.assertTrue(found["parts"])
            for part, spread in found["parts"].items():
                self.assertEqual(list(spread), found["days"], part)


class PartNeedTest(unittest.TestCase):
    def test_part_need_is_basket_need_times_the_quantity_and_an_alternate_row_adds_none(self):
        bom = [bom_row("a", "P1", "A", 2), bom_row("b", "P1", "B", 1), bom_row("c", "P1", "C", 5, "1")]
        tables = tables_of(orders=[order_row("o", "Open", MONDAY)], lines=[line_row("l", "o", quantity="3")], bom=bom)
        found = need.need(tables, MONDAY, HORIZON)["parts"]
        self.assertEqual((found["A"][MONDAY], found["B"][MONDAY], found["C"][MONDAY]), (6, 3, 0))
        self.assertEqual(total(found["C"]), 0)

    def test_a_part_of_two_baskets_adds_their_need_and_a_basket_with_no_need_adds_nothing(self):
        bom = [bom_row("a", "P1", "A", 2), bom_row("b", "P2", "A", 1), bom_row("c", "P3", "A", 9)]
        orders = [order_row("o", "Open", MONDAY)]
        tables = tables_of(orders=orders, lines=[line_row("l1", "o", "P1", quantity="3"), line_row("l2", "o", "P2", quantity="4")], bom=bom)
        self.assertEqual(need.need(tables, MONDAY, HORIZON)["parts"]["A"][MONDAY], 10)

    def test_part_need_adds_up_to_basket_need_times_the_bill_and_the_answer_is_the_same_twice(self):
        bom = [bom_row("a", "P1", "A", 2), bom_row("b", "P1", "B", 3)]
        tables = tables_of(forecast=[forecast_row("f", "P1", MONDAY, 3, 10)], orders=[order_row("o", "Open", after(MONDAY, 1))], lines=[line_row("l", "o", quantity="1")], bom=bom)
        first = need.need(tables, MONDAY, HORIZON)
        self.assertEqual(first, need.need(tables, MONDAY, HORIZON))
        self.assertEqual(sum((total(spread) for spread in first["parts"].values()), Fraction(0)), 5 * sum((total(spread) for spread in first["baskets"].values()), Fraction(0)))
        self.assertEqual(total(first["parts"]["A"]), 2 * total(first["baskets"]["P1"]))


class FiguresTest(unittest.TestCase):
    TABLES = tables_of(
        forecast=[forecast_row("f", "P1", MONDAY, 2, 1)],
        orders=[order_row("o", "Open", after(MONDAY, 3))],
        lines=[line_row("l", "o", "P2", quantity="2")],
        bom=[bom_row("b", "P1", "PART1", 1), bom_row("c", "P1", "PART2", 4, "1"), bom_row("d", "P2", "PART3", 3)],
    )
    CONTEXT = {"asOf": MONDAY, "horizon": HORIZON}

    def worked(self, names=("need.x",), context=CONTEXT):
        return figures_2a.worked(self.TABLES, context, {name: 0 for name in names})

    def test_the_figures_are_whole_units_rounded_half_up_and_named_by_the_lowercase_part(self):
        found = self.worked()
        self.assertEqual((found["need.forecast.baskets"], found["need.open-orders.baskets"]), (1, 2))
        self.assertEqual((found["need.part1.2026-12-14"], found["need.part1.2026-12-15"]), (1, 1), "half a unit is 1")
        self.assertEqual(found["need.part1.units"], 1, "the sum of 2 halves is rounded, not each half")
        self.assertEqual(found["need.part2.units"], 0, "a part of alternate rows only needs nothing")
        self.assertEqual((found["need.part3.%s" % after(MONDAY, 3)], found["need.part3.units"]), (6, 6))

    def test_the_total_of_a_part_is_rounded_once_not_per_day(self):
        tables = tables_of(forecast=[forecast_row("f", "P1", MONDAY, 3, 1)], bom=[bom_row("b", "P1", "PART1", 1)])
        found = figures_2a.worked(tables, {"asOf": MONDAY, "horizon": HORIZON}, {"need.x": 0})
        self.assertEqual(found["need.part1.units"], 1)
        self.assertEqual([found["need.part1.%s" % after(MONDAY, offset)] for offset in range(3)], [0, 0, 0])

    def test_nothing_is_worked_unless_the_file_names_a_need_figure(self):
        for names in ((), ("decision-order.as-of",)):
            self.assertEqual([name for name in self.worked(names) if name.startswith("need.")], [])
        self.assertEqual(figures_2a.worked(None, None, {"decision-order.as-of": MONDAY}), {"decision-order.as-of": MONDAY})

    def test_no_need_figure_is_worked_without_a_horizon_or_with_one_before_the_as_of_date(self):
        for context in ({"asOf": MONDAY}, {"asOf": MONDAY, "horizon": ""}, {"asOf": MONDAY, "horizon": after(MONDAY, -1)}, {"horizon": HORIZON}, None):
            with self.subTest(context=context):
                self.assertEqual(self.worked(context=context), {})

    def test_a_part_that_does_not_make_a_figure_name_raises(self):
        tables = tables_of(forecast=[forecast_row("f", "P1", MONDAY, 1, 1)], bom=[bom_row("b", "P1", "PART 1", 1)])
        with self.assertRaisesRegex(ValueError, "PART 1"):
            figures_2a.worked(tables, {"asOf": MONDAY, "horizon": HORIZON}, {"need.x": 0})


class SuppliedDatasetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tables = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())
        cls.horizon = manifest.load(dataset_cache.SUPPLIED)["horizon"]

    def found(self, folder=EXPECTED, as_of=DATES[0]):
        return expected.read(folder, "supplied", as_of, [figures_2a.OWNER])

    def worked(self, found, as_of):
        return {figures_2a.OWNER: figures_2a.worked(self.tables, {"asOf": as_of, "horizon": self.horizon}, found[0]["figures"])}

    def test_every_figure_of_each_file_equals_the_worked_one(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                found = self.found(as_of=as_of)
                result = expected.check(found, self.worked(found, as_of))
                self.assertIsNone(result["difference"])
                self.assertEqual(len(result["compared"]), len(found[0]["figures"]))
                self.assertTrue(any(name.startswith("need.") for name in found[0]["figures"]))

    def test_the_second_date_holds_the_forecast_and_the_open_orders(self):
        figures = self.found(as_of=DATES[1])[0]["figures"]
        self.assertLessEqual({"need.forecast.baskets", "need.open-orders.baskets"}, set(figures))

    def test_the_open_orders_are_the_same_on_both_dates_and_the_forecast_is_less_later(self):
        first, second = (self.found(as_of=as_of)[0]["figures"] for as_of in DATES)
        self.assertEqual(first["need.open-orders.baskets"], second["need.open-orders.baskets"])
        self.assertGreater(first["need.forecast.baskets"], second["need.forecast.baskets"])

    def test_the_dataset_holds_no_alternate_row_and_only_periods_of_7_30_or_90_days(self):
        rows = need.bill_of_materials(self.tables)
        self.assertTrue(rows)
        self.assertFalse(any(row["alternate"] for row in rows))
        self.assertLessEqual({row["days"] for row in need.demand_forecast(self.tables)}, {7, 30, 90})

    def test_counting_a_zero_shipment_line_as_shipped_would_change_the_open_orders(self):
        orders = sales.sales_orders(self.tables)
        lines = sales.sales_lines(self.tables)
        every_shipment_line = {row["OrderLineId"] for row in self.tables[sales.SHIPPED]}
        right = need.orders_by_day(orders, sales.unshipped_lines(orders, lines, sales.shipped_line_uids(self.tables)), DATES[0], self.horizon)
        wrong = need.orders_by_day(orders, sales.unshipped_lines(orders, lines, every_shipment_line), DATES[0], self.horizon)
        self.assertLess(sum(total(spread) for spread in wrong.values()), sum(total(spread) for spread in right.values()))

    def test_a_changed_value_in_a_copied_file_fails_naming_the_figure_and_the_file(self):
        folder = tempfile.mkdtemp(prefix="ocd-need-")
        try:
            copy = os.path.join(folder, "expected")
            shutil.copytree(EXPECTED, copy)
            path = os.path.join(copy, "supplied", DATES[0], figures_2a.OWNER + ".json")
            worked = self.found(as_of=DATES[0])[0]["figures"]["need.forecast.baskets"]
            with open(path, encoding="utf-8") as handle:
                text = handle.read()
            self.assertIn('"need.forecast.baskets": %d' % worked, text)
            with open(path, "w", encoding="utf-8", newline="\n") as handle:
                handle.write(text.replace('"need.forecast.baskets": %d' % worked, '"need.forecast.baskets": %d' % (worked + 1), 1))
            found = self.found(copy)
            difference = expected.check(found, self.worked(found, DATES[0]))["difference"]
            self.assertEqual(difference["figure"], "step-2a-engine/need.forecast.baskets")
            self.assertEqual(difference["file"], "expected/supplied/%s/step-2a-engine.json" % DATES[0])
            self.assertEqual((difference["expected"], difference["worked"]), (worked + 1, worked))
        finally:
            shutil.rmtree(folder)


if __name__ == "__main__":
    unittest.main()
