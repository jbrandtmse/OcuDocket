"""Tier 1: the shipping rule decision (ocudocket.kinds.shipping_rule) over the supplied dataset through the CSV reader (the host cache
that `python3 -I ci/dataset.py fetch` fills), for both as-of dates. Every stated figure is read from expected/ (step-1-engine,
step-2a-engine and shipping-rule); no expected figure is copied into this file. The money and units of the options are compared
through expected.check, so the engine's ROUNDED names (whole units and dollars) match within 1, as the install compares them."""
import copy
import json
import os
import unittest
from datetime import date, timedelta
from decimal import Decimal

from ocudocket import items, plugins
from ocudocket.engine import deadlines, figures_2a, stock
from ocudocket.kinds import shipping_rule
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
STEP_ONE = expected.engine_owner("1")
STEP_2A = figures_2a.OWNER
OWNER = shipping_rule.KIND
LOWER = (14, 7, 0)
DATA = {}


def tables():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def context(as_of, minimum="21"):
    return {"dataset": DATASET, "asOf": as_of, "horizon": manifest.load(dataset_cache.SUPPLIED)["horizon"], "settings": {"minimum-days": minimum}}


def figures_of(as_of, owner):
    found = expected.read(EXPECTED, DATASET, as_of, [owner])
    assert len(found) == 1, "no %s file for %s" % (owner, as_of)
    return found[0]["figures"]


def candidate(as_of, minimum="21"):
    found = shipping_rule.detect(tables(), context(as_of, minimum), None)
    assert len(found) == 1
    return found[0]


def option(item, option_id):
    return [one for one in item["options"] if one["id"] == option_id][0]


def fact(item, key):
    return [one for one in item["facts"] if one["key"] == shipping_rule.KIND + ".fact." + key][0]


def checked(owner, figures, worked):
    """The result of expected.check over the named figures of an owner: no difference."""
    found = [{"owner": owner, "file": "expected/%s/%s.json" % (DATASET, owner), "figures": figures}]
    return expected.check(found, {owner: worked})["difference"]


class ShippingRuleBase(unittest.TestCase):
    def listed(self):
        return [one for one in plugins.scan(["0", "1", "2a"]) if one["id"] == shipping_rule.KIND]


