#!/usr/bin/env python3
"""The signature check: the seams that later lanes build on keep the names, signatures and key orders they have today (Python
standard library only; no instance is needed).

  ci/signature.py check [root]    one PASS or FAIL line per seam; exit 1 on any FAIL
  ci/signature.py print [root]    the baseline: one line "<seam><TAB><file><TAB><text>" for each pinned line, for ci/seams.txt

root is the folder that holds ci/seams.txt and the files the seams name (default: this repository). SEAMS below is the checker's
own table: each entry is (seam, file, selector). A selector reads the lines it pins from the file, and ci/seams.txt holds
what they say today. A deliberate seam change edits ci/seams.txt in a contract story, so the change is one visible line.

Selectors:
  members(names...)   the declaration line of each named member of an ObjectScript class ("Class" is the class line; a Parameter
                      line keeps its value), in the order given
  public(kind)        every ClassMethod and Method declaration line that is neither Private nor Internal, in file order; a new
                      public method is not a change of the seam, a changed or removed one is (an open selector)
  keys(method, rx)    the ordered keys the method body sets, found by the expressions rx (first group of each match)
  required(schema)    the required list of a schema of a contract file, one line for each name, in order
  py(names...)        a Python def, class or constant of the module, from its syntax tree
  reads(function)     the attribute names a Python function reads with getattr, hasattr or a comparison with a name
  lines(rx...)        the first line of a text file that each expression matches, in the order given
  block(start, end)   the lines from the first match of start to the next match of end, both included
A FAIL line reads "FAIL seam <name>: <file>: expected <line>, found <line or missing>".
"""
import ast
import json
import os
import re
import sys

DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASELINE = os.path.join("ci", "seams.txt")
MISSING = "missing"
MEMBER_KINDS = "ClassMethod|Method|Parameter|Property|Query|XData|Index|Relationship"


def normal(text):
    return " ".join(text.split())


def read(root, name):
    with open(os.path.join(root, name), encoding="utf-8") as handle:
        return handle.read().split("\n")


def declaration(lines, start):
    """The declaration that begins at lines[start], joined while its parentheses are open."""
    text = lines[start]
    index = start
    while text.count("(") > text.count(")") and index + 1 < len(lines):
        index += 1
        text += " " + lines[index].strip()
    return normal(text)


def find_member(lines, name):
    pattern = r"^Class\s" if name == "Class" else r"^(?:%s)\s+%s\b" % (MEMBER_KINDS, re.escape(name))
    for index, line in enumerate(lines):
        if re.match(pattern, line):
            return index
    return None


class Members:
    def __init__(self, *names):
        self.names = names
        self.open = False

    def pinned(self, root, file):
        lines = read(root, file)
        found = []
        for name in self.names:
            index = find_member(lines, name)
            found.append(MISSING if index is None else declaration(lines, index))
        return found


class Public:
    """Every public method of a class. The line of a method that is gone makes the check fail; a method added does not."""

    def __init__(self):
        self.open = True

    def pinned(self, root, file):
        lines = read(root, file)
        found = []
        for index, line in enumerate(lines):
            if re.match(r"^(?:ClassMethod|Method)\s", line):
                text = declaration(lines, index)
                if not re.search(r"\[[^\]]*\b(?:Private|Internal)\b", text):
                    found.append(text)
        return found


class Keys:
    def __init__(self, method, expression):
        self.method = method
        self.expression = re.compile(expression)
        self.open = False

    def pinned(self, root, file):
        lines = read(root, file)
        index = find_member(lines, self.method)
        if index is None:
            return [MISSING]
        keys = []
        for line in lines[index + 1:]:
            if line.rstrip() == "}" and not line.startswith(" "):
                break
            for match in self.expression.finditer(line):
                key = next((g for g in match.groups() if g), None)
                if key and key not in keys:
                    keys.append(key)
        return ["key " + key for key in keys] or [MISSING]


