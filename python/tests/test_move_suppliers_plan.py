"""Tier 1: the change plan of the move suppliers decision (ocudocket.kinds.move_suppliers.plan) over the supplied dataset through the
CSV reader, for both as-of dates. A plan is applied to the tables by a helper here that maps the data API's field names to the
reader's columns, and the figures are read again from the engine. Every stated figure is read from expected/; the counts of rows
that the specification states for the supplied dataset (12 rows of which 6 are orders, and 50) are worked here from the tables as
well."""
import datetime
import unittest
from decimal import Decimal

from ocudocket import items, plugins
from ocudocket.engine import deliveries, stock
from ocudocket.kinds import move_suppliers, order_short_parts, shipping_rule, short_today, stop_buying
from ocudocket_io import tables as product_tables
from tests import test_move_suppliers as support

OWNER = move_suppliers.KIND
ORDERS = deliveries.ORDERS
ORDER_LINES = deliveries.ORDER_LINES
SUPPLIERS = deliveries.SUPPLIERS
PRODUCT = stop_buying.PRODUCT
ORDER_COLUMNS = {"supplierId": "SupplierId", "status": "Status"}
LINE_COLUMNS = {
    "purchaseOrderId": "OrderId",
    "status": "Status",
    "requestedShipDate": "RequestShipDate",
    "requestedDeliveryDate": "RequestedDeliveryDate",
}
TABLES = {"PurchaseOrder": (ORDERS, ORDER_COLUMNS), "PurchaseOrderLine": (ORDER_LINES, LINE_COLUMNS)}
OTHERS = (shipping_rule, stop_buying, short_today, order_short_parts)
FAR = 500


def applied(data, plan):
    """The tables with every operation of the plan applied: a set writes each field under the reader's column, a date and time as
    the date, a space and the time; a create adds a row in the product's row shape (every mapped column of the table under its
    reader header, "" for a field the create does not write, the uid as the ID, an instant as the date, a space and the time)."""
    found = dict(data)
    for table in (ORDERS, ORDER_LINES):
        found[table] = [dict(row) for row in data[table]]
    for one in plan["operations"]:
        if one["op"] == "create":
            table = "SC_Data." + one["object"]
            columns = product_tables.COLUMNS[table]
            row = {header: "" for header in columns.values()}
            for name, value in one["values"].items():
                if name in columns:
                    row[columns[name]] = instant(str(value)) if name.endswith("Date") else str(value)
            row["ID"] = one["uid"]
            found[table] = found[table] + [row]
            continue
        assert one["op"] == "set", one
        table, columns = TABLES[one["object"]]
        row = [row for row in found[table] if row["ID"] == one["uid"]]
        assert len(row) == 1, one
        for name, value in one["values"].items():
            row[0][columns[name]] = instant(value) if name.startswith("requested") else value
    return found


def instant(text):
    """A written instant as the reader gives it: the date, a space and the time, without the zone."""
    return text.replace("T", " ").rstrip("Z")


def context(as_of, **settings):
    return support.context(as_of, **dict({"minimum-days": str(stock.DEFAULT_MINIMUM_DAYS)}, **settings))


def plan_of(data, as_of, option, **settings):
    return move_suppliers.plan(data, context(as_of, **settings), None, option)


def worked_of(data, as_of, **settings):
    return move_suppliers._worked(data, context(as_of, **settings))


def at_risk(data, as_of, **settings):
    """The value on order with unreliable suppliers, as money text: the kind's money at risk, "0.00" when no decision is raised."""
    return move_suppliers.figures(data, context(as_of, **settings)).get(OWNER + ".money-at-risk", "0.00")


def effective(data):
    """{line uid: {part, quantity, status, value, number, ship, delivery, order, supplier}} of every purchase order line, the dates as
    the engine reads them (the line's own, else its order's), the supplier the order's."""
    orders = {row["ID"]: row for row in data[ORDERS]}
    found = {}
    for row in data[ORDER_LINES]:
        order = orders[row["OrderId"]]
        found[row["ID"]] = {
            "part": row["ProductId"],
            "quantity": row["Quantity"],
            "status": row["Status"],
            "value": row["Value"],
            "number": row["lineNumber"],
            "ship": ((row.get("RequestShipDate") or order["RequestShipDate"]) or "")[:10],
            "delivery": ((row.get("RequestedDeliveryDate") or order["RequestedDeliveryDate"]) or "")[:10],
            "order": row["OrderId"],
            "supplier": order["SupplierId"],
        }
    return found


