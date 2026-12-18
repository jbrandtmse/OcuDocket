"""The dataset generator: a whole dataset of the supplied layout, made from a seed and a snapshot date.

It writes the 17 CSV files of the supplied dataset (the same names, the same header lines, the same columns) and a manifest.json
into one folder. The files are UTF-8 with no byte order mark, LF line endings and a final LF; a cell is quoted only where it must
be. manifest.json has the keys name, snapshotDate, horizon, generator and files, in that order; each file is {file, table, rows,
loader} and rows is its count of data rows. The manifest has no source and no sha256, so ocudocket_io.manifest.load and
ocudocket_io.csv_files.read take the folder as they take the supplied one.

The module imports the standard library only. main(args) takes [seed, snapshot_date, folder], all text: the seed is a whole number
of 1 to 9 digits with no leading zero (0 is allowed), the snapshot date is a real date from 2000-01-01 to 2099-12-31 written
YYYY-MM-DD, and the folder is created when it is missing. A folder that holds an entry other than the 18 names the generator writes
(an entry whose name starts with a dot is left alone) is refused, and nothing is written. The 18 files are written into a staging
folder first and moved into place only when every one is written, so a run that fails before the moves leaves the folder's earlier files as they were. main returns plain data: {name, snapshotDate, horizon, folder, files: [{file, table, rows}]}.

Determinism. The bytes depend only on the seed and the snapshot date: one random.Random(int(seed)) is the only source of choice, it
is asked for integers alone (randrange, choice over a list), money is a Decimal, and nothing reads a clock, the environment, hash(),
a set's order or the locale. IDs are made from the generator's own draws. The tier 1 test runs the module on Python 3.12, the
instance's version.

The data plan. Whatever the seed, the dataset has the same catalog of parts, baskets, recipes and suppliers as the supplied dataset, with
its own orders, stock, shipments, demand, prices and dates. The catalog is 6 suppliers, 8 baskets, 16 parts and the supplied bill of
materials (which parts go in each basket, the packaging in all of them); every supplier supplies every part. The dataset has 3 carriers,
10 customers and 4 to 8 lots a part, and the same story around the snapshot date S, so that each of the five decisions has something to
decide: one part is short today for the sales orders due on or before S; one part runs short after the order lead time; a few parts hold a
lot that expires 22 to 28 days after S; the other parts are covered, and open purchase orders for them can still be stopped or moved off
the two suppliers that deliver late too often (the other four deliver on time at least nine times in ten). Each part has one unit price
over all its purchase order lines. The 16 parts, the 8 baskets, the 6 suppliers and the basket recipes keep the supplied dataset's ids,
names and parts (the text catalogs word each of them by its id); only a recipe's quantities are drawn, from 1 through 4, the range the
supplied recipes use. Every other name and figure comes from the seed. The history is the 20 to 145 days before S: closed purchase and
sales orders with delivered shipments, then a few orders whose shipments are on the way and the open orders. The demand plan covers the
Monday of S's week through the horizon, the last day of the month after S's.
"""
import calendar
import csv
import json
import os
import random
import re
import shutil
import tempfile
from datetime import date, timedelta
from decimal import Decimal

STEP = "second-dataset"

NAME = "Generated dataset, seed %s"
MANIFEST = "manifest.json"
FIRST_DATE = date(2000, 1, 1)
LAST_DATE = date(2099, 12, 31)
SEED_FORMAT = re.compile(r"0|[1-9][0-9]{0,8}")
DATE_FORMAT = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2}")

