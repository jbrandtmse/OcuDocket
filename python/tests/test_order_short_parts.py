"""Tier 1: the order short parts decision (ocudocket.kinds.order_short_parts) over the supplied dataset through the CSV reader (the host
cache that `python3 -I ci/dataset.py fetch` fills), for both as-of dates and over small changes of those tables. Every stated figure
is read from expected/ (order-short-parts, step-1-engine, step-2a-engine and step-3-engine); the one figure that is not in a file, the
Monday full order the acceptance criterion gives within one dollar, is the constant MONDAY_FULL_ORDER."""
import json
import os
import re
import unittest
from datetime import date, timedelta
from decimal import Decimal
from fractions import Fraction
from unittest import mock

from ocudocket import items, plugins
from ocudocket.engine import deliveries, figures, figures_2a, figures_3, need, stock, supply
from ocudocket.kinds import move_suppliers, order_short_parts, shipping_rule, short_today, stop_buying
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache
from tests import test_move_suppliers_plan as move_plan

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
OWNER = order_short_parts.KIND
ENGINE = figures_3.OWNER
PLAN = figures_2a.OWNER
KIND = OWNER
UID = "order-short-parts__all"
DATA = {}
MONDAY_FULL_ORDER = Decimal("50128.47")


def tables():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def context(as_of):
    return {"dataset": DATASET, "asOf": as_of, "horizon": manifest.load(dataset_cache.SUPPLIED)["horizon"], "settings": {}}


def figures_of(as_of, owner):
    found = expected.read(EXPECTED, DATASET, as_of, [owner])
    assert len(found) == 1, "no %s file for %s" % (owner, as_of)
    return found[0]["figures"]


def named(as_of, name):
    """The figure of the kind's file: order-short-parts.<name>."""
    return figures_of(as_of, OWNER)["%s.%s" % (OWNER, name)]


def candidate(as_of, data=None):
    found = order_short_parts.detect(data or tables(), context(as_of), None)
    assert len(found) == 1
    return found[0]


def option(item, option_id):
    return [one for one in item["options"] if one["id"] == option_id][0]


def changed(table, change):
    """The tables with the rows of one table replaced by copies that change(row) has changed."""
    data = dict(tables())
    data[table] = [change(dict(row)) for row in tables()[table]]
    return data


def short_parts(as_of):
    """The parts the step 2a engine file says are short, as uids, sorted: the ones it gives a short figure."""
    names = [name for name in figures_of(as_of, PLAN) if name.startswith("supply.part") and name.endswith(".short") and name.count(".") == 2]
    return sorted(name.split(".")[1].upper() for name in names)


def facts_of(item, key):
    return [one for one in item["facts"] if one["key"] == key]


class FridayTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_the_scan_lists_the_kind_at_step_3_only_and_the_candidate_comes_through_it(self):
        self.assertIn({"group": "kinds", "id": OWNER, "step": "3"}, plugins.scan(["0", "1", "2a", "3"]))
        self.assertNotIn(OWNER, [one["id"] for one in plugins.scan(["0", "1", "2a"])])
        self.assertEqual((order_short_parts.STEP, order_short_parts.KIND), ("3", "order-short-parts"))
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        found = plugins.detect(listed, tables(), context(self.AS_OF), None)
        self.assertEqual([one["uid"] for one in found], [UID])
        self.assertEqual((found[0]["subject"], found[0]["kind"], found[0]["group"]), ("all", OWNER, "kinds"))
        self.assertLessEqual(len(found[0]["fields"]["detail"]), items.DETAIL_LENGTH)
        self.assertTrue(json.loads(found[0]["fields"]["detail"])["acts"])

    def test_every_figure_of_the_kind_equals_the_expected_file(self):
        own = figures_of(self.AS_OF, OWNER)
        worked = order_short_parts.figures(tables(), context(self.AS_OF))
        self.assertEqual(sorted(worked), sorted(own))
        found = [{"owner": OWNER, "file": "expected/%s/%s/%s.json" % (DATASET, self.AS_OF, OWNER), "figures": own}]
        self.assertIsNone(expected.check(found, {OWNER: worked})["difference"])

    def test_no_figure_name_of_the_kind_is_one_the_engine_files_own(self):
        own = set(figures_of(self.AS_OF, OWNER))
        for owner in (ENGINE, PLAN, figures.OWNER):
            self.assertEqual(own & set(figures_of(self.AS_OF, owner)), set(), owner)

    def test_the_short_parts_the_order_by_dates_and_the_deadline_are_the_engine_files(self):
        engine = figures_of(self.AS_OF, ENGINE)
        item = candidate(self.AS_OF)
        parts = short_parts(self.AS_OF)
        by_part = {}
        for fact in facts_of(item, KIND + ".fact.part"):
            by_part[fact["params"]["parts"]["key"].split(".")[1].upper()] = fact["params"]
        self.assertEqual(sorted(by_part), parts)
        dates = []
        for part, params in by_part.items():
            self.assertEqual(params["orderBy"]["date"], engine["order-by.%s.date" % part.lower()])
            self.assertEqual(params["workedFrom"]["date"], engine["order-by.%s.worked-from" % part.lower()])
            self.assertEqual(params["short"]["number"], figures_of(self.AS_OF, PLAN)["supply.%s.short" % part.lower()])
            dates.append(params["orderBy"]["date"])
        self.assertEqual(item["deadline"], min(dates))
        self.assertEqual(item["deadline"], named(self.AS_OF, "deadline"))

    def test_with_no_short_part_in_the_supply_there_is_no_candidate_and_no_figure(self):
        quiet = {"short": [], "parts": {}, "days": []}
        with mock.patch.object(supply, "supply", return_value=quiet):
            self.assertEqual(order_short_parts.detect(tables(), context(self.AS_OF), None), [])
            self.assertEqual(order_short_parts.figures(tables(), context(self.AS_OF)), {})

    def test_the_options_are_full_cautious_and_leave_as_is_with_the_costs_of_the_file(self):
        item = candidate(self.AS_OF)
        full, cautious, nothing = option(item, "full-order"), option(item, "cautious"), option(item, "order-nothing")
        self.assertEqual([one["id"] for one in item["options"]], ["full-order", "cautious", "order-nothing"])
        self.assertEqual([one["productNumber"] for one in item["options"]], [1, 2, 3])
        self.assertEqual(full["labels"], ["recommended"])
        self.assertEqual(cautious["labels"], ["cautious"])
        self.assertEqual(nothing["labels"], ["leave-as-is"])
        self.assertEqual(named(self.AS_OF, "recommended"), full["productNumber"])
        self.assertEqual(full["amount"], named(self.AS_OF, "full.cost"))
        self.assertEqual(full["params"], {"cost": items.money(named(self.AS_OF, "full.cost")), "units": items.count(named(self.AS_OF, "full.units"), KIND + ".unit")})
        self.assertEqual(cautious["amount"], named(self.AS_OF, "cautious.cost"))
        self.assertEqual(cautious["params"]["units"], items.count(named(self.AS_OF, "cautious.units"), KIND + ".unit"))
        self.assertEqual(cautious["params"]["through"], items.date(named(self.AS_OF, "cautious.through")))
        self.assertIsNone(nothing["amount"])
        self.assertEqual(nothing["params"]["notBuilt"], items.number(named(self.AS_OF, "not-built")))
        self.assertEqual(nothing["params"]["lost"], items.money(named(self.AS_OF, "money-at-risk")))
        self.assertEqual(item["params"], {"atRisk": items.money(named(self.AS_OF, "money-at-risk")), "fullCost": items.money(named(self.AS_OF, "full.cost"))})
        self.assertEqual(Decimal(named(self.AS_OF, "full.cost")), sum(Decimal(value) for name, value in figures_of(self.AS_OF, OWNER).items() if name.endswith(".full-cost")))
        self.assertEqual(Decimal(named(self.AS_OF, "cautious.cost")), sum(Decimal(value) for name, value in figures_of(self.AS_OF, OWNER).items() if name.endswith(".cautious-cost")))
        self.assertLess(Decimal(named(self.AS_OF, "full.cost")), Decimal(item["moneyAtRisk"]))

    def test_no_option_names_a_substitute_part(self):
        stored = items.fields(OWNER, "kinds", candidate(self.AS_OF))["detail"]
        for word in ("substitute", "alternate", "instead"):
            self.assertNotIn(word, stored)
        for one in candidate(self.AS_OF)["options"]:
            self.assertNotRegex(one["id"], "substitute|alternate")

    def test_the_rows_are_the_baskets_not_built_and_add_up_to_the_money_at_risk(self):
        item = candidate(self.AS_OF)
        rows = items.rows(OWNER, "kinds", item)
        self.assertEqual((rows["main"], len(rows["columns"])), (2, 3))
        total, lines = rows["rows"][0], rows["rows"][1:]
        self.assertEqual(total["kind"], "total")
        self.assertEqual(total["cells"][2], items.money(item["moneyAtRisk"]))
        self.assertEqual(item["moneyAtRisk"], named(self.AS_OF, "money-at-risk"))
        self.assertEqual(sum((Decimal(row["cells"][2]["money"]) for row in lines), Decimal(0)), Decimal(item["moneyAtRisk"]))
        self.assertEqual(total["cells"][1]["count"], sum(row["cells"][1]["count"] for row in lines))
        self.assertEqual(total["cells"][1]["count"], named(self.AS_OF, "not-built"))
        names = stop_buying._names(tables(), stop_buying.PRODUCT)
        baskets = sorted(name.split(".")[1].upper() for name in figures_of(self.AS_OF, OWNER) if name.endswith(".revenue"))
        self.assertEqual([row["cells"][0]["text"] for row in lines], [names[basket] for basket in baskets])
        for basket in baskets:
            row = lines[baskets.index(basket)]
            self.assertEqual(row["cells"][1]["count"], named(self.AS_OF, basket.lower() + ".not-built"))
            self.assertEqual(row["cells"][2]["money"], named(self.AS_OF, basket.lower() + ".revenue"))

    def test_the_week_table_holds_each_short_parts_need_deliveries_and_shortfall_by_week(self):
        item = candidate(self.AS_OF)
        parts = short_parts(self.AS_OF)
        checked = items.fields(OWNER, "kinds", item)
        weeks = json.loads(checked["detail"])["weeks"]
        self.assertEqual(len(weeks["columns"]), 3 * len(parts))
        groups = need.weeks(need.days(self.AS_OF, context(self.AS_OF)["horizon"]))
        self.assertEqual([one["week"] for one in weeks["weeks"]], [group[0] for group in groups])
        self.assertEqual(weeks["weeks"][0]["week"], self.AS_OF)
        plan = figures_of(self.AS_OF, PLAN)
        week_ends = 0
        for place, part in enumerate(parts):
            lower = part.lower()
            for offset, name in enumerate(order_short_parts.COLUMNS):
                self.assertEqual(
                    weeks["columns"][3 * place + offset],
                    {"fallback": "%s.col.%s" % (KIND, name), "key": "%s.%s.%s" % (KIND, lower, name)},
                )
            cells = [[week["cells"][3 * place + offset]["number"] for week in weeks["weeks"]] for offset in range(3)]
            self.assertEqual(cells[2][-1], plan["supply.%s.short" % lower])
            for short, group in zip(cells[2], groups):
                name = "supply.%s.%s.short" % (lower, group[-1])
                if name in plan:
                    week_ends += 1
                    self.assertEqual(short, plan[name], name)
        if any(re.fullmatch(r"supply\.part\d+\.\d{4}-\d{2}-\d{2}\.short", name) for name in plan):
            self.assertGreater(week_ends, 0)
            if "need.%s.units" % lower in plan:
                self.assertEqual(sum(cells[0]), plan["need.%s.units" % lower])
                self.assertEqual(sum(cells[1]), plan["supply.%s.on-the-way" % lower] + plan["supply.%s.on-order" % lower])

    def test_the_forecast_and_the_open_orders_and_the_supplier_are_the_engine_files(self):
        item = candidate(self.AS_OF)
        plan = figures_of(self.AS_OF, PLAN)
        need_fact = facts_of(item, KIND + ".fact.need")[0]
        self.assertEqual(need_fact["params"]["forecast"], items.count(plan["need.forecast.baskets"], KIND + ".basket"))
        self.assertEqual(need_fact["params"]["orders"], items.count(plan["need.open-orders.baskets"], KIND + ".basket"))
        self.assertEqual(need_fact["notes"], [KIND + ".note.forecast"])
        supplier = figures_of(self.AS_OF, ENGINE)["supplier-choice.supplier"].lower()
        share = figures_of(self.AS_OF, figures.OWNER)
        fact = facts_of(item, KIND + ".fact.supplier")[0]
        self.assertEqual(fact["params"]["supplier"], items.keyed("%s.%s.name" % (KIND, supplier)))
        self.assertEqual(fact["params"]["onTime"], items.number(share["on-time.%s.on-time" % supplier]))
        self.assertEqual(fact["params"]["delivered"], items.count(share["on-time.%s.delivered" % supplier], KIND + ".delivery"))
        self.assertEqual(fact["counts"], {"count": share["on-time.%s.on-time" % supplier], "total": share["on-time.%s.delivered" % supplier]})
        self.assertEqual(fact["notes"], [KIND + ".note.same-price"])

    def test_the_facts_come_in_order_part_too_soon_need_supplier(self):
        keys = [one["key"] for one in candidate(self.AS_OF)["facts"]]
        order = [KIND + ".fact.part", KIND + ".fact.too-soon", KIND + ".fact.no-price", KIND + ".fact.need", KIND + ".fact.supplier"]
        self.assertEqual(keys, sorted(keys, key=lambda key: order.index(key)))
        self.assertEqual(keys[-2:], order[3:])

    def test_the_too_soon_day_is_one_fact_with_its_note_and_no_deadline_or_option_of_its_own(self):
        item = candidate(self.AS_OF)
        engine = figures_of(self.AS_OF, ENGINE)
        plan = figures_of(self.AS_OF, PLAN)
        soon = facts_of(item, KIND + ".fact.too-soon")
        wanted = [name for name in engine if name.endswith(".too-soon")]
        self.assertEqual(len(soon), len(wanted))
        for name in wanted:
            part = name.split(".")[1]
            day = engine[name]
            fact = [one for one in soon if one["params"]["parts"]["key"].split(".")[1] == part][0]
            self.assertEqual(fact["params"]["parts"], items.keyed("%s.%s.many" % (KIND, part)))
            self.assertEqual(fact["params"]["day"], items.date(day))
            self.assertEqual(fact["params"]["days"], items.count(1, KIND + ".day"))
            self.assertEqual(fact["params"]["short"], items.number(plan["supply.%s.%s.short" % (part, day)]))
            self.assertEqual(fact["notes"], [KIND + ".note.cannot-order"])
            self.assertEqual(named(self.AS_OF, part + ".too-soon.short"), fact["params"]["short"]["number"])
            self.assertEqual(named(self.AS_OF, part + ".too-soon.days"), 1)
            self.assertEqual(named(self.AS_OF, part + ".too-soon.closed-by"), fact["params"]["closedBy"]["date"])
            self.assertGreater(date.fromisoformat(fact["params"]["closedBy"]["date"]), date.fromisoformat(day))
            self.assertLess(Decimal(plan["supply.%s.%s.short" % (part, fact["params"]["closedBy"]["date"])]), 1)

    def test_the_parts_baskets_and_supplier_are_their_own_kind_keys(self):
        item = candidate(self.AS_OF)
        for fact in facts_of(item, KIND + ".fact.part") + facts_of(item, KIND + ".fact.too-soon"):
            key = fact["params"]["parts"]["key"]
            self.assertRegex(key, r"^order-short-parts\.part[0-9]+\.many$")
        self.assertRegex(option(item, "order-nothing")["params"]["baskets"]["key"], r"^order-short-parts\.(prod[0-9]+\.(one|many)|basket\.many)$")

    def test_a_uid_that_is_no_key_segment_gets_the_fallback_keys_and_never_a_raw_uid(self):
        self.assertEqual(order_short_parts._part_words("PART_9", 2), KIND + ".unit.many")
        self.assertEqual(order_short_parts._part_words("PART9", 2), KIND + ".part9.many")
        self.assertEqual(order_short_parts._basket_words("PROD_9", True), KIND + ".basket.many")
        self.assertEqual(order_short_parts._basket_words("PROD_9", False), KIND + ".basket.one")
        self.assertEqual(order_short_parts._basket_words("PROD9", False), KIND + ".prod9.one")
        self.assertEqual(order_short_parts._supplier_name("SUP_9"), KIND + ".subject.fallback")
        self.assertEqual(order_short_parts._supplier_name("SUP-9"), KIND + ".sup-9.name")
        self.assertEqual(order_short_parts._heading("PART_9", "need"), KIND + ".col.need")
        real = order_short_parts._worked(tables(), context(self.AS_OF))
        names = {one["part"]: "PART_%d" % place for place, one in enumerate(real["parts"])}
        odd = dict(
            real,
            parts=[dict(one, part=names[one["part"]]) for one in real["parts"]],
            found=dict(real["found"], parts={names.get(part, part): each for part, each in real["found"]["parts"].items()}),
            supplier="SUP_9",
            baskets=[dict(one, basket="PROD_9") for one in real["baskets"]],
        )
        found = order_short_parts._candidate(odd, tables())
        for fact in found["facts"]:
            if "parts" in fact["params"]:
                self.assertEqual(fact["params"]["parts"], {"key": KIND + ".unit.many"})
        self.assertEqual(facts_of(found, KIND + ".fact.supplier")[0]["params"]["supplier"], {"key": KIND + ".subject.fallback"})
        self.assertEqual(option(found, "order-nothing")["params"]["baskets"], {"key": KIND + ".basket.many"})
        self.assertTrue(all(isinstance(column, str) and column.startswith(KIND + ".col.") for column in found["weeks"]["columns"]))
        stored = items.fields(OWNER, "kinds", found)["detail"]
        for raw in ("PART_", "PROD_9", "SUP_9", "part_", "prod_9", "sup_9"):
            self.assertNotIn(raw, stored)
        with mock.patch.object(order_short_parts, "_worked", return_value=odd):
            worked = order_short_parts.figures(tables(), context(self.AS_OF))
        self.assertEqual(
            sorted(worked),
            sorted(
                KIND + "." + name
                for name in (
                    "deadline",
                    "money-at-risk",
                    "recommended",
                    "full.cost",
                    "full.units",
                    "cautious.cost",
                    "cautious.units",
                    "cautious.through",
                    "not-built",
                    "full.at-risk-after",
                    "cautious.at-risk-after",
                    "cautious.remaining",
                )
            ),
        )

    def test_the_stored_detail_holds_keys_and_numbers_never_a_text(self):
        stored = items.fields(OWNER, "kinds", candidate(self.AS_OF))["detail"]
        self.assertNotIn('"text"', stored)