class FridayTest(ShippingRuleBase):
    AS_OF = DATES[0]

    def test_one_candidate_with_the_subject_all_and_the_uid_of_the_kind(self):
        found = plugins.detect(self.listed(), tables(), context(self.AS_OF), None)
        self.assertEqual([one["uid"] for one in found], ["shipping-rule__all"])
        self.assertEqual(found[0]["subject"], "all")
        self.assertEqual(found[0]["kind"], shipping_rule.KIND)
        self.assertEqual(found[0]["group"], "kinds")
        detail = json.loads(found[0]["fields"]["detail"])
        self.assertTrue(detail["acts"])
        self.assertLessEqual(len(found[0]["fields"]["detail"]), items.DETAIL_LENGTH)
        self.assertTrue(hasattr(shipping_rule, "plan"))

    def test_the_facts_hold_the_counts_of_the_step_1_figures(self):
        item = candidate(self.AS_OF)
        figures = figures_of(self.AS_OF, STEP_ONE)
        expiring = fact(item, "expiring")
        self.assertEqual(expiring["params"]["lots"], items.count(figures["stock.expiring.21.lots"], shipping_rule.LOT))
        self.assertEqual(expiring["params"]["units"], items.count(figures["stock.expiring.21.units"], shipping_rule.UNIT))
        self.assertEqual(expiring["params"]["minimumDays"], items.count(stock.DEFAULT_MINIMUM_DAYS, shipping_rule.DAY))
        self.assertEqual(expiring["counts"], {"count": figures["stock.expiring.21.units"], "total": figures["stock.on-hand.units"]})
        self.assertTrue(expected.same(figures["stock.expiring.21.share"], str(stock.share(expiring["counts"]["count"], expiring["counts"]["total"]))))
        self.assertEqual(expiring["notes"], ["shipping-rule.note.expired-apart"])

    def test_the_with_expired_fact_counts_the_expired_units_too(self):
        item = candidate(self.AS_OF)
        figures = figures_of(self.AS_OF, STEP_ONE)
        both = fact(item, "with-expired")
        wanted = figures["stock.expired.units"] + figures["stock.expiring.21.units"]
        self.assertEqual(both["counts"], {"count": wanted, "total": figures["stock.on-hand.units"]})
        self.assertEqual(both["params"]["expired"], items.count(figures["stock.expired.units"], shipping_rule.UNIT))
        self.assertEqual(both["params"]["total"], items.count(wanted, shipping_rule.UNIT))
        self.assertTrue(expected.same(figures["stock.expiring.21.share-with-expired"], str(stock.share(wanted, figures["stock.on-hand.units"]))))

    def test_the_deadline_is_the_figure_of_the_kinds_file(self):
        item = candidate(self.AS_OF)
        self.assertEqual(item["deadline"], figures_of(self.AS_OF, OWNER)["shipping-rule.deadline"])

    def test_the_money_at_risk_and_the_option_amounts_and_units_match_step_2a_within_the_rounded_names(self):
        item = candidate(self.AS_OF)
        figures = figures_of(self.AS_OF, STEP_2A)
        names = {}
        worked = {}
        for lower in LOWER:
            for part in ("value", "units"):
                name = "supply.saves.%d.%s" % (lower, part)
                names[name] = figures[name]
            one = option(item, "relax-%d" % lower)
            worked["supply.saves.%d.value" % lower] = one["amount"]
            worked["supply.saves.%d.units" % lower] = one["params"]["units"]["count"]
        names["supply.expires-unused.0.value"] = figures["supply.expires-unused.0.value"]
        worked["supply.expires-unused.0.value"] = option(item, "relax-0")["params"]["rest"]["money"]
        self.assertIsNone(checked(STEP_2A, names, worked))
        self.assertEqual(item["moneyAtRisk"], option(item, "relax-0")["amount"])
        self.assertIsNone(checked(STEP_2A, {"supply.saves.0.value": figures["supply.saves.0.value"]}, {"supply.saves.0.value": item["moneyAtRisk"]}))
        self.assertEqual(option(item, "relax-0")["params"]["asOf"], items.date(self.AS_OF))

    def test_the_shelf_life_left_is_the_step_2a_figure_of_each_option(self):
        item = candidate(self.AS_OF)
        figures = figures_of(self.AS_OF, STEP_2A)
        for each in figures_2a.MINIMUM_DAYS:
            name = "supply.shelf-life-left.%d" % each
            lower = option(item, ("keep-%d" if each == stock.DEFAULT_MINIMUM_DAYS else "relax-%d") % each)
            if each == 0:
                self.assertEqual(figures[name], 0)
                self.assertNotIn("left", lower["params"])
                self.assertIn("shipping-rule.note.saves-none-left", lower["notes"])
                continue
            self.assertEqual(lower["params"]["left"], items.count(figures[name], shipping_rule.DAY), name)
        longest = fact(item, "shelf-life")["params"]
        self.assertEqual(longest["longest"], items.count(figures["supply.store-delivery.longest-days"], shipping_rule.DAY))
        self.assertEqual(longest["left14"], items.count(figures["supply.shelf-life-left.14"], shipping_rule.DAY))
        self.assertEqual(longest["left7"], items.number(figures["supply.shelf-life-left.7"]))
        self.assertEqual((longest["m14"]["count"], longest["m7"]["count"]), (14, 7))

    def test_the_options_keep_their_order_labels_numbers_and_effect(self):
        item = candidate(self.AS_OF)
        self.assertEqual([one["id"] for one in item["options"]], ["keep-21", "relax-14", "relax-7", "relax-0"])
        self.assertEqual([one["productNumber"] for one in item["options"]], [1, 2, 3, 4])
        self.assertEqual(item["options"][0]["labels"], ["recommended", "cautious", "leave-as-is"])
        self.assertIsNone(item["options"][0]["amount"])
        for lower in LOWER:
            one = option(item, "relax-%d" % lower)
            self.assertEqual(one["labels"], [])
            self.assertEqual(one["effect"], [{"key": "shipping-rule.effect.minimum-days", "before": items.count(21, shipping_rule.DAY), "after": items.count(lower, shipping_rule.DAY)}])
            self.assertEqual(one["params"]["minimumDays"], items.count(lower, shipping_rule.DAY))
        self.assertIn("shipping-rule.note.saves-none-left", option(item, "relax-0")["notes"])
        self.assertIn("shipping-rule.note.rest", option(item, "relax-0")["notes"])
        self.assertNotIn("shipping-rule.note.rest", option(item, "relax-7")["notes"])
        self.assertIn("shipping-rule.note.saves", option(item, "relax-14")["notes"])

    def test_the_item_is_accepted_by_the_interface_and_every_key_is_the_kinds(self):
        item = candidate(self.AS_OF)
        stored = items.fields(shipping_rule.KIND, "kinds", item)
        self.assertLessEqual(len(stored["detail"]), items.DETAIL_LENGTH)
        self.assertEqual(json.loads(stored["detail"])["options"][1]["id"], "relax-14")
        self.assertEqual(items.rows(shipping_rule.KIND, "kinds", item)["main"], 1)