# The one source of truth for the layout: (file, table, loader, headers) in the order of the supplied dataset's manifest.
LAYOUT = (
    ("carriers.csv", "SC_Data.Carrier", "LoadData", ("ID", "Name", "Type", "Status")),
    ("customers.csv", "SC_Data.Customer", "LoadData", ("ID", "Name", "Type", "Status", "PrimaryLocation")),
    ("demandPlan.csv", "SC_Data.DemandPlan", "LoadData", ("ID", "Product", "Location", "StartDate", "PeriodLength", "Quantity", "QuantityUOM")),
    ("inventoryThresholds.csv", "SC_Data.InventoryThreshold", "LoadData", ("id", "LocationId", "ProductId", "UpperThreshold", "LowerThreshold")),
    (
        "locations.csv",
        "SC_Data.Location",
        "LoadData",
        ("ID", "Name", "Type", "Status", "Street", "City", "State", "Country", "Zip", "Coordinates"),
    ),
    ("productInventory.csv", "SC_Data.ProductInventory", "LoadData", ("id", "LocationId", "ProductId", "Quantity", "UoM", "ExpirationDate")),
    ("products.csv", "SC_Data.Product", "LoadData", ("ID", "Name", "Type", "Brand", "Category", "Family", "ImageUrl")),
    (
        "purchaseOrderLines.csv",
        "SC_Data.PurchaseOrderLine",
        "LoadData",
        ("ID", "OrderId", "lineNumber", "ProductId", "Quantity", "UoM", "Status", "Value", "Currency"),
    ),
    (
        "purchaseOrders.csv",
        "SC_Data.PurchaseOrder",
        "LoadData",
        ("ID", "SupplierId", "Status", "PlacedDate", "ShipTo", "OrderValue", "ValueCurrency", "RequestShipDate", "RequestedDeliveryDate"),
    ),
    (
        "salesOrderLines.csv",
        "SC_Data.SalesOrderLine",
        "LoadData",
        ("ID", "OrderId", "lineNumber", "ProductId", "Quantity", "UoM", "Status", "Value", "Currency"),
    ),
    (
        "salesOrders.csv",
        "SC_Data.SalesOrder",
        "LoadData",
        (
            "ID",
            "CustomerId",
            "Status",
            "Type",
            "PlacedDate",
            "ShipTo",
            "OrderValue",
            "ValueCurrency",
            "RequestShipDate",
            "RequestedDeliveryDate",
            "CommittedShipDate",
            "CommittedDeliveryDate",
        ),
    ),
    (
        "salesShipmentLines.csv",
        "SC_Data.SalesShipmentLine",
        "LoadData",
        ("ID", "ShipmentId", "lineNumber", "OrderLineId", "OrderId", "OrderLineNumber", "ProductId", "Quantity", "UoM"),
    ),
    (
        "salesShipments.csv",
        "SC_Data.SalesShipment",
        "LoadData",
        (
            "ID",
            "CustomerId",
            "Status",
            "CarrierID",
            "OriginId",
            "DestinationId",
            "ShipDate",
            "ETA",
            "DeliveryDate",
            "RequestedDeliveryDate",
            "CommittedDeliveryDate",
            "TransportMode",
            "LatestCoordinate",
        ),
    ),
    ("suppliers.csv", "SC_Data.Supplier", "LoadData", ("ID", "Name", "Type", "Status", "PrimaryLocation")),
    (
        "supplyShipmentLines.csv",
        "SC_Data.SupplyShipmentLine",
        "LoadData",
        ("ID", "ShipmentId", "lineNumber", "OrderLineId", "OrderId", "OrderLineNumber", "ProductId", "Quantity", "UoM"),
    ),
    (
        "supplyShipments.csv",
        "SC_Data.SupplyShipment",
        "LoadData",
        (
            "ID",
            "SupplierId",
            "Status",
            "CarrierID",
            "OriginId",
            "DestinationId",
            "ShipDate",
            "ETA",
            "DeliveryDate",
            "RequestedDeliveryDate",
            "CommittedDeliveryDate",
            "TransportMode",
            "LatestCoordinate",
        ),
    ),
    ("bom.csv", "SC_Data.BOM", "LoadBOM", ("bomid", "ProductId", "ItemId", "ParentItemId", "Quantity", "UnitOfMeasure", "IsAlternate", "SubstituteFor")),
)
FILES = tuple(entry[0] for entry in LAYOUT)
ALLOWED = frozenset(FILES + (MANIFEST,))

WAREHOUSE = "LOC-WARE-001"
CURRENCY = "USD"
EACH = "Each"
SUPPLIERS = 6
CUSTOMERS = 10
BASKETS = 8
PARTS = 16
PACKAGING = PARTS - 1
UNRELIABLE = 2
HISTORY_DAYS = 145
LINE_PATTERN = (1, 1, 1, 2, 2, 3)
SALES_LINE_PATTERN = (1, 2, 2, 3)