class MondayTest(FridayTest):
    AS_OF = DATES[1]

    def test_the_monday_figures_differ_from_the_friday_figures(self):
        self.assertNotEqual(named(DATES[0], "full.cost"), named(self.AS_OF, "full.cost"))
        self.assertNotEqual(named(DATES[0], "money-at-risk"), named(self.AS_OF, "money-at-risk"))

    def test_the_order_by_dates_are_the_monday_dates_and_there_is_no_too_soon_fact(self):
        item = candidate(self.AS_OF)
        self.assertEqual(facts_of(item, KIND + ".fact.too-soon"), [])
        self.assertEqual(sorted(name for name in figures_of(self.AS_OF, ENGINE) if name.endswith(".date")), ["order-by.part004.date", "order-by.part008.date"])
        self.assertEqual(sorted(one["params"]["orderBy"]["date"] for one in facts_of(item, KIND + ".fact.part")), sorted(figures_of(self.AS_OF, ENGINE)[name] for name in figures_of(self.AS_OF, ENGINE) if name.endswith(".date")))
        self.assertEqual(item["deadline"], min(figures_of(self.AS_OF, ENGINE)[name] for name in figures_of(self.AS_OF, ENGINE) if name.endswith(".date")))

    def test_the_full_order_is_within_one_dollar_of_the_figure_the_criterion_gives(self):
        self.assertLessEqual(abs(Decimal(named(self.AS_OF, "full.cost")) - MONDAY_FULL_ORDER), Decimal(1))
        self.assertEqual(candidate(self.AS_OF)["options"][0]["amount"], named(self.AS_OF, "full.cost"))
        self.assertEqual(named(self.AS_OF, "recommended"), 1)


class EdgeTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_every_part_covered_gives_no_candidate_and_no_figure(self):
        data = changed(need.FORECAST, lambda row: dict(row, Quantity="0"))
        self.assertEqual(order_short_parts.detect(data, context(self.AS_OF), None), [])
        self.assertEqual(order_short_parts.figures(data, context(self.AS_OF)), {})

    def test_no_delivered_shipment_gives_no_lead_time_and_no_candidate(self):
        data = changed("SC_Data.SupplyShipment", lambda row: dict(row, DeliveryDate=""))
        self.assertEqual(order_short_parts.detect(data, context(self.AS_OF), None), [])
        self.assertEqual(order_short_parts.figures(data, context(self.AS_OF)), {})

    def test_no_lead_time_alone_gives_no_candidate(self):
        with mock.patch.object(order_short_parts.ordering, "order_lead_time", return_value=None):
            self.assertEqual(order_short_parts.detect(tables(), context(self.AS_OF), None), [])
            self.assertEqual(order_short_parts.figures(tables(), context(self.AS_OF)), {})

    def test_no_supplier_alone_gives_no_candidate(self):
        with mock.patch.object(order_short_parts.ordering, "supplier_choice", return_value=None):
            self.assertEqual(order_short_parts.detect(tables(), context(self.AS_OF), None), [])
            self.assertEqual(order_short_parts.figures(tables(), context(self.AS_OF)), {})

    def test_parts_that_are_all_too_soon_for_any_order_give_no_candidate(self):
        real = order_short_parts.ordering.order_by_date

        def none_can_be_ordered(short_days, as_of, lead_days):
            return dict(real(short_days, as_of, lead_days), orderBy=None, workedFrom=None)

        with mock.patch.object(order_short_parts.ordering, "order_by_date", side_effect=none_can_be_ordered):
            self.assertEqual(order_short_parts.detect(tables(), context(self.AS_OF), None), [])
            self.assertEqual(order_short_parts.figures(tables(), context(self.AS_OF)), {})

    def test_a_part_with_no_unit_price_whose_every_short_day_is_too_soon_gets_no_no_price_fact(self):
        data = without(tables(), SANTAS)
        here = context(self.AS_OF)
        santas = supply.supply(data, self.AS_OF, here["horizon"], stop_buying._minimum(here))["parts"][SANTAS]["shortDays"]
        real = order_short_parts.ordering.order_by_date

        def santas_too_soon(short_days, as_of, lead_days):
            answer = real(short_days, as_of, lead_days)
            return dict(answer, orderBy=None, workedFrom=None, tooSoon=list(short_days)) if short_days == santas else answer

        with mock.patch.object(order_short_parts.ordering, "order_by_date", side_effect=santas_too_soon):
            item = candidate(self.AS_OF, data)
        self.assertEqual(facts_of(item, KIND + ".fact.no-price"), [])
        self.assertEqual([one["params"]["parts"]["key"] for one in facts_of(item, KIND + ".fact.part")], [KIND + "." + COOKIES.lower() + ".many"])
        self.assertTrue(facts_of(item, KIND + ".fact.too-soon"))

    def test_one_unit_uses_the_singular_words_of_the_part_and_other_counts_the_plural(self):
        self.assertEqual(order_short_parts._part_words("PART008", 1), KIND + ".part008.one")
        self.assertEqual(order_short_parts._part_words("PART008", 2), KIND + ".part008.many")
        self.assertEqual(order_short_parts._part_words("PART008", 0), KIND + ".part008.many")
        self.assertEqual(order_short_parts._part_words("PART_9", 1), KIND + ".unit.one")
        with mock.patch.object(order_short_parts, "_units", return_value=1):
            item = candidate(self.AS_OF)
        for fact in facts_of(item, KIND + ".fact.part") + facts_of(item, KIND + ".fact.too-soon"):
            self.assertTrue(fact["params"]["parts"]["key"].endswith(".one"), fact)

    def test_a_full_order_that_costs_at_least_the_money_at_risk_recommends_the_cautious_option(self):
        data = costly_data()
        item = candidate(self.AS_OF, data)
        self.assertEqual(option(item, "cautious")["labels"], ["recommended", "cautious"])
        self.assertEqual(option(item, "full-order")["labels"], [])
        self.assertGreaterEqual(Decimal(item["params"]["fullCost"]["money"]), Decimal(item["moneyAtRisk"]))
        self.assertEqual(order_short_parts.figures(data, context(self.AS_OF))[KIND + ".recommended"], 2)
        self.assertEqual(items.fields(OWNER, "kinds", item)["detail"].count('"recommended"'), 1)

    def test_the_recommendation_is_the_full_order_only_when_it_costs_less_than_the_money_at_risk(self):
        self.assertEqual(order_short_parts._recommended(99, 100, True), order_short_parts.FULL)
        self.assertEqual(order_short_parts._recommended(99, 100, False), order_short_parts.FULL)
        self.assertEqual(order_short_parts._recommended(100, 100, True), order_short_parts.CAUTIOUS)
        self.assertEqual(order_short_parts._recommended(101, 100, True), order_short_parts.CAUTIOUS)
        self.assertEqual(order_short_parts._recommended(100, 100, False), order_short_parts.NOTHING)
        self.assertEqual(order_short_parts._recommended(101, 100, False), order_short_parts.NOTHING)

    def test_a_run_still_short_on_the_last_too_soon_day_has_the_note_without_a_closing_day(self):
        real = order_short_parts.ordering.order_by_date

        def later(short_days, as_of, lead_days):
            found = real(short_days, as_of, lead_days)
            return dict(found, tooSoon=["2026-12-24"]) if found["tooSoon"] else found

        with mock.patch.object(order_short_parts.ordering, "order_by_date", side_effect=later):
            item = candidate(self.AS_OF)
            figs = order_short_parts.figures(tables(), context(self.AS_OF))
        fact = facts_of(item, KIND + ".fact.too-soon")[0]
        self.assertNotIn("closedBy", fact["params"])
        self.assertEqual(fact["notes"], [KIND + ".note.cannot-order-open"])
        self.assertEqual(fact["params"]["day"], items.date("2026-12-24"))
        self.assertNotIn(KIND + ".part008.too-soon.closed-by", figs)
        self.assertIn(KIND + ".part008.too-soon.short", figs)

    def test_each_run_of_consecutive_too_soon_days_is_one_fact(self):
        self.assertEqual(order_short_parts._runs([]), [])
        self.assertEqual(order_short_parts._runs(["2026-12-14", "2026-12-15", "2026-12-17"]), [["2026-12-14", "2026-12-15"], ["2026-12-17"]])

    def test_the_cautious_order_runs_through_the_end_of_the_as_of_month_or_the_horizon(self):
        self.assertEqual(order_short_parts._through("2026-12-11", "2027-01-31"), "2026-12-31")
        self.assertEqual(order_short_parts._through("2026-12-11", "2026-12-20"), "2026-12-20")
        self.assertEqual(order_short_parts._through("2026-02-03", "2027-01-31"), "2026-02-28")

    def test_the_week_need_cells_are_the_rounded_running_total_so_they_add_up(self):
        half = [need_value for need_value in (order_short_parts.Fraction(1, 2),) * 4]
        self.assertEqual(order_short_parts._cumulative(half), [1, 0, 1, 0])
        self.assertEqual(sum(order_short_parts._cumulative(half)), 2)

    def test_the_basket_a_shortfall_falls_on_is_the_one_with_the_least_revenue_per_unit_of_the_part(self):
        shortfall = order_short_parts.Fraction(figures_of(DATES[0], PLAN)["supply.part008.short"])
        held = [row for row in need.bill_of_materials(tables()) if row["part"] == "PART008" and row["basket"] == "PROD008"][0]
        built, prices = order_short_parts._baskets(tables(), {"PART008": shortfall})
        self.assertEqual(list(built), ["PROD008"])
        self.assertEqual(built["PROD008"], shortfall / order_short_parts.Fraction(held["quantity"]))
        self.assertEqual(order_short_parts._cents(built["PROD008"] * prices["PROD008"]), int(Decimal(named(DATES[0], "prod008.revenue")) * 100))
        built, _ = order_short_parts._baskets(tables(), {"PART008": order_short_parts.Fraction(0)})
        self.assertEqual(built, {})

    def test_a_basket_with_no_ordered_revenue_takes_no_shortfall_and_a_tie_goes_to_the_smaller_basket_uid(self):
        lines = [
            {"basket": "PRODB", "quantity": Decimal(2), "value": Decimal("20.00")},
            {"basket": "PRODA", "quantity": Decimal(1), "value": Decimal("10.00")},
            {"basket": "PRODC", "quantity": Decimal(5), "value": Decimal(0)},
        ]
        bill = [{"uid": basket, "basket": basket, "part": "PARTX", "quantity": Decimal(1), "alternate": False} for basket in ("PRODC", "PRODB", "PRODA")]
        with mock.patch.object(order_short_parts.sales, "sales_lines", return_value=lines), mock.patch.object(order_short_parts.need, "bill_of_materials", return_value=bill):
            built, prices = order_short_parts._baskets(tables(), {"PARTX": order_short_parts.Fraction(3)})
        self.assertEqual((built, prices), ({"PRODA": 3}, {"PRODA": 10}))

    def test_several_baskets_not_built_that_add_up_to_one_take_the_singular_word(self):
        one = {
            "recommended": order_short_parts.FULL,
            "risk": 100,
            "through": "2026-12-31",
            "full": {"cost": 50, "units": 2, "after": 0},
            "cautious": {"cost": 25, "units": 1, "after": 50, "remaining": 1, "offered": True, "coverFrom": None},
        }
        for units, word in (((1, 0), ".basket.one"), ((1, 1), ".basket.many")):
            baskets = [{"basket": "PROD001", "units": units[0]}, {"basket": "PROD002", "units": units[1]}]
            nothing = option({"options": order_short_parts._options(dict(one, baskets=baskets))}, order_short_parts.NOTHING)
            self.assertEqual(nothing["params"]["baskets"], items.keyed(KIND + word), units)

    def test_the_minimum_days_of_the_settings_reach_the_supply_the_orders_are_worked_from(self):
        horizon = context(self.AS_OF)["horizon"]
        found = supply.supply(tables(), self.AS_OF, horizon, 45)
        worked = order_short_parts._worked(tables(), dict(context(self.AS_OF), settings={stop_buying.SETTING: "45"}))
        self.assertEqual([part["part"] for part in worked["parts"]], sorted(found["short"]))
        for part in worked["parts"]:
            self.assertEqual(part["full"], figures_2a._units(found["parts"][part["part"]]["short"]), part["part"])
        self.assertNotEqual(worked["full"]["units"], named(self.AS_OF, "full.units"))

    def test_a_too_soon_day_before_every_order_by_date_does_not_set_the_deadline(self):
        real = order_short_parts.ordering.order_by_date

        def earlier(short_days, as_of, lead_days):
            found = real(short_days, as_of, lead_days)
            return dict(found, tooSoon=["2026-12-12"]) if found["tooSoon"] else found

        with mock.patch.object(order_short_parts.ordering, "order_by_date", side_effect=earlier):
            item = candidate(self.AS_OF)
        self.assertEqual(facts_of(item, KIND + ".fact.too-soon")[0]["params"]["day"], items.date("2026-12-12"))
        self.assertEqual(item["deadline"], named(self.AS_OF, "deadline"))
        self.assertLess("2026-12-12", item["deadline"])


