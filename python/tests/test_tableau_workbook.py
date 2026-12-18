"""Tier 1: the Tableau workbook bi/tableau/OcuDocket.twb (Stories 31.2 and 31.3). Nobody in the pipeline can run Tableau, so this test
carries the gate for the hand-written XML: the file form Tableau 2026.3 itself saves (the version attributes, the change manifest, the
plain object-graph, upper-case ids) without any author or machine fingerprint; one JDBC connection and the genericjdbc customization in
each of the two view data sources; the supplier list parameter and its members; each table's own boolean calculation and filter, which
every reference of a sheet resolves in that sheet's own data source or to the parameter; the dashboard's parameter control; the content
the file must never hold (a password, a host other than 127.0.0.1, an absolute machine path, an extract, custom SQL, a relation other
than the three views, a fingerprint); and the tie between each worksheet and the statements that ci/install-tier/tableau-reader.java
(mode workbook) runs for it in the `--tableau` install-tier case. Standard library, plus the project's reader of the supplied dataset
(through the dataset cache, which ci/tests/python-unit.test.sh fills) for the parameter's members; it reads the files and never changes
them."""
import copy
import os
import re
import unittest
import xml.etree.ElementTree as ET

from ocudocket.engine import deliveries
from ocudocket_io import csv_files
from tests import dataset_cache, test_tableau_views

ROOT = test_tableau_views.dataset_cache.ROOT
FOLDER = os.path.join(ROOT, "bi", "tableau")
FILE = os.path.join(FOLDER, "OcuDocket.twb")
READER = os.path.join(ROOT, "ci", "install-tier", "tableau-reader.java")

SCHEMA = "OcuDocket_BI_Tableau"
VIEWS = ("Suppliers", "LateShipments", "OrdersAtStake")
TABLES = ["[%s].[%s]" % (SCHEMA, view) for view in VIEWS]
USER_NAMESPACE = "http://www.tableausoftware.com/xml/user"
PARAMETERS = "Parameters"
PARAMETER = "[Parameter 1]"
PARAMETER_CAPTION = "Supplier"
DEFAULT_PICK = "Golden Oven Bakery"
CALC_CAPTION = "Is the picked supplier"
FORMULA = "[SupplierName] = [Parameters].[Parameter 1]"
DATE_FORMAT = "*dddd, mmmm d, yyyy"
LATE = "Late shipments"
STAKE = "Sales orders at stake"
DASHBOARD = "Late shipments and the sales orders they hold up"
SOURCE_BUILD = "2026.3.2 (20263.26.1120.1648)"
FLAGS = ["AnimationOnByDefault", "MarkAnimation", "ObjectModelEncapsulateLegacy", "ObjectModelTableType", "SchemaViewerObjectModel",
         "SetMembershipControl", "SheetIdentifierTracking", "WindowsPersistSimpleIdentifiers"]
CUSTOMIZATIONS = [("CAP_QUERY_GROUP_BY_DEGREE", "no"), ("CAP_QUERY_TOPSTYLE_LIMIT", "no"), ("CAP_QUERY_TOPSTYLE_TOP", "yes")]
# Each worksheet: its view, the view's columns in order (name, local type), its Rows fields in order with their captions, and the
# constants of the reader's statements (named GROUP BY, ordinal GROUP BY).
SHEETS = {
    LATE: dict(
        view="LateShipments",
        columns=[("SupplierId", "string"), ("SupplierName", "string"), ("ShipmentId", "string"), ("ExpectedDate", "date"), ("ActualDate", "date"), ("DaysLate", "integer")],
        fields=[("ShipmentId", "Shipment"), ("ExpectedDate", "Expected date"), ("ActualDate", "Arrival date"), ("DaysLate", "Days late")],
        table="LATE_TABLE", ordinal="LATE_ORDINAL"),
    STAKE: dict(
        view="OrdersAtStake",
        columns=[("SupplierId", "string"), ("SupplierName", "string"), ("SalesOrderId", "string"), ("CustomerId", "string"), ("RequestedShipDate", "date")],
        fields=[("SalesOrderId", "Sales order"), ("CustomerId", "Customer"), ("RequestedShipDate", "Requested ship date")],
        table="STAKE_TABLE", ordinal="STAKE_ORDINAL"),
}
DATE_FIELDS = ("ExpectedDate", "ActualDate", "RequestedShipDate")

_PATHS = ("/Users/", "/home/", "/private/", "/tmp/", "C:\\", "\\\\", "file:", "~/")
_IPV4 = re.compile(r"(?<![\d.])\d{1,3}(?:\.\d{1,3}){3}(?![\d.])")
_URL = re.compile(r"[A-Za-z][A-Za-z0-9+.-]*://([^/:'\"<>\s]*)")
_GUID = r"\{[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}\}"
_INSTANCE = re.compile(r"(\[[^\]]+\]\.)?(\[[a-z]+:[^\]]+:[a-z]+\])")


def forbidden(text):
    """The findings, in a stable order, of the content a workbook must never hold: [] for a clean text. Each finding names its item."""
    found = []
    if re.search(r"password\s*=", text, re.IGNORECASE):
        found.append("password attribute")
    if re.search(r"[0-9a-fA-F]{64}", text):
        found.append("64-hex value")
    hosts = [match for match in _IPV4.findall(text) if match != "127.0.0.1"]
    if "localhost" in text.lower() or "host.docker.internal" in text.lower() or hosts:
        found.append("host other than 127.0.0.1")
    else:
        for host in _URL.findall(text):
            if host != "127.0.0.1" and host != "www.tableausoftware.com":
                found.append("host other than 127.0.0.1")
                break
    if text.count(USER_NAMESPACE) != text.count("www.tableausoftware.com"):
        found.append("host other than 127.0.0.1")
    if any(path in text for path in _PATHS):
        found.append("absolute machine path")
    if re.search(r"<extract|\.hyper|\.tde|\.twbx|<thumbnail", text, re.IGNORECASE):
        found.append("extract, packaged data or thumbnail")
    if re.search(r"<relation\b[^>]*\btype=['\"]text['\"]", text):
        found.append("custom SQL relation")
    tables = re.findall(r"<relation\b[^>]*\btype=['\"]table['\"][^>]*>", text)
    if any(re.search(r"\btable=['\"]([^'\"]*)['\"]", tag) is None or re.search(r"\btable=['\"]([^'\"]*)['\"]", tag).group(1) not in TABLES for tag in tables):
        found.append("relation other than the three views")
    if "WorkbookFingerprinting" in text:
        found.append("workbook fingerprint")
    if re.search(r"(?:\b|\.)(?:author-id|machine-id|creator-[a-z-]+|license-type)\s*=", text):
        found.append("author or machine identifier")
    return found


def read_text():
    with open(FILE, "rb") as handle:
        raw = handle.read()
    return raw.decode("ascii")


def root_of(text=None):
    return ET.fromstring(read_text() if text is None else text)


def worksheet(root, name):
    found = [node for node in root.find("worksheets").findall("worksheet") if node.get("name") == name]
    assert len(found) == 1, "worksheet %r: %d found" % (name, len(found))
    return found[0]


def rows_fields(sheet):
    """The field names that the worksheet's Rows shelf holds, in order (the part between [none: and the suffix)."""
    return re.findall(r"\[none:([A-Za-z]+):(?:nk|ok)\]", sheet.find("table").find("rows").text)


def sources(root):
    return root.find("datasources").findall("datasource")


def view_source(root, name):
    """The data source of a worksheet: its caption is the worksheet's name."""
    found = [node for node in sources(root) if node.get("caption") == name]
    assert len(found) == 1, "data source %r: %d found" % (name, len(found))
    return found[0]


def parameters_source(root):
    found = [node for node in sources(root) if node.get("name") == PARAMETERS]
    assert len(found) == 1, "data source Parameters: %d found" % len(found)
    return found[0]