class Required:
    def __init__(self, schema):
        self.schema = schema
        self.open = False

    def pinned(self, root, file):
        with open(os.path.join(root, file), encoding="utf-8") as handle:
            doc = json.load(handle)
        schema = ((doc.get("components") or {}).get("schemas") or {}).get(self.schema)
        required = (schema or {}).get("required")
        return ["required " + name for name in required] if isinstance(required, list) else [MISSING]


def source_nodes(root, file):
    with open(os.path.join(root, file), encoding="utf-8") as handle:
        return ast.parse(handle.read())


class Py:
    def __init__(self, *names):
        self.names = names
        self.open = False

    def pinned(self, root, file):
        tree = source_nodes(root, file)
        found = []
        for name in self.names:
            text = MISSING
            for node in tree.body:
                if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and node.name == name:
                    text = "def %s(%s)%s" % (name, ast.unparse(node.args), " -> " + ast.unparse(node.returns) if node.returns else "")
                elif isinstance(node, ast.ClassDef) and node.name == name:
                    text = "class %s(%s)" % (name, ", ".join(ast.unparse(base) for base in node.bases))
                elif isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id == name for t in node.targets):
                    text = "%s = %s" % (name, ast.unparse(node.value))
            found.append(text)
        return found


class Reads:
    def __init__(self, function):
        self.function = function
        self.open = False

    def pinned(self, root, file):
        tree = source_nodes(root, file)
        for node in tree.body:
            if isinstance(node, ast.FunctionDef) and node.name == self.function:
                seen = []
                for inner in ast.walk(node):
                    where = None
                    if isinstance(inner, ast.Call) and isinstance(inner.func, ast.Name) and inner.func.id in ("getattr", "hasattr") and len(inner.args) >= 2 and isinstance(inner.args[1], ast.Constant) and isinstance(inner.args[1].value, str):
                        where = inner.args[1]
                    elif isinstance(inner, ast.Compare) and len(inner.comparators) == 1 and isinstance(inner.comparators[0], ast.Constant) and isinstance(inner.comparators[0].value, str) and inner.comparators[0].value.isidentifier() and isinstance(inner.left, (ast.Attribute, ast.Name)):
                        where = inner.comparators[0]
                    if where is not None:
                        seen.append((where.lineno, where.col_offset, where.value))
                names = []
                for _, _, value in sorted(seen):
                    if value not in names:
                        names.append(value)
                return ["%s reads %s" % (self.function, name) for name in names] or [MISSING]
        return [MISSING]


class Lines:
    def __init__(self, *expressions):
        self.expressions = [re.compile(e) for e in expressions]
        self.open = False

    def pinned(self, root, file):
        lines = read(root, file)
        found = []
        for expression in self.expressions:
            hit = next((line for line in lines if expression.search(line)), None)
            found.append(MISSING if hit is None else normal(hit))
        return found


class Block:
    def __init__(self, start, end):
        self.start = re.compile(start)
        self.end = re.compile(end)
        self.open = False

    def pinned(self, root, file):
        lines = read(root, file)
        for index, line in enumerate(lines):
            if self.start.search(line):
                found = [normal(line)]
                for inner in lines[index + 1:]:
                    found.append(normal(inner))
                    if self.end.search(inner):
                        return found
                break
        return [MISSING]


OPS = "src/OcuDocket/Ops/"
CORE = "src/OcuDocket/Core/"
API = "src/OcuDocket/Api/"
FLOW = "src/OcuDocket/Flow/"
TEXT = "src/OcuDocket/Text/"
STORE = "src/OcuDocket/Store/"
PRODUCT = "src/OcuDocket/Product/"
SHELL = "web/src/app/shell/"
TYPE_BASES = ("Role", "CustomObject", "Seed", "ProductionItem", "Cube", "Kpi", "Setting")
WAREHOUSE_CUBES = ("Inventory", "SalesOrders", "SalesLines", "SupplyShipments")

