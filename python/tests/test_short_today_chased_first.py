"""Tier 1: short today chases only the overdue shipments of the part that are not chased yet (DW-764), over the supplied dataset
through the CSV reader. A shipment already chased (the chase job's own test, chased_times: any non-empty ChasedTime) is left out of
the plan of both options, of the option's chased count and of the chased.* figures, while its row and the overdue.* figures stay as
they are and an unmarked part gives the figures of the expected files. Uids come from the flagged rows, and every stated figure is
read from expected/."""
import json
import unittest

from ocudocket.jobs import chase_overdue_shipments
from ocudocket.kinds import short_today
from tests.test_short_today import DATES, candidate, context, named, option, tables, the_part
from tests.test_short_today_catalog import PREFIX, rendered, run
from tests.test_short_today_chase import flagged
from tests.test_short_today_chased_rows import marked
from tests.test_short_today_plan import OPTIONS, planned
from tests.test_chase_overdue_shipments import MARK

FIRST, SECOND = DATES


def chased_count(as_of, option_id, data):
    return option(candidate(as_of, data), option_id)["params"]["chased"]["count"]


def worked(as_of, data):
    """The figures of the kind over the tables: {figure name: value}."""
    return short_today.figures(data, context(as_of))


def figure(as_of, data, name):
    return worked(as_of, data)["%s.%s.%s" % (short_today.KIND, the_part(as_of).lower(), name)]


def units_of(as_of, uid):
    """The units of the part on the shipment of the uid."""
    return {one["uid"]: one["units"] for one in short_today._shipments(tables(), the_part(as_of), as_of)}[uid]


class EveryOverdueShipmentChasedTest(unittest.TestCase):
    AS_OF = FIRST

    def setUp(self):
        self.uids = flagged(self.AS_OF)
        self.assertEqual(len(self.uids), named(self.AS_OF, "overdue.shipments"))
        self.assertTrue(self.uids)
        self.data = marked(set(self.uids))

    def test_the_plan_of_each_option_sets_no_chased_time_and_keeps_the_pack_list(self):
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                found = planned(self.AS_OF, option_id, self.data)
                self.assertEqual(found["operations"], [])
                self.assertEqual(sorted(found["logRecord"]["packList"]), ["columns", "groups", "lines"])

    def test_the_count_of_each_option_is_0(self):
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertEqual(chased_count(self.AS_OF, option_id, self.data), 0)

    def test_the_chased_figures_are_0_and_the_overdue_figures_are_the_expected_ones(self):
        self.assertEqual(figure(self.AS_OF, self.data, "chased.shipments"), 0)
        self.assertEqual(figure(self.AS_OF, self.data, "chased.units"), 0)
        for name in ("overdue.shipments", "overdue.units"):
            self.assertEqual(figure(self.AS_OF, self.data, name), named(self.AS_OF, name))

    def test_the_marked_row_still_holds_the_overdue_cell_and_its_chased_time(self):
        rows = candidate(self.AS_OF, self.data)["rows"]["rows"]
        flagged_rows = [row for row in rows[1:] if row["cells"][3] == {"key": short_today.OVERDUE}]
        self.assertEqual(len(flagged_rows), len(self.uids))
        self.assertEqual([row.get("chasedAt") for row in flagged_rows], [MARK] * len(self.uids))


class SomeChasedTest(unittest.TestCase):
    AS_OF = SECOND

    def setUp(self):
        self.uids = flagged(self.AS_OF)
        self.assertGreater(len(self.uids), 1)
        self.taken, self.rest = self.uids[0], self.uids[1:]
        self.data = marked({self.taken})

    def test_the_plan_of_each_option_chases_the_others_in_row_order(self):
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                found = planned(self.AS_OF, option_id, self.data)
                self.assertEqual([operation["uid"] for operation in found["operations"]], self.rest)
                self.assertTrue(
                    all(operation["values"] == {short_today.CHASED_ATTRIBUTE: short_today.NOW} for operation in found["operations"])
                )

    def test_the_count_of_each_option_is_one_less_than_the_overdue_shipments(self):
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertEqual(chased_count(self.AS_OF, option_id, self.data), named(self.AS_OF, "overdue.shipments") - 1)

    def test_the_chased_figures_leave_the_chased_shipment_out_and_the_overdue_figures_stay(self):
        self.assertEqual(figure(self.AS_OF, self.data, "chased.shipments"), named(self.AS_OF, "overdue.shipments") - 1)
        self.assertEqual(
            figure(self.AS_OF, self.data, "chased.units"), named(self.AS_OF, "overdue.units") - units_of(self.AS_OF, self.taken)
        )
        for name in ("overdue.shipments", "overdue.units"):
            self.assertEqual(figure(self.AS_OF, self.data, name), named(self.AS_OF, name))