def columns_of(source):
    """The names of the columns that a data source holds: its metadata records and its column elements (the table column excluded)."""
    names = set()
    connection = source.find("connection")
    if connection is not None and connection.find("metadata-records") is not None:
        names.update(record.find("local-name").text for record in connection.find("metadata-records").findall("metadata-record"))
    names.update(node.get("name") for node in source.findall("column") if node.get("datatype") != "table")
    return names


def references(root, sheet_name):
    """The unresolved references of one worksheet, [] when each one resolves: every filter column, slice, Rows and Columns field, pane
    encoding and calculation reference is a column-instance (or column) of the sheet's own data source, the one of its Rows shelf,
    declared in the sheet's own datasource-dependencies as the instance of its own column and a column of that data source, or is the
    parameter [Parameters].[Parameter 1], declared in the sheet's dependencies on Parameters and a column of the Parameters data source;
    each filter's levels are its own column-instance. Pure over the parsed tree."""
    problems = []

    def bad(message):
        problems.append("%s: %s" % (sheet_name, message))

    sheet = worksheet(root, sheet_name)
    view = sheet.find("table").find("view")
    rows = sheet.find("table").find("rows").text or ""
    prefixes = re.findall(r"\[(federated\.[^\]]*)\]", rows)
    if not prefixes:
        bad("the Rows shelf names no data source")
        return problems
    own = prefixes[0]
    for name in sorted(set(re.findall(r"\[(federated\.[^\]]*)\]", ET.tostring(sheet, encoding="unicode"))) - {own}):
        bad("uses the data source %s, not the one of its Rows shelf (%s)" % (name, own))
    declared = {node.get("name"): node for node in sources(root)}
    for name in (own, PARAMETERS):
        if name not in declared:
            bad("the data source %s is not declared" % name)
    listed = [node.get("name") for node in view.find("datasources").findall("datasource")]
    for name in listed:
        if name not in (own, PARAMETERS):
            bad("lists the data source %s among its datasources" % name)
    for name in (own, PARAMETERS):
        if name not in listed:
            bad("does not list %s among its datasources" % name)
    dependencies = {node.get("datasource"): node for node in view.findall("datasource-dependencies")}
    for name in dependencies:
        if name not in (own, PARAMETERS):
            bad("declares dependencies on the data source %s" % name)
    if own not in dependencies or PARAMETERS not in dependencies or own not in declared or PARAMETERS not in declared:
        bad("a data source it uses has no declaration or no dependencies")
        return problems
    instances = {node.get("name"): node.get("column") for node in dependencies[own].findall("column-instance")}
    dependent = {node.get("name"): node for node in dependencies[own].findall("column")}
    available = columns_of(declared[own])
    parameters = columns_of(declared[PARAMETERS])
    declared_parameters = {node.get("name") for node in dependencies[PARAMETERS].findall("column")}
    for name in sorted(declared_parameters - parameters):
        bad("declares the parameter %s, which the Parameters data source lacks" % name)

    def instance(reference, where):
        if reference[0] is None or reference[0] == "":
            bad("%s %s has no data source prefix" % (where, reference[1]))
            return
        prefix = reference[0][1:-2]
        if prefix != own:
            bad("%s %s is a field of %s, not of its own data source" % (where, reference[1], prefix))
            return
        if reference[1] not in instances:
            bad("%s %s is no column-instance of its data source" % (where, reference[1]))
            return
        column = instances[reference[1]]
        if "[%s]" % reference[1][1:-1].split(":")[1] != column:
            bad("%s %s is the column-instance of %s, not of its own column" % (where, reference[1], column))
        if column not in dependent:
            bad("%s %s: the column %s is not declared in its dependencies" % (where, reference[1], column))
        if column not in available:
            bad("%s %s: %s is not a column of its data source" % (where, reference[1], column))

    def scan(text, where):
        for reference in _INSTANCE.findall(text or ""):
            instance(reference, where)

    scan(rows, "Rows")
    scan(sheet.find("table").find("cols").text if sheet.find("table").find("cols") is not None else "", "Columns")
    for node in view.findall("filter"):
        scan(node.get("column"), "filter column")
        own_instance = _INSTANCE.fullmatch(node.get("column") or "")
        for item in node.iter("groupfilter"):
            if item.get("level") is not None and item.get("level") not in instances:
                bad("filter level %s is no column-instance of its data source" % item.get("level"))
            elif item.get("level") is not None and (own_instance is None or item.get("level") != own_instance.group(2)):
                bad("filter level %s is not the column-instance of its filter column %s" % (item.get("level"), node.get("column")))
    for node in view.iter("slices"):
        for item in node.findall("column"):
            scan(item.text, "slice")
    panes = sheet.find("table").find("panes")
    for node in panes.iter() if panes is not None else ():
        for value in node.attrib.values():
            scan(value, "pane")
    for node in dependencies[own].findall("column"):
        calculation = node.find("calculation")
        if calculation is None:
            continue
        for first, second in re.findall(r"\[([^\]]+)\](?:\.\[([^\]]+)\])?", calculation.get("formula", "")):
            if second:
                if first != PARAMETERS:
                    bad("the calculation %s reads [%s].[%s], a field of another data source" % (node.get("name"), first, second))
                elif "[%s]" % second not in parameters or "[%s]" % second not in declared_parameters:
                    bad("the calculation %s reads the parameter [%s], which is not declared" % (node.get("name"), second))
            elif "[%s]" % first not in available or "[%s]" % first not in dependent:
                bad("the calculation %s reads [%s], which is not a declared column of its data source" % (node.get("name"), first))
    return problems


def form_problems(root):
    """The departures of the workbook element from the 2026.3 file form that Tableau itself saves: [] for a conforming tree. Pure."""
    problems = []
    expected = {"original-version": "18.1", "version": "18.1", "source-platform": "mac", "source-build": SOURCE_BUILD}
    for key, value in expected.items():
        if root.get(key) != value:
            problems.append("workbook@%s is %r, not %r" % (key, root.get(key), value))
    for key in root.attrib:
        if "fcp" in key or "Fingerprint" in key or re.search(r"author-id|machine-id|creator-|license-type", key):
            problems.append("workbook@%s is a fingerprint attribute" % key)
    children = list(root)
    if not children or children[0].tag != "document-format-change-manifest":
        problems.append("the first child of workbook is not document-format-change-manifest")
    elif [node.tag for node in children[0]] != FLAGS:
        problems.append("the manifest holds %s, not %s" % ([node.tag for node in children[0]], FLAGS))
    if [node.tag for node in children[1:3]] != ["preferences", "style"]:
        problems.append("preferences and style do not follow the manifest")
    for node in root.iter():
        if "fcp" in node.tag:
            problems.append("element %s is in the fcp form" % node.tag)
        for key in node.attrib:
            if "fcp" in key:
                problems.append("%s@%s is in the fcp form" % (node.tag, key))
    for source in sources(root):
        if source.get("hasconnection") == "false":
            continue
        graph = source.find("object-graph")
        if graph is None:
            problems.append("data source %s has no plain object-graph" % source.get("name"))
    for node in root.iter("simple-id"):
        if not re.fullmatch(_GUID, node.get("uuid", "")):
            problems.append("simple-id %s is not an upper-case GUID" % node.get("uuid"))
    return problems


def reader_statements():
    """{constant name: statement text} of the static final String constants of the reader client."""
    with open(READER, encoding="utf-8") as handle:
        text = handle.read()
    return dict(re.findall(r'static final String (\w+) = "([^"]*)";', text))


def supplier_names():
    """The supplier names of the supplied dataset under the Suppliers view's rule (the name, or the uid when the name is empty), sorted."""
    table = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())[deliveries.SUPPLIERS]
    return sorted(row["Name"] if row["Name"] else row["ID"] for row in table)


def parameter_members(column):
    return [node.get("value") for node in column.find("members").findall("member")]