HALF = Fraction(1, 2)
SETTINGS = {"minimum-days": "21"}


def listed():
    return [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]


def plan_of(as_of, option_id, data=None):
    """The plan of an option through the plug-in scan, as the Approve asks for it: checked by items.check_plan."""
    data = data or tables()
    found = plugins.detect(listed(), data, context(as_of), None)
    return plugins.plan(listed()[0], data, context(as_of), found[0], option_id)


def applied(data, operations):
    """The tables with the rows of the plan's creates added in the product's row shape: every mapped column of the table under its
    reader header, "" for a field the create does not write (a created line has no RequestShipDate), the uid as the ID. It is the
    helper of the move suppliers plan tests, so that the two files keep one copy."""
    return move_plan.applied(data, {"operations": operations})


def ordered_parts(as_of, key):
    """[(part uid, units)] the kind's file gives for full or cautious, for the parts with units above 0, in part order."""
    own = figures_of(as_of, OWNER)
    found = []
    for name in sorted(own):
        match = re.fullmatch(r"order-short-parts\.(part\d+)\.%s" % key, name)
        if match and own[name] > 0:
            found.append((match.group(1).upper(), own[name]))
    return found


COOKIES, SANTAS = (part for part, _ in ordered_parts(DATES[0], "full"))  # the two parts the kind orders, in part order


def without(data, part):
    """The tables of a part that has no lot and no purchase order line: its lots, its lines and the supply shipment lines of the part
    or of those lines taken out."""
    gone = {row["ID"] for row in data[stock.ORDER_LINES] if row["ProductId"] == part}
    left = dict(data)
    for name in (stock.INVENTORY, stock.ORDER_LINES):
        left[name] = [row for row in data[name] if row["ProductId"] != part]
    left[deliveries.LINES] = [row for row in data[deliveries.LINES] if row["ProductId"] != part and row["OrderLineId"] not in gone]
    return left


def at_a_second_price(data, part):
    """The tables with one more purchase order line of the part, at twice the price of its first line."""
    first = [row for row in data[stock.ORDER_LINES] if row["ProductId"] == part][0]
    more = dict(first, ID="zz-second-price", Value=str(Decimal(first["Value"]) * 2))
    return dict(data, **{stock.ORDER_LINES: data[stock.ORDER_LINES] + [more]})


def with_the_short_days(change):
    """A stand-in for supply.supply that gives each short part the days that change(part, days) returns, and the short of the last
    day as the part's short at the horizon."""
    real = supply.supply

    def supplied(*args):
        found = real(*args)
        parts = dict(found["parts"])
        for part in found["short"]:
            days = change(part, parts[part]["days"])
            parts[part] = dict(parts[part], days=days, short=days[max(days)]["short"])
        return dict(found, parts=parts)

    return supplied


