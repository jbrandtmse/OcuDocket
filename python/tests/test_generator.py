"""Tier 1: the dataset generator (python/ocudocket_tools/generator.py). It pins the layout against the supplied dataset's manifest
and cached files, the manifest the generator writes, the determinism of the bytes, the shape of every column against the supplied
file's column, the size of every table, the tool's contract (the arguments of main, a plain result, the standard library only),
and the generated dataset read by the rules core: the one-price rule, the five decisions and the sales figures. Needs the host
cache of the supplied dataset (ci/dataset.py fetch). It starts no instance."""
import ast
import csv
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
import unittest.mock
from datetime import date
from decimal import Decimal

from ocudocket import plugins
from ocudocket.engine import figures
from ocudocket.plain import to_plain
from ocudocket_io import csv_files, manifest
from ocudocket_tools import generator
from tests import dataset_cache

ROOT = dataset_cache.ROOT
TOOL_FILE = os.path.join(ROOT, "python", "ocudocket_tools", "generator.py")
CASES = (("1", "2026-12-11"), ("21", "2026-12-11"), ("5", "2027-03-03"))
HORIZONS = (("2026-12-11", "2027-01-31"), ("2027-01-31", "2027-02-28"), ("2026-11-30", "2026-12-31"), ("2024-12-31", "2025-01-31"))
FOUR = ("purchaseOrders.csv", "supplyShipments.csv", "salesOrders.csv", "productInventory.csv")
PYTHON_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VOCABULARY = ("Status", "Type", "UoM", "UnitOfMeasure", "QuantityUOM", "Currency", "ValueCurrency", "TransportMode", "IsAlternate", "Category")
KINDS = ("shipping-rule", "stop-buying", "order-short-parts", "move-suppliers", "short-today")
KEYS = ["name", "snapshotDate", "horizon", "generator", "files"]
ID_FORMAT = re.compile(r"^[a-z0-9]+([.-][a-z0-9]+)*$")
# The name columns that the generator draws from the seed. products.csv and suppliers.csv are not here: their rows keep the supplied
# dataset's ids and names, because the text catalogs word every part, basket and supplier by its id.
NAME_COLUMNS = (("customers.csv", "Name"), ("carriers.csv", "Name"))


def kind_of(value):
    """The kind of a cell: empty, quoted (a cell the CSV writer must quote), integer, one-place decimal, two-place decimal, date,
    date and time, or other."""
    if value == "":
        return "empty"
    if any(mark in value for mark in ",\"\r\n"):
        return "quoted"
    for name, pattern in (
        ("integer", r"-?[0-9]+"),
        ("decimal1", r"-?[0-9]+\.[0-9]"),
        ("decimal2", r"-?[0-9]+\.[0-9]{2}"),
        ("date", r"[0-9]{4}-[0-9]{2}-[0-9]{2}"),
        ("datetime", r"[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}"),
    ):
        if re.fullmatch(pattern, value):
            return name
    return "other"


def read_file(folder, name):
    """(header, rows) of a CSV file of the folder, as lists of text."""
    with open(os.path.join(folder, name), newline="", encoding="utf-8") as handle:
        found = list(csv.reader(handle))
    return found[0], found[1:]


def read_bytes(folder):
    """{name: bytes} of every file of the folder."""
    found = {}
    for name in sorted(os.listdir(folder)):
        with open(os.path.join(folder, name), "rb") as handle:
            found[name] = handle.read()
    return found


def differing(first, second):
    """The names whose bytes differ between two read_bytes results (a name only one has counts), so that a failed comparison names
    files and never prints their bytes."""
    return sorted(name for name in set(first) | set(second) if first.get(name) != second.get(name))


def supplied():
    """The cached supplied dataset's load folder and its manifest's entries."""
    return dataset_cache.load_folder(), manifest.load(dataset_cache.SUPPLIED)["files"]


class Built(unittest.TestCase):
    """The three test cases, each generated into its own temporary folder once for the class."""

    @classmethod
    def setUpClass(cls):
        cls.folders = {}
        cls.results = {}
        for seed, day in CASES:
            holder = tempfile.TemporaryDirectory()
            cls.addClassCleanup(holder.cleanup)
            folder = os.path.join(holder.name, "dataset")
            cls.results[(seed, day)] = generator.main([seed, day, folder])
            cls.folders[(seed, day)] = folder