# The 6 suppliers' names, in id order (SUP-0001 on) and the 8 baskets' names (PROD001 on). The text catalogs word each supplier and
# each basket by its id, spelled with these names, so every dataset names them so. Their types, brands and families come from the seed.
SUPPLIER_NAMES = (
    "North Pole Confections",
    "Golden Oven Bakery",
    "Cocoa Ridge Chocolatiers",
    "Harvest Hollow Nut Co.",
    "Prairie Crunch Snacks",
    "Ribbon & Box Packaging",
)
BASKET_NAMES = (
    "Classic Holiday Cookie Basket",
    "Peppermint Lovers Basket",
    "Chocolate Deluxe Basket",
    "Gingerbread House Kit Basket",
    "Nutcracker Nut Sampler",
    "Fireside Snack Box",
    "Winter Wonderland Grand Basket",
    "Office Party Sharing Tray",
)
# The 8 baskets' recipes, in basket order: the supplied dataset's bill of materials, as the numbers of the parts a basket holds in the
# supplied order (0 is the first part). The packaging, the last part, is added to each. Every dataset has these recipes, because the text
# catalogs word the baskets and the parts by their ids; only the quantities of a recipe are drawn.
RECIPES = (
    (2, 3, 5, 8),
    (0, 1, 8),
    (6, 7, 14, 1),
    (4, 3, 0),
    (9, 10, 11),
    (12, 13, 14, 8),
    (2, 6, 0, 11, 12, 4),
    (2, 3, 7, 14),
)
SUPPLIER_TYPES = ("strategic", "operational", "commodity")
CUSTOMER_FIRST = ("Birch", "Copper", "Dockside", "Elm", "Foxglove", "Gable", "Hollow", "Ironwood", "Jasper", "Kettle", "Lark", "Marlow")
CUSTOMER_LAST = ("Market", "Grocers", "Pantry", "Mercantile", "Outfitters", "Emporium", "Supply", "Bazaar")
CARRIERS = ("Swift Freight", "Blue Ridge Express", "Keystone Haulers", "Prairie Line", "Harbor Cargo", "Summit Courier")
BRANDS = ("Maple Lane", "Tinsel Hill", "Cedar Crest", "Juniper Row")
BASKET_FAMILIES = ("Cookies", "Candy", "Chocolate", "Nuts", "Mixed")
# The 16 parts, in id order: (name, category, family). Every dataset names its parts as the supplied dataset does, because the text
# catalogs hold per-part words keyed by the part id and spelled with these names. Everything else about a part (its price, lots,
# orders, shipments and demand) comes from the seed. The last part is the packaging every basket holds.
PART_ROWS = (
    ("Candy Canes (12 ct)", "Candy", "Peppermint"),
    ("Peppermint Bark (8 oz)", "Candy", "Peppermint"),
    ("Butter Sugar Cookies (12 ct)", "Cookies", "Baked"),
    ("Gingerbread Cookies (10 ct)", "Cookies", "Baked"),
    ("Gingerbread House Kit", "Cookies", "Baked"),
    ("Shortbread Tin", "Cookies", "Baked"),
    ("Milk Chocolate Truffles (12 ct)", "Chocolate", "Confection"),
    ("Dark Chocolate Santas", "Chocolate", "Confection"),
    ("Hot Cocoa Mix (6 pk)", "Beverage", "Cocoa"),
    ("Roasted Cinnamon Almonds (8 oz)", "Nuts", "Roasted"),
    ("Honey Roasted Cashews (8 oz)", "Nuts", "Roasted"),
    ("Mixed Holiday Nuts (16 oz)", "Nuts", "Roasted"),
    ("Caramel Popcorn Tin", "Snacks", "Popcorn"),
    ("Cranberry Granola Bars (6 ct)", "Snacks", "Bars"),
    ("Chocolate Covered Pretzels (8 oz)", "Snacks", "Pretzels"),
    ("Gift Basket & Wrap Set", "Packaging", "Packaging"),
)
STREET_NAMES = ("Mill", "Orchard", "Quarry", "Ridge", "Station", "Tannery", "Willow", "Harbor", "Foundry", "Meadow", "Granary", "Canal")
STREET_KINDS = ("St", "Ave", "Rd", "Ln", "Way")
PLACES = (
    ("Alderton", "NY"),
    ("Brightwater", "OH"),
    ("Clearbrook", "PA"),
    ("Dunmore Falls", "NJ"),
    ("Eastvale", "MD"),
    ("Fairhaven", "VA"),
    ("Glenrock", "WV"),
    ("Hillcrest", "PA"),
    ("Ironbridge", "OH"),
    ("Jordan Mills", "NY"),
    ("Kingsford", "DE"),
    ("Lakemont", "PA"),
    ("Marlowe", "MD"),
    ("Northfield", "NJ"),
    ("Oakridge", "OH"),
    ("Pinecrest", "VA"),
    ("Quarryville", "PA"),
    ("Riverton", "NY"),
    ("Stonebridge", "MD"),
    ("Thornhill", "NJ"),
)


def horizon(snapshot):
    """The last day of the month after the snapshot date's month, as a date: 2026-12-11 gives 2027-01-31."""
    year, month = (snapshot.year + 1, 1) if snapshot.month == 12 else (snapshot.year, snapshot.month + 1)
    return date(year, month, calendar.monthrange(year, month)[1])


def _shuffled(rng, items):
    """The items in an order drawn from rng (a Fisher-Yates walk over integers), as a new list."""
    pool = list(items)
    found = []
    while pool:
        found.append(pool.pop(rng.randrange(len(pool))))
    return found


def _taken(rng, items, count):
    """count distinct items, drawn from rng, in the order drawn."""
    return _shuffled(rng, items)[:count]


def _micro(value):
    """A number of millionths as text with six places, from integers alone."""
    return "%d.%06d" % divmod(value, 1000000)