SEAMS = [
    ("declaration", CORE + "Declaration.cls", Members("Class", "Step", "Rank", "TypeName", "Apply", "Ordered", "Run")),
]
for _base in TYPE_BASES:
    _names = ["Class", "Rank", "TypeName", "Apply"] + (["CarriesHead"] if _base == "CustomObject" else [])
    SEAMS.append(("declaration-types", OPS + _base + "Declaration.cls", Members(*_names)))
SEAMS += [
    ("command", FLOW + "Command.cls", Members("Class", "RESPONSECLASSNAME", "Step", "InstallOrder", "Action", "PressId", "Run")),
    ("command", FLOW + "Outcome.cls", Members("Class", "Outcome", "Code", "Changed")),
    ("press", FLOW + "Press.cls", Members("Run", "Deadline")),
    ("press", FLOW + "Gate.cls", Members("Send", "Queue")),
    ("area", API + "Area.cls", Members("Class", "Prefix", "Step", "Context", "Reply", "Prefixes", "Resolve", "UseSession")),
    ("area", API + "Router.cls", Members("UseSession")),
    ("envelope", API + "Envelope.cls", Members("Wrap")),
    ("envelope", API + "Envelope.cls", Keys("Wrap", r"Set envelope\.(\w+)\s*=")),
    ("envelope", "contract/common.json", Required("Envelope")),
    ("error", API + "ErrorWriter.cls", Members("Write")),
    ("error", API + "ErrorWriter.cls", Keys("Write", r'"(\w+)":\(')),
    ("error", API + "CodedError.cls", Members("%OnNew", "CodeOf")),
    ("error", "contract/common.json", Required("Error")),
    ("status", API + "Status.cls", Members("Get")),
    ("status", API + "Status.cls", Keys("Get", r'Set data\.(\w+)\s*=|SetOrNull\(data, "(\w+)"|data\.%Set\("(\w+)"')),
    ("status", "contract/status.json", Required("StatusPayload")),
    ("catalog", TEXT + "Catalog.cls", Members("Class", "Prefix", "Step", "Entries")),
    ("catalog", TEXT + "Renderer.cls", Members("Render", "RenderForRecord", "Names")),
    ("catalog", TEXT + "Formatter.cls", Public()),
    ("bridge", "src/OcuDocket/Rules/Bridge.cls", Members("Call", "Tool", "Plugins", "Features")),
    ("plugin", "python/ocudocket/plugins.py", Py("scan", "figures", "GROUPS", "FIGURE_NAME", "PluginError", "detect", "plan")),
    ("plugin", "python/ocudocket/plugins.py", Reads("_step_of")),
    ("plugin", "python/ocudocket/plugins.py", Reads("_check")),
    ("plugin", "python/ocudocket_io/expected.py", Py("read", "compare", "same", "check", "owners", "compare_steps")),
    ("plugin", "python/ocudocket_io/agreement.py", Py("differences")),
    ("engine", "python/ocudocket/engine/stock.py", Py("inventory_lots", "unit_prices", "cutoff", "can_ship", "stock_on_hand", "expired_stock", "expiring_within",
                                                       "shippable_stock", "share", "next_expiring_lot")),
    ("engine", "python/ocudocket/engine/stock.py", Lines(r'^\s*return \{"lot": ')),
    ("engine", "python/ocudocket/engine/deliveries.py", Py("supply_shipments", "suppliers", "on_time_share", "longest_delivery_days", "on_the_way", "overdue_shipments",
                                                            "shipment_totals")),
    ("engine", "python/ocudocket/engine/weather.py", Py("humid_periods")),
    ("engine", "python/ocudocket/engine/figures.py", Py("figures", "worked", "OWNER", "STEP")),
    ("step-3-engine", "python/ocudocket/engine/ordering.py", Py("order_lead_time", "supplier_choice", "order_by_date")),
    ("step-3-engine", "python/ocudocket/engine/today.py", Py("parts_short_today")),
    ("step-3-engine", "python/ocudocket/engine/figures_3.py", Py("worked", "OWNER", "STEP")),
    ("step-3-engine", "python/ocudocket/engine/deliveries.py", Py("placed_dates", "is_overdue", "estimated_arrival")),
    ("step-1-calls", API + "Kpi.cls", Members("Class", "Prefix", "Step")),
    ("step-1-calls", API + "Lots.cls", Members("Class", "Prefix", "Step")),
    ("step-1-calls", API + "Humidity.cls", Members("Class", "Prefix", "Step")),
    ("step-1-calls", API + "Area.cls", Members("NotBuilt")),
    ("step-1-calls", TEXT + "Calls.cls", Keys("Entries", r'"(calls\.[a-z-]+\.[a-z-]+)":')),
    ("step-1-calls", "contract/kpis.json", Required("Kpi")),
    ("step-1-calls", "contract/kpis.json", Required("TaskCheck")),
    ("step-1-calls", "contract/kpis.json", Required("TaskCheckRow")),
    ("step-1-calls", "contract/lots.json", Required("NextExpiringLot")),
    ("step-1-calls", "contract/lots.json", Required("SkippedLot")),
    ("step-1-calls", "contract/humidity.json", Required("Humidity")),
    ("step-1-calls", "contract/humidity.json", Required("Warning")),
    ("step-1-calls", "contract/humidity.json", Required("TwoCounts")),
    ("step-2a-calls", "contract/decisions.json", Required("DecisionList")),
    ("step-2a-calls", "contract/decisions.json", Required("DeadlineGroup")),
    ("step-2a-calls", "contract/decisions.json", Required("DecisionRow")),
    ("step-2a-calls", "contract/decisions.json", Required("OpenDecision")),
    ("step-2a-calls", "contract/decisions.json", Required("SettledDecision")),
    ("step-2a-calls", "contract/decisions.json", Required("FailedDecision")),
    ("step-2a-calls", "contract/decisions.json", Required("ItemFact")),
    ("step-2a-calls", "contract/decisions.json", Required("Option")),
    ("step-2a-calls", "contract/decisions.json", Required("EffectLine")),
    ("step-2a-calls", "contract/decisions.json", Required("RowsLink")),
    ("step-2a-calls", "contract/decisions.json", Required("Rows")),
    ("step-2a-calls", "contract/decisions.json", Required("Row")),
    ("step-2a-calls", "contract/decisions.json", Required("WeekTable")),
    ("step-2a-calls", "contract/decisions.json", Required("ApproveRequest")),
    ("step-2a-calls", "contract/decisions.json", Required("PressAnswer")),
    ("step-2a-calls", "contract/decisions.json", Required("MovedFigure")),
    ("step-2a-calls", "contract/strip.json", Required("Strip")),
    ("step-2a-calls", "contract/strip.json", Required("Job")),
    ("step-2a-calls", "contract/strip.json", Required("ConfirmRequest")),
    ("step-2a-calls", "contract/log.json", Required("LogEntry")),
    ("step-2a-calls", "contract/settings.json", Required("Setting")),
    ("step-2a-calls", "contract/settings.json", Required("MinimumDaysChoice")),
    ("step-2a-calls", "contract/settings.json", Required("MinimumDaysChange")),
    ("shape", FLOW + "Shape.cls", Members("Warning", "WarningOf", "Item", "ItemOf", "DecisionRowOf", "RowsOf", "RecordTexts")),
    ("shape", FLOW + "SoftGoods.cls", Members("Class", "Step", "Block")),
    ("step-2a-items", "python/ocudocket/items.py", Py("GROUPS", "DETAIL_LENGTH", "money", "number", "count", "date", "text", "keyed", "at", "fields", "rows", "created_uid", "check_plan")),
    ("step-2a-items", "python/ocudocket/engine/deadlines.py", Py("group", "groups")),
    ("step-2a-items", "python/ocudocket/engine/need.py", Py("demand_forecast", "bill_of_materials", "days", "forecast_by_day", "orders_by_day", "basket_need", "part_need", "need")),
    ("step-2a-items", "python/ocudocket/engine/supply.py", Py("arrivals", "simulate", "supply", "savings", "shelf_life_left")),
    ("step-2a-items", "python/ocudocket/engine/deliveries.py", Py("purchase_orders", "purchase_order_lines", "on_order")),
    ("step-2a-items", "python/ocudocket/engine/sales.py", Py("sales_shipments")),
    ("step-2a-items", OPS + "CandidateKpiDeclaration.cls", Members("Class", "HeadObject")),
    ("ready", CORE + "SavedCopy.cls", Members("IsReady")),
    ("clock", CORE + "Clock.cls", Members("Now")),
    ("context", CORE + "Context.cls", Members("Load", "Reload", "Plain")),
    ("data-api", PRODUCT + "DataApi.cls", Public()),
    ("data-api", PRODUCT + "Client.cls", Members("Send")),
    ("cube-build", PRODUCT + "Cubes.cls", Members("Build")),
    *[("warehouse-cubes", OPS + _cube + "Cube.cls", Members("Class", "Step", "CubeClass", "OverCandidates")) for _cube in WAREHOUSE_CUBES],
    ("sign-in", OPS + "Installer.cls", Members("WriteSignIn")),
    ("sign-in", OPS + "Installer.cls", Keys("WriteSignIn", r'object\.%Set\("(\w+)"')),
    ("area-folders", "web/tools/gen-areas.mjs", Lines(r"const SHELL = ", r"entry\.name !== SHELL", r"if \(!has\('area'\)\)", r"if \(has\('routes'\)", r"areas\.push\(",
                                                     r"const base = path\.join\(webDir, ", r"const has = \(name\) =>", r"import \{ area as area",
                                                     r"import \{ routes as routes", r"import \{ guide as guide")),
    ("area-folders", SHELL + "area.ts", Block(r"export const HOME_SLOT_ORDER = \{", r"\} as const;")),
    ("area-folders", SHELL + "view.component.ts", Lines(r"selector: 'ocu-view'")),
    ("shell-hooks", SHELL + "frame.ts", Lines(r"^export class Frame\b", r"^\s*readonly version\b", r"^\s*readonly changesStopped\b", r"^\s*pause\(", r"^\s*pressStarted\(")),
    ("subclasses", CORE + "Subclasses.cls", Members("ByPrefix", "Loaded")),
    ("steps", CORE + "Config.cls", Members("Steps", "IsOn", "StepNames")),
    ("state-version", CORE + "StateVersion.cls", Members("Current")),
    ("state", STORE + "State.cls", Public()),
    ("press-records", STORE + "Press.cls", Members("Begin", "SetWho", "End")),
    ("service-account", OPS + "ServiceAccount.cls", Members("Name", "Raise", "Lower", "Remove")),
    ("demo-setting", OPS + "DemoSetting.cls", Public()),
    ("after-install", OPS + "Installer.cls", Members("AfterInstall", "AfterInstallJob")),
    ("dataset", PRODUCT + "Dataset.cls", Members("Load", "Fetch", "Check")),
    ("check-lines", PRODUCT + "Dataset.cls", Members("CheckLine")),
    ("check-lines", OPS + "Figures.cls", Members("FigureLine")),
    ("stack", "ci/stack.sh", Block(r"^usage\(\) \{", r"^EOF$")),
    ("lists", FLOW + "Lists.cls", Members("DecisionList", "Decision", "Strip", "JobOrder", "Rows", "TableRows", "ResultRows")),
    ("lists", FLOW + "CandidateWriter.cls", Members("DeclarationOf", "Records")),
    ("lists", FLOW + "Recompute.cls", Members("Arguments")),
    ("lists", FLOW + "Shape.cls", Members("Failure", "TextOf")),
    ("lists", API + "Decisions.cls", Members("Class", "Prefix", "Step", "List", "One", "Rows", "Approve")),
    ("lists", API + "Strip.cls", Members("Class", "Prefix", "Step", "Read", "Rows", "Confirm")),
    ("lists", "python/ocudocket/plugins.py", Py("candidate")),
    ("lists", "python/ocudocket_io/tables.py", Py("lists_rows", "read")),
    ("lists", "python/ocudocket_io/recompute.py", Py("rows")),
    ("lists", "python/ocudocket_io/agreement.py", Py("lists_differences")),
    ("scans", "ci/layers.py", Lines(r"usage: ci/layers\.py")),
    ("scans", "ci/steps.py", Lines(r"usage: ci/steps\.py")),
]