class Layout(Built):
    def test_the_layout_is_the_supplied_manifests_files_in_order(self):
        _, entries = supplied()
        self.assertEqual([(file, table, loader) for file, table, loader, _ in generator.LAYOUT], [(one["file"], one["table"], one["loader"]) for one in entries])
        self.assertEqual(len(generator.LAYOUT), 17)

    def test_every_header_line_is_the_supplied_files(self):
        folder, entries = supplied()
        for case, made in self.folders.items():
            for entry in entries:
                with self.subTest(case=case, file=entry["file"]):
                    with open(os.path.join(folder, entry["file"]), newline="", encoding="utf-8") as handle:
                        wanted = handle.readline().rstrip("\r\n")
                    with open(os.path.join(made, entry["file"]), newline="", encoding="utf-8") as handle:
                        self.assertEqual(handle.readline(), wanted + "\n")

    def test_the_folder_holds_the_manifest_and_the_17_files_only(self):
        for case, made in self.folders.items():
            with self.subTest(case=case):
                self.assertEqual(sorted(os.listdir(made)), sorted(list(generator.FILES) + ["manifest.json"]))

    def test_the_horizon_is_the_last_day_of_the_month_after(self):
        for snapshot, wanted in HORIZONS:
            with self.subTest(snapshot=snapshot):
                self.assertEqual(generator.horizon(date.fromisoformat(snapshot)).isoformat(), wanted)


class Manifest(Built):
    def test_the_manifest_has_the_keys_in_order_and_no_source_or_hash(self):
        for case, made in self.folders.items():
            with self.subTest(case=case):
                with open(os.path.join(made, "manifest.json"), encoding="utf-8") as handle:
                    found = json.load(handle)
                seed, day = case
                self.assertEqual(list(found), KEYS)
                self.assertEqual(found["name"], "Generated dataset, seed %s" % seed)
                self.assertEqual(found["snapshotDate"], day)
                self.assertEqual(found["horizon"], generator.horizon(date.fromisoformat(day)).isoformat())
                self.assertEqual(found["generator"], {"tool": "ocudocket_tools.generator", "seed": seed})
                self.assertNotIn("source", found)
                for entry in found["files"]:
                    self.assertEqual(sorted(entry), ["file", "loader", "rows", "table"])
                    self.assertNotIn("sha256", entry)

    def test_the_readers_take_the_folder_and_each_count_is_the_files_data_rows(self):
        for case, made in self.folders.items():
            with self.subTest(case=case):
                loaded = manifest.load(made)
                tables = csv_files.read(made)
                self.assertEqual(list(tables), [entry["table"] for entry in loaded["files"]])
                for entry in loaded["files"]:
                    header, rows = read_file(made, entry["file"])
                    self.assertEqual(entry["rows"], len(rows), entry["file"])
                    self.assertEqual(len(tables[entry["table"]]), len(rows), entry["file"])
                    self.assertTrue(all(len(row) == len(header) for row in rows), entry["file"])

    def test_the_name_columns_copy_no_supplied_name(self):
        """Every generated name column (customers and carriers) differs from the supplied dataset's."""
        folder, _ = supplied()
        for file, column in NAME_COLUMNS:
            header, rows = read_file(folder, file)
            taken = {row[header.index(column)] for row in rows}
            for case, made in self.folders.items():
                header, rows = read_file(made, file)
                found = {row[header.index(column)] for row in rows}
                self.assertEqual(taken & found, set(), "%s %s %s" % (case, file, column))

    def test_every_seed_names_the_8_baskets_and_6_suppliers_as_the_supplied_dataset_does(self):
        """Each seed's basket rows (the Product rows of products.csv) and supplier rows keep the supplied rows' id and name, in order."""
        folder, _ = supplied()
        header, rows = read_file(folder, "products.csv")
        baskets = [(row[header.index("ID")], row[header.index("Name")]) for row in rows if row[header.index("Type")] == "Product"]
        header, rows = read_file(folder, "suppliers.csv")
        suppliers = [(row[header.index("ID")], row[header.index("Name")]) for row in rows]
        self.assertEqual(len(baskets), generator.BASKETS)
        self.assertEqual(len(suppliers), generator.SUPPLIERS)
        for seed in range(1, 301):
            made = generator.generate(str(seed), date(2026, 12, 11))
            self.assertEqual([(row[0], row[1]) for row in made["products.csv"] if row[2] == "Product"], baskets, "seed %d" % seed)
            self.assertEqual([(row[0], row[1]) for row in made["suppliers.csv"]], suppliers, "seed %d" % seed)

    def test_every_seed_names_the_16_parts_as_the_supplied_dataset_does(self):
        """Each seed's part rows keep the supplied rows' id, name, category and family."""
        folder, _ = supplied()
        header, rows = read_file(folder, "products.csv")
        columns = [header.index(name) for name in ("ID", "Name", "Category", "Family")]
        parts = [tuple(row[column] for column in columns) for row in rows if row[header.index("Type")] == "Part"]
        self.assertEqual(len(parts), generator.PARTS)
        for seed in range(1, 301):
            generated = generator.generate(str(seed), date(2026, 12, 11))["products.csv"]
            made = [tuple(row[column] for column in columns) for row in generated if row[header.index("Type")] == "Part"]
            self.assertEqual(made, parts, "seed %d" % seed)