def parameter_problems(root, names):
    """The departures of the supplier parameter from its decision: the members are the supplier names (alphabetical), the default is
    one of them and the formula repeats it. [] for a conforming tree. Pure."""
    columns = parameters_source(root).findall("column")
    if len(columns) != 1:
        return ["Parameters holds %d columns" % len(columns)]
    column = columns[0]
    problems = []
    members = parameter_members(column)
    if members != ['"%s"' % name for name in sorted(names)]:
        problems.append("the members %s are not the supplier names %s" % (members, sorted(names)))
    if column.get("value") not in members:
        problems.append("the default %s is not a member" % column.get("value"))
    if column.get("value") != '"%s"' % DEFAULT_PICK or column.find("calculation").get("formula") != column.get("value"):
        problems.append("the default and the formula are not %r" % DEFAULT_PICK)
    return problems


class ForbiddenContentTest(unittest.TestCase):
    def inject(self, old, new):
        text = read_text()
        self.assertIn(old, text, "the injection point %r is not in the workbook" % old)
        return text.replace(old, new, 1)

    def test_the_real_file_has_no_finding(self):
        self.assertEqual(forbidden(read_text()), [])

    def test_a_password_attribute_is_found(self):
        self.assertEqual(forbidden(self.inject("username='ocudocket_tableau'", "username='ocudocket_tableau' password='x'")), ["password attribute"])

    def test_a_64_hex_value_is_found(self):
        self.assertEqual(forbidden(self.inject("<aliases enabled='yes' />", "<aliases enabled='yes' /><!-- " + "ab12" * 16 + " -->")), ["64-hex value"])

    def test_localhost_is_found(self):
        self.assertEqual(forbidden(self.inject("jdbc:IRIS://127.0.0.1:1972/SC", "jdbc:IRIS://localhost:1972/SC")), ["host other than 127.0.0.1"])

    def test_another_address_is_found(self):
        self.assertEqual(forbidden(self.inject("server='127.0.0.1'", "server='10.0.0.5'")), ["host other than 127.0.0.1"])

    def test_a_docker_host_name_is_found(self):
        self.assertEqual(forbidden(self.inject("jdbc:IRIS://127.0.0.1:1972/SC", "jdbc:IRIS://host.docker.internal:1972/SC")), ["host other than 127.0.0.1"])

    def test_another_url_is_found(self):
        self.assertEqual(forbidden(self.inject("<aliases enabled='yes' />", "<aliases enabled='yes' /><!-- https://example.org/x -->")), ["host other than 127.0.0.1"])

    def test_another_url_on_the_namespace_host_is_found(self):
        self.assertEqual(forbidden(self.inject("<aliases enabled='yes' />", "<aliases enabled='yes' /><!-- https://www.tableausoftware.com/x -->")), ["host other than 127.0.0.1"])

    def test_each_absolute_path_is_found(self):
        for path in ("/Users/x", "/home/x", "/private/x", "/tmp/x", "C:\\x", "\\\\server\\share", "file:x", "~/x"):
            with self.subTest(path=path):
                self.assertEqual(forbidden(self.inject("<aliases enabled='yes' />", "<aliases enabled='yes' /><!-- " + path + " -->")), ["absolute machine path"])

    def test_an_extract_is_found(self):
        self.assertEqual(forbidden(self.inject("<aliases enabled='yes' />", "<aliases enabled='yes' /><extract enabled='true' />")), ["extract, packaged data or thumbnail"])

    def test_a_hyper_file_is_found(self):
        self.assertEqual(forbidden(self.inject("<aliases enabled='yes' />", "<aliases enabled='yes' /><!-- a.hyper -->")), ["extract, packaged data or thumbnail"])

    def test_a_tde_a_packaged_workbook_and_a_thumbnail_are_found(self):
        for item in ("<!-- a.tde -->", "<!-- a.twbx -->", "<thumbnails />"):
            self.assertEqual(forbidden(self.inject("<aliases enabled='yes' />", "<aliases enabled='yes' />" + item)), ["extract, packaged data or thumbnail"], item)

    def test_a_custom_sql_relation_is_found(self):
        text = self.inject("</named-connections>", "</named-connections><relation connection='genericjdbc.x' name='Custom' type='text'>SELECT 1</relation>")
        self.assertEqual(forbidden(text), ["custom SQL relation"])

    def test_a_fourth_relation_is_found(self):
        text = self.inject("</named-connections>", "</named-connections><relation connection='genericjdbc.x' name='Supplier' table='[SC_Data].[Supplier]' type='table' />")
        self.assertEqual(forbidden(text), ["relation other than the three views"])

    def test_a_fingerprint_attribute_is_found(self):
        text = self.inject("<workbook ", "<workbook _.fcp.WorkbookFingerprinting.true...author-id='x' ")
        self.assertEqual(forbidden(text), ["workbook fingerprint", "author or machine identifier"])

    def test_each_identifying_attribute_is_found(self):
        for attribute in ("machine-id='x'", "author-id='x'", "creator-license-type='x'", "creator-machine-id='x'", "license-type='x'"):
            with self.subTest(attribute=attribute):
                self.assertEqual(forbidden(self.inject("<workbook ", "<workbook " + attribute + " ")), ["author or machine identifier"])

    def test_the_fingerprint_manifest_flag_is_found(self):
        text = self.inject("</document-format-change-manifest>", "<_.fcp.WorkbookFingerprinting.true...WorkbookFingerprinting /></document-format-change-manifest>")
        self.assertEqual(forbidden(text), ["workbook fingerprint"])


class FileTest(unittest.TestCase):
    def test_the_folder_holds_exactly_the_override_and_the_workbook(self):
        self.assertEqual(sorted(name for name in os.listdir(FOLDER) if not name.startswith(".")), ["OcuDocket.twb", "compose.yml"])

    def test_the_file_is_ascii_with_lf_endings_and_the_xml_declaration(self):
        with open(FILE, "rb") as handle:
            raw = handle.read()
        raw.decode("ascii")
        self.assertEqual(raw.count(b"\r"), 0, "CR line endings")
        self.assertTrue(raw.startswith(b"<?xml version='1.0' encoding='utf-8' ?>\n"), "the XML declaration on the first line")
        self.assertTrue(raw.endswith(b"\n"), "a final LF")

    def test_the_file_is_well_formed_and_a_workbook(self):
        self.assertEqual(root_of().tag, "workbook")