class _Build:
    """One dataset in memory: rows is {file: [row tuple]} in the order of LAYOUT."""

    def __init__(self, seed, snapshot):
        self.rng = random.Random(int(seed))
        self.today = snapshot
        self.last = horizon(snapshot)
        self.window = (self.last - snapshot).days + 1
        self.rows = {entry[0]: [] for entry in LAYOUT}
        self.seen = set()

    def span(self, low, high):
        """A whole number from low through high."""
        return self.rng.randrange(low, high + 1)

    def uid(self):
        """A new unique ID in the shape of a UUID, from the generator's own draws."""
        while True:
            parts = (
                self.rng.randrange(1 << 32),
                self.rng.randrange(1 << 16),
                self.rng.randrange(1 << 16),
                self.rng.randrange(1 << 16),
                self.rng.randrange(1 << 48),
            )
            text = "%08x-%04x-%04x-%04x-%012x" % parts
            if text not in self.seen:
                self.seen.add(text)
                return text

    def day(self, offset):
        """The snapshot date plus offset days."""
        return self.today + timedelta(days=offset)

    def add(self, name, *cells):
        self.rows[name].append(tuple(cells))

    def pairs(self, first, last, count):
        """count distinct "<first> <last>" names."""
        return _taken(self.rng, [one + " " + two for one in first for two in last], count)

    # --- master data -------------------------------------------------------------------------------------------------------

    def master(self):
        """The suppliers, carriers, customers, locations, baskets and parts, and the facts the later steps read."""
        rng = self.rng
        places = _taken(rng, PLACES, 1 + CUSTOMERS + SUPPLIERS)
        brand = rng.choice(BRANDS)
        self.supplier_ids = ["SUP-%04d" % (number + 1) for number in range(SUPPLIERS)]
        self.customer_ids = ["CUST%03d" % (number + 1) for number in range(CUSTOMERS)]
        self.customer_places = ["LOC-CUST-%d" % (number + 1) for number in range(CUSTOMERS)]
        self.carrier_ids = ["CAR%03d" % (number + 1) for number in range(3)]
        for ident, name in zip(self.carrier_ids, _taken(rng, CARRIERS, 3)):
            self.add("carriers.csv", ident, name, "Common", "Active")
        retail = rng.randrange(CUSTOMERS)
        for number, name in enumerate(self.pairs(CUSTOMER_FIRST, CUSTOMER_LAST, CUSTOMERS)):
            kind = "ecommerce" if number == retail else "retailer"
            self.add("customers.csv", self.customer_ids[number], name, kind, "Active", self.customer_places[number])
        for ident, name in zip(self.supplier_ids, SUPPLIER_NAMES):
            self.add("suppliers.csv", ident, name, rng.choice(SUPPLIER_TYPES), "Active", ident)
        place = iter(places)
        self.location(WAREHOUSE, brand + " Distribution Center", "Warehouse", next(place))
        for ident in self.customer_places:
            self.location(ident, ident, "Customer", next(place))
        for ident in self.supplier_ids:
            self.location(ident, ident, "Supplier", next(place))
        self.basket_ids = ["PROD%03d" % (number + 1) for number in range(BASKETS)]
        self.part_ids = ["PART%03d" % (number + 1) for number in range(PARTS)]
        for ident, name in zip(self.basket_ids, BASKET_NAMES):
            family = rng.choice(BASKET_FAMILIES)
            self.add("products.csv", ident, name, "Product", brand, "Gift Basket", family, "images/%s.png" % ident.lower())
        self.price = []
        for number, (name, category, family) in enumerate(PART_ROWS):
            self.add("products.csv", self.part_ids[number], name, "Part", "", category, family, "images/%s.png" % self.part_ids[number].lower())
            self.price.append(Decimal(self.span(20, 44) if number == PACKAGING else self.span(15, 79)) / 10)
        self.basket_price = [Decimal(self.span(5, 18) * 500 - 1) / 100 for _ in range(BASKETS)]
        for number in range(PARTS):
            lower = self.span(40, 96) * 10
            self.add("inventoryThresholds.csv", "%s_%s" % (WAREHOUSE, self.part_ids[number]), WAREHOUSE, self.part_ids[number], lower * self.span(3, 9), lower)

    def location(self, ident, name, kind, place):
        rng = self.rng
        street = "%d %s %s" % (self.span(2, 980), rng.choice(STREET_NAMES), rng.choice(STREET_KINDS))
        coordinates = "%s, -%s" % (_micro(self.span(35000000, 46999999)), _micro(self.span(70000000, 119999999)))
        self.add("locations.csv", ident, name, kind, "Active", street, place[0], place[1], "USA", self.span(10000, 99999), coordinates)

    # --- the bill of materials, the demand plan and the roles of the parts -----------------------------------------------------

    def catalog(self):
        """The bill of materials, the demand plan and the roles of the parts. The baskets keep the supplied recipes: each basket
        holds the parts that RECIPES names and the packaging (the last part), and every supplier supplies every part, as in the
        supplied dataset. Only an ingredient's quantity is drawn, from 1 through 4, the range of the supplied recipes. The roles: the
        part that is short today, the part that runs short later, three parts with a lot that expires 22 to 28 days after the
        snapshot date, and the covered rest."""
        rng = self.rng
        ingredients = PARTS - 1
        order = _shuffled(rng, list(range(ingredients)))
        self.short_today, self.short_later = order[0], order[1]
        self.expiring = order[2:5]
        self.covered = order[5:]
        self.bill = []
        for number, basket in enumerate(RECIPES):
            for part in basket + (PACKAGING,):
                quantity = 1 if part == PACKAGING else self.span(1, 4)
                self.bill.append((number, part, quantity))
                self.add("bom.csv", "BOM-%04d" % (len(self.bill) - 1), self.basket_ids[number], self.part_ids[part], "", quantity, "EACH", 0, "")
        self.unreliable = _taken(rng, list(range(SUPPLIERS)), UNRELIABLE)
        self.stocked = {number: list(range(PARTS)) for number in range(SUPPLIERS)}
        self.demand()

    def demand(self):
        """The demand plan: for each basket, rows from the Monday of the snapshot date's week through the horizon, 4 weekly rows
        and then fortnightly rows. Also the units each part needs over the window, from the plan alone (self.need)."""
        monday = self.today - timedelta(days=self.today.weekday())
        self.need = [0] * PARTS
        for basket in range(BASKETS):
            base = self.span(30, 80)
            start, number = monday, 0
            while start <= self.last:
                days = 7 if number < 4 else 14
                quantity = base * days * (90 + self.span(0, 20)) // 700
                self.add("demandPlan.csv", self.uid(), self.basket_ids[basket], WAREHOUSE, start.isoformat() + " 09:00:00", days, quantity, EACH)
                inside = (min(start + timedelta(days=days - 1), self.last) - max(start, self.today)).days + 1
                if inside > 0:
                    for member, part, units in self.bill:
                        if member == basket:
                            self.need[part] += units * (quantity * inside // days)
                start += timedelta(days=days)
                number += 1

    # --- lots --------------------------------------------------------------------------------------------------------------

    def lot(self, part, quantity, offset):
        hour, minute = self.span(6, 18), self.span(0, 59)
        expiry = "%s %02d:%02d:00" % (self.day(offset).isoformat(), hour, minute)
        self.add("productInventory.csv", self.uid(), WAREHOUSE, self.part_ids[part], quantity, EACH, expiry)

    def lots(self):
        """4 to 8 lots for each part. A covered part holds 1.5 times its need in lots that outlast the horizon; the part that runs
        short later holds less than half of it; the part that is short today holds a few units that can ship; the expiring parts
        add a lot that expires 22 to 28 days after the snapshot date."""
        for part in range(PARTS):
            rate = max(1, self.need[part] // self.window)
            far = self.need[part] * 3 // 2 + 20
            kinds = []
            if part == self.short_today:
                shipping = self.span(3, 8)
                kinds = [("far", shipping), ("expired", rate * self.span(1, 5))] + [("soon", rate * self.span(2, 7)) for _ in range(self.span(2, 3))]
            else:
                if part == self.short_later:
                    far = self.need[part] * self.span(30, 45) // 100 + 5
                kinds = [("far", 0) for _ in range(self.span(2, 3))] + [("mid", rate * self.span(1, 3)) for _ in range(self.span(1, 2))]
                kinds += [("soon", rate * self.span(2, 7)) for _ in range(self.span(0, 1))]
                if part in self.expiring:
                    kinds.append(("keep", rate * self.span(12, 21)))
                if part % 3 == 0 or self.span(0, 1):
                    kinds.append(("expired", rate * self.span(1, 5)))
                while len(kinds) < 4:
                    kinds.append(("mid", rate * self.span(1, 3)))
                spread = [position for position, kind in enumerate(kinds) if kind[0] == "far"]
                shares = [self.span(1, 9) for _ in spread]
                for position, share in zip(spread, shares):
                    kinds[position] = ("far", max(1, far * share // sum(shares)))
            for kind, quantity in kinds:
                offsets = {
                    "far": self.span(120, 420),
                    "mid": self.span(22, 60),
                    "keep": self.span(22, 28),
                    "soon": self.span(3, 20),
                    "expired": -self.span(1, 20),
                }
                self.lot(part, max(1, quantity), offsets[kind])

    # --- purchasing --------------------------------------------------------------------------------------------------------

    def purchase(self, supplier, parts, status, placed, ship, deliver, shipment):
        """One purchase order with a line for each of parts, [(part, units)], and, when shipment is given, one supply shipment that
        ships the lines it names: shipment is {lines, status, shipped, eta, delivered, committed}."""
        order = self.uid()
        lines = []
        total = Decimal(0)
        for number, (part, units) in enumerate(parts):
            value = Decimal(units) * self.price[part]
            total += value
            number = 10 * (number + 1)
            lines.append((order + "-%d" % number, number, part, units))
            self.add("purchaseOrderLines.csv", order + "-%d" % number, order, number, self.part_ids[part], units, EACH, "Active", format(value, ".1f"), CURRENCY)
        self.add("purchaseOrders.csv", order, self.supplier_ids[supplier], status, placed.isoformat(), WAREHOUSE, format(total, ".1f"), CURRENCY, ship.isoformat(), deliver.isoformat())
        if shipment is None:
            return
        ident = self.uid()
        coordinate = ""
        if shipment["delivered"] is None:
            coordinate = '%s,-%s' % (_micro(self.span(36000000, 44999999)), _micro(self.span(72000000, 99999999)))
        mode = self.rng.choice(("Truck", "Rail")) if self.span(0, 9) == 0 else ""
        self.add(
            "supplyShipments.csv",
            ident,
            self.supplier_ids[supplier],
            shipment["status"],
            self.rng.choice(self.carrier_ids),
            self.supplier_ids[supplier],
            WAREHOUSE,
            shipment["shipped"].isoformat() + " 09:00:00",
            shipment["eta"].isoformat() + " 09:00:00",
            "" if shipment["delivered"] is None else shipment["delivered"].isoformat() + " 09:00:00",
            deliver.isoformat() + " 09:00:00",
            shipment["committed"].isoformat() + " 09:00:00",
            mode,
            coordinate,
        )
        for number, (line, line_number, part, units) in enumerate(lines):
            if number in shipment["lines"]:
                self.add("supplyShipmentLines.csv", "%s-%d" % (ident, line_number), ident, line_number, line, order, line_number, self.part_ids[part], units, EACH)

    def pick_parts(self, supplier, count, pointer=None, apart=()):
        """count distinct parts of the supplier's, [(part, units)]; the first is the one at pointer, when given, so that every part
        of a supplier turns up in turn. Parts in apart are left out."""
        stocked = [part for part in self.stocked[supplier] if part not in apart]
        first = stocked[pointer % len(stocked)] if pointer is not None else self.rng.choice(stocked)
        rest = [part for part in stocked if part != first]
        found = [first]
        while len(found) < min(count, len(stocked)):
            found.append(rest.pop(self.rng.randrange(len(rest))))
        return [(part, self.span(10, 99) * 5) for part in found]

    def purchasing(self):
        rng = self.rng
        cycle = _shuffled(rng, list(range(SUPPLIERS)))
        count = 520 + self.span(0, 39)
        pointer = [self.span(0, 99) for _ in range(SUPPLIERS)]
        history = []
        for number in range(count):
            supplier = cycle[number % SUPPLIERS]
            lines = LINE_PATTERN[(number // SUPPLIERS + number) % len(LINE_PATTERN)]
            history.append((supplier, self.pick_parts(supplier, lines, pointer[supplier])))
            pointer[supplier] += 1
        owed = {}
        for supplier, _ in history:
            owed[supplier] = owed.get(supplier, 0) + 1
        late = {}
        for supplier in range(SUPPLIERS):
            total = owed[supplier]
            if supplier in self.unreliable:
                share = self.span(55, 70)
                lateness = (total * (100 - share) + 99) // 100
            else:
                share = self.span(92, 98)
                lateness = total * (100 - share) // 100
            late[supplier] = set(_taken(rng, list(range(total)), lateness))
        seen = {supplier: 0 for supplier in range(SUPPLIERS)}
        for supplier, parts in history:
            placed = self.day(-self.span(20, HISTORY_DAYS))
            ship = placed + timedelta(days=self.span(2, 6))
            deliver = ship + timedelta(days=self.span(3, 7))
            shipped = ship + timedelta(days=self.span(0, 1))
            if seen[supplier] in late[supplier]:
                delivered = deliver + timedelta(days=self.span(1, 5))
            else:
                delivered = deliver - timedelta(days=self.span(0, 2))
            seen[supplier] += 1
            shipment = {
                "lines": range(len(parts)),
                "status": "Delivered",
                "shipped": shipped,
                "eta": shipped + timedelta(days=self.span(2, 6)),
                "delivered": delivered,
                "committed": deliver + timedelta(days=self.span(-1, 2)),
            }
            self.purchase(supplier, parts, "Closed", placed, ship, deliver, shipment)
        apart = (self.short_today, self.short_later)
        for number in range(14):
            supplier = cycle[number % SUPPLIERS]
            parts = self.pick_parts(supplier, self.span(1, 2), None, apart)
            placed = self.day(-self.span(5, 11))
            ship = placed + timedelta(days=self.span(2, 4))
            deliver = ship + timedelta(days=self.span(4, 9))
            shipment = self.on_the_way(ship, range(len(parts)))
            self.purchase(supplier, parts, "FullShip", placed, ship, deliver, shipment)
        for number in range(6):
            supplier = cycle[number % SUPPLIERS]
            parts = self.pick_parts(supplier, 2, None, apart)
            placed = self.day(-self.span(6, 11))
            ship = placed + timedelta(days=self.span(2, 4))
            deliver = ship + timedelta(days=self.span(4, 9))
            shipment = self.on_the_way(ship, range(1))
            self.purchase(supplier, parts, "PartialShip" if len(parts) > 1 else "FullShip", placed, ship, deliver, shipment)
        for number in range(36 + self.span(0, 11)):
            supplier = cycle[number % SUPPLIERS]
            parts = self.pick_parts(supplier, self.span(1, 2), None, apart)
            placed = self.day(-self.span(1, 7))
            ship = self.day(self.span(2, 16))
            deliver = ship + timedelta(days=self.span(3, 7))
            self.purchase(supplier, parts, "Open", placed, ship, deliver, None)

    def on_the_way(self, ship, lines):
        """A supply shipment on the way (no delivery date) that left on ship."""
        return {
            "lines": lines,
            "status": "Shipped",
            "shipped": ship,
            "eta": ship + timedelta(days=self.span(3, 6)),
            "delivered": None,
            "committed": ship + timedelta(days=self.span(4, 9)),
        }

    # --- sales -------------------------------------------------------------------------------------------------------------

    def sale(self, customer, baskets, status, placed, ship, shipment):
        """One sales order with a line for each of baskets, [(basket, units)], and, when shipment is given, one sales shipment that
        ships the lines it names: shipment is {lines, status, shipped, eta, delivered}."""
        order = self.uid()
        lines = []
        total = Decimal(0)
        for number, (basket, units) in enumerate(baskets):
            value = Decimal(units) * self.basket_price[basket]
            total += value
            number = 10 * (number + 1)
            lines.append((order + "-%d" % number, number, basket, units))
            self.add("salesOrderLines.csv", order + "-%d" % number, order, number, self.basket_ids[basket], units, EACH, "Active", format(value, ".2f"), CURRENCY)
        deliver = ship + timedelta(days=self.span(1, 5))
        committed_ship = ship + timedelta(days=self.span(-1, 2))
        committed = deliver + timedelta(days=self.span(-1, 3))
        self.add(
            "salesOrders.csv",
            order,
            self.customer_ids[customer],
            status,
            "Sales",
            placed.isoformat(),
            self.customer_places[customer],
            format(total, ".2f"),
            CURRENCY,
            ship.isoformat(),
            deliver.isoformat(),
            committed_ship.isoformat(),
            committed.isoformat(),
        )
        if shipment is None:
            return
        ident = self.uid()
        coordinate = ""
        if shipment["delivered"] is None:
            coordinate = '%s,-%s' % (_micro(self.span(38000000, 41999999)), _micro(self.span(75000000, 79999999)))
        mode = self.rng.choice(("Truck", "Rail")) if self.span(0, 9) == 0 else ""
        self.add(
            "salesShipments.csv",
            ident,
            self.customer_ids[customer],
            shipment["status"],
            self.rng.choice(self.carrier_ids),
            WAREHOUSE,
            self.customer_places[customer],
            shipment["shipped"].isoformat() + " 09:00:00",
            shipment["eta"].isoformat() + " 09:00:00",
            "" if shipment["delivered"] is None else shipment["delivered"].isoformat() + " 09:00:00",
            deliver.isoformat() + " 09:00:00",
            committed.isoformat() + " 09:00:00",
            mode,
            coordinate,
        )
        for number, (line, line_number, basket, units) in enumerate(lines):
            if number in shipment["lines"]:
                self.add("salesShipmentLines.csv", "%s-%d" % (ident, line_number), ident, line_number, line, order, line_number, self.basket_ids[basket], units, EACH)

    def pick_baskets(self, count, within=None):
        """count distinct baskets with 1 unit each (2 now and then), drawn from within (all the baskets when None)."""
        pool = list(range(BASKETS)) if within is None else list(within)
        return [(basket, 2 if self.span(0, 9) == 0 else 1) for basket in _taken(self.rng, pool, count)]

    def selling(self):
        count = 1100 + self.span(0, 99)
        for number in range(count):
            baskets = self.pick_baskets(SALES_LINE_PATTERN[(number // 4 + number) % len(SALES_LINE_PATTERN)])
            placed = self.day(-self.span(20, HISTORY_DAYS))
            ship = placed + timedelta(days=self.span(2, 7))
            shipped = ship + timedelta(days=self.span(0, 2))
            shipment = {
                "lines": range(len(baskets)),
                "status": "Delivered",
                "shipped": shipped,
                "eta": shipped + timedelta(days=self.span(1, 3)),
                "delivered": shipped + timedelta(days=self.span(1, 4)),
            }
            self.sale(self.span(0, CUSTOMERS - 1), baskets, "Closed", placed, ship, shipment)
        for number in range(20):
            baskets = self.pick_baskets(self.span(1, 3))
            shipped = self.day(-self.span(0, 3))
            shipment = {"lines": range(len(baskets)), "status": "Shipped", "shipped": shipped, "eta": shipped + timedelta(days=self.span(1, 3)), "delivered": None}
            self.sale(self.span(0, CUSTOMERS - 1), baskets, "FullShip", shipped - timedelta(days=self.span(2, 6)), shipped, shipment)
        for number in range(30):
            baskets = self.pick_baskets(self.span(2, 3))
            shipped = self.day(-self.span(0, 3))
            shipment = {"lines": range(1), "status": "Shipped", "shipped": shipped, "eta": shipped + timedelta(days=self.span(1, 3)), "delivered": None}
            ship = self.day(self.span(-7, 20))
            self.sale(self.span(0, CUSTOMERS - 1), baskets, "PartialShip", min(shipped, ship) - timedelta(days=self.span(2, 8)), ship, shipment)
        for number in range(150 + self.span(0, 29)):
            ship = self.day(self.span(-7, 25))
            self.sale(self.span(0, CUSTOMERS - 1), self.pick_baskets(self.span(1, 3)), "Open", min(self.today, ship - timedelta(days=self.span(2, 8))), ship, None)
        holding = [basket for basket, part, units in self.bill if part == self.short_today]
        for number in range(12 + self.span(0, 6)):
            ship = self.day(-self.span(0, 7))
            self.sale(self.span(0, CUSTOMERS - 1), self.pick_baskets(1, [self.rng.choice(holding)]), "Open", ship - timedelta(days=self.span(2, 6)), ship, None)


def generate(seed, snapshot):
    """The whole dataset for the seed (text) and the snapshot date (a date): {file: [row tuple]}, a row's cells being text or
    integers, in the order of LAYOUT. The same arguments always give the same rows."""
    build = _Build(seed, snapshot)
    build.master()
    build.catalog()
    build.lots()
    build.purchasing()
    build.selling()
    return build.rows


def _check(args):
    """(seed, snapshot date, folder) of main's arguments, or a ValueError that names what is wrong; nothing is touched."""
    if not isinstance(args, (list, tuple)) or len(args) != 3 or not all(isinstance(item, str) for item in args):
        raise ValueError("the generator takes three text arguments: the seed, the snapshot date and the folder")
    seed, text, folder = args
    if SEED_FORMAT.fullmatch(seed) is None:
        raise ValueError("the seed %r is not a whole number of 1 to 9 digits with no leading zero" % seed)
    snapshot = None
    if DATE_FORMAT.fullmatch(text) is not None:
        try:
            snapshot = date.fromisoformat(text)
        except ValueError:
            snapshot = None
    if snapshot is None:
        raise ValueError("the snapshot date %r is not a date written YYYY-MM-DD" % text)
    if not FIRST_DATE <= snapshot <= LAST_DATE:
        raise ValueError("the snapshot date %r is not from %s to %s" % (text, FIRST_DATE.isoformat(), LAST_DATE.isoformat()))
    if folder == "":
        raise ValueError("the folder is empty")
    return seed, snapshot, folder


def _foreign(folder):
    """The entries of an existing folder that the generator did not write, sorted; none for a folder that does not exist. An entry
    whose name starts with a dot (.DS_Store, a staging folder) is not one."""
    if not os.path.exists(folder):
        return []
    if not os.path.isdir(folder):
        raise ValueError("the folder %r is not a folder" % folder)
    return sorted(
        name
        for name in os.listdir(folder)
        if not name.startswith(".") and (name not in ALLOWED or not os.path.isfile(os.path.join(folder, name)))
    )


def _stage(staging, rows, manifest):
    """Writes the 17 CSV files and the manifest into the staging folder."""
    for name, table, loader, headers in LAYOUT:
        with open(os.path.join(staging, name), "w", encoding="utf-8", newline="") as handle:
            writer = csv.writer(handle, lineterminator="\n")
            writer.writerow(headers)
            writer.writerows(rows[name])
    with open(os.path.join(staging, MANIFEST), "w", encoding="utf-8", newline="") as handle:
        handle.write(json.dumps(manifest, indent=2) + "\n")


def write(folder, seed, snapshot):
    """Writes the dataset of the seed (text) and the snapshot date (a date) into the folder, which is created when it is missing,
    and returns main's result. A folder that holds an entry other than the 18 files and entries whose names start with a dot raises
    a ValueError naming the folder and the entry, and nothing is written.

    All 18 files are written first into a staging folder inside the folder (a dot name), and only when every one is written is each
    moved into place with os.replace. A run that fails before the moves removes the staging folder, leaves the folder's earlier
    files byte for byte, and raises the error again."""
    foreign = _foreign(folder)
    if foreign:
        raise ValueError("the folder %r holds %r, which the generator did not write, so nothing is written" % (folder, foreign[0]))
    rows = generate(seed, snapshot)
    files = [{"file": name, "table": table, "rows": len(rows[name])} for name, table, loader, headers in LAYOUT]
    manifest = {
        "name": NAME % seed,
        "snapshotDate": snapshot.isoformat(),
        "horizon": horizon(snapshot).isoformat(),
        "generator": {"tool": "ocudocket_tools.generator", "seed": seed},
        "files": [{**one, "loader": entry[2]} for one, entry in zip(files, LAYOUT)],
    }
    os.makedirs(folder, exist_ok=True)
    staging = tempfile.mkdtemp(prefix=".ocudocket-staging-", dir=folder)
    try:
        _stage(staging, rows, manifest)
    except BaseException:
        shutil.rmtree(staging, ignore_errors=True)
        raise
    for name in FILES + (MANIFEST,):
        os.replace(os.path.join(staging, name), os.path.join(folder, name))
    os.rmdir(staging)
    return {"name": manifest["name"], "snapshotDate": manifest["snapshotDate"], "horizon": manifest["horizon"], "folder": folder, "files": files}


def main(args):
    """The tool entry point: args is [seed, snapshot_date, folder], three strings. See the module doc."""
    seed, snapshot, folder = _check(args)
    return write(folder, seed, snapshot)