class Determinism(Built):
    def test_two_runs_give_identical_folders(self):
        for (seed, day), made in self.folders.items():
            with self.subTest(seed=seed, day=day), tempfile.TemporaryDirectory() as again:
                generator.main([seed, day, os.path.join(again, "other")])
                self.assertEqual(differing(read_bytes(os.path.join(again, "other")), read_bytes(made)), [])

    def test_a_rerun_with_other_inputs_rewrites_every_file(self):
        with tempfile.TemporaryDirectory() as again:
            target = os.path.join(again, "dataset")
            generator.main(["8", "2026-12-11", target])
            generator.main(["1", "2026-12-11", target])
            self.assertEqual(differing(read_bytes(target), read_bytes(self.folders[("1", "2026-12-11")])), [])

    def test_the_bytes_do_not_depend_on_the_string_hash_seed(self):
        made = []
        with tempfile.TemporaryDirectory() as again:
            for number, hashseed in enumerate(("11", "22")):
                target = os.path.join(again, "run%d" % number)
                env = {"PYTHONHASHSEED": hashseed, "PYTHONDONTWRITEBYTECODE": "1"}
                code = "import sys; sys.path.insert(0, %r); from ocudocket_tools import generator; generator.main(sys.argv[1:])" % PYTHON_ROOT
                done = subprocess.run([sys.executable, "-B", "-c", code, "1", "2026-12-11", target], env=env, capture_output=True, text=True)
                self.assertEqual(done.returncode, 0, done.stderr)
                made.append(read_bytes(target))
        self.assertEqual(differing(made[0], made[1]), [])
        self.assertEqual(differing(made[0], read_bytes(self.folders[("1", "2026-12-11")])), [])

    def test_another_seed_and_another_date_change_the_four_files(self):
        base = read_bytes(self.folders[("1", "2026-12-11")])
        for case in (("21", "2026-12-11"), ("5", "2027-03-03")):
            other = read_bytes(self.folders[case])
            for name in FOUR:
                self.assertTrue(base[name] != other[name], "%s %s" % (case, name))
        with tempfile.TemporaryDirectory() as again:
            generator.main(["1", "2027-03-03", os.path.join(again, "other")])
            other = read_bytes(os.path.join(again, "other"))
            for name in FOUR:
                self.assertTrue(base[name] != other[name], "date %s" % name)

    def test_each_file_is_utf8_with_no_bom_no_cr_and_a_final_lf(self):
        for case, made in self.folders.items():
            for name, data in read_bytes(made).items():
                with self.subTest(case=case, file=name):
                    data.decode("utf-8")
                    self.assertFalse(data.startswith(b"\xef\xbb\xbf"))
                    self.assertNotIn(b"\r", data)
                    self.assertTrue(data.endswith(b"\n"))

    def test_a_rerun_into_the_same_folder_is_identical(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "dataset")
            generator.main(["7", "2026-12-11", target])
            first = read_bytes(target)
            generator.main(["7", "2026-12-11", target])
            self.assertEqual(differing(read_bytes(target), first), [])
            self.assertEqual(len(first), 18)


