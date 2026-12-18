"""Tier 1: a row of the short today decision's rows carries chasedAt when its shipment is marked as chased (ocudocket.kinds.short_today
asks the chase overdue shipments job's one reader of the mark, chased_times), and carries none otherwise: not on the total row, not
for a shipment with no mark, and not for a mark that is not an instant. The rows are the checked rows of ocudocket.items. The
shipment is the first one of the job's list on December 11, which carries the short part."""
import copy
import unittest

from ocudocket import items
from ocudocket.engine import deliveries
from ocudocket.jobs import chase_overdue_shipments as job
from ocudocket.kinds import short_today
from tests.test_chase_overdue_shipments import MARK
from tests.test_chase_overdue_shipments import figures as job_figures
from tests.test_short_today import DATES, candidate, context, tables, the_part

AS_OF = DATES[0]
OWNER = short_today.KIND


def marked(uids, value=MARK):
    """A copy of the tables in which the shipments of uids carry a ChasedTime of the value."""
    data = copy.deepcopy(tables())
    for row in data[deliveries.SHIPMENTS]:
        if row["ID"] in uids:
            row["ChasedTime"] = value
    return data


def served(data):
    """The rows of the decision over the tables, with the shipment uid of each row after the total: ([uid], rows)."""
    uids = [each["uid"] for each in short_today._shipments(data, the_part(AS_OF), AS_OF)]
    return uids, items.rows(OWNER, "kinds", candidate(AS_OF, data))["rows"]


class ChasedRowsTest(unittest.TestCase):
    def test_a_marked_shipments_row_carries_its_chased_time_and_no_other_row_does(self):
        taken = job_figures(AS_OF)["listed.order"].split()[0]
        uids, rows = served(marked({taken}))
        self.assertIn(taken, uids)
        self.assertEqual(rows[0]["kind"], "total")
        self.assertEqual({uid: row.get("chasedAt") for uid, row in zip(uids, rows[1:])}, {uid: MARK if uid == taken else None for uid in uids})
        self.assertNotIn("chasedAt", rows[0])

    def test_with_no_mark_no_row_carries_a_chased_time(self):
        uids, rows = served(tables())
        self.assertGreater(len(uids), 1)
        self.assertEqual(len(rows), len(uids) + 1)
        self.assertTrue(all("chasedAt" not in row for row in rows))

    def test_every_marked_shipment_of_the_part_carries_its_own_time(self):
        uids, _ = served(tables())
        data = copy.deepcopy(tables())
        times = {uid: "2026-12-12T09:%02d:00Z" % place for place, uid in enumerate(uids)}
        for row in data[deliveries.SHIPMENTS]:
            if row["ID"] in times:
                row["ChasedTime"] = times[row["ID"]]
        found, rows = served(data)
        self.assertEqual([row["chasedAt"] for row in rows[1:]], [times[uid] for uid in found])
        self.assertEqual(job.chased_times(data)[found[0]], times[found[0]])

    def test_a_mark_that_is_not_an_instant_is_served_with_no_chased_time(self):
        taken = job_figures(AS_OF)["listed.order"].split()[0]
        for value in ("2026-12-12 09:30:00", "yesterday", "2026-12-12", "2026-13-45T25:61:00Z"):
            with self.subTest(value=value):
                uids, rows = served(marked({taken}, value))
                self.assertIn(taken, uids)
                self.assertEqual(len(rows), len(uids) + 1)
                self.assertTrue(all("chasedAt" not in row for row in rows))

    def test_the_marked_shipment_is_the_one_the_job_stops_listing(self):
        taken = job_figures(AS_OF)["listed.order"].split()[0]
        after = job.figures(marked({taken}), context(AS_OF))
        self.assertNotIn(taken, after["listed.order"].split())


if __name__ == "__main__":
    unittest.main()