class ResultSentenceTest(unittest.TestCase):
    """The answer's sentence of each option, as the catalog words render the option's params over marked tables: it counts only the
    shipments the Approve marks, 0 when every overdue shipment of the part is chased, one fewer when one of them is, and every one
    with no mark."""

    @classmethod
    def setUpClass(cls):
        dumped = run("dump")
        assert dumped.returncode == 0, dumped.stderr
        cls.entries = {key: text for key, text in json.loads(dumped.stdout).items() if key.startswith(PREFIX)}

    def sentence(self, as_of, option_id, data):
        item = candidate(as_of, data)
        params = dict(item["params"], **option(item, option_id)["params"])
        return rendered(self.entries[PREFIX + "option." + option_id + ".result"], params, self.entries)

    def test_every_overdue_shipment_chased_says_0_overdue_shipments_are_marked_as_chased(self):
        uids = flagged(FIRST)
        self.assertTrue(uids)
        data = marked(set(uids))
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertTrue(self.sentence(FIRST, option_id, data).endswith(" 0 overdue shipments are marked as chased."))

    def test_some_chased_says_how_many_the_approve_marks(self):
        data = marked({flagged(SECOND)[0]})
        expected = " %d overdue shipments are marked as chased." % (named(SECOND, "overdue.shipments") - 1)
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertTrue(self.sentence(SECOND, option_id, data).endswith(expected))

    def test_with_no_mark_the_sentence_counts_every_overdue_shipment(self):
        expected = " %d overdue shipments are marked as chased." % named(SECOND, "chased.shipments")
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertTrue(self.sentence(SECOND, option_id, tables()).endswith(expected))


class NotAnInstantTest(unittest.TestCase):
    AS_OF = SECOND

    def test_a_mark_that_is_not_an_instant_is_left_out_of_the_plan_and_the_count_as_the_job_leaves_it_out(self):
        uids = flagged(self.AS_OF)
        self.assertGreater(len(uids), 1)
        data = marked({uids[0]}, "yesterday")
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertEqual([operation["uid"] for operation in planned(self.AS_OF, option_id, data)["operations"]], uids[1:])
                self.assertEqual(chased_count(self.AS_OF, option_id, data), named(self.AS_OF, "overdue.shipments") - 1)
        unmarked = chase_overdue_shipments.figures(tables(), context(self.AS_OF))["listed.order"].split()
        listed = chase_overdue_shipments.figures(data, context(self.AS_OF))["listed.order"].split()
        self.assertIn(uids[0], unmarked)
        self.assertNotIn(uids[0], listed)
        self.assertTrue(set(uids[1:]) <= set(listed))
        rows = candidate(self.AS_OF, data)["rows"]["rows"]
        overdue = [row for row in rows[1:] if row["cells"][3] == {"key": short_today.OVERDUE}]
        self.assertEqual(len(overdue), len(uids))
        self.assertTrue(all("chasedAt" not in row for row in rows))


class NoMarkTest(unittest.TestCase):
    def test_with_no_mark_every_overdue_shipment_is_chased_and_every_count_is_the_expected_one(self):
        for as_of in DATES:
            uids = flagged(as_of)
            for option_id in OPTIONS:
                with self.subTest(as_of=as_of, option=option_id):
                    self.assertEqual([operation["uid"] for operation in planned(as_of, option_id)["operations"]], uids)
                    self.assertEqual(chased_count(as_of, option_id, tables()), named(as_of, "chased.shipments"))
            self.assertEqual(figure(as_of, tables(), "chased.shipments"), named(as_of, "chased.shipments"))
            self.assertEqual(figure(as_of, tables(), "chased.units"), named(as_of, "chased.units"))


if __name__ == "__main__":
    unittest.main()