class FileFormTest(unittest.TestCase):
    """The 2026.3 form: Tableau refuses a file without source-build, without the manifest that declares its features, or with an
    undeclared object-graph or simple-id. The same form with an author or machine fingerprint is never committed."""

    def setUp(self):
        self.root = root_of()

    def test_the_workbook_has_the_2026_3_form(self):
        self.assertEqual(form_problems(self.root), [])

    def test_the_root_attributes(self):
        self.assertEqual(self.root.get("source-build"), SOURCE_BUILD, "workbook@source-build")
        self.assertEqual((self.root.get("version"), self.root.get("original-version"), self.root.get("source-platform")), ("18.1", "18.1", "mac"))
        self.assertEqual(sorted(self.root.attrib), ["original-version", "source-build", "source-platform", "version"], "workbook attributes: no fingerprint")

    def test_the_manifest_is_the_first_child_with_exactly_its_eight_flags(self):
        first = list(self.root)[0]
        self.assertEqual(first.tag, "document-format-change-manifest")
        self.assertEqual([node.tag for node in first], FLAGS)
        self.assertEqual([node.attrib for node in first], [{}] * 8, "the flags are written plain")

    def test_preferences_and_the_animation_style_follow_the_manifest(self):
        children = list(self.root)
        self.assertEqual([node.tag for node in children[1:3]], ["preferences", "style"])
        self.assertEqual([(node.get("name"), node.get("value")) for node in children[1]], [("ui.encoding.shelf.height", "24"), ("ui.shelf.height", "26")])
        rule = children[2].find("style-rule")
        self.assertEqual((rule.get("element"), rule.find("format").get("attr"), rule.find("format").get("value")), ("animation", "animation-on", "ao-off"))

    def test_each_view_data_source_holds_a_plain_object_graph(self):
        for name in (LATE, STAKE):
            self.assertIsNotNone(view_source(self.root, name).find("object-graph"), "%s: object-graph" % name)
        self.assertEqual([node.tag for node in self.root.iter() if "fcp" in node.tag], [])

    def test_the_form_check_finds_a_dropped_manifest(self):
        root = copy.deepcopy(self.root)
        root.remove(list(root)[0])
        self.assertTrue([item for item in form_problems(root) if "manifest" in item], form_problems(root))

    def test_the_form_check_finds_a_dropped_flag(self):
        root = copy.deepcopy(self.root)
        manifest = list(root)[0]
        manifest.remove(manifest.find("SetMembershipControl"))
        self.assertTrue([item for item in form_problems(root) if "manifest holds" in item], form_problems(root))

    def test_the_form_check_finds_a_dropped_source_build(self):
        root = copy.deepcopy(self.root)
        del root.attrib["source-build"]
        self.assertEqual(form_problems(root), ["workbook@source-build is None, not %r" % SOURCE_BUILD])

    def test_the_form_check_finds_a_fingerprint_attribute(self):
        root = copy.deepcopy(self.root)
        root.set("_.fcp.WorkbookFingerprinting.true...author-id", "x")
        self.assertTrue([item for item in form_problems(root) if "fingerprint attribute" in item], form_problems(root))

    def test_the_form_check_finds_a_missing_object_graph_and_a_lower_case_guid(self):
        root = copy.deepcopy(self.root)
        source = view_source(root, LATE)
        source.remove(source.find("object-graph"))
        next(root.iter("simple-id")).set("uuid", "{6b1c4e20-3a5d-4f7e-9c18-2d0a7b5e4f31}")
        problems = form_problems(root)
        self.assertEqual(len(problems), 2, problems)


class ConnectionTest(unittest.TestCase):
    """Each view data source has its own connection (a federated data source holds one), the same in both."""

    def setUp(self):
        self.root = root_of()
        self.sources = [view_source(self.root, name) for name in (LATE, STAKE)]

    def named(self, source):
        return source.find("connection").find("named-connections").findall("named-connection")

    def test_each_data_source_has_one_named_connection_with_one_genericjdbc_connection(self):
        for source in self.sources:
            named = self.named(source)
            self.assertEqual(len(named), 1, "%s: named-connection" % source.get("caption"))
            inner = named[0].findall("connection")
            self.assertEqual(len(inner), 1, "%s: named-connection/connection" % source.get("caption"))
            self.assertEqual(inner[0].get("class"), "genericjdbc", "connection@class")
            self.assertEqual(named[0].get("caption"), "127.0.0.1", "named-connection@caption")

    def test_the_connection_attributes(self):
        for source in self.sources:
            inner = self.named(source)[0].find("connection")
            where = source.get("caption")
            self.assertRegex(inner.get("jdbcurl"), r"^jdbc:IRIS://127\.0\.0\.1:\d+/SC$", "%s: connection@jdbcurl" % where)
            self.assertEqual(inner.get("jdbcurl"), "jdbc:IRIS://127.0.0.1:1972/SC", "%s: connection@jdbcurl" % where)
            self.assertEqual(inner.get("port"), re.match(r"^jdbc:IRIS://127\.0\.0\.1:(\d+)/SC$", inner.get("jdbcurl")).group(1), "%s: connection@port equals the URL's port" % where)
            self.assertEqual(inner.get("server"), "127.0.0.1", "%s: connection@server" % where)
            self.assertEqual(inner.get("dbname"), "SC", "%s: connection@dbname" % where)
            self.assertEqual(inner.get("schema"), SCHEMA, "%s: connection@schema" % where)
            self.assertEqual(inner.get("username"), "ocudocket_tableau", "%s: connection@username" % where)
            self.assertEqual(inner.get("dialect"), "genericjdbc", "%s: connection@dialect" % where)
            self.assertEqual((inner.get("jdbcproperties"), inner.get("warehouse")), ("", ""), "%s: connection@jdbcproperties and @warehouse" % where)
            self.assertEqual(sorted(inner.attrib), sorted(["class", "dbname", "dialect", "jdbcproperties", "jdbcurl", "port", "schema", "server", "username", "warehouse"]),
                             "%s: the connection's attributes (no password)" % where)

    def test_the_customization_is_the_one_tableau_saved_and_turns_ordinal_group_by_off(self):
        for source in self.sources:
            node = self.named(source)[0].find("connection").find("connection-customization")
            where = source.get("caption")
            self.assertIsNotNone(node, "%s: connection-customization" % where)
            self.assertEqual((node.get("class"), node.get("enabled"), node.get("version")), ("genericjdbc", "true", "18.1"), "%s: connection-customization attributes" % where)
            self.assertEqual(node.find("vendor").get("name"), "genericjdbc", "%s: vendor" % where)
            self.assertEqual(node.find("driver").get("name"), "genericjdbc", "%s: driver" % where)
            self.assertEqual([(item.get("name"), item.get("value")) for item in node.find("customizations").findall("customization")], CUSTOMIZATIONS,
                             "%s: the customizations, in the order Tableau saved" % where)

    def test_the_two_connections_have_their_own_names_and_each_relation_uses_its_own(self):
        names = [self.named(source)[0].get("name") for source in self.sources]
        self.assertEqual(len(set(names)), 2, names)
        for source, name in zip(self.sources, names):
            for relation in source.iter("relation"):
                self.assertEqual(relation.get("connection"), name, "%s: relation %s@connection" % (source.get("caption"), relation.get("name")))