def on_order_of(data):
    """{order uid: the uids of its lines on order}."""
    shipments = deliveries.supply_shipments(data)
    found = {}
    for line in deliveries.on_order(deliveries.purchase_orders(data), deliveries.purchase_order_lines(data), shipments):
        found.setdefault(line["order"], set()).add(line["uid"])
    return found


def whole_orders(data, moved):
    """The order uids whose lines on order all move, worked here from the engine's lines on order."""
    return {order for order, uids in on_order_of(data).items() if uids & moved and uids <= moved}


def plan_parts(plan):
    """(the order rows, the line rows) of a plan."""
    return (
        [one for one in plan["operations"] if one["object"] == "PurchaseOrder"],
        [one for one in plan["operations"] if one["object"] == "PurchaseOrderLine"],
    )


def pinned(data):
    """The tables where every line records its own requested ship and delivery dates (its order's where it had none), so that a
    change of an order's dates changes no date the engine reads of a line."""
    orders = {row["ID"]: row for row in data[ORDERS]}
    return support.changed(
        ORDER_LINES,
        lambda row: dict(
            row,
            RequestShipDate=row.get("RequestShipDate") or orders[row["OrderId"]]["RequestShipDate"],
            RequestedDeliveryDate=row.get("RequestedDeliveryDate") or orders[row["OrderId"]]["RequestedDeliveryDate"],
        ),
        data,
    )


def with_orders(data, change):
    return support.changed(ORDERS, change, data)


def day(text, days):
    return (datetime.date.fromisoformat(text[:10]) + datetime.timedelta(days=days)).isoformat()