class PlanTest(unittest.TestCase):
    AS_OF = DATES[0]

    def delivery_of(self, part):
        """The day before the worked-from day of the step 3 engine file."""
        worked_from = figures_of(self.AS_OF, ENGINE)["order-by.%s.worked-from" % part.lower()]
        return (date.fromisoformat(worked_from) - timedelta(days=1)).isoformat()

    def test_an_option_that_orders_creates_each_orders_purchase_order_and_then_its_line_in_part_order(self):
        supplier = figures_of(self.AS_OF, ENGINE)["supplier-choice.supplier"]
        for option_id, key in (("full-order", "full"), ("cautious", "cautious")):
            plan = plan_of(self.AS_OF, option_id)
            wanted = ordered_parts(self.AS_OF, key)
            with self.subTest(option_id):
                self.assertIsNone(plan["logRecord"])
                self.assertEqual(len(plan["operations"]), 2 * len(wanted))
                for place, (part, units) in enumerate(wanted):
                    cost = named(self.AS_OF, "%s.%s-cost" % (part.lower(), key))
                    delivery = self.delivery_of(part)
                    self.assertEqual(named(self.AS_OF, part.lower() + ".delivery"), delivery)
                    order_uid, line_uid = items.created_uid(UID, 2 * place + 1), items.created_uid(UID, 2 * place + 2)
                    self.assertEqual(
                        plan["operations"][2 * place],
                        {
                            "op": "create",
                            "object": "PurchaseOrder",
                            "uid": order_uid,
                            "values": {
                                "supplierId": supplier,
                                "orderStatus": "Open",
                                "orderPlacedDate": self.AS_OF + "T00:00:00Z",
                                "requestedDeliveryDate": delivery + "T00:00:00Z",
                                "orderValue": cost,
                            },
                        },
                    )
                    self.assertEqual(
                        plan["operations"][2 * place + 1],
                        {
                            "op": "create",
                            "object": "PurchaseOrderLine",
                            "uid": line_uid,
                            "values": {"purchaseOrderId": order_uid, "lineNumber": "10", "productId": part, "quantity": units, "value": cost, "status": "Active"},
                        },
                    )
                orders = [one for one in plan["operations"] if one["object"] == "PurchaseOrder"]
                self.assertEqual(sum(Decimal(one["values"]["orderValue"]) for one in orders), Decimal(named(self.AS_OF, key + ".cost")))

    def test_the_cautious_order_leaves_out_a_part_whose_cautious_quantity_is_0(self):
        plan = plan_of(self.AS_OF, "cautious")
        parts = {one["values"]["productId"] for one in plan["operations"] if one["object"] == "PurchaseOrderLine"}
        self.assertEqual(sorted(parts), [part for part, _ in ordered_parts(self.AS_OF, "cautious")])
        self.assertNotIn(COOKIES, parts)
        self.assertEqual(named(self.AS_OF, "part004.cautious"), 0)

    def test_order_nothing_plans_nothing_and_works_nothing(self):
        with mock.patch.object(order_short_parts, "_worked", side_effect=AssertionError("worked")):
            self.assertEqual(order_short_parts.plan(tables(), context(self.AS_OF), {"uid": UID}, "order-nothing"), {"operations": [], "logRecord": None})
        self.assertEqual(plan_of(self.AS_OF, "order-nothing"), {"operations": [], "logRecord": None})

    def test_an_unknown_option_raises_naming_it_and_a_decision_that_is_gone_raises_naming_the_decision(self):
        with self.assertRaises(ValueError) as caught:
            order_short_parts.plan(tables(), context(self.AS_OF), {"uid": UID}, "order-more")
        self.assertIn("order-more", str(caught.exception))
        quiet = {"short": [], "parts": {}, "days": []}
        with mock.patch.object(supply, "supply", return_value=quiet):
            for option_id in ("full-order", "cautious"):
                with self.assertRaises(ValueError) as caught:
                    order_short_parts.plan(tables(), context(self.AS_OF), {"uid": UID}, option_id)
                self.assertIn(UID, str(caught.exception))
            self.assertEqual(order_short_parts.plan(tables(), context(self.AS_OF), {"uid": UID}, "order-nothing")["operations"], [])

    def test_the_item_serves_the_effect_line_of_each_ordering_option_and_none_for_order_nothing(self):
        item = candidate(self.AS_OF)
        risk = items.money(named(self.AS_OF, "money-at-risk"))
        for option_id, key in (("full-order", "full"), ("cautious", "cautious")):
            self.assertEqual(
                option(item, option_id)["effect"],
                [{"key": KIND + ".effect.not-built", "before": risk, "after": items.money(named(self.AS_OF, key + ".at-risk-after"))}],
            )
        self.assertEqual(option(item, "order-nothing")["effect"], [])
        self.assertEqual(option(item, "cautious")["params"]["remaining"], items.count(named(self.AS_OF, "cautious.remaining"), KIND + ".unit"))
        self.assertNotIn("remaining", option(item, "full-order")["params"])
        self.assertEqual(named(self.AS_OF, "full.at-risk-after"), "0.00")

    def test_after_the_full_order_no_part_is_short_by_a_whole_unit_from_its_delivery_day_and_its_line_is_on_order(self):
        plan = plan_of(self.AS_OF, "full-order")
        after = applied(tables(), plan["operations"])
        found = supply.supply(after, self.AS_OF, context(self.AS_OF)["horizon"])
        engine = figures_of(self.AS_OF, ENGINE)
        on_order = {
            line["uid"]: line
            for line in deliveries.on_order(deliveries.purchase_orders(after), deliveries.purchase_order_lines(after), deliveries.supply_shipments(after))
        }
        for place, (part, units) in enumerate(ordered_parts(self.AS_OF, "full")):
            days = found["parts"][part]["days"]
            delivery = named(self.AS_OF, part.lower() + ".delivery")
            with self.subTest(part=part):
                self.assertEqual([day for day in days if day >= delivery and days[day]["short"] >= HALF], [])
                still = [day for day in days if days[day]["short"] >= HALF]
                self.assertEqual(still, [engine[name] for name in engine if name == "order-by.%s.too-soon" % part.lower()])
                line = on_order[items.created_uid(UID, 2 * place + 2)]
                self.assertEqual((line["part"], line["units"], line["requested"]), (part, Decimal(units), delivery))
        for part in found["short"]:
            for day, values in found["parts"][part]["days"].items():
                if values["short"] >= HALF:
                    self.assertEqual(figures_2a._units(values["short"]), named(self.AS_OF, "%s.too-soon.short" % part.lower()), part + " " + day)
        self.assertIsNone(order_short_parts._worked(after, context(self.AS_OF)))
        self.assertEqual(order_short_parts.detect(after, context(self.AS_OF), None), [])

    def test_after_the_cautious_order_no_part_is_short_through_the_month_end_and_the_rest_is_what_the_effect_states(self):
        plan = plan_of(self.AS_OF, "cautious")
        after = applied(tables(), plan["operations"])
        found = supply.supply(after, self.AS_OF, context(self.AS_OF)["horizon"])
        through = named(self.AS_OF, "cautious.through")
        for part, _ in ordered_parts(self.AS_OF, "cautious"):
            days = found["parts"][part]["days"]
            delivery = named(self.AS_OF, part.lower() + ".delivery")
            with self.subTest(part=part):
                self.assertEqual([day for day in days if delivery <= day <= through and days[day]["short"] >= HALF], [])
                self.assertTrue(any(days[day]["short"] >= HALF for day in days if day > through))
        worked = order_short_parts._worked(after, context(self.AS_OF))
        self.assertEqual(order_short_parts._dollars(worked["risk"]), named(self.AS_OF, "cautious.at-risk-after"))
        self.assertEqual(worked["full"]["units"], named(self.AS_OF, "cautious.remaining"))

    def test_the_created_lines_carry_each_parts_price_so_the_one_price_rule_and_the_lead_time_read_the_same(self):
        for option_id in ("full-order", "cautious"):
            plan = plan_of(self.AS_OF, option_id)
            after = applied(tables(), plan["operations"])
            prices = stock.unit_prices(tables())
            self.assertEqual(stock.unit_prices(after), prices)
            self.assertEqual(plugins.unpriced(after), [])
            for one in plan["operations"]:
                if one["object"] == "PurchaseOrderLine":
                    values = one["values"]
                    self.assertEqual(Fraction(Decimal(values["value"])), values["quantity"] * prices[values["productId"]])
            self.assertEqual(
                order_short_parts.ordering.order_lead_time(deliveries.supply_shipments(after), deliveries.placed_dates(after), deliveries.purchase_order_lines(after)),
                figures_of(self.AS_OF, ENGINE)["order-lead-time.days"],
            )

    def test_a_value_that_is_not_a_whole_number_of_cents_refuses_the_plan_naming_the_part(self):
        def dearer(row):
            return dict(row, Value=str(Decimal(row["Quantity"]) * Decimal("3.2555"))) if row["ProductId"] == "PART008" else row

        data = dict(tables(), **{stock.ORDER_LINES: [dearer(dict(row)) for row in tables()[stock.ORDER_LINES]]})
        with self.assertRaises(ValueError) as caught:
            order_short_parts.plan(data, context(self.AS_OF), {"uid": UID}, "full-order")
        self.assertIn("PART008", str(caught.exception))
        with self.assertRaises(plugins.PluginError) as caught:
            plan_of(self.AS_OF, "full-order", data)
        self.assertIn("PART008", str(caught.exception))

    def test_a_part_with_no_lot_and_no_line_is_not_ordered_adds_nothing_and_is_named_once(self):
        data = without(tables(), "PART008")
        self.assertEqual(plugins.unpriced(data), [])
        item = candidate(self.AS_OF, data)
        facts = facts_of(item, KIND + ".fact.no-price")
        self.assertEqual([one["params"] for one in facts], [{"parts": items.keyed(KIND + ".part008.many")}])
        self.assertEqual([one["params"]["parts"]["key"] for one in facts_of(item, KIND + ".fact.part")], [KIND + ".part004.many"])
        self.assertEqual(option(item, "full-order")["amount"], named(self.AS_OF, "part004.full-cost"))
        built, prices = order_short_parts._baskets(data, {COOKIES: Fraction(named(self.AS_OF, "part004.full"))})
        self.assertEqual(item["moneyAtRisk"], order_short_parts._dollars(sum(order_short_parts._cents(built[basket] * prices[basket]) for basket in built)))
        self.assertLess(Decimal(item["moneyAtRisk"]), Decimal(named(self.AS_OF, "money-at-risk")))
        self.assertEqual(len(item["weeks"]["columns"]), 6)
        own = order_short_parts.figures(data, context(self.AS_OF))
        self.assertNotIn(KIND + ".part008.full", own)
        self.assertEqual([one["uid"] for one in plan_of(self.AS_OF, "full-order", data)["operations"] if one["uid"].endswith("__1")], [UID + "__1"])
        self.assertEqual(len(plan_of(self.AS_OF, "full-order", data)["operations"]), 2)

    def test_a_part_set_aside_for_two_prices_is_named_the_other_part_is_ordered_and_every_other_kind_is_still_detected(self):
        here = dict(context(self.AS_OF), settings=SETTINGS)
        data = at_a_second_price(tables(), "PART008")
        self.assertEqual(plugins.unpriced(data), [{"part": "PART008", "reason": "two-prices"}])
        every = plugins.scan(["0", "1", "2a", "3"])
        before = [one["uid"] for one in plugins.detect(every, tables(), here, None)]
        found = plugins.detect(every, data, here, None)
        self.assertTrue(set(before) <= {one["uid"] for one in found})
        ours = [one for one in found if one["kind"] == OWNER][0]
        detail = json.loads(ours["fields"]["detail"])
        self.assertEqual([one["params"] for one in detail["facts"] if one["key"] == KIND + ".fact.no-price"], [{"parts": items.keyed(KIND + ".part008.many")}])
        self.assertEqual([one["params"]["parts"]["key"] for one in detail["facts"] if one["key"] == KIND + ".fact.part"], [KIND + ".part004.many"])
        plan = plugins.plan(listed()[0], data, here, ours, "full-order")
        self.assertEqual([one["values"]["productId"] for one in plan["operations"] if one["object"] == "PurchaseOrderLine"], [COOKIES])
        with self.assertRaises(ValueError):
            stock.unit_prices(data)

    def test_no_part_left_with_an_order_gives_no_candidate(self):
        data = without(without(tables(), SANTAS), COOKIES)
        self.assertEqual(order_short_parts.detect(data, context(self.AS_OF), None), [])
        self.assertEqual(order_short_parts.figures(data, context(self.AS_OF)), {})

    def test_the_full_quantity_is_the_peak_carried_shortfall_from_the_delivery_day_not_the_shortfall_at_the_horizon(self):
        through = order_short_parts._through(self.AS_OF, context(self.AS_OF)["horizon"])

        def recovered(part, days):
            return {day: dict(values, short=values["short"] if day <= through else Fraction(100)) for day, values in days.items()}

        stand_in = with_the_short_days(recovered)
        with mock.patch.object(supply, "supply", side_effect=stand_in):
            worked = order_short_parts._worked(tables(), context(self.AS_OF))
            item = candidate(self.AS_OF)
        carried = {part: each["days"] for part, each in stand_in(tables(), self.AS_OF, context(self.AS_OF)["horizon"])["parts"].items()}
        for part in worked["parts"]:
            peak = max(values["short"] for day, values in carried[part["part"]].items() if day >= part["delivery"])
            with self.subTest(part=part["part"]):
                self.assertEqual(part["full"], figures_2a._units(peak))
                self.assertEqual(part["horizon"], 100)
        santas = [one for one in worked["parts"] if one["part"] == "PART008"][0]
        self.assertGreater(santas["full"], santas["horizon"])
        fact = [one for one in facts_of(item, KIND + ".fact.part") if one["params"]["parts"]["key"].endswith("part008.many")][0]
        self.assertEqual(fact["params"]["short"], items.number(100))
        self.assertEqual(option(item, "full-order")["params"]["units"], items.count(sum(one["full"] for one in worked["parts"]), KIND + ".unit"))

    def test_the_cautious_quantity_is_the_peak_through_the_month_end_and_0_when_the_delivery_day_is_after_it(self):
        worked = order_short_parts._worked(tables(), context(self.AS_OF))
        through = worked["through"]
        for part in worked["parts"]:
            with self.subTest(part=part["part"]):
                if part["delivery"] > through:
                    self.assertEqual((part["cautious"], part["cautious_cost"]), (0, 0))
                else:
                    days = worked["found"]["parts"][part["part"]]["days"]
                    peak = max(values["short"] for day, values in days.items() if part["delivery"] <= day <= through)
                    self.assertEqual(part["cautious"], figures_2a._units(peak))
                self.assertLessEqual(part["cautious"], part["full"])

    def test_a_part_whose_full_quantity_rounds_to_0_is_not_ordered_and_sets_no_deadline(self):
        def rounds_to_nothing(part, days):
            if part != "PART008":
                return days
            return {day: dict(values, short=Fraction(1, 4) if day >= "2026-12-21" else values["short"]) for day, values in days.items()}

        with mock.patch.object(supply, "supply", side_effect=with_the_short_days(rounds_to_nothing)):
            item = candidate(self.AS_OF)
            own = order_short_parts.figures(tables(), context(self.AS_OF))
            worked = order_short_parts._worked(tables(), context(self.AS_OF))
        self.assertEqual([one["params"]["parts"]["key"] for one in facts_of(item, KIND + ".fact.part")], [KIND + ".part004.many"])
        self.assertEqual(item["deadline"], figures_of(self.AS_OF, ENGINE)["order-by.part004.date"])
        self.assertNotIn(KIND + ".part008.full", own)
        self.assertFalse([one for one in worked["parts"] if one["part"] == "PART008"][0]["ordered"])
        self.assertEqual(len(candidate_plan_rows(self.AS_OF, rounds_to_nothing)), 2)
        with mock.patch.object(supply, "supply", side_effect=with_the_short_days(lambda part, days: {day: dict(values, short=Fraction(1, 4)) for day, values in days.items()})):
            self.assertEqual(order_short_parts.detect(tables(), context(self.AS_OF), None), [])

    def test_after_the_full_order_every_other_decision_keeps_its_figures(self):
        """The created rows carry the reader's full column set, so the other decisions read them as the product serves them. Stop
        buying, the shipping rule and short today keep every figure. Move suppliers keeps every figure but one: its lateness check
        then finds a newly short part (the state its recommended move resolves, which the move suppliers plan tests pin)."""
        before = tables()
        after = applied(before, plan_of(self.AS_OF, "full-order")["operations"])
        self.assertNotEqual(after[stock.ORDER_LINES], before[stock.ORDER_LINES])
        here = dict(context(self.AS_OF), settings={stop_buying.SETTING: str(stock.DEFAULT_MINIMUM_DAYS)})
        for kind in (stop_buying, shipping_rule, short_today):
            with self.subTest(kind.__name__):
                self.assertTrue(kind.figures(before, here))
                self.assertEqual(kind.figures(after, here), kind.figures(before, here))
        name = move_suppliers.KIND + ".lateness.new-short"
        was, now = move_suppliers.figures(before, here), move_suppliers.figures(after, here)
        self.assertEqual(was[name], figures_of(self.AS_OF, move_suppliers.KIND)[name])
        self.assertGreater(now[name], was[name])
        self.assertEqual({key: value for key, value in now.items() if key != name}, {key: value for key, value in was.items() if key != name})