class MondayTest(FridayTest):
    AS_OF = DATES[1]

    def test_the_shelf_life_left_is_the_step_2a_figure_of_each_option(self):
        item = candidate(self.AS_OF)
        figures = figures_of(self.AS_OF, STEP_2A)
        self.assertNotIn("supply.shelf-life-left.14", figures)
        self.assertEqual(option(item, "relax-14")["params"]["left"], option(candidate(DATES[0]), "relax-14")["params"]["left"])

    def test_the_monday_saves_of_relax_14_are_the_step_2a_figures(self):
        item = candidate(self.AS_OF)
        figures = figures_of(self.AS_OF, STEP_2A)
        one = option(item, "relax-14")
        self.assertEqual(one["params"]["units"]["count"], figures["supply.saves.14.units"])
        self.assertIsNone(checked(STEP_2A, {"supply.saves.14.value": figures["supply.saves.14.value"]}, {"supply.saves.14.value": one["amount"]}))


class RoundedTest(unittest.TestCase):
    NAMES = ("supply.saves.14.value", "supply.saves.7.value", "supply.saves.0.value", "supply.expires-unused.0.value")

    def test_the_savings_are_declared_rounded_in_the_engine_and_stated_in_the_step_2a_files_only(self):
        for as_of in DATES:
            figures = figures_of(as_of, STEP_2A)
            own = figures_of(as_of, OWNER)
            for name in self.NAMES:
                with self.subTest(as_of=as_of, name=name):
                    self.assertIn(name, figures)
                    self.assertIsNotNone(figures_2a.ROUNDED.fullmatch(name))
                    self.assertNotIn(name, own)
            self.assertEqual(sorted(own), ["shipping-rule.deadline"])
            self.assertEqual(sorted(own), sorted(shipping_rule.figures(tables(), context(as_of))))

    def test_a_savings_figure_one_away_matches_and_two_away_does_not(self):
        figures = figures_of(DATES[0], STEP_2A)
        for name in ("supply.saves.14.value", "supply.saves.0.value"):
            stated = Decimal(figures[name])
            self.assertIsNone(checked(STEP_2A, {name: figures[name]}, {name: format(stated + 1, "f")}), name)
            self.assertIsNotNone(checked(STEP_2A, {name: figures[name]}, {name: format(stated + 2, "f")}), name)
            self.assertIsNotNone(checked(OWNER, {name: figures[name]}, {name: format(stated + 1, "f")}), name)