def current(root):
    """([(seam, file, lines)], problems): what the files say now, in table order."""
    held = []
    problems = []
    for seam, file, selector in SEAMS:
        try:
            lines = selector.pinned(root, file)
        except (OSError, ValueError, SyntaxError) as exc:
            problems.append("FAIL seam %s: %s: cannot be read: %s" % (seam, file, exc))
            lines = []
        for index, (other, name, before, was_open) in enumerate(held):
            if (other, name) == (seam, file):
                held[index] = (other, name, before + lines, was_open or selector.open)
                break
        else:
            held.append((seam, file, lines, selector.open))
    return held, problems


def baseline_text(root):
    held, problems = current(root)
    out = []
    for seam, file, lines, _ in held:
        if MISSING in lines:
            problems.append("FAIL seam %s: %s: a pinned line is missing" % (seam, file))
        out.extend("%s\t%s\t%s" % (seam, file, line) for line in lines)
    return out, problems


def parse_baseline(root):
    """({(seam, file): [lines]}, problems)."""
    path = os.path.join(root, BASELINE)
    try:
        with open(path, encoding="utf-8") as handle:
            rows = handle.read().split("\n")
    except OSError:
        return {}, ["FAIL signature: %s is not there" % BASELINE.replace(os.sep, "/")]
    base = {}
    problems = []
    for number, row in enumerate(rows, 1):
        if row == "":
            continue
        parts = row.split("\t")
        if len(parts) != 3:
            problems.append("FAIL signature: %s line %d is not <seam>, <file> and <text> separated by tabs" % (BASELINE, number))
            continue
        base.setdefault((parts[0], parts[1]), []).append(parts[2])
    return base, problems