def candidate_plan_rows(as_of, change):
    """The operations of the full order worked from the days that change gives."""
    with mock.patch.object(supply, "supply", side_effect=with_the_short_days(change)):
        return order_short_parts.plan(tables(), context(as_of), {"uid": UID}, "full-order")["operations"]


class MondayPlanTest(PlanTest):
    AS_OF = DATES[1]

    def test_the_part_left_a_fraction_of_a_unit_short_by_the_full_order_is_not_short_and_gives_no_candidate(self):
        plan = plan_of(self.AS_OF, "full-order")
        after = applied(tables(), plan["operations"])
        found = supply.supply(after, self.AS_OF, context(self.AS_OF)["horizon"])
        remainders = [values["short"] for days in (each["days"] for each in found["parts"].values()) for values in days.values() if 0 < values["short"] < HALF]
        self.assertTrue(remainders)
        self.assertIn("PART008", found["short"])
        self.assertIsNone(order_short_parts._worked(after, context(self.AS_OF)))
        self.assertEqual(order_short_parts.detect(after, context(self.AS_OF), None), [])


LATE_DAYS = ["2026-12-%02d" % day for day in range(18, 32)]
THROUGH = "2026-12-31"


def costly_data():
    """The tables with every purchase order line's value ten times higher: a full order that costs more than the money at risk."""
    return changed("SC_Data.PurchaseOrderLine", lambda row: dict(row, Value=str(Decimal(row["Value"]) * 10)))


def cover_from(as_of, data=None):
    """The earliest worked-from day the engine gives the short parts with one unit price (the parts the kind can order) of an as-of
    date, read through ordering.order_by_date."""
    data = data or tables()
    found = supply.supply(data, as_of, context(as_of)["horizon"], stop_buying._minimum(context(as_of)))
    lead = order_short_parts.ordering.order_lead_time(deliveries.supply_shipments(data), deliveries.placed_dates(data), deliveries.purchase_order_lines(data))
    prices = stock.unit_prices(data)
    days = [
        order_short_parts.ordering.order_by_date(each["shortDays"], as_of, lead)["workedFrom"]
        for part, each in found["parts"].items()
        if each["short"] > 0 and prices.get(part) is not None
    ]
    return min(day for day in days if day is not None)