class DataSourceTest(unittest.TestCase):
    def setUp(self):
        self.root = root_of()

    def test_there_are_three_data_sources_in_order(self):
        self.assertEqual([(node.get("name") == PARAMETERS, node.get("caption")) for node in sources(self.root)], [(True, None), (False, LATE), (False, STAKE)])
        names = [node.get("name") for node in sources(self.root)]
        self.assertEqual(len(set(names)), 3, names)
        self.assertTrue(all(re.fullmatch(r"federated\.[0-9a-z]{28}", name) for name in names[1:]), names)

    def test_the_parameters_data_source_has_no_connection(self):
        node = parameters_source(self.root)
        self.assertEqual((node.get("hasconnection"), node.get("inline"), node.get("version")), ("false", "true", "18.1"))
        self.assertEqual(sorted(node.attrib), ["hasconnection", "inline", "name", "version"])
        self.assertIsNone(node.find("connection"))

    def test_each_view_data_source_has_one_table_relation_on_its_view_and_nothing_else(self):
        for name, sheet in SHEETS.items():
            source = view_source(self.root, name)
            self.assertEqual(source.get("inline"), "true")
            self.assertEqual(source.get("version"), "18.1")
            self.assertEqual(source.find("connection").get("class"), "federated")
            relations = source.find("connection").findall("relation")
            self.assertEqual(len(relations), 1, "%s: relation under the connection" % name)
            self.assertEqual((relations[0].get("type"), relations[0].get("table"), relations[0].get("name")), ("table", "[%s].[%s]" % (SCHEMA, sheet["view"]), sheet["view"]))
            self.assertEqual([node.get("type") for node in source.iter("relation")], ["table", "table"], "%s: the relation and its copy in the object-graph" % name)
            self.assertIsNone(source.find("connection").find("cols"), "%s: cols" % name)
            self.assertEqual([node.get("type") for node in source.iter("relation") if node.get("type") == "collection"], [], "%s: collection" % name)
            self.assertIsNone(source.find("object-graph").find("relationships"), "%s: relationships" % name)

    def test_the_relations_are_a_subset_of_the_three_views_and_the_suppliers_view_is_not_read(self):
        used = {relation.get("table") for relation in self.root.iter("relation")}
        self.assertTrue(used <= set(TABLES), used)
        self.assertEqual(used, {"[%s].[LateShipments]" % SCHEMA, "[%s].[OrdersAtStake]" % SCHEMA})
        self.assertEqual(list(self.root.iter("relationships")), [])

    def test_each_object_graph_has_one_object_on_the_view(self):
        for name, sheet in SHEETS.items():
            objects = view_source(self.root, name).find("object-graph").find("objects").findall("object")
            self.assertEqual([node.get("caption") for node in objects], [sheet["view"]], "%s: object" % name)
            self.assertRegex(objects[0].get("id"), r"^%s_[0-9A-Fa-f]{32}$" % sheet["view"])

    def test_each_column_has_a_metadata_record_of_its_view(self):
        for name, sheet in SHEETS.items():
            source = view_source(self.root, name)
            records = source.find("connection").find("metadata-records").findall("metadata-record")
            object_id = source.find("object-graph").find("objects").find("object").get("id")
            self.assertEqual([record.find("local-name").text for record in records], ["[%s]" % column for column, _ in sheet["columns"]], "%s: metadata records" % name)
            for ordinal, (record, (column, local)) in enumerate(zip(records, sheet["columns"])):
                where = "%s: metadata-record %s" % (name, column)
                self.assertEqual(record.find("local-type").text, local, where + "/local-type")
                self.assertEqual(record.find("parent-name").text, "[%s]" % sheet["view"], where + "/parent-name")
                self.assertEqual(record.find("ordinal").text, str(ordinal), where + "/ordinal")
                self.assertEqual(record.find("object-id").text, "[%s]" % object_id, where + "/object-id")
                for child in ("remote-name", "remote-type", "remote-alias", "aggregation", "contains-null", "attributes"):
                    self.assertIsNotNone(record.find(child), where + "/" + child)
                self.assertEqual(record.find("remote-name").text, column, where + "/remote-name")
                self.assertEqual(record.find("attributes").find("attribute").get("name"), "DebugRemoteType", where)
                self.assertEqual(record.find("collation") is not None, local == "string", where + "/collation (strings only)")

    def test_the_table_column_layout_and_semantic_values_are_as_saved(self):
        for name, sheet in SHEETS.items():
            source = view_source(self.root, name)
            object_id = source.find("object-graph").find("objects").find("object").get("id")
            tables = [node for node in source.findall("column") if node.get("datatype") == "table"]
            self.assertEqual([(node.get("name"), node.get("role"), node.get("type")) for node in tables],
                             [("[__tableau_internal_object_id__].[%s]" % object_id, "measure", "quantitative")], "%s: table column" % name)
            layout = source.find("layout")
            self.assertEqual((layout.get("dim-ordering"), layout.get("measure-ordering"), layout.get("show-structure")), ("alphabetic", "alphabetic", "true"))
            self.assertIsNotNone(source.find("semantic-values"), "%s: semantic-values" % name)

    def test_each_view_data_source_has_one_boolean_calculation_with_its_own_name(self):
        names = []
        for name in SHEETS:
            source = view_source(self.root, name)
            calculated = [node for node in source.findall("column") if node.find("calculation") is not None]
            self.assertEqual(len(calculated), 1, "%s: calculated fields" % name)
            node = calculated[0]
            self.assertRegex(node.get("name"), r"^\[Calculation_\d{16}\]$", "%s: calculation name" % name)
            self.assertEqual((node.get("datatype"), node.get("role"), node.get("type"), node.get("caption")), ("boolean", "dimension", "nominal", CALC_CAPTION))
            self.assertEqual(node.find("calculation").get("class"), "tableau")
            self.assertEqual(node.find("calculation").get("formula"), FORMULA, "%s: the formula" % name)
            names.append(node.get("name"))
        self.assertEqual(len(set(names)), 2, "the two calculated fields have distinct names: %s" % names)

    def test_the_supplier_id_is_hidden_and_the_supplier_name_has_its_caption(self):
        for name in SHEETS:
            columns = {node.get("name"): node for node in view_source(self.root, name).findall("column")}
            self.assertEqual(columns["[SupplierId]"].get("hidden"), "true", "%s: [SupplierId]@hidden" % name)
            self.assertEqual(columns["[SupplierName]"].get("caption"), "Supplier", "%s: [SupplierName]@caption" % name)
            self.assertIsNone(columns["[SupplierName]"].get("hidden"))


class ParameterTest(unittest.TestCase):
    def setUp(self):
        self.root = root_of()
        self.column = parameters_source(self.root).findall("column")

    def test_the_parameter_is_the_supplier_list(self):
        self.assertEqual(len(self.column), 1, "Parameters: columns")
        node = self.column[0]
        self.assertEqual(node.attrib, {"caption": PARAMETER_CAPTION, "datatype": "string", "name": PARAMETER, "param-domain-type": "list", "role": "measure",
                                       "type": "nominal", "value": '"%s"' % DEFAULT_PICK})
        self.assertEqual(node.find("calculation").get("class"), "tableau")
        self.assertEqual(node.find("calculation").get("formula"), '"%s"' % DEFAULT_PICK, "the formula's default")

    def test_the_members_are_the_supplier_names_of_the_dataset_in_alphabetical_order(self):
        names = supplier_names()
        self.assertEqual(len(names), 6)
        self.assertEqual(parameter_members(self.column[0]), ['"%s"' % name for name in names])
        members = parameter_members(self.column[0])
        self.assertEqual(members, sorted(members), "the file lists the members in alphabetical order")

    def test_the_default_is_one_of_the_members(self):
        self.assertIn(self.column[0].get("value"), parameter_members(self.column[0]))
        self.assertEqual(self.column[0].get("value"), '"%s"' % DEFAULT_PICK)

    def test_ribbon_and_box_packaging_is_escaped_once(self):
        text = read_text()
        self.assertEqual(text.count("Ribbon &amp; Box Packaging"), 2, "the member in the data source and in the dashboard")
        self.assertNotIn("&amp;amp;", text)
        self.assertNotIn("Ribbon & Box", text)

    def test_the_parameter_check_is_clean_on_the_real_file(self):
        self.assertEqual(parameter_problems(self.root, supplier_names()), [])

    def test_a_dropped_member_a_default_outside_the_members_and_a_renamed_member_are_found(self):
        names = supplier_names()
        root = copy.deepcopy(self.root)
        members = parameters_source(root).find("column").find("members")
        members.remove(members.findall("member")[-1])
        self.assertTrue([item for item in parameter_problems(root, names) if "are not the supplier names" in item], parameter_problems(root, names))
        root = copy.deepcopy(self.root)
        column = parameters_source(root).find("column")
        column.set("value", '"Not A Supplier"')
        column.find("calculation").set("formula", '"Not A Supplier"')
        self.assertTrue([item for item in parameter_problems(root, names) if "is not a member" in item], parameter_problems(root, names))
        root = copy.deepcopy(self.root)
        parameters_source(root).find("column").find("members").findall("member")[0].set("value", '"Cocoa Ridge Chocolatier"')
        self.assertTrue(parameter_problems(root, names))