class PlanTest(unittest.TestCase):
    AS_OF = support.DATES[0]

    def setUp(self):
        self.data = support.tables()
        self.worked = worked_of(self.data, self.AS_OF)
        self.chosen = self.worked["chosen"]

    def named(self, name):
        return support.named(self.AS_OF, name)

    def moved(self, option):
        return self.worked["moves"][option]

    def targets(self, data, option="move-short"):
        """{line uid: the order it goes to} of a plan, with the plan."""
        plan = plan_of(data, self.AS_OF, option)
        return {one["uid"]: one["values"]["purchaseOrderId"] for one in plan_parts(plan)[1]}, plan

    def first_split_line(self, data):
        """The first split line of the recommended plan: its uid and its requested delivery date, as the engine reads it."""
        found, _ = self.targets(data)
        lines = {line["uid"]: line for line in worked_of(data, self.AS_OF)["on_order"]}
        uid = next(iter(found))
        return uid, lines[uid]["requested"]

    def candidates_of(self, data, line):
        """The uids of the chosen supplier's orders that hold a line on order and have the status of the line's order, sorted."""
        orders = {row["ID"]: row for row in data[ORDERS]}
        holding = on_order_of(data)
        status = orders[[row for row in data[ORDER_LINES] if row["ID"] == line][0]["OrderId"]]["Status"]
        return sorted(uid for uid, row in orders.items() if row["SupplierId"] == self.chosen and row["Status"] == status and uid in holding)

    def spread(self, data, line, dates):
        """The pinned tables where the chosen supplier's orders have the requested delivery dates of dates ({order uid: date}) and
        every other order of it a date far from the line's."""
        base = pinned(data)
        _, wanted = self.first_split_line(base)
        far = day(wanted, FAR)
        return with_orders(
            base, lambda row: dict(row, RequestedDeliveryDate=dates.get(row["ID"], far)) if row["SupplierId"] == self.chosen else row
        )

    # The plan and its figures.

    def test_every_operation_is_a_set_and_the_recommended_plan_is_6_order_rows_then_6_line_rows(self):
        plan = plan_of(self.data, self.AS_OF, "move-short")
        self.assertEqual(set(plan), {"operations", "logRecord"})
        self.assertIsNone(plan["logRecord"])
        self.assertEqual({one["op"] for one in plan["operations"]}, {"set"})
        orders, lines = plan_parts(plan)
        self.assertEqual(plan["operations"], orders + lines)
        whole = whole_orders(self.data, self.moved("move-short"))
        self.assertEqual({one["uid"] for one in orders}, whole)
        self.assertEqual({one["uid"] for one in lines}, {uid for uid in self.moved("move-short") if effective(self.data)[uid]["order"] not in whole})
        self.assertEqual((len(plan["operations"]), len(orders), len(lines)), (12, 6, 6))
        for one in orders:
            self.assertEqual(one["values"], {"supplierId": self.chosen})
        for one in lines:
            self.assertEqual(sorted(one["values"]), ["purchaseOrderId", "requestedDeliveryDate", "requestedShipDate"])

    def test_the_move_all_plan_changes_the_supplier_of_each_order_and_nothing_else(self):
        plan = plan_of(self.data, self.AS_OF, "move-all")
        orders, lines = plan_parts(plan)
        self.assertEqual((len(orders), len(lines)), (50, 0))
        self.assertEqual({one["uid"] for one in orders}, {effective(self.data)[uid]["order"] for uid in self.moved("move-all")})
        for one in orders:
            self.assertEqual(one["values"], {"supplierId": self.chosen})

    def test_keep_has_no_operation_and_no_record(self):
        self.assertEqual(plan_of(self.data, self.AS_OF, "keep"), {"operations": [], "logRecord": None})

    def test_every_moved_line_ends_with_the_supplier_choice_and_no_other_line_on_order_changes_supplier(self):
        before = effective(self.data)
        on_order = {uid for uids in on_order_of(self.data).values() for uid in uids}
        for option in ("move-short", "move-all"):
            with self.subTest(option=option):
                after = effective(applied(self.data, plan_of(self.data, self.AS_OF, option)))
                for uid in self.moved(option):
                    self.assertEqual(after[uid]["supplier"], self.chosen, uid)
                for uid in on_order - self.moved(option):
                    self.assertEqual((after[uid]["supplier"], after[uid]["order"]), (before[uid]["supplier"], before[uid]["order"]), uid)

    def test_applied_the_value_on_order_with_unreliable_suppliers_falls_by_the_amount_of_the_option(self):
        start = Decimal(self.named("money-at-risk"))
        self.assertEqual(at_risk(self.data, self.AS_OF), self.named("money-at-risk"))
        short = applied(self.data, plan_of(self.data, self.AS_OF, "move-short"))
        self.assertEqual(at_risk(short, self.AS_OF), self.named("move-short.after"))
        self.assertEqual(start - Decimal(at_risk(short, self.AS_OF)), Decimal(self.named("move-short.value")))
        self.assertEqual(move_suppliers.figures(short, context(self.AS_OF))[OWNER + ".move-all.lines"], self.named("move-all.lines") - self.named("move-short.lines"))
        every = applied(self.data, plan_of(self.data, self.AS_OF, "move-all"))
        self.assertEqual(move_suppliers.detect(every, context(self.AS_OF), None), [])
        self.assertEqual(at_risk(every, self.AS_OF), self.named("move-all.after"))
        self.assertEqual(start - Decimal(at_risk(every, self.AS_OF)), Decimal(self.named("move-all.value")))

    def test_the_after_figures_are_the_effect_lines_after_values(self):
        item = support.candidate(self.AS_OF)
        for option in ("move-short", "move-all"):
            self.assertEqual(support.option(item, option)["effect"][0]["after"], items.money(self.named(option + ".after")))

    def test_changing_the_supplier_on_every_order_that_holds_a_moved_line_would_move_too_much(self):
        orders = {effective(self.data)[uid]["order"] for uid in self.moved("move-short")}
        wrong = applied(self.data, {"operations": [{"op": "set", "object": "PurchaseOrder", "uid": uid, "values": {"supplierId": self.chosen}} for uid in sorted(orders)]})
        self.assertNotEqual(self.named("money-at-risk"), at_risk(wrong, self.AS_OF))
        self.assertEqual(Decimal(self.named("money-at-risk")) - Decimal(at_risk(wrong, self.AS_OF)), Decimal("20888.00"))
        self.assertNotEqual(Decimal("20888.00"), Decimal(self.named("move-short.value")))

    # Nothing else changes.

    def test_nothing_else_changes_over_every_line_of_the_dataset(self):
        before = effective(self.data)
        for option in ("move-short", "move-all"):
            with self.subTest(option=option):
                after = effective(applied(self.data, plan_of(self.data, self.AS_OF, option)))
                self.assertEqual(sorted(after), sorted(before))
                fields = ("part", "quantity", "status", "value", "number", "ship", "delivery")
                for uid in before:
                    self.assertEqual({name: after[uid][name] for name in fields}, {name: before[uid][name] for name in fields}, uid)

    def test_a_line_with_no_date_of_its_own_gets_its_orders_dates_written_on_it(self):
        _, lines = plan_parts(plan_of(self.data, self.AS_OF, "move-short"))
        before = effective(self.data)
        self.assertTrue(lines)
        for one in lines:
            self.assertEqual(one["values"]["requestedShipDate"], before[one["uid"]]["ship"] + stop_buying.MIDNIGHT)
            self.assertEqual(one["values"]["requestedDeliveryDate"], before[one["uid"]]["delivery"] + stop_buying.MIDNIGHT)

    def test_a_split_line_that_records_its_own_dates_keeps_them_and_a_date_that_neither_records_is_left_out(self):
        uid, _ = self.first_split_line(self.data)
        own = support.changed(
            ORDER_LINES, lambda row: dict(row, RequestShipDate="2027-02-01 00:00:00", RequestedDeliveryDate="2027-02-03 00:00:00") if row["ID"] == uid else row
        )
        found = [one for one in plan_parts(plan_of(own, self.AS_OF, "move-short"))[1] if one["uid"] == uid][0]
        self.assertEqual(found["values"]["requestedShipDate"], "2027-02-01" + stop_buying.MIDNIGHT)
        self.assertEqual(found["values"]["requestedDeliveryDate"], "2027-02-03" + stop_buying.MIDNIGHT)
        before = effective(own)
        self.assertEqual(effective(applied(own, plan_of(own, self.AS_OF, "move-short")))[uid]["delivery"], before[uid]["delivery"])
        order = [row for row in self.data[ORDER_LINES] if row["ID"] == uid][0]["OrderId"]
        bare = support.changed(ORDERS, lambda row: dict(row, RequestShipDate="") if row["ID"] == order else row)
        left = [one for one in plan_parts(plan_of(bare, self.AS_OF, "move-short"))[1] if one["uid"] == uid][0]
        self.assertNotIn("requestedShipDate", left["values"])
        self.assertIn("requestedDeliveryDate", left["values"])

    # Whole orders and split orders.

    def test_an_order_whose_lines_on_order_all_move_is_whole_though_it_holds_a_line_that_is_no_longer_on_order(self):
        whole = whole_orders(self.data, self.moved("move-short"))
        every = {}
        for row in self.data[ORDER_LINES]:
            every.setdefault(row["OrderId"], set()).add(row["ID"])
        held = on_order_of(self.data)
        odd = sorted(order for order in whole if every[order] - held[order])
        self.assertTrue(odd)
        orders, _ = plan_parts(plan_of(self.data, self.AS_OF, "move-short"))
        self.assertLessEqual(set(odd), {one["uid"] for one in orders})
        extra = [
            {**next(row for row in self.data[ORDER_LINES] if row["OrderId"] == order), "ID": order + "-90", "lineNumber": "90", "Status": deliveries.CANCELLED}
            for order in sorted(whole)
        ]
        more = dict(self.data)
        more[ORDER_LINES] = self.data[ORDER_LINES] + extra
        self.assertEqual(plan_of(more, self.AS_OF, "move-short"), plan_of(self.data, self.AS_OF, "move-short"))

    def test_an_order_with_a_line_that_stays_never_changes_supplier_and_each_moved_line_of_it_goes_to_another_order(self):
        orders, lines = plan_parts(plan_of(self.data, self.AS_OF, "move-short"))
        before = effective(self.data)
        held = on_order_of(self.data)
        for one in lines:
            order = before[one["uid"]]["order"]
            self.assertTrue(held[order] - self.moved("move-short"), order)
            self.assertNotIn(order, {each["uid"] for each in orders})
            self.assertNotEqual(one["values"]["purchaseOrderId"], order)

    def test_a_target_is_an_order_of_the_chosen_supplier_with_a_line_on_order_and_the_status_of_the_present_order(self):
        found, _ = self.targets(self.data)
        before = effective(self.data)
        held = on_order_of(self.data)
        statuses = {row["ID"]: (row["SupplierId"], row["Status"]) for row in self.data[ORDERS]}
        self.assertEqual(len(found), 6)
        for line, target in found.items():
            self.assertEqual(statuses[target][0], self.chosen)
            self.assertEqual(statuses[target][1], statuses[before[line]["order"]][1])
            self.assertIn(target, held)

    def test_the_target_is_the_order_whose_requested_delivery_date_is_the_fewest_days_from_the_lines(self):
        line, wanted = self.first_split_line(self.data)
        base = pinned(self.data)
        pool = self.candidates_of(base, line)
        self.assertGreaterEqual(len(pool), 3)
        near, far = pool[2], pool[0]
        data = self.spread(self.data, line, {near: day(wanted, 1), far: day(wanted, 3)})
        self.assertEqual(self.targets(data)[0][line], near)
        # The nearest one is not the earliest one: an order ten days before the line's date loses to one a day after it.
        data = self.spread(self.data, line, {far: day(wanted, -10), near: day(wanted, 1)})
        self.assertEqual(self.targets(data)[0][line], near)

    def test_an_order_or_a_line_with_no_requested_delivery_date_comes_after_every_dated_one(self):
        line, wanted = self.first_split_line(self.data)
        pool = self.candidates_of(pinned(self.data), line)
        data = self.spread(self.data, line, {pool[0]: "", pool[1]: day(wanted, 30)})
        self.assertEqual(self.targets(data)[0][line], pool[1])
        order = [row for row in self.data[ORDER_LINES] if row["ID"] == line][0]["OrderId"]
        bare = with_orders(self.data, lambda row: dict(row, RequestedDeliveryDate="") if row["ID"] == order else row)
        found, plan = self.targets(bare)
        self.assertEqual(found[line], self.candidates_of(bare, line)[0])
        values = [one["values"] for one in plan_parts(plan)[1] if one["uid"] == line][0]
        self.assertEqual(sorted(values), ["purchaseOrderId", "requestedShipDate"])

    def test_with_two_orders_the_same_days_away_the_earlier_date_wins(self):
        line, wanted = self.first_split_line(self.data)
        pool = self.candidates_of(pinned(self.data), line)
        data = self.spread(self.data, line, {pool[0]: day(wanted, 2), pool[1]: day(wanted, 2), pool[2]: day(wanted, -2)})
        self.assertEqual(self.targets(data)[0][line], pool[2])

    def test_with_two_orders_on_the_same_date_the_lower_uid_wins(self):
        line, wanted = self.first_split_line(self.data)
        pool = self.candidates_of(pinned(self.data), line)
        data = self.spread(self.data, line, {pool[1]: day(wanted, 2), pool[2]: day(wanted, 2)})
        self.assertEqual(self.targets(data)[0][line], pool[1])

    def test_an_order_with_another_status_is_not_a_target(self):
        line, _ = self.first_split_line(self.data)
        target = self.targets(self.data)[0][line]
        status = {row["ID"]: row["Status"] for row in self.data[ORDERS]}
        other = "PartialShip" if status[target] == "Open" else "Open"
        data = with_orders(self.data, lambda row: dict(row, Status=other) if row["ID"] == target else row)
        found = self.targets(data)[0][line]
        self.assertNotEqual(found, target)
        self.assertEqual({row["ID"]: row["Status"] for row in data[ORDERS]}[found], status[target])

    def test_an_order_with_no_line_on_order_is_not_a_target(self):
        line, _ = self.first_split_line(self.data)
        target = self.targets(self.data)[0][line]
        data = support.changed(ORDER_LINES, lambda row: dict(row, Status=deliveries.CANCELLED) if row["OrderId"] == target else row)
        self.assertEqual({one["ID"] for one in data[ORDERS] if one["ID"] == target and one["Status"] in ("Open", "PartialShip")}, {target})
        found, _ = self.targets(data)
        self.assertIn(line, found)
        self.assertNotEqual(found[line], target)
        self.assertIn(found[line], on_order_of(data))

    def test_no_target_is_an_order_that_the_plan_turns_over(self):
        every = {order["uid"] for order in move_suppliers._targets(self.worked, self.data)}
        self.assertTrue(every)
        for option in ("move-short", "move-all"):
            turned = {one["uid"] for one in plan_parts(plan_of(self.data, self.AS_OF, option))[0]}
            self.assertTrue(turned)
            self.assertFalse(every & turned, option)

    def test_a_date_that_an_unrelated_line_cannot_be_read_from_does_not_refuse_the_plan(self):
        moved = self.moved("move-all")
        other = [row["ID"] for row in self.data[ORDER_LINES] if row["ID"] not in moved][0]
        data = support.changed(ORDER_LINES, lambda row: dict(row, RequestShipDate="not a date") if row["ID"] == other else row, self.data)
        self.assertEqual(plan_of(data, self.AS_OF, "move-all"), plan_of(self.data, self.AS_OF, "move-all"))

    # Order of the operations.

    def test_the_order_rows_come_first_then_the_line_rows_each_in_the_row_order_of_the_first_moved_line(self):
        plan = plan_of(self.data, self.AS_OF, "move-short")
        orders, lines = plan_parts(plan)
        self.assertEqual(plan["operations"], orders + lines)
        before = effective(self.data)
        ordered = move_suppliers._in_row_order(move_suppliers._of(self.worked, self.moved("move-short")))
        first = []
        for line in ordered:
            if line["order"] in {one["uid"] for one in orders} and line["order"] not in first:
                first.append(line["order"])
        self.assertEqual([one["uid"] for one in orders], first)
        self.assertEqual([one["uid"] for one in lines], [line["uid"] for line in ordered if before[line["uid"]]["order"] not in set(first)])

    def test_the_same_rows_in_another_order_give_the_same_plan(self):
        for table in (ORDERS, ORDER_LINES):
            turned_round = {**self.data, table: list(reversed(self.data[table]))}
            for option in ("move-short", "move-all"):
                with self.subTest(table=table, option=option):
                    self.assertEqual(plan_of(turned_round, self.AS_OF, option), plan_of(self.data, self.AS_OF, option))

    # Refusals.

    def test_an_unknown_option_and_a_decision_that_is_no_longer_raised_have_no_plan(self):
        with self.assertRaisesRegex(ValueError, "'x'"):
            plan_of(self.data, self.AS_OF, "x")
        gone = {**self.data, SUPPLIERS: self.data[SUPPLIERS]}
        with self.assertRaisesRegex(ValueError, "no longer raised"):
            plan_of(gone, self.AS_OF, "move-all", **{"unreliable-share": "55"})
        with self.assertRaisesRegex(ValueError, "no longer raised"):
            plan_of(gone, self.AS_OF, "keep", **{"unreliable-share": "55"})

    def test_an_option_that_is_not_offered_has_no_plan(self):
        data = support.nothing_short(self.AS_OF)
        with self.assertRaisesRegex(ValueError, "move-short"):
            plan_of(data, self.AS_OF, "move-short")
        self.assertEqual(len(plan_parts(plan_of(data, self.AS_OF, "move-all"))[0]), 50)

    def test_a_moved_lines_part_that_the_product_table_lacks_has_no_plan_naming_the_part_and_the_line(self):
        uid = sorted(self.moved("move-short"))[0]
        part = effective(self.data)[uid]["part"]
        data = dict(self.data)
        data[PRODUCT] = [row for row in self.data[PRODUCT] if row["ID"] != part]
        with self.assertRaises(ValueError) as caught:
            plan_of(data, self.AS_OF, "move-short")
        self.assertIn(part, str(caught.exception))
        self.assertRegex(str(caught.exception), "purchase order line [0-9a-f-]+")
        with self.assertRaises(ValueError):
            plan_of(data, self.AS_OF, "move-all")
        self.assertEqual(plan_of(data, self.AS_OF, "keep")["operations"], [])

    def test_a_chosen_supplier_that_the_supplier_table_lacks_has_no_plan_naming_the_supplier(self):
        # The engine chooses among the supplier table's own rows, so the check is reached through the helper that plan calls.
        lines = move_suppliers._of(self.worked, self.moved("move-short"))
        move_suppliers._checked(self.worked, self.data, lines)
        with self.assertRaisesRegex(ValueError, "SUP-9999"):
            move_suppliers._checked(dict(self.worked, chosen="SUP-9999"), self.data, lines)
        data = dict(self.data)
        data[SUPPLIERS] = [row for row in self.data[SUPPLIERS] if row["ID"] != self.chosen]
        with self.assertRaisesRegex(ValueError, self.chosen):
            move_suppliers._checked(self.worked, data, lines)

    def test_a_split_line_with_no_target_order_has_no_plan_naming_the_line(self):
        found, _ = self.targets(self.data)
        before = effective(self.data)
        used = {self.statuses_of(before, line) for line in found}
        other = [one for one in ("Open", "PartialShip") if one not in used]
        self.assertTrue(other)
        data = with_orders(self.data, lambda row: dict(row, Status=other[0]) if row["SupplierId"] == self.chosen else row)
        with self.assertRaises(ValueError) as caught:
            plan_of(data, self.AS_OF, "move-short")
        self.assertTrue([line for line in found if line in str(caught.exception)])
        self.assertEqual(len(plan_parts(plan_of(data, self.AS_OF, "move-all"))[0]), 50)

    def statuses_of(self, before, line):
        return {row["ID"]: row["Status"] for row in self.data[ORDERS]}[before[line]["order"]]

    # The interface.

    def test_the_interface_accepts_each_plan_and_the_plug_in_returns_it(self):
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        here = context(self.AS_OF)
        found = plugins.detect(listed, self.data, here, None)
        self.assertEqual(len(found), 1)
        for option in ("move-short", "move-all", "keep"):
            with self.subTest(option=option):
                plan = plan_of(self.data, self.AS_OF, option)
                self.assertEqual(items.check_plan(found[0]["uid"], plan), plan)
                self.assertEqual(plugins.plan(listed[0], self.data, here, found[0], option), plan)

    def test_the_other_kinds_money_at_risk_and_deadline_are_the_same_after_either_plan(self):
        here = context(self.AS_OF)

        def state(data):
            return {one.__name__: [(each["subject"], each["deadline"], each["moneyAtRisk"]) for each in one.detect(data, here, None)] for one in OTHERS}

        before = state(self.data)
        self.assertTrue(all(before.values()))
        for option in ("move-short", "move-all"):
            with self.subTest(option=option):
                self.assertEqual(state(applied(self.data, plan_of(self.data, self.AS_OF, option))), before)

    # Other settings, and after another decision.

    def fall_holds(self, data, **settings):
        """Every option of the decision at the settings, applied: the value falls by exactly its amount, and a split line goes to an
        order that holds a line on order."""
        item = move_suppliers.detect(data, context(self.AS_OF, **settings), None)
        self.assertEqual(len(item), 1)
        start = Decimal(item[0]["moneyAtRisk"])
        for option in ("move-short", "move-all"):
            offered = {one["id"]: one for one in item[0]["options"]}
            if option not in offered:
                continue
            plan = plan_of(data, self.AS_OF, option, **settings)
            after = applied(data, plan)
            self.assertEqual(start - Decimal(at_risk(after, self.AS_OF, **settings)), Decimal(offered[option]["amount"]), option)
            held = on_order_of(data)
            for one in plan_parts(plan)[1]:
                self.assertIn(one["values"]["purchaseOrderId"], held)

    def test_the_fall_holds_at_the_settings_60_and_90(self):
        for share in ("60", "90"):
            with self.subTest(share=share):
                self.fall_holds(self.data, **{"unreliable-share": share})

    def test_the_fall_holds_after_the_stop_buying_cancel_plan(self):
        cancel = stop_buying.plan(self.data, context(self.AS_OF), None, "cancel")
        self.assertTrue(cancel["operations"])
        data = applied(self.data, cancel)
        self.fall_holds(data)
        self.fall_holds(applied(self.data, stop_buying.plan(self.data, context(self.AS_OF), None, "defer")))

    def test_after_the_stop_buying_defer_plan_the_rows_and_the_plan_hold_the_ship_dates_the_lines_then_record(self):
        data = applied(self.data, stop_buying.plan(self.data, context(self.AS_OF), None, "defer"))
        own = {row["ID"]: row["RequestShipDate"][:10] for row in data[ORDER_LINES] if row.get("RequestShipDate")}
        worked = worked_of(data, self.AS_OF)
        deferred = [line for line in worked["lines"] if line["uid"] in own]
        self.assertTrue(deferred)
        self.assertLess(len(deferred), len(worked["lines"]))
        dates, before = effective(data), effective(self.data)
        self.assertFalse([line for line in deferred if dates[line["uid"]]["ship"] == before[line["uid"]]["ship"]])
        self.assertEqual({line["uid"]: line["ship"] for line in worked["lines"]}, {line["uid"]: dates[line["uid"]]["ship"] for line in worked["lines"]})
        item = move_suppliers.detect(data, context(self.AS_OF), None)[0]
        cells = [row["cells"][2] for row in items.rows(OWNER, "kinds", item)["rows"][1:]]
        self.assertEqual(cells, [items.date(day) for day in sorted(dates[line["uid"]]["ship"] for line in worked["lines"])])
        for one in plan_parts(plan_of(data, self.AS_OF, "move-short"))[1]:
            self.assertEqual(one["values"]["requestedShipDate"], dates[one["uid"]]["ship"] + stop_buying.MIDNIGHT)