class LateDecemberTest(unittest.TestCase):
    """DW-624: the cautious option that would order nothing is left out, and nothing settles the decision by pressing it."""

    def test_every_day_from_december_18_to_31_offers_the_full_order_and_order_nothing_with_the_note(self):
        for as_of in LATE_DAYS:
            item = candidate(as_of)
            with self.subTest(as_of):
                self.assertEqual([one["id"] for one in item["options"]], ["full-order", "order-nothing"])
                self.assertEqual([one["productNumber"] for one in item["options"]], [1, 3])
                full, nothing = item["options"]
                self.assertEqual(full["labels"], ["recommended"])
                self.assertEqual(nothing["labels"], ["cautious", "leave-as-is"])
                self.assertEqual(nothing["notes"], [KIND + ".note.no-cautious"])
                self.assertEqual(nothing["params"]["through"], items.date(THROUGH))
                self.assertEqual(nothing["params"]["coverFrom"], items.date(cover_from(as_of)))
                self.assertGreater(nothing["params"]["coverFrom"]["date"], THROUGH)
                self.assertNotIn("notes", full)
                self.assertEqual(sum(1 for one in item["options"] if "recommended" in one["labels"]), 1)
                self.assertEqual(items.fields(OWNER, "kinds", item)["detail"].count('"recommended"'), 1)

    def test_the_note_names_the_engines_first_coverable_short_day_of_the_18th_19th_and_21st(self):
        for as_of, day in (("2026-12-18", "2027-01-01"), ("2026-12-19", "2027-01-03"), ("2026-12-21", "2027-01-04")):
            with self.subTest(as_of):
                self.assertEqual(option(candidate(as_of), "order-nothing")["params"]["coverFrom"], items.date(day))

    def test_the_figures_name_no_cautious_figure_and_recommend_the_full_order(self):
        for as_of in LATE_DAYS:
            worked = order_short_parts.figures(tables(), context(as_of))
            with self.subTest(as_of):
                self.assertEqual(worked[KIND + ".recommended"], 1)
                self.assertEqual([name for name in worked if "cautious" in name], [])
                self.assertIn(KIND + ".full.units", worked)

    def test_the_kind_plan_refuses_the_cautious_option_naming_it_and_the_date(self):
        data = tables()
        item = candidate("2026-12-21")
        with self.assertRaises(ValueError) as caught:
            order_short_parts.plan(data, context("2026-12-21"), dict(item, uid=UID), "cautious")
        self.assertIn("cautious", str(caught.exception))
        self.assertIn("2026-12-21", str(caught.exception))
        self.assertTrue(order_short_parts.plan(data, context("2026-12-21"), dict(item, uid=UID), "full-order")["operations"])

    def test_the_plug_in_plan_refuses_the_cautious_option_before_the_kind_plan_runs(self):
        found = plugins.detect(listed(), tables(), context("2026-12-21"), None)
        with mock.patch.object(order_short_parts, "plan") as kind_plan:
            with self.assertRaises(plugins.PluginError) as caught:
                plugins.plan(listed()[0], tables(), context("2026-12-21"), found[0], "cautious")
        kind_plan.assert_not_called()
        self.assertIn("cautious", str(caught.exception))
        self.assertEqual(plugins.plan(listed()[0], tables(), context("2026-12-21"), found[0], "order-nothing")["operations"], [])

    def test_a_cautious_option_that_orders_the_same_units_as_the_full_order_is_left_out_with_no_note(self):
        horizon = context("2026-12-11")["horizon"]
        with mock.patch.object(order_short_parts, "_through", return_value=horizon):
            item = candidate("2026-12-11")
            figs = order_short_parts.figures(tables(), context("2026-12-11"))
        self.assertEqual([one["id"] for one in item["options"]], ["full-order", "order-nothing"])
        nothing = option(item, "order-nothing")
        self.assertEqual(nothing["labels"], ["cautious", "leave-as-is"])
        self.assertNotIn("notes", nothing)
        self.assertNotIn("coverFrom", nothing["params"])
        self.assertEqual([name for name in figs if "cautious" in name], [])

    def test_a_cautious_option_that_rounds_to_no_unit_while_a_short_day_in_the_month_can_be_covered_is_left_out_with_no_note(self):
        real = order_short_parts._peak
        horizon = context("2026-12-11")["horizon"]

        def small(each, first, last):
            return real(each, first, last) if last == horizon else Fraction(1, 4)

        with mock.patch.object(order_short_parts, "_peak", side_effect=small):
            item = candidate("2026-12-11")
        self.assertEqual([one["id"] for one in item["options"]], ["full-order", "order-nothing"])
        nothing = option(item, "order-nothing")
        self.assertEqual(nothing["labels"], ["cautious", "leave-as-is"])
        self.assertNotIn("notes", nothing)

    def test_a_full_order_that_costs_at_least_the_money_at_risk_makes_order_nothing_the_one_recommended_option(self):
        data = costly_data()
        item = candidate("2026-12-21", data)
        self.assertEqual([one["id"] for one in item["options"]], ["full-order", "order-nothing"])
        self.assertEqual(option(item, "full-order")["labels"], [])
        nothing = option(item, "order-nothing")
        self.assertEqual(nothing["labels"], ["recommended", "cautious", "leave-as-is"])
        self.assertEqual(nothing["notes"], [KIND + ".note.no-cautious"])
        self.assertGreaterEqual(Decimal(item["params"]["fullCost"]["money"]), Decimal(item["moneyAtRisk"]))
        self.assertEqual(order_short_parts.figures(data, context("2026-12-21"))[KIND + ".recommended"], 3)
        self.assertEqual(items.fields(OWNER, "kinds", item)["detail"].count('"recommended"'), 1)

    def test_the_cover_from_day_is_given_only_when_every_ordered_part_is_worked_from_after_the_month_end(self):
        late = {"ordered": True, "workedFrom": "2027-01-04"}
        later = {"ordered": True, "workedFrom": "2027-01-02"}
        inside = {"ordered": True, "workedFrom": "2026-12-30"}
        unordered = {"ordered": False, "workedFrom": "2026-12-01"}
        self.assertEqual(order_short_parts._cover_from([late, later, unordered], THROUGH), "2027-01-02")
        self.assertIsNone(order_short_parts._cover_from([late, inside], THROUGH))
        self.assertIsNone(order_short_parts._cover_from([late, {"ordered": True, "workedFrom": THROUGH}], THROUGH))
        self.assertIsNone(order_short_parts._cover_from([unordered], THROUGH))

    def test_the_days_before_the_late_days_still_offer_the_cautious_option(self):
        for as_of in ("2026-12-15", "2026-12-16", "2026-12-17"):
            item = candidate(as_of)
            with self.subTest(as_of):
                self.assertEqual([one["id"] for one in item["options"]], ["full-order", "cautious", "order-nothing"])
                self.assertTrue(all("notes" not in one for one in item["options"]))

    def test_friday_and_monday_keep_three_options_and_no_option_note(self):
        for as_of in DATES:
            item = candidate(as_of)
            with self.subTest(as_of):
                self.assertEqual([one["id"] for one in item["options"]], ["full-order", "cautious", "order-nothing"])
                self.assertEqual([one["productNumber"] for one in item["options"]], [1, 2, 3])
                self.assertEqual([one["labels"] for one in item["options"]], [["recommended"], ["cautious"], ["leave-as-is"]])
                self.assertTrue(all("notes" not in one for one in item["options"]))
                self.assertEqual(option(item, "order-nothing")["params"].keys(), {"notBuilt", "baskets", "lost"})


class OrderOfTheListTest(unittest.TestCase):
    def test_the_kind_is_a_decision_of_the_deadline_and_money_at_risk_the_engine_file_states(self):
        plan = figures_of(DATES[0], PLAN)
        item = candidate(DATES[0])
        self.assertEqual(item["deadline"], plan["decision-order.order-short-parts.deadline"])
        self.assertEqual(item["moneyAtRisk"], plan["decision-order.order-short-parts.money-at-risk"])
        self.assertNotIn("decision-order.order-short-parts.deadline", figures_of(DATES[1], PLAN))


if __name__ == "__main__":
    unittest.main()