class LabelTest(unittest.TestCase):
    def test_the_captions_are_the_ones_of_the_decision(self):
        root = root_of()
        for name, sheet in SHEETS.items():
            captions = {node.get("name"): node.get("caption") for node in view_source(root, name).findall("column") if node.get("caption") and node.get("datatype") != "table"}
            want = {"[SupplierName]": "Supplier"}
            for field, caption in sheet["fields"]:
                want["[%s]" % field] = caption
            calculated = [node.get("name") for node in view_source(root, name).findall("column") if node.find("calculation") is not None]
            want[calculated[0]] = CALC_CAPTION
            self.assertEqual(captions, want, name)

    def test_each_worksheet_repeats_the_captions_of_its_data_source(self):
        root = root_of()
        for name in SHEETS:
            source = {node.get("name"): node.get("caption") for node in view_source(root, name).findall("column") if node.get("caption")}
            sheet = worksheet(root, name)
            for dependencies in sheet.iter("datasource-dependencies"):
                if dependencies.get("datasource") == PARAMETERS:
                    continue
                for node in dependencies.iter("column"):
                    self.assertEqual(node.get("caption"), source.get(node.get("name")), (name, node.get("name")))

    def test_every_date_field_shown_has_the_date_format_everywhere_it_is_declared(self):
        root = root_of()
        dates = [node for node in root.iter("column") if node.get("datatype") == "date"]
        self.assertTrue(dates)
        for node in dates:
            self.assertEqual(node.get("default-format"), DATE_FORMAT, "column %s@default-format" % node.get("name"))
        self.assertEqual(sorted({node.get("name") for node in dates}), sorted("[%s]" % name for name in DATE_FIELDS))

    def test_the_data_sources_and_the_dashboard_have_their_titles(self):
        root = root_of()
        self.assertEqual([node.get("caption") for node in sources(root)[1:]], [LATE, STAKE])
        self.assertEqual([node.get("name") for node in root.find("dashboards").findall("dashboard")], [DASHBOARD])
        self.assertEqual([node.get("name") for node in root.find("worksheets").findall("worksheet")], [LATE, STAKE])


class SheetTest(unittest.TestCase):
    def setUp(self):
        self.root = root_of()

    def own(self, name):
        return view_source(self.root, name).get("name")

    def test_each_worksheet_reads_only_its_own_data_source_and_the_parameters(self):
        for name in SHEETS:
            view = worksheet(self.root, name).find("table").find("view")
            self.assertEqual([node.get("name") for node in view.find("datasources").findall("datasource")], [self.own(name), PARAMETERS], "%s: view datasources" % name)
            self.assertEqual([node.get("datasource") for node in view.findall("datasource-dependencies")], [PARAMETERS, self.own(name)], "%s: dependencies" % name)

    def test_there_are_two_worksheets_with_their_rows_fields_from_their_own_view(self):
        self.assertEqual([sheet.get("name") for sheet in self.root.find("worksheets").findall("worksheet")], [LATE, STAKE])
        for name, sheet in SHEETS.items():
            shown = rows_fields(worksheet(self.root, name))
            self.assertEqual(shown, [field for field, _ in sheet["fields"]], "%s: Rows fields" % name)
            available = columns_of(view_source(self.root, name))
            for field in shown:
                self.assertIn("[%s]" % field, available, "%s: %s is a column of %s" % (name, field, sheet["view"]))

    @staticmethod
    def suffix(field):
        return "ok" if field in DATE_FIELDS or field == "DaysLate" else "nk"

    def test_the_rows_use_tableaus_nesting(self):
        for name in SHEETS:
            text = worksheet(self.root, name).find("table").find("rows").text
            fields = rows_fields(worksheet(self.root, name))
            prefix = "[%s]." % self.own(name)
            want = "%s[none:%s:%s]" % (prefix, fields[-1], self.suffix(fields[-1]))
            for field in reversed(fields[:-1]):
                want = "(%s[none:%s:%s] / %s)" % (prefix, field, self.suffix(field), want)
            self.assertEqual(text, want, "%s: Rows" % name)

    def test_each_rows_field_is_a_discrete_exact_dimension(self):
        for name, sheet in SHEETS.items():
            instances = {node.get("name"): node for node in worksheet(self.root, name).iter("column-instance")}
            for field, _ in sheet["fields"]:
                found = [node for key, node in instances.items() if re.match(r"^\[none:%s:(nk|ok)\]$" % field, key)]
                self.assertEqual(len(found), 1, "%s: column-instance of %s" % (name, field))
                self.assertEqual(found[0].get("derivation"), "None", "%s: %s@derivation" % (name, field))
                self.assertIn(found[0].get("type"), ("nominal", "ordinal"), "%s: %s@type" % (name, field))

    def test_each_worksheet_has_one_filter_on_its_own_calculation_that_keeps_true(self):
        for name in SHEETS:
            source = view_source(self.root, name)
            calculation = [node.get("name") for node in source.findall("column") if node.find("calculation") is not None][0]
            instance = "[none:%s:nk]" % calculation[1:-1]
            view = worksheet(self.root, name).find("table").find("view")
            filters = view.findall("filter")
            self.assertEqual(len(filters), 1, "%s: filter" % name)
            node = filters[0]
            self.assertEqual(node.get("class"), "categorical", "%s: filter@class" % name)
            self.assertEqual(node.get("column"), "[%s].%s" % (self.own(name), instance), "%s: filter@column" % name)
            self.assertIsNone(node.get("filter-group"), "%s: filter@filter-group (no group is shared across sheets)" % name)
            members = list(node.iter("groupfilter"))
            self.assertEqual([(item.get("function"), item.get("member")) for item in members], [("member", "true")], "%s: the member" % name)
            self.assertEqual([item.text for item in view.find("slices").findall("column")], ["[%s].%s" % (self.own(name), instance)], "%s: slices" % name)

    def test_no_filter_group_is_shared_across_the_sheets(self):
        self.assertEqual([node.get("filter-group") for node in self.root.iter("filter") if node.get("filter-group")], [])

    def test_each_worksheet_declares_the_parameter_and_the_calculation(self):
        for name in SHEETS:
            dependencies = {node.get("datasource"): node for node in worksheet(self.root, name).iter("datasource-dependencies")}
            parameter = dependencies[PARAMETERS].findall("column")
            self.assertEqual([node.get("name") for node in parameter], [PARAMETER], "%s: the declared parameter" % name)
            self.assertEqual(parameter[0].get("caption"), PARAMETER_CAPTION)
            declared = [node for node in parameters_source(self.root).findall("column") if node.get("name") == PARAMETER][0]
            self.assertEqual(parameter[0].attrib, declared.attrib, "%s: the parameter as the Parameters data source declares it" % name)
            self.assertEqual(parameter[0].find("calculation").attrib, declared.find("calculation").attrib, "%s: the parameter's calculation" % name)
            own = dependencies[self.own(name)]
            calculated = [node for node in own.findall("column") if node.find("calculation") is not None]
            self.assertEqual([node.find("calculation").get("formula") for node in calculated], [FORMULA], "%s: the calculation" % name)
            self.assertEqual([(node.get("datatype"), node.get("role"), node.get("type")) for node in calculated], [("boolean", "dimension", "nominal")])
            self.assertEqual([node.get("caption") for node in own.findall("column") if node.get("name") == "[SupplierName]"], ["Supplier"])

    def test_each_worksheet_has_a_window_and_no_thumbnails(self):
        windows = self.root.find("windows").findall("window")
        self.assertEqual(sorted((node.get("class"), node.get("name")) for node in windows),
                         sorted([("worksheet", LATE), ("worksheet", STAKE), ("dashboard", DASHBOARD)]))
        self.assertIsNone(self.root.find("thumbnails"))