class ConditionTest(ShippingRuleBase):
    def test_a_minimum_days_that_is_already_relaxed_raises_no_decision(self):
        for minimum in ("14", "7", "0"):
            with self.subTest(minimum=minimum):
                self.assertEqual(shipping_rule.detect(tables(), context(DATES[0], minimum), None), [])

    def test_stock_that_expires_after_the_horizon_saves_nothing_and_raises_no_decision(self):
        far = copy.copy(tables())
        far[stock.INVENTORY] = [dict(row, ExpirationDate="2099-01-01 00:00:00") for row in tables()[stock.INVENTORY]]
        self.assertEqual(shipping_rule.detect(far, context(DATES[0]), None), [])

    def test_a_missing_empty_or_not_whole_setting_is_a_value_error_naming_the_key(self):
        for settings in ({}, {"minimum-days": ""}, {"minimum-days": "abc"}, {"minimum-days": "-1"}, {"minimum-days": "2.5"}):
            with self.subTest(settings=settings):
                with self.assertRaises(ValueError) as caught:
                    shipping_rule.detect(tables(), dict(context(DATES[0]), settings=settings), None)
                self.assertIn("minimum-days", str(caught.exception))
        with self.assertRaises(ValueError):
            shipping_rule.detect(tables(), {"asOf": DATES[0]}, None)

    def test_through_the_scan_a_bad_setting_is_a_plug_in_error_naming_the_module(self):
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.detect(self.listed(), tables(), dict(context(DATES[0]), settings={"minimum-days": "abc"}), None)
        self.assertIn("ocudocket.kinds.shipping_rule", str(caught.exception))
        self.assertIn("minimum-days", str(caught.exception))

    def listed(self):
        return [one for one in plugins.scan(["0", "1", "2a"]) if one["id"] == shipping_rule.KIND]

    def test_no_delivery_on_record_raises_no_decision_because_the_shelf_life_cannot_be_stated(self):
        bare = copy.copy(tables())
        bare["SC_Data.SalesShipment"] = []
        bare["SC_Data.SalesShipmentLine"] = []
        self.assertEqual(shipping_rule.detect(bare, context(DATES[0]), None), [])

    def test_no_lot_that_can_ship_raises_no_decision_and_works_no_deadline(self):
        held = copy.copy(tables())
        inside = (date.fromisoformat(DATES[0]) + timedelta(days=LOWER[0] + 2)).isoformat()
        held[stock.INVENTORY] = [dict(row, ExpirationDate=inside + " 00:00:00") for row in tables()[stock.INVENTORY]]
        worked = figures_2a.worked(held, context(DATES[0]), {figures_2a.SUPPLY + "x": 0})
        self.assertTrue(any(worked["supply.saves.%d.units" % lower] > 0 for lower in LOWER))
        self.assertEqual(shipping_rule.detect(held, context(DATES[0]), None), [])
        self.assertEqual(shipping_rule.figures(held, context(DATES[0])), {})

    def test_an_emptied_lot_does_not_bring_the_deadline_forward(self):
        late = copy.copy(tables())
        kept = [row for row in tables()[stock.INVENTORY] if row["ExpirationDate"][:10] >= "2027-03-01"]
        empty = dict(kept[0], id="emptied-lot", Quantity="0", ExpirationDate="2027-01-02 00:00:00")
        late[stock.INVENTORY] = kept + [empty]
        stocked = min(lot["expiry"] for lot in stock.inventory_lots(late) if lot["units"] > 0)
        wanted = (date.fromisoformat(stocked) - timedelta(days=stock.DEFAULT_MINIMUM_DAYS)).isoformat()
        self.assertEqual(shipping_rule.figures(late, context(DATES[0])), {shipping_rule.DEADLINE: wanted})
        self.assertGreater(wanted, figures_of(DATES[0], OWNER)["shipping-rule.deadline"])

    def test_a_context_with_no_window_is_a_value_error(self):
        with self.assertRaises(ValueError):
            shipping_rule.detect(tables(), {"asOf": DATES[0], "settings": {"minimum-days": "21"}}, None)