def compare(expected, found, open_selector):
    """The (expected, found) pairs that differ."""
    if open_selector:
        return [(line, MISSING) for line in expected if line not in found]
    differ = []
    for index in range(max(len(expected), len(found))):
        want = expected[index] if index < len(expected) else "(nothing)"
        have = found[index] if index < len(found) else MISSING
        if want != have:
            differ.append((want, have))
    return differ


def check(root):
    base, problems = parse_baseline(root)
    held, read_problems = current(root)
    problems += read_problems
    table = {(seam, file) for seam, file, _, _ in held}
    for key in sorted(set(base) - table):
        problems.append("FAIL seam %s: %s: ci/seams.txt names a seam and file that the checker's table does not hold" % key)
    seams = []
    totals = 0
    for seam, file, lines, open_selector in held:
        expected = base.get((seam, file))
        if seam not in seams:
            seams.append(seam)
        if not expected:
            problems.append("FAIL seam %s: %s: no line in ci/seams.txt" % (seam, file))
            continue
        totals += len(expected)
        for want, have in compare(expected, lines, open_selector)[:5]:
            problems.append("FAIL seam %s: %s: expected %s, found %s" % (seam, file, want, have))
    bad = {line.split(":")[0] for line in problems}
    for seam in seams:
        if "FAIL seam %s" % seam not in bad:
            print("PASS seam %s" % seam)
    for line in problems:
        print(line)
    if problems:
        return 1
    print("PASS signature: %d seams, %d lines pinned" % (len(seams), totals))
    return 0


def show(root):
    out, problems = baseline_text(root)
    for line in problems:
        print(line, file=sys.stderr)
    if problems:
        return 1
    for line in out:
        print(line)
    return 0


def main(argv):
    if len(argv) in (2, 3) and argv[1] in ("check", "print"):
        root = os.path.abspath(argv[2]) if len(argv) == 3 else DEFAULT_ROOT
        return check(root) if argv[1] == "check" else show(root)
    sys.stderr.write("usage: ci/signature.py check [root] | print [root]\n")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