class DashboardTest(unittest.TestCase):
    def setUp(self):
        self.root = root_of()
        dashboards = self.root.find("dashboards").findall("dashboard")
        self.assertEqual(len(dashboards), 1, "dashboard")
        self.dashboard = dashboards[0]
        self.zones = list(self.dashboard.iter("zone"))

    def test_the_dashboard_holds_a_title_the_parameter_control_and_both_worksheets(self):
        sheets = [zone for zone in self.zones if zone.get("name") and zone.get("type-v2") is None]
        self.assertEqual([zone.get("name") for zone in sheets], [LATE, STAKE], "worksheet zones")
        controls = [zone for zone in self.zones if zone.get("type-v2") == "paramctrl"]
        self.assertEqual(len(controls), 1, "zone@type-v2='paramctrl'")
        self.assertEqual(controls[0].get("param"), "[%s].%s" % (PARAMETERS, PARAMETER), "paramctrl zone@param")
        self.assertEqual(controls[0].get("mode"), "compact", "paramctrl zone@mode (a list)")
        titles = [zone for zone in self.zones if zone.get("type-v2") == "title"]
        self.assertEqual(len(titles), 1, "zone@type-v2='title'")
        for zone in sheets:
            self.assertGreaterEqual(int(zone.get("y")), int(controls[0].get("y")) + int(controls[0].get("h")), "%s sits below the control" % zone.get("name"))
        self.assertGreaterEqual(int(controls[0].get("y")), int(titles[0].get("y")) + int(titles[0].get("h")), "the control sits below the title")
        ids = [zone.get("id") for zone in self.zones]
        self.assertEqual(len(ids), len(set(ids)), "zone ids are unique")

    def test_the_dashboard_has_no_filter_zone(self):
        self.assertEqual([zone.get("type-v2") for zone in self.zones if zone.get("type-v2") == "filter"], [])
        self.assertEqual([zone.get("param") for zone in self.zones if zone.get("param") and "federated" in zone.get("param")], [])

    def test_the_dashboard_declares_the_parameter_with_its_members(self):
        self.assertEqual([node.get("name") for node in self.dashboard.find("datasources").findall("datasource")], [PARAMETERS], "dashboard datasources")
        dependencies = self.dashboard.findall("datasource-dependencies")
        self.assertEqual([node.get("datasource") for node in dependencies], [PARAMETERS])
        columns = dependencies[0].findall("column")
        self.assertEqual([node.get("name") for node in columns], [PARAMETER])
        self.assertEqual(columns[0].attrib, parameters_source(self.root).find("column").attrib)
        self.assertEqual(columns[0].find("calculation").attrib, parameters_source(self.root).find("column").find("calculation").attrib,
                         "the dashboard's copy of the parameter's calculation")
        self.assertEqual(parameter_members(columns[0]), parameter_members(parameters_source(self.root).find("column")))


class ReferenceTest(unittest.TestCase):
    """The cross-references that Tableau resolves on open: a name that is declared nowhere, a filter on a field of another data source
    or a repeated id fails to load, and the shape tests above would not notice."""

    def setUp(self):
        self.text = read_text()
        self.root = root_of(self.text)

    def test_every_reference_of_each_worksheet_resolves_in_its_own_data_source(self):
        for name in SHEETS:
            self.assertEqual(references(self.root, name), [])

    def test_each_worksheet_uses_only_the_federated_name_of_its_rows(self):
        names = {}
        for name in SHEETS:
            used = set(re.findall(r"\[(federated\.[^\]]*)\]", ET.tostring(worksheet(self.root, name), encoding="unicode")))
            self.assertEqual(used, {view_source(self.root, name).get("name")}, name)
            names[name] = used
        self.assertEqual(len(set.union(*names.values())), 2, "the two worksheets use two data sources")

    def test_the_old_unprefixed_supplier_filter_is_found(self):
        root = copy.deepcopy(self.root)
        node = worksheet(root, LATE).find("table").find("view").find("filter")
        node.set("column", "[none:SupplierName:nk]")
        found = references(root, LATE)
        self.assertTrue([item for item in found if "has no data source prefix" in item], found)

    def test_a_filter_pointed_at_the_other_data_source_is_found(self):
        root = copy.deepcopy(self.root)
        other = view_source(root, STAKE).get("name")
        node = worksheet(root, LATE).find("table").find("view").find("filter")
        node.set("column", node.get("column").replace(view_source(root, LATE).get("name"), other))
        found = references(root, LATE)
        self.assertTrue([item for item in found if "not of its own data source" in item], found)
        self.assertTrue([item for item in found if "not the one of its Rows shelf" in item], found)

    def test_a_dropped_instance_a_dropped_parameter_declaration_and_a_foreign_calculation_are_found(self):
        root = copy.deepcopy(self.root)
        view = worksheet(root, STAKE).find("table").find("view")
        dependencies = [node for node in view.findall("datasource-dependencies") if node.get("datasource") != PARAMETERS][0]
        dependencies.remove([node for node in dependencies.findall("column-instance") if node.get("name") == "[none:CustomerId:nk]"][0])
        self.assertTrue([item for item in references(root, STAKE) if "[none:CustomerId:nk]" in item and "no column-instance" in item], references(root, STAKE))
        root = copy.deepcopy(self.root)
        view = worksheet(root, STAKE).find("table").find("view")
        view.remove([node for node in view.findall("datasource-dependencies") if node.get("datasource") == PARAMETERS][0])
        self.assertTrue(references(root, STAKE))
        root = copy.deepcopy(self.root)
        view = worksheet(root, STAKE).find("table").find("view")
        for node in view.iter("calculation"):
            if node.get("formula") == FORMULA:
                node.set("formula", "[SupplierName] = [Other].[Parameter 1]")
        self.assertTrue([item for item in references(root, STAKE) if "another data source" in item], references(root, STAKE))

    def test_a_rows_field_of_the_other_view_is_found(self):
        root = copy.deepcopy(self.root)
        rows = worksheet(root, LATE).find("table").find("rows")
        rows.text = rows.text.replace("[none:DaysLate:ok]", "[none:CustomerId:nk]")
        found = references(root, LATE)
        self.assertTrue([item for item in found if "[none:CustomerId:nk]" in item], found)

    def test_a_filter_on_another_column_and_a_filter_level_of_another_instance_are_found(self):
        root = copy.deepcopy(self.root)
        view = worksheet(root, LATE).find("table").find("view")
        node = [item for item in view.iter("column-instance") if item.get("name").startswith("[none:Calculation_")][0]
        node.set("column", "[SupplierName]")
        found = references(root, LATE)
        self.assertTrue([item for item in found if "not of its own column" in item], found)
        root = copy.deepcopy(self.root)
        worksheet(root, LATE).find("table").find("view").find("filter").find("groupfilter").set("level", "[none:ShipmentId:nk]")
        found = references(root, LATE)
        self.assertTrue([item for item in found if "not the column-instance of its filter column" in item], found)

    def test_an_undeclared_instance_in_a_pane_encoding_is_found(self):
        root = copy.deepcopy(self.root)
        pane = worksheet(root, LATE).find("table").find("panes").find("pane")
        ET.SubElement(ET.SubElement(pane, "encodings"), "text", {"column": "[%s].[none:ShipmentId:ok]" % view_source(root, LATE).get("name")})
        found = references(root, LATE)
        self.assertTrue([item for item in found if item.startswith(LATE + ": pane [none:ShipmentId:ok]")], found)

    def test_the_ids_and_uuids_are_unique_and_well_formed(self):
        uuids = [node.get("uuid") for node in self.root.iter("simple-id")]
        self.assertEqual(len(uuids), 6, "one simple-id per worksheet, dashboard and window: %d" % len(uuids))
        self.assertEqual(len(uuids), len(set(uuids)), "simple-id@uuid repeats")
        for value in uuids:
            self.assertRegex(value, "^" + _GUID + "$")
        ids = []
        for name in SHEETS:
            ids.extend(node.get("id") for node in view_source(self.root, name).find("object-graph").find("objects").findall("object"))
        self.assertEqual(len(ids), len(set(ids)))
        calculations = [node.get("name") for node in self.root.find("datasources").iter("column") if node.find("calculation") is not None and node.get("name") != PARAMETER]
        self.assertEqual(len(calculations), len(set(calculations)))

    def test_the_dashboard_viewpoints_are_the_worksheets_of_its_zones(self):
        dashboard = self.root.find("dashboards").find("dashboard")
        zones = sorted(zone.get("name") for zone in dashboard.iter("zone") if zone.get("name") and zone.get("type-v2") is None)
        window = [node for node in self.root.find("windows").findall("window") if node.get("class") == "dashboard"][0]
        viewpoints = sorted(node.get("name") for node in window.find("viewpoints").findall("viewpoint"))
        self.assertEqual(viewpoints, zones)

    def test_the_visible_text_has_us_spelling_the_ux_vocabulary_and_no_hype_or_ai(self):
        text = []
        for node in self.root.iter():
            text.extend(value for key, value in node.attrib.items() if key in ("caption", "name") and node.tag in ("column", "datasource", "object", "worksheet", "dashboard", "zone", "window"))
        text.extend(re.findall(r"<!--(.*?)-->", self.text, re.DOTALL))
        joined = " ".join(text)
        self.assertIn(CALC_CAPTION, joined)
        for pattern in (r"\bAI\b", r"artificial", r"intelligen", r"smart", r"magic", r"revolution", r"seamless", r"powerful", r"\bstore order",
                        r"colour", r"behaviour", r"analyse", r"centre", r"organis", r"favour", r"cancelled", r"lic[e]nce"):
            self.assertIsNone(re.search(pattern, joined, re.IGNORECASE), "text matches %s" % pattern)
        self.assertEqual(re.findall(r"[^\x00-\x7f]", self.text), [], "no emoji or other non-ASCII character")