class RowsTest(unittest.TestCase):
    def rows(self, as_of):
        return items.rows(shipping_rule.KIND, "kinds", candidate(as_of))

    def test_the_total_row_is_first_and_states_the_step_1_lots_units_and_value(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                figures = figures_of(as_of, STEP_ONE)
                rows = self.rows(as_of)
                self.assertEqual(rows["main"], 1)
                total = rows["rows"][0]
                self.assertEqual(total["kind"], "total")
                self.assertEqual(total["cells"][0], items.count(figures["stock.expiring.21.lots"], shipping_rule.LOT))
                self.assertEqual(total["cells"][1], items.count(figures["stock.expiring.21.units"], shipping_rule.UNIT))
                self.assertTrue(expected.same(figures["stock.expiring.21.value"], total["cells"][2]["money"]))
                self.assertEqual([row["kind"] for row in rows["rows"][1:]], ["row"] * figures["stock.expiring.21.lots"])

    def test_the_lot_rows_add_up_to_the_total_row(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                rows = self.rows(as_of)["rows"]
                self.assertEqual(sum(row["cells"][1]["count"] for row in rows[1:]), rows[0]["cells"][1]["count"])
                self.assertEqual(sum(Decimal(row["cells"][2]["money"]) for row in rows[1:]), Decimal(rows[0]["cells"][2]["money"]))
                self.assertEqual(len(rows) - 1, rows[0]["cells"][0]["count"])
                self.assertEqual(rows[0]["cells"][3], min((row["cells"][3] for row in rows[1:]), key=lambda cell: cell["date"]))

    def test_each_lot_row_has_the_plain_part_name_and_its_expiry_in_order(self):
        names = {row["ID"]: row["Name"] for row in tables()["SC_Data.Product"]}
        lots = {lot["uid"]: lot for lot in stock.inventory_lots(tables())}
        rows = self.rows(DATES[0])["rows"][1:]
        self.assertEqual([row["cells"][3]["date"] for row in rows], sorted(row["cells"][3]["date"] for row in rows))
        self.assertTrue(all(row["cells"][0]["text"] in names.values() for row in rows))
        wanted = [
            (names[lot["part"]], lot["expiry"])
            for lot in sorted(lots.values(), key=stock._order)
            if lot["units"] > 0 and DATES[0] <= lot["expiry"] <= (date.fromisoformat(DATES[0]) + timedelta(days=21)).isoformat()
        ]
        self.assertEqual([(row["cells"][0]["text"], row["cells"][3]["date"]) for row in rows], wanted)

    def test_changed_by_holds_the_relax_options_under_which_the_lot_can_ship(self):
        rows = self.rows(DATES[0])["rows"]
        self.assertEqual(rows[0]["changedBy"], [])
        as_of = date.fromisoformat(DATES[0])
        seen = set()
        for row in rows[1:]:
            expiry = date.fromisoformat(row["cells"][3]["date"])
            wanted = ["relax-%d" % lower for lower in LOWER if expiry > as_of + timedelta(days=lower)]
            self.assertEqual(row["changedBy"], wanted)
            seen.update(row["changedBy"])
        self.assertEqual(seen, {"relax-14", "relax-7", "relax-0"})

    def test_the_product_table_read_whole_under_the_instances_column_names_gives_the_same_rows(self):
        whole = copy.copy(tables())
        whole["SC_Data.Product"] = [{"ID": str(place), "uid": row["ID"], "name": row["Name"], "type": row["Type"]} for place, row in enumerate(tables()["SC_Data.Product"], 1)]
        self.assertEqual(shipping_rule.detect(whole, context(DATES[0]), None), shipping_rule.detect(tables(), context(DATES[0]), None))

    def test_a_part_with_no_product_row_is_named_by_its_id(self):
        without = copy.copy(tables())
        without["SC_Data.Product"] = []
        rows = items.rows(shipping_rule.KIND, "kinds", shipping_rule.detect(without, context(DATES[0]), None)[0])["rows"]
        parts = {lot["part"] for lot in stock.inventory_lots(tables())}
        self.assertTrue(all(row["cells"][0]["text"] in parts for row in rows[1:]))

    def test_a_lower_minimum_days_that_saves_with_no_lot_held_back_yet_gives_a_total_row_of_nothing(self):
        later = copy.copy(tables())
        last = (date.fromisoformat(DATES[0]) + timedelta(days=stock.DEFAULT_MINIMUM_DAYS)).isoformat()
        later[stock.INVENTORY] = [row for row in tables()[stock.INVENTORY] if row["ExpirationDate"][:10] > last]
        worked = figures_2a.worked(later, context(DATES[0]), {figures_2a.SUPPLY + "x": 0})
        self.assertTrue(any(worked["supply.saves.%d.units" % lower] > 0 for lower in LOWER))
        item = shipping_rule.detect(later, context(DATES[0]), None)[0]
        items.fields(shipping_rule.KIND, "kinds", item)
        rows = items.rows(shipping_rule.KIND, "kinds", item)["rows"]
        self.assertEqual([row["kind"] for row in rows], ["total"])
        self.assertEqual(rows[0]["cells"], [items.count(0, shipping_rule.LOT), items.count(0, shipping_rule.UNIT), items.money("0.00"), items.text("")])

    def test_the_main_cell_may_be_a_count_and_a_money_or_a_text_there_is_refused(self):
        item = candidate(DATES[0])
        items.rows(shipping_rule.KIND, "kinds", item)
        money = copy.deepcopy(item)
        money["rows"]["rows"][0]["cells"][1] = items.money("1.00")
        with self.assertRaises(ValueError) as caught:
            items.rows(shipping_rule.KIND, "kinds", money)
        self.assertIn("rows.rows[0].cells[1]", str(caught.exception))
        text = copy.deepcopy(item)
        text["rows"]["rows"][0]["cells"][1] = items.text("many")
        with self.assertRaises(ValueError) as caught:
            items.fields(shipping_rule.KIND, "kinds", text)
        self.assertIn("rows.rows[0].cells[1]", str(caught.exception))


class DecisionOrderTest(unittest.TestCase):
    """The list order of step 2a (AC 1, "after stop buying") is stated in step-2a-engine as the decision-order case, from inputs that
    restate each kind's deadline and money at risk; the kind's own worked values must be those inputs and give that order."""

    def test_the_kinds_worked_deadline_and_money_at_risk_are_the_order_inputs_and_it_comes_after_stop_buying(self):
        stated = figures_of(DATES[0], STEP_2A)
        item = candidate(DATES[0])
        self.assertEqual(stated["decision-order.shipping-rule.deadline"], item["deadline"])
        self.assertEqual(stated["decision-order.shipping-rule.money-at-risk"], stated["supply.saves.0.value"])
        self.assertIsNone(checked(STEP_2A, {"supply.saves.0.value": stated["supply.saves.0.value"]}, {"supply.saves.0.value": item["moneyAtRisk"]}))
        self.assertEqual(deadlines.group(item["deadline"], DATES[0]), stated["decision-order.shipping-rule.group"])
        other = stated["decision-order.step-2a.1"]
        listed = [
            {"uid": other, "deadline": stated["decision-order.%s.deadline" % other], "moneyAtRisk": stated["decision-order.%s.money-at-risk" % other]},
            {"uid": shipping_rule.KIND, "deadline": item["deadline"], "moneyAtRisk": item["moneyAtRisk"]},
        ]
        order = [one["uid"] for group in deadlines.groups(listed, DATES[0]) for one in group["decisions"]]
        self.assertEqual(order, [stated["decision-order.step-2a.1"], stated["decision-order.step-2a.2"]])
        self.assertEqual(stated["decision-order.step-2a.2"], shipping_rule.KIND)


class FiguresTest(unittest.TestCase):
    def test_the_figures_equal_the_kinds_file_of_each_date_through_expected_check(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                found = expected.read(EXPECTED, DATASET, as_of, [OWNER])
                worked = plugins.figures([{"group": "kinds", "id": OWNER, "step": "2a"}], tables(), context(as_of))
                self.assertIsNone(expected.check(found, worked)["difference"])
                self.assertEqual(sorted(found[0]["figures"]), sorted(worked[OWNER]))

    def test_a_changed_deadline_fails_naming_the_figure_and_the_file(self):
        found = expected.read(EXPECTED, DATASET, DATES[0], [OWNER])
        found[0]["figures"]["shipping-rule.deadline"] = "2026-12-13"
        worked = plugins.figures([{"group": "kinds", "id": OWNER, "step": "2a"}], tables(), context(DATES[0]))
        difference = expected.check(found, worked)["difference"]
        self.assertEqual(difference["figure"], "shipping-rule/shipping-rule.deadline")
        self.assertIn("expected/supplied/%s/shipping-rule.json" % DATES[0], difference["file"])

    def test_the_deadline_is_the_first_day_a_shippable_lot_can_no_longer_ship(self):
        for as_of in DATES:
            deadline = date.fromisoformat(figures_of(as_of, OWNER)["shipping-rule.deadline"])
            day = date.fromisoformat(as_of)
            self.assertGreater(deadline, day)
            lots = [lot for lot in stock.inventory_lots(tables()) if lot["units"] > 0]
            self.assertTrue(any(stock.can_ship(lot["expiry"], day.isoformat(), 21) for lot in lots))
            before = (deadline - timedelta(days=1)).isoformat()
            self.assertTrue(all(stock.can_ship(lot["expiry"], before, 21) for lot in lots if stock.can_ship(lot["expiry"], day.isoformat(), 21)))
            self.assertFalse(all(stock.can_ship(lot["expiry"], deadline.isoformat(), 21) for lot in lots if stock.can_ship(lot["expiry"], day.isoformat(), 21)))


if __name__ == "__main__":
    unittest.main()