class Shapes(Built):
    def test_every_column_holds_only_kinds_the_supplied_column_holds(self):
        folder, entries = supplied()
        for entry in entries:
            header, rows = read_file(folder, entry["file"])
            wanted = [{kind_of(row[number]) for row in rows} for number in range(len(header))]
            for case, made in self.folders.items():
                got_header, got_rows = read_file(made, entry["file"])
                self.assertEqual(got_header, header)
                for number, column in enumerate(header):
                    kinds = {kind_of(row[number]) for row in got_rows}
                    self.assertLessEqual(kinds, wanted[number], "%s %s %s" % (case, entry["file"], column))

    def test_the_vocabulary_columns_hold_only_the_supplied_values(self):
        folder, entries = supplied()
        checked = 0
        for entry in entries:
            header, rows = read_file(folder, entry["file"])
            for column in VOCABULARY:
                if column not in header:
                    continue
                allowed = {row[header.index(column)] for row in rows}
                for case, made in self.folders.items():
                    _, got_rows = read_file(made, entry["file"])
                    self.assertLessEqual({row[header.index(column)] for row in got_rows}, allowed, "%s %s %s" % (case, entry["file"], column))
                    checked += 1
        self.assertGreater(checked, 20)

    def test_each_table_is_between_a_quarter_and_double_the_supplied_rows(self):
        _, entries = supplied()
        for case, result in self.results.items():
            made = {one["file"]: one["rows"] for one in result["files"]}
            for entry in entries:
                with self.subTest(case=case, file=entry["file"]):
                    self.assertGreaterEqual(made[entry["file"]], max(1, entry["rows"] // 4))
                    self.assertLessEqual(made[entry["file"]], entry["rows"] * 2)


class Rows(Built):
    """What the data plan states for every dataset, read from the files."""

    def tables(self, case):
        return csv_files.read(self.folders[case])

    def test_every_reference_exists_and_every_required_date_is_there(self):
        for case in self.folders:
            with self.subTest(case=case):
                t = self.tables(case)
                orders = {row["ID"]: row for row in t["SC_Data.PurchaseOrder"]}
                lines = {row["ID"]: row for row in t["SC_Data.PurchaseOrderLine"]}
                shipments = {row["ID"]: row for row in t["SC_Data.SupplyShipment"]}
                for row in t["SC_Data.PurchaseOrderLine"]:
                    self.assertIn(row["OrderId"], orders)
                for row in t["SC_Data.SupplyShipmentLine"]:
                    shipped = shipments[row["ShipmentId"]]
                    self.assertEqual(lines[row["OrderLineId"]]["OrderId"], row["OrderId"])
                    self.assertEqual(lines[row["OrderLineId"]]["lineNumber"], row["OrderLineNumber"])
                    self.assertNotEqual(shipped["ShipDate"], "")
                    if shipped["DeliveryDate"] != "":
                        self.assertNotEqual(orders[row["OrderId"]]["PlacedDate"], "")
                for row in shipments.values():
                    self.assertNotEqual(row["ShipDate"], "")
                    if row["DeliveryDate"] != "":
                        self.assertNotEqual(row["RequestedDeliveryDate"], "")
                sales_orders = {row["ID"] for row in t["SC_Data.SalesOrder"]}
                sales_lines = {row["ID"]: row for row in t["SC_Data.SalesOrderLine"]}
                sales_shipments = {row["ID"] for row in t["SC_Data.SalesShipment"]}
                for row in t["SC_Data.SalesOrderLine"]:
                    self.assertIn(row["OrderId"], sales_orders)
                for row in t["SC_Data.SalesShipmentLine"]:
                    self.assertIn(row["ShipmentId"], sales_shipments)
                    self.assertEqual(sales_lines[row["OrderLineId"]]["OrderId"], row["OrderId"])
                for row in t["SC_Data.SalesShipment"]:
                    self.assertNotEqual(row["ShipDate"], "")
                for row in t["SC_Data.ProductInventory"]:
                    self.assertNotEqual(row["ExpirationDate"], "")
                    self.assertEqual(kind_of(row["Quantity"]), "integer")
                for row in t["SC_Data.BOM"]:
                    self.assertIn(row["IsAlternate"], ("0", "1"))
                for row in t["SC_Data.DemandPlan"]:
                    self.assertRegex(row["PeriodLength"], r"^[1-9][0-9]*$")

    def test_every_id_is_unique_and_every_foreign_key_names_a_row_that_exists(self):
        keys = (
            ("SC_Data.Customer", "PrimaryLocation", "SC_Data.Location"),
            ("SC_Data.Supplier", "PrimaryLocation", "SC_Data.Location"),
            ("SC_Data.DemandPlan", "Product", "SC_Data.Product"),
            ("SC_Data.DemandPlan", "Location", "SC_Data.Location"),
            ("SC_Data.InventoryThreshold", "LocationId", "SC_Data.Location"),
            ("SC_Data.InventoryThreshold", "ProductId", "SC_Data.Product"),
            ("SC_Data.ProductInventory", "LocationId", "SC_Data.Location"),
            ("SC_Data.ProductInventory", "ProductId", "SC_Data.Product"),
            ("SC_Data.BOM", "ProductId", "SC_Data.Product"),
            ("SC_Data.BOM", "ItemId", "SC_Data.Product"),
            ("SC_Data.PurchaseOrder", "SupplierId", "SC_Data.Supplier"),
            ("SC_Data.PurchaseOrder", "ShipTo", "SC_Data.Location"),
            ("SC_Data.PurchaseOrderLine", "ProductId", "SC_Data.Product"),
            ("SC_Data.SupplyShipment", "SupplierId", "SC_Data.Supplier"),
            ("SC_Data.SupplyShipment", "CarrierID", "SC_Data.Carrier"),
            ("SC_Data.SupplyShipment", "OriginId", "SC_Data.Location"),
            ("SC_Data.SupplyShipment", "DestinationId", "SC_Data.Location"),
            ("SC_Data.SupplyShipmentLine", "ShipmentId", "SC_Data.SupplyShipment"),
            ("SC_Data.SupplyShipmentLine", "OrderId", "SC_Data.PurchaseOrder"),
            ("SC_Data.SupplyShipmentLine", "ProductId", "SC_Data.Product"),
            ("SC_Data.SalesOrder", "CustomerId", "SC_Data.Customer"),
            ("SC_Data.SalesOrder", "ShipTo", "SC_Data.Location"),
            ("SC_Data.SalesOrderLine", "OrderId", "SC_Data.SalesOrder"),
            ("SC_Data.SalesOrderLine", "ProductId", "SC_Data.Product"),
            ("SC_Data.SalesShipment", "CustomerId", "SC_Data.Customer"),
            ("SC_Data.SalesShipment", "CarrierID", "SC_Data.Carrier"),
            ("SC_Data.SalesShipment", "OriginId", "SC_Data.Location"),
            ("SC_Data.SalesShipment", "DestinationId", "SC_Data.Location"),
            ("SC_Data.SalesShipmentLine", "ShipmentId", "SC_Data.SalesShipment"),
            ("SC_Data.SalesShipmentLine", "OrderId", "SC_Data.SalesOrder"),
            ("SC_Data.SalesShipmentLine", "ProductId", "SC_Data.Product"),
        )
        for case in self.folders:
            with self.subTest(case=case):
                t = self.tables(case)
                ids = {}
                for table, rows in t.items():
                    first = list(rows[0])[0]
                    found = [row[first] for row in rows]
                    self.assertEqual(len(found), len(set(found)), "%s repeats an ID" % table)
                    ids[table] = set(found)
                for table, column, target in keys:
                    for row in t[table]:
                        self.assertIn(row[column], ids[target], "%s.%s" % (table, column))
                products = {row["ID"]: row["Type"] for row in t["SC_Data.Product"]}
                for table, of in (("SC_Data.SupplyShipmentLine", "SC_Data.PurchaseOrderLine"), ("SC_Data.SalesShipmentLine", "SC_Data.SalesOrderLine")):
                    lines = {row["ID"]: row for row in t[of]}
                    for row in t[table]:
                        line = lines[row["OrderLineId"]]
                        self.assertEqual(row["ProductId"], line["ProductId"], table)
                        self.assertEqual(row["OrderLineNumber"], line["lineNumber"], table)
                for row in t["SC_Data.PurchaseOrderLine"]:
                    self.assertEqual(products[row["ProductId"]], "Part")

    def test_each_part_has_one_unit_price_and_a_value_that_is_quantity_times_price(self):
        for case in self.folders:
            with self.subTest(case=case):
                prices = {}
                for row in self.tables(case)["SC_Data.PurchaseOrderLine"]:
                    value, quantity = Decimal(row["Value"]), Decimal(row["Quantity"])
                    price = value / quantity
                    self.assertEqual(prices.setdefault(row["ProductId"], price), price, row["ProductId"])
                    self.assertEqual(quantity * price, value)
                self.assertEqual(len(prices), 16)

    def test_part_basket_and_supplier_ids_make_figure_names(self):
        for case in self.folders:
            t = self.tables(case)
            ids = [row["ID"] for table in ("SC_Data.Product", "SC_Data.Supplier") for row in t[table]]
            self.assertEqual(len(ids), 24 + 6)
            for ident in ids:
                self.assertRegex(ident.lower(), ID_FORMAT)

    def test_the_dates_stay_in_the_story_around_the_snapshot_date(self):
        for (seed, day), made in self.folders.items():
            with self.subTest(seed=seed, day=day):
                today = date.fromisoformat(day)
                t = csv_files.read(made)
                expiries = [date.fromisoformat(row["ExpirationDate"][:10]) for row in t["SC_Data.ProductInventory"]]
                self.assertTrue(any(one < today for one in expiries), "a lot has expired")
                self.assertTrue(any(22 <= (one - today).days <= 28 for one in expiries), "a lot expires 22 to 28 days on")
                self.assertTrue(any((one - today).days > 21 for one in expiries))
                for row in t["SC_Data.SupplyShipment"] + t["SC_Data.SalesShipment"]:
                    if row["DeliveryDate"] != "":
                        self.assertLess(date.fromisoformat(row["DeliveryDate"][:10]), today)
                    else:
                        self.assertLessEqual(date.fromisoformat(row["ShipDate"][:10]), today)
                self.assertTrue(any(row["Status"] == "Open" for row in t["SC_Data.PurchaseOrder"]))
                self.assertTrue(any(row["Status"] in ("Open", "PartialShip") for row in t["SC_Data.SalesOrder"]))

    def test_an_order_is_placed_before_it_ships_and_a_sales_shipment_keeps_its_orders_committed_date(self):
        for case in self.folders:
            with self.subTest(case=case):
                t = self.tables(case)
                for orders, shipments, lines in (
                    ("SC_Data.PurchaseOrder", "SC_Data.SupplyShipment", "SC_Data.SupplyShipmentLine"),
                    ("SC_Data.SalesOrder", "SC_Data.SalesShipment", "SC_Data.SalesShipmentLine"),
                ):
                    placed = {row["ID"]: row for row in t[orders]}
                    shipped = {row["ID"]: row for row in t[shipments]}
                    for row in placed.values():
                        self.assertLessEqual(row["PlacedDate"], row["RequestShipDate"], orders)
                    for row in t[lines]:
                        order, shipment = placed[row["OrderId"]], shipped[row["ShipmentId"]]
                        self.assertLessEqual(order["PlacedDate"], shipment["ShipDate"][:10], lines)
                        if shipment["DeliveryDate"] != "":
                            self.assertLessEqual(shipment["ShipDate"], shipment["DeliveryDate"], shipments)
                        if orders == "SC_Data.SalesOrder":
                            self.assertEqual(shipment["CommittedDeliveryDate"][:10], order["CommittedDeliveryDate"], shipments)


class RulesCore(Built):
    """The rules core reads each generated folder through ocudocket_io.csv_files and decides."""

    def context(self, seed, day):
        return {"dataset": "generated-%s" % seed, "asOf": day, "horizon": generator.horizon(date.fromisoformat(day)).isoformat(), "settings": {"minimum-days": "21"}}

    def test_no_part_is_set_aside_and_every_decision_is_raised(self):
        listed = plugins.scan(["0", "1", "2a", "3"])
        for (seed, day), made in self.folders.items():
            with self.subTest(seed=seed, day=day):
                tables = csv_files.read(made)
                self.assertEqual(plugins.unpriced(tables), [])
                found = plugins.detect(listed, tables, self.context(seed, day), None)
                decisions = sorted(one["kind"] for one in found if one["group"] == "kinds")
                self.assertGreaterEqual(len(decisions), 1)
                self.assertEqual(sorted(set(decisions)), sorted(KINDS))

    def test_the_sales_figures_are_worked_over_the_generated_tables(self):
        for (seed, day), made in self.folders.items():
            with self.subTest(seed=seed, day=day):
                found = figures.figures(csv_files.read(made), self.context(seed, day))
                self.assertIn("sales.late-orders", found)
                self.assertIn("sales.revenue.ordered", found)
                self.assertGreater(found["sales.late-orders"], 0)
                self.assertEqual(sum(1 for name in found if name.startswith("sales.revenue.ordered.")), 8)


class Main(unittest.TestCase):
    def test_a_new_folder_is_made_and_the_result_lists_the_17_files(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "new", "dataset")
            result = generator.main(["7", "2026-12-11", target])
            self.assertEqual(result["horizon"], "2027-01-31")
            self.assertEqual(result["folder"], target)
            self.assertEqual([one["file"] for one in result["files"]], list(generator.FILES))
            self.assertEqual(sorted(os.listdir(target)), sorted(list(generator.FILES) + ["manifest.json"]))

    def test_the_result_is_plain_and_is_the_manifests_files_without_the_loader(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "dataset")
            result = generator.main(["7", "2026-12-11", target])
            self.assertEqual(to_plain(result, "x"), result)
            for one in result["files"]:
                self.assertIsInstance(one["rows"], int)
                self.assertNotIsInstance(one["rows"], bool)
            loaded = manifest.load(target)["files"]
            self.assertEqual(result["files"], [{key: one[key] for key in ("file", "table", "rows")} for one in loaded])

    def test_main_takes_three_text_arguments(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "dataset")
            for args in ([], ["7", "2026-12-11"], ["7", "2026-12-11", target, "x"], ["7", 20261211, target], ["7", "2026-12-11", None], "7", None, ("7", "2026-12-11", 1)):
                with self.subTest(args=args):
                    self.assertRaisesRegex(ValueError, "three text arguments", generator.main, args)
            self.assertFalse(os.path.exists(target))

    def test_a_bad_seed_names_the_seed_and_writes_nothing(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "dataset")
            for seed in ("07", "-1", "x", "1234567890", "", "1.5", " 1", "1\n"):
                with self.subTest(seed=seed):
                    with self.assertRaises(ValueError) as caught:
                        generator.main([seed, "2026-12-11", target])
                    self.assertIn("seed", str(caught.exception))
                    self.assertIn("seed %r " % seed, str(caught.exception))
                    self.assertFalse(os.path.exists(target))
            for seed in ("0", "1", "123456789"):
                with self.subTest(seed=seed), tempfile.TemporaryDirectory() as again:
                    generator.main([seed, "2026-12-11", os.path.join(again, "x")])

    def test_a_bad_date_names_the_date_and_writes_nothing(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "dataset")
            for text in ("2026-02-30", "2026-1-5", "1999-12-31", "2100-01-01", "", "2026-12-11 ", "20261211", "2026-13-01"):
                with self.subTest(text=text):
                    with self.assertRaises(ValueError) as caught:
                        generator.main(["7", text, target])
                    self.assertIn("snapshot date %r " % text, str(caught.exception))
                    self.assertFalse(os.path.exists(target))
            for text in ("2000-01-01", "2099-12-31", "2028-02-29"):
                with self.subTest(text=text), tempfile.TemporaryDirectory() as again:
                    generator.main(["7", text, os.path.join(again, "x")])

    def test_a_folder_with_a_foreign_entry_is_refused_and_left_alone(self):
        with tempfile.TemporaryDirectory() as holder:
            with open(os.path.join(holder, "notes.txt"), "w", encoding="utf-8") as handle:
                handle.write("mine\n")
            with self.assertRaises(ValueError) as caught:
                generator.main(["7", "2026-12-11", holder])
            self.assertIn(holder, str(caught.exception))
            self.assertIn("notes.txt", str(caught.exception))
            self.assertEqual(os.listdir(holder), ["notes.txt"])
            with self.assertRaises(ValueError) as again:
                generator.main(["7", "2026-02-30", holder])
            self.assertIn("2026-02-30", str(again.exception))

    def test_the_seed_and_the_date_are_checked_before_the_folder_is_looked_at(self):
        with tempfile.TemporaryDirectory() as holder:
            with open(os.path.join(holder, "notes.txt"), "w", encoding="utf-8") as handle:
                handle.write("mine\n")
            alone = os.path.join(holder, "alone")
            with open(alone, "w", encoding="utf-8") as handle:
                handle.write("x\n")
            for folder in (holder, alone):
                for args, named in ((["07", "2026-12-11", folder], "seed '07' "), (["7", "2026-02-30", folder], "snapshot date '2026-02-30' ")):
                    with self.subTest(folder=folder, named=named):
                        with self.assertRaises(ValueError) as caught:
                            generator.main(args)
                        self.assertIn(named, str(caught.exception))
                        self.assertNotIn("notes.txt", str(caught.exception))
                        self.assertNotIn("not a folder", str(caught.exception))
            self.assertEqual(sorted(os.listdir(holder)), ["alone", "notes.txt"])

    def test_an_empty_folder_argument_is_a_value_error_and_writes_nothing(self):
        with tempfile.TemporaryDirectory() as holder:
            before = os.getcwd()
            os.chdir(holder)
            try:
                self.assertRaisesRegex(ValueError, "folder is empty", generator.main, ["7", "2026-12-11", ""])
                self.assertEqual(os.listdir(holder), [])
            finally:
                os.chdir(before)

    def test_a_folder_that_is_a_file_or_holds_a_folder_of_a_file_name_is_refused(self):
        with tempfile.TemporaryDirectory() as holder:
            alone = os.path.join(holder, "alone")
            with open(alone, "w", encoding="utf-8") as handle:
                handle.write("x\n")
            self.assertRaisesRegex(ValueError, "not a folder", generator.main, ["7", "2026-12-11", alone])
            target = os.path.join(holder, "dataset")
            os.makedirs(os.path.join(target, "carriers.csv"))
            self.assertRaisesRegex(ValueError, "carriers.csv", generator.main, ["7", "2026-12-11", target])
            self.assertEqual(os.listdir(target), ["carriers.csv"])

    def test_the_module_names_its_step_as_a_string_literal(self):
        self.assertEqual(generator.STEP, "second-dataset")
        with open(TOOL_FILE, encoding="utf-8") as handle:
            tree = ast.parse(handle.read())
        steps = [node.value for node in tree.body if isinstance(node, ast.Assign) and [t.id for t in node.targets if isinstance(t, ast.Name)] == ["STEP"]]
        self.assertEqual(len(steps), 1)
        self.assertIsInstance(steps[0], ast.Constant)
        self.assertEqual(steps[0].value, "second-dataset")


class FolderWrite(unittest.TestCase):
    """A run that fails before its moves leaves the folder as it was, and a dot entry beside the files is not a foreign one."""

    def snapshot(self, folder):
        found = {}
        for name in sorted(os.listdir(folder)):
            with open(os.path.join(folder, name), "rb") as handle:
                found[name] = handle.read()
        return found

    def test_a_run_that_fails_on_its_5th_file_leaves_the_earlier_files_byte_for_byte_and_no_staging_folder(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "dataset")
            generator.main(["1", "2026-12-11", target])
            before = self.snapshot(target)
            self.assertEqual(len(before), 18)
            real = csv.writer
            calls = []

            def failing(handle, *args, **kwargs):
                calls.append(1)
                if len(calls) == 5:
                    raise OSError("disk full")
                return real(handle, *args, **kwargs)

            with unittest.mock.patch.object(generator.csv, "writer", failing):
                with self.assertRaises(OSError):
                    generator.main(["2", "2026-12-12", target])
            self.assertEqual(len(calls), 5)
            self.assertEqual(self.snapshot(target), before)
            self.assertEqual(sorted(os.listdir(target)), sorted(before))

    def test_a_run_that_fails_into_a_new_folder_leaves_the_folder_with_no_file(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "dataset")
            with unittest.mock.patch.object(generator.csv, "writer", side_effect=OSError("denied")):
                with self.assertRaises(OSError):
                    generator.main(["1", "2026-12-11", target])
            self.assertEqual(os.listdir(target), [])

    def test_a_good_run_leaves_the_18_files_and_no_staging_folder(self):
        with tempfile.TemporaryDirectory() as holder:
            target = os.path.join(holder, "dataset")
            generator.main(["1", "2026-12-11", target])
            generator.main(["2", "2026-12-11", target])
            self.assertEqual(sorted(os.listdir(target)), sorted(list(generator.FILES) + ["manifest.json"]))

    def test_a_dot_entry_in_the_folder_is_written_beside_and_left(self):
        with tempfile.TemporaryDirectory() as holder:
            with open(os.path.join(holder, ".DS_Store"), "wb") as handle:
                handle.write(b"finder")
            os.makedirs(os.path.join(holder, ".cache"))
            generator.main(["1", "2026-12-11", holder])
            self.assertEqual(sorted(os.listdir(holder)), sorted([".DS_Store", ".cache"] + list(generator.FILES) + ["manifest.json"]))
            with open(os.path.join(holder, ".DS_Store"), "rb") as handle:
                self.assertEqual(handle.read(), b"finder")

    def test_a_foreign_file_with_no_dot_still_refuses(self):
        with tempfile.TemporaryDirectory() as holder:
            with open(os.path.join(holder, ".DS_Store"), "wb") as handle:
                handle.write(b"finder")
            with open(os.path.join(holder, "notes.txt"), "wb") as handle:
                handle.write(b"mine")
            with self.assertRaises(ValueError) as caught:
                generator.main(["1", "2026-12-11", holder])
            self.assertIn("notes.txt", str(caught.exception))
            self.assertEqual(sorted(os.listdir(holder)), [".DS_Store", "notes.txt"])


class Source(unittest.TestCase):
    def tree(self):
        with open(TOOL_FILE, encoding="utf-8") as handle:
            return ast.parse(handle.read())

    def test_the_tool_imports_only_the_standard_library_it_needs(self):
        names = set()
        for node in ast.walk(self.tree()):
            if isinstance(node, ast.Import):
                names |= {alias.name.split(".")[0] for alias in node.names}
            elif isinstance(node, ast.ImportFrom):
                self.assertEqual(node.level, 0)
                names.add(node.module.split(".")[0])
        self.assertLessEqual(names, {"calendar", "csv", "datetime", "decimal", "json", "os", "random", "re", "shutil", "tempfile"})
        self.assertFalse([name for name in names if name.startswith("ocudocket")])
        self.assertTrue({"csv", "random", "datetime"} <= names)

    def test_the_tool_reads_no_clock(self):
        clocks = {"today", "now", "utcnow", "time", "monotonic", "perf_counter", "fromtimestamp", "utcfromtimestamp", "ctime", "localtime", "gmtime"}
        called = sorted(
            {
                node.func.attr if isinstance(node.func, ast.Attribute) else node.func.id
                for node in ast.walk(self.tree())
                if isinstance(node, ast.Call) and isinstance(node.func, (ast.Attribute, ast.Name))
            }
            & clocks
        )
        self.assertEqual(called, [])

    def test_the_tool_has_no_float_and_no_random_float_uuid_or_hash(self):
        tree = self.tree()
        floats = [node.value for node in ast.walk(tree) if isinstance(node, ast.Constant) and isinstance(node.value, (float, complex))]
        self.assertEqual(floats, [])
        banned = {"float", "random", "uniform", "gauss", "hash", "uuid", "uuid1", "uuid3", "uuid4", "uuid5", "getenv"}
        called = sorted(
            {
                node.func.attr if isinstance(node.func, ast.Attribute) else node.func.id
                for node in ast.walk(tree)
                if isinstance(node, ast.Call) and isinstance(node.func, (ast.Attribute, ast.Name))
            }
            & banned
        )
        self.assertEqual(called, [])
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                self.assertNotIn("uuid", [alias.name for alias in node.names])
            self.assertFalse(isinstance(node, ast.Name) and node.id == "environ")
            self.assertFalse(isinstance(node, ast.Attribute) and node.attr in ("environ", "environb", "urandom", "getpid"))
            if isinstance(node, ast.Import):
                self.assertFalse({"secrets", "locale", "socket"} & {alias.name for alias in node.names})

    def test_the_only_source_of_choice_is_one_seeded_random_instance(self):
        made = [
            ast.unparse(node)
            for node in ast.walk(self.tree())
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "Random"
        ]
        self.assertEqual(made, ["random.Random(int(seed))"])


if __name__ == "__main__":
    unittest.main()