class MondayPlanTest(PlanTest):
    AS_OF = support.DATES[1]


def plugin_plan(kind, as_of, data, option):
    """The plan of an option of the kind through the plug-in scan, as the Approve asks for it: checked by items.check_plan."""
    listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == kind]
    found = plugins.detect(listed, data, context(as_of), None)
    assert len(found) == 1, kind
    return plugins.plan(listed[0], data, context(as_of), found[0], option)


def after_full_order(as_of, data):
    """The tables once order short parts' full order is approved: its plan's creates added as rows."""
    return applied(data, plugin_plan(order_short_parts.KIND, as_of, data, "full-order"))


class ApprovalOrderTest(unittest.TestCase):
    """Order short parts' full order and the move suppliers recommended option approved in either order end in the same state: the
    same purchase order and line rows, the same line uids on order with the chosen supplier, the same value left with the unreliable
    suppliers (the file's move-short.after) and no part that the lateness check finds newly short. Each plan is the plug-in's own,
    through the plug-in scan."""

    AS_OF = support.DATES[0]

    def order(self, data):
        return after_full_order(self.AS_OF, data)

    def move(self, data):
        return applied(data, plugin_plan(OWNER, self.AS_OF, data, "move-short"))

    def new_short(self, data):
        return move_suppliers.figures(data, context(self.AS_OF))[OWNER + ".lateness.new-short"]

    def with_chosen(self, data):
        """The uids of the lines on order whose order's supplier is the supplier choice."""
        chosen = worked_of(data, self.AS_OF)["chosen"]
        suppliers = {row["ID"]: row["SupplierId"] for row in data[ORDERS]}
        shipments = deliveries.supply_shipments(data)
        lines = deliveries.on_order(deliveries.purchase_orders(data), deliveries.purchase_order_lines(data), shipments)
        return {line["uid"] for line in lines if suppliers[line["order"]] == chosen}

    def test_the_fresh_dataset_moves_the_lines_and_the_value_of_the_file(self):
        fresh = support.tables()
        item = move_suppliers.detect(fresh, context(self.AS_OF), None)[0]
        short = [one for one in item["options"] if one["id"] == "move-short"][0]["params"]
        self.assertEqual(short["lines"], items.count(support.named(self.AS_OF, "move-short.lines"), move_suppliers.LINE))
        self.assertEqual(short["units"], items.count(support.named(self.AS_OF, "move-short.units"), move_suppliers.UNIT))
        self.assertEqual(short["value"], items.money(support.named(self.AS_OF, "move-short.value")))
        self.assertEqual(self.new_short(fresh), 0)

    def test_after_the_full_order_the_recommended_option_moves_the_lines_it_moved_before_the_order(self):
        fresh = support.tables()
        after = self.order(fresh)
        self.assertNotEqual(after[ORDERS], fresh[ORDERS])
        item = move_suppliers.detect(after, context(self.AS_OF), None)[0]
        short = [one for one in item["options"] if one["id"] == "move-short"][0]["params"]
        self.assertEqual(short["lines"], items.count(support.named(self.AS_OF, "move-short.lines"), move_suppliers.LINE))
        self.assertEqual(short["units"], items.count(support.named(self.AS_OF, "move-short.units"), move_suppliers.UNIT))
        self.assertEqual(short["value"], items.money(support.named(self.AS_OF, "move-short.value")))
        self.assertEqual(short["premise"], items.keyed(move_suppliers.NEWLY_SHORT))
        notes = [one for one in item["facts"] if one["key"] == OWNER + ".fact.on-order"][0]["notes"]
        self.assertEqual(notes, [OWNER + ".note.price", OWNER + ".note.can-move", OWNER + ".note.risk-only"])
        self.assertEqual(worked_of(after, self.AS_OF)["moves"]["move-short"], worked_of(fresh, self.AS_OF)["moves"]["move-short"])

    def test_both_orders_of_approval_end_with_the_same_lines_with_the_chosen_supplier_the_same_value_left_and_no_new_short_part(self):
        fresh = support.tables()
        order_first = self.move(self.order(fresh))
        move_first_only = self.move(fresh)
        move_first = self.order(move_first_only)
        self.assertEqual(self.with_chosen(order_first), self.with_chosen(move_first))
        for table in (ORDERS, ORDER_LINES):
            self.assertEqual(order_first[table], move_first[table], table)
        left = support.named(self.AS_OF, "move-short.after")
        for label, state in (("order, then move", order_first), ("move", move_first_only), ("move, then order", move_first)):
            with self.subTest(state=label):
                self.assertEqual(at_risk(state, self.AS_OF), left)
                self.assertEqual(worked_of(state, self.AS_OF)["lateness"]["new"], [])
                self.assertEqual(self.new_short(state), 0)

    def test_the_candidate_stays_with_the_other_lines_and_keep_recommended_after_the_move_in_either_order(self):
        fresh = support.tables()
        for state in (self.move(self.order(fresh)), self.order(self.move(fresh))):
            item = move_suppliers.detect(state, context(self.AS_OF), None)
            self.assertEqual(len(item), 1)
            self.assertEqual(item[0]["params"]["lines"], items.count(support.named(self.AS_OF, "move-all.lines") - support.named(self.AS_OF, "move-short.lines"), move_suppliers.LINE))
            self.assertEqual([one["id"] for one in item[0]["options"] if "recommended" in one["labels"]], ["keep"])


class ApprovalOrderMondayTest(ApprovalOrderTest):
    AS_OF = support.DATES[1]


if __name__ == "__main__":
    unittest.main()