class TieTest(unittest.TestCase):
    """Each worksheet and the statements that the query test runs for it select the same fields from the same view, with no join,
    filter on <alias>.SupplierName = ? and group by the same fields (named, and the ordinal form of DW-534)."""

    def table_form(self, constant, statements, view):
        match = re.fullmatch(
            r"SELECT (?P<select>[\w.]+(?:, [\w.]+)*) FROM %s\.(?P<view>\w+) (?P<alias>\w+) "
            r"WHERE (?P=alias)\.SupplierName = \? GROUP BY (?P<group>[\w.]+(?:, [\w.]+)*)" % SCHEMA,
            statements[constant],
        )
        self.assertIsNotNone(match, "%s is not the form SELECT fields FROM view v WHERE v.SupplierName = ? GROUP BY fields (no join): %s" % (constant, statements[constant]))
        return match

    def test_each_statement_is_its_worksheets_query(self):
        root = root_of()
        statements = reader_statements()
        for name, sheet in SHEETS.items():
            self.assertIn(sheet["table"], statements, "tableau-reader.java has no %s" % sheet["table"])
            fields = rows_fields(worksheet(root, name))
            available = columns_of(view_source(root, name))
            for field in fields:
                self.assertIn("[%s]" % field, available, "%s: %s is a column of its view" % (name, field))
            match = self.table_form(sheet["table"], statements, sheet["view"])
            alias = match.group("alias")
            self.assertEqual(match.group("view"), sheet["view"], "%s: the view" % sheet["table"])
            selected = ["%s.%s" % (alias, field) for field in fields]
            self.assertEqual(match.group("select").split(", "), selected, "%s: the selected fields" % sheet["table"])
            self.assertEqual(match.group("group").split(", "), selected, "%s: the grouped fields" % sheet["table"])
            self.assertNotRegex(statements[sheet["table"]], r"(?i)\bjoin\b", "%s: no join" % sheet["table"])

    def test_each_ordinal_statement_is_its_table_statement_with_only_the_group_by_changed(self):
        statements = reader_statements()
        for sheet in SHEETS.values():
            self.assertIn(sheet["ordinal"], statements, "tableau-reader.java has no %s" % sheet["ordinal"])
            table = statements[sheet["table"]]
            count = len(self.table_form(sheet["table"], statements, sheet["view"]).group("group").split(", "))
            want = table[:table.index(" GROUP BY ")] + " GROUP BY " + ", ".join(str(number) for number in range(1, count + 1))
            self.assertEqual(statements[sheet["ordinal"]], want, sheet["ordinal"])

    def test_each_worksheet_uses_only_its_rows_fields_and_the_calculation(self):
        root = root_of()
        for name in SHEETS:
            table = worksheet(root, name).find("table")
            calculation = [node.get("name") for node in view_source(root, name).findall("column") if node.find("calculation") is not None][0][1:-1]
            used = set(re.findall(r"\[[a-z]*:([^:\]]+):[a-z]+\]", ET.tostring(table, encoding="unicode")))
            self.assertEqual(used, set(rows_fields(worksheet(root, name))) | {calculation}, "%s: the fields on every shelf, encoding and filter" % name)
            self.assertEqual(table.find("view").find("aggregation").get("value"), "true", "%s: aggregation (a GROUP BY of the shown fields)" % name)

    def test_the_statements_are_constant_text(self):
        with open(READER, encoding="utf-8") as handle:
            source = handle.read()
        sql = r'"(?:SELECT|INSERT|UPDATE|DELETE) '
        self.assertGreater(len(re.findall(sql, source)), 2, "the reader's SQL literals")
        self.assertEqual(re.findall(r"\+\s*" + sql + r"|" + sql + r'[^"]*"\s*\+', source), [], "an SQL literal joined to other text")
        self.assertNotRegex(source, r"String\.format|\.formatted\(|StringBuilder", "SQL text built at run time")
        statements = reader_statements()
        for sheet in SHEETS.values():
            for key in ("table", "ordinal"):
                self.assertEqual(statements[sheet[key]].count("?"), 1, sheet[key])


class PickBehaviorTest(unittest.TestCase):
    """What the pick does on screen, and the form details that a shape test lets through: a filter that excludes the
    picked supplier instead of keeping it, a field on the Columns shelf, zones that overlap, the form with fingerprint elements."""

    UI = "{%s}" % USER_NAMESPACE

    def setUp(self):
        self.root = root_of()

    def test_each_filter_keeps_the_members_it_lists_and_lists_them_as_tableau_saved_them(self):
        for name in SHEETS:
            item = worksheet(self.root, name).find("table").find("view").find("filter").find("groupfilter")
            self.assertEqual(item.get(self.UI + "ui-enumeration"), "inclusive", "%s: the filter keeps true, it does not exclude it" % name)
            self.assertEqual((item.get(self.UI + "ui-domain"), item.get(self.UI + "ui-marker")), ("database", "enumerate"), "%s: the filter's ui attributes" % name)

    def test_each_worksheet_is_a_table_of_rows_only(self):
        for name in SHEETS:
            cols = worksheet(self.root, name).find("table").find("cols")
            self.assertEqual(((cols.text or "").strip(), len(cols)), ("", 0), "%s: nothing on the Columns shelf" % name)

    def test_the_dashboard_zones_tile_the_page_from_top_to_bottom_without_overlap(self):
        flow = [zone for zone in self.root.find("dashboards").find("dashboard").iter("zone") if zone.get("type-v2") == "layout-flow"]
        self.assertEqual(len(flow), 1)
        children = list(flow[0].findall("zone"))
        self.assertEqual([zone.get("type-v2") or zone.get("name") for zone in children], ["title", "paramctrl", LATE, STAKE], "the order of the zones")
        top = 0
        for zone in children:
            self.assertEqual((int(zone.get("x")), int(zone.get("w"))), (0, 100000), "%s: full width" % (zone.get("type-v2") or zone.get("name")))
            self.assertEqual(int(zone.get("y")), top, "%s starts where the one above ends" % (zone.get("type-v2") or zone.get("name")))
            top += int(zone.get("h"))
        self.assertLessEqual(top, 100000, "the zones fit on the page")

    def test_the_table_columns_are_captioned_with_their_view(self):
        for name, sheet in SHEETS.items():
            tables = [node for node in view_source(self.root, name).findall("column") if node.get("datatype") == "table"]
            self.assertEqual([node.get("caption") for node in tables], [sheet["view"]], "%s: table column caption" % name)

    def test_the_form_check_finds_the_fingerprint_form_of_a_manifest_flag_and_an_object_graph(self):
        root = copy.deepcopy(self.root)
        ET.SubElement(list(root)[0], "_.fcp.ObjectModelEncapsulateLegacy.true...ObjectModelEncapsulateLegacy")
        self.assertTrue([item for item in form_problems(root) if "fcp form" in item], form_problems(root))
        root = copy.deepcopy(self.root)
        view_source(root, STAKE).find("object-graph").set("_.fcp.ObjectModelSharedDimensions.true...x", "y")
        self.assertTrue([item for item in form_problems(root) if "fcp form" in item], form_problems(root))


if __name__ == "__main__":
    unittest.main()
