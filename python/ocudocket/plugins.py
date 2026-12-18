"""The plug-in scan: finds the kinds, jobs and warnings that are on, by convention, with no list to edit.

A plug-in is one module in a group package (kinds, jobs or warnings); its plug-in id is the module name with _ written as -, at
most candidates.KIND_LENGTH (32) characters (the length of the kind attribute of every head object), and an id of the form
step-<step>-engine is the engine owner's (the owner of a step's figures) and is refused. It states these things:

  STEP    a module-level string literal naming the step that switches the module on;
  KIND    a string equal to the module name with _ written as -;
  detect  a callable;
  plan    a callable plan(tables, context, candidate, option), when the module has one (see plan() below);
  figures a callable figures(tables, context), when the module states reference figures (see figures() below).

detect(tables, context, readings) is what the recompute calls on every listed plug-in (see detect() below): tables is
{table: [row dict]}, context is plain data, and readings is the stored readings as a list of row dicts, or None. It knows no clock,
no state and no file, and returns the candidates it finds: a list of objects, each with a non-empty "subject" and the attributes of
the candidate's custom object; a head field other than subject is a breach. A candidate of a kinds or jobs module is an item of
the interface of ocudocket.items, and its fields are the one canonical detail items.fields makes of it. The uid <kind>__<subject> is at most 50 characters. A
field value is plain data: a string, an integer, a boolean, None or a Decimal (sent as a decimal string); a float is a breach.
A number attribute's value is rounded to the decimals the product keeps of it (two for a Numeric) before it is compared.

The scan reads STEP from the module's source, without importing it, and imports only the modules whose step is on. A module
that breaks the contract raises one PluginError naming it, and the scan stops there: modules are taken in module-name order.

One price per part (stock.unit_prices) is the engine's rule. A part that breaks it (unpriced) is set aside before detect, candidate
and plan call any module: the tables the modules get lack that part's lots, purchase order lines and the supply shipment lines of
those lines or of that part, taken out without being read, and the other tables are untouched. When no part breaks the rule the
modules get the very tables that were given.
figures stays strict: it gives the tables to the modules as they are, so a dataset that breaks the rule is still refused.
"""
import ast
import importlib
import importlib.util
import json
import pkgutil
import re

from ocudocket import candidates, items, plain
from ocudocket.engine import deliveries, stock

GROUPS = ("ocudocket.kinds", "ocudocket.jobs", "ocudocket.warnings")
FIGURE_NAME = re.compile(r"^[a-z0-9]+([.-][a-z0-9]+)*$")
PLUGIN_ID = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")


class PluginError(Exception):
    """A plug-in module breaks the contract. module is its full name and reason says what it breaks."""

    def __init__(self, module, reason):
        super().__init__("%s: %s" % (module, reason))
        self.module = module
        self.reason = reason


def _modules(groups):
    """The (full name, group short name) of every plug-in module of the groups, in module-name order."""
    found = []
    for group in groups:
        package = importlib.import_module(group)
        for info in pkgutil.iter_modules(package.__path__):
            if info.ispkg or info.name.startswith("_"):
                continue
            found.append(("%s.%s" % (group, info.name), group.rsplit(".", 1)[-1], info.name))
    return sorted(found)


def _step_of(full_name):
    """The STEP of the module, read from its source without importing it."""
    spec = importlib.util.find_spec(full_name)
    source = spec.loader.get_source(full_name) if spec is not None and spec.loader is not None else None
    if source is None:
        raise PluginError(full_name, "its source cannot be read, so its STEP cannot be found")
    try:
        tree = ast.parse(source)
    except SyntaxError as error:
        raise PluginError(full_name, "it is not valid Python (%s)" % error.msg) from None
    values = []
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id == "STEP" for t in node.targets):
            values.append(node.value)
        elif isinstance(node, ast.AnnAssign) and isinstance(node.target, ast.Name) and node.target.id == "STEP" and node.value is not None:
            values.append(node.value)
    if not values:
        raise PluginError(full_name, "it has no STEP")
    value = values[-1]
    if not (isinstance(value, ast.Constant) and isinstance(value.value, str)):
        raise PluginError(full_name, "STEP is not a string literal")
    return value.value


def _check(full_name, name):
    """Checks the module name, then imports the module and checks KIND, detect, plan and figures."""
    kind = name.replace("_", "-")
    if "-" in name or PLUGIN_ID.fullmatch(kind) is None:
        raise PluginError(full_name, "the module name is not lowercase letters and digits joined by single underscores, so it gives no plug-in id")
    if len(kind) > candidates.KIND_LENGTH:
        raise PluginError(full_name, "the plug-in id %s is %d characters, and the most is %d: a candidate's kind holds at most %d" % (kind, len(kind), candidates.KIND_LENGTH, candidates.KIND_LENGTH))
    if len(kind) > len("step--engine") and kind.startswith("step-") and kind.endswith("-engine"):
        raise PluginError(full_name, "the plug-in id %s is the form of a step's engine owner (step-<step>-engine), which only the engine may use" % kind)
    try:
        module = importlib.import_module(full_name)
    except Exception as error:
        raise PluginError(full_name, "it cannot be imported (%s: %s)" % (type(error).__name__, error)) from None
    if getattr(module, "KIND", None) != kind:
        raise PluginError(full_name, "KIND is not the string %s, the module name written with hyphens" % kind)
    if not callable(getattr(module, "detect", None)):
        raise PluginError(full_name, "it has no callable detect")
    if hasattr(module, "plan") and not callable(module.plan):
        raise PluginError(full_name, "plan is not callable")
    if hasattr(module, "figures") and not callable(module.figures):
        raise PluginError(full_name, "figures is not callable")


def scan(steps, groups=GROUPS):
    """The plug-ins whose step is in steps: [{group, id, step}], sorted by group and then id."""
    on = set(steps)
    listed = []
    for full_name, group, name in _modules(groups):
        step = _step_of(full_name)
        if step not in on:
            continue
        _check(full_name, name)
        listed.append({"group": group, "id": name.replace("_", "-"), "step": step})
    return sorted(listed, key=lambda item: (item["group"], item["id"]))


def _full_name(item, groups):
    """The full module name of a listed plug-in, or PluginError when its group is not one of the groups."""
    full_name = None
    for group in groups:
        if group.rsplit(".", 1)[-1] == item["group"]:
            full_name = "%s.%s" % (group, item["id"].replace("-", "_"))
    if full_name is None:
        raise PluginError(item["id"], "its group %s is not one of the plug-in groups" % item["group"])
    return full_name


def figures(listed, tables, context, groups=GROUPS):
    """The figures the listed plug-ins work out: {id: {name: value}}, one entry for each listed plug-in that has a figures
    function. listed is what scan returns, tables is {table: [row dict]} and context is plain data. Each plug-in's
    figures(tables, context) returns a dict of figure name to value; a name matches [a-z0-9]+([.-][a-z0-9]+)* and a value is an
    integer (not a boolean) or a string, a decimal being a string. Any other result raises PluginError naming the module."""
    found = {}
    for item in listed:
        full_name = _full_name(item, groups)
        function = getattr(importlib.import_module(full_name), "figures", None)
        if function is None:
            continue
        try:
            value = function(tables, context)
        except PluginError:
            raise
        except Exception as error:
            raise PluginError(full_name, "figures failed (%s: %s)" % (type(error).__name__, error)) from None
        if not isinstance(value, dict):
            raise PluginError(full_name, "figures does not return a dict of figure name to value")
        for name, number in value.items():
            if not isinstance(name, str) or FIGURE_NAME.fullmatch(name) is None:
                raise PluginError(full_name, "the figure name %r is not lowercase letters and digits joined by hyphens or dots" % (name,))
            if isinstance(number, bool) or not isinstance(number, (int, str)):
                raise PluginError(full_name, "the figure %s is a %s, and a figure is an integer or a string (a decimal is a string)" % (name, type(number).__name__))
        found[item["id"]] = dict(value)
    return found


def unpriced(tables):
    """The parts that break the one-price rule, [{"part", "reason"}] sorted by part, with reason "unreadable-line", "negative-price",
    "two-prices" or "no-price" (stock.unpriced_parts): the parts that detect, candidate and plan set aside."""
    return stock.unpriced_parts(tables)


def _set_aside(tables):
    """The tables without the lots, the purchase order lines and the supply shipment lines (those of a removed order line, and
    those that name the part) of every part that unpriced names. Only those three tables are touched, and a table that is not
    in tables is not added. With no part named it returns tables itself."""
    parts = {each["part"] for each in unpriced(tables)}
    if not parts:
        return tables
    left = dict(tables)
    gone = {row.get("ID") for row in tables.get(stock.ORDER_LINES, []) if row.get("ProductId") in parts}
    for name in (stock.INVENTORY, stock.ORDER_LINES):
        if name in tables:
            left[name] = [row for row in tables[name] if row.get("ProductId") not in parts]
    if deliveries.LINES in tables:
        left[deliveries.LINES] = [row for row in tables[deliveries.LINES] if row.get("ProductId") not in parts and row.get("OrderLineId") not in gone]
    return left


def _called(full_name, module, tables, context, readings):
    """What the module's detect(tables, context, readings) returns, which must be a list; an exception is a PluginError that
    names the module."""
    try:
        value = module.detect(tables, context, readings)
    except PluginError:
        raise
    except Exception as error:
        raise PluginError(full_name, "detect failed (%s: %s)" % (type(error).__name__, error)) from None
    if not isinstance(value, list):
        raise PluginError(full_name, "detect does not return a list of candidates")
    return value


def _checked(full_name, item, candidate, taken):
    """(uid, subject, given) of one candidate that a plug-in's detect returned: the checks of detect (an object whose names are
    strings, a non-empty string subject, no head field but subject, a uid that fits and that no earlier candidate of taken has, and
    plain data, which is given). The uid is added to taken."""
    if not isinstance(candidate, dict):
        raise PluginError(full_name, "a candidate is not an object")
    if any(not isinstance(name, str) for name in candidate):
        raise PluginError(full_name, "a candidate has a field whose name is not a string")
    subject = candidate.get("subject")
    if not isinstance(subject, str) or not subject:
        raise PluginError(full_name, "a candidate has no subject, a non-empty string")
    heads = sorted(name for name in candidate if name in candidates.HEAD and name != "subject")
    if heads:
        raise PluginError(full_name, "a candidate gives the head field %s, which only the writer sets" % heads[0])
    try:
        key = candidates.uid(item["id"], subject)
    except ValueError as error:
        raise PluginError(full_name, str(error)) from None
    if key in taken:
        raise PluginError(full_name, "the uid %s is given by two candidates" % key)
    taken.add(key)
    try:
        given = plain.to_plain(candidate, "detect")
    except plain.PlainError as error:
        raise PluginError(full_name, str(error)) from None
    return key, subject, given


def detect(listed, tables, context, readings, groups=GROUPS):
    """The candidates the listed plug-ins find, in listing order: [{kind, group, subject, uid, fields}], kind being the plug-in's
    id, uid the kind, two underscores and the subject (candidates.uid) and fields the rest of the candidate. listed is what scan
    returns; each plug-in's detect(tables, context, readings) must return a list of objects with a non-empty string subject and
    no other head field. An exception, a result that is no list, a missing or empty subject, a head field other than subject, a
    uid over 50 characters, a uid two candidates share or a field that is not plain data (plain.to_plain: a float, for one)
    raises PluginError naming the module. A Decimal field is given as its decimal string. A candidate of a kinds or jobs module
    must also be an item of the interface (items.fields, told whether the module has a plan): its fields are then {"detail": the
    canonical JSON text}, and a breach raises PluginError naming the module and the breach. Nothing is written before the breach is
    found. A part that breaks the one-price rule is set aside first (see the module doc), so the modules get the tables without it."""
    tables = _set_aside(tables)
    found = []
    taken = set()
    for item in listed:
        full_name = _full_name(item, groups)
        module = importlib.import_module(full_name)
        for candidate in _called(full_name, module, tables, context, readings):
            key, subject, given = _checked(full_name, item, candidate, taken)
            if item["group"] in items.GROUPS:
                try:
                    fields = items.fields(item["id"], item["group"], given, acts=hasattr(module, "plan"))
                except ValueError as error:
                    raise PluginError(full_name, str(error)) from None
            else:
                fields = {name: field for name, field in given.items() if name != "subject"}
            found.append({"kind": item["id"], "group": item["group"], "subject": subject, "uid": key, "fields": fields})
    return found


def candidate(item, tables, context, readings, subject, groups=GROUPS):
    """The candidate of the one listed plug-in item ({group, id, step}) whose subject is the subject, as detect's checks leave it
    (plain data, with its subject and its rows), or None when the plug-in returns none with that subject now. Only that plug-in
    runs, and the checks are those of detect (_called, _checked): a breach raises PluginError naming the module. A part that breaks
    the one-price rule is set aside first, as in detect."""
    tables = _set_aside(tables)
    full_name = _full_name(item, groups)
    module = importlib.import_module(full_name)
    taken = set()
    found = None
    for each in _called(full_name, module, tables, context, readings):
        _, own, given = _checked(full_name, item, each, taken)
        if own == subject:
            found = given
    return found


def _option_ids(full_name, uid, candidate):
    """The ids of the options in the stored detail of a decision candidate, or PluginError when it holds none."""
    try:
        return [option["id"] for option in json.loads(candidate["fields"]["detail"])["options"]]
    except (KeyError, TypeError, ValueError):
        raise PluginError(full_name, "the candidate %s has no detail that lists its options" % uid) from None


def plan(item, tables, context, candidate, option=None, groups=GROUPS):
    """The plan of a candidate of a listed kinds or jobs plug-in: {"operations": [...], "logRecord": dict or None}, checked by
    items.check_plan. item is what scan lists for the plug-in, candidate is what detect gave for it ({kind, group, subject, uid,
    fields}) and option is the id of the option of a decision, or None for a job. The module's plan(tables, context, candidate,
    option) must return plain data. A plug-in whose group is not kinds or jobs, a candidate with no string uid, a job given an option
    and a decision given an option that is not among the option ids of its detail raise PluginError before the module is called;
    so do a module with no plan, an exception, a result that is not plain and one that breaks the interface (a line before its
    order, a created uid that is not items.created_uid, an operation that is not set, create or delete, a float), each naming the
    module. A part that breaks the one-price rule is set aside first, as in detect, so the plan comes from the tables its candidate
    came from."""
    tables = _set_aside(tables)
    full_name = _full_name(item, groups)
    if item["group"] not in items.GROUPS:
        raise PluginError(full_name, "its group %s has no plan, and only the groups %s do" % (item["group"], ", ".join(items.GROUPS)))
    uid = candidate.get("uid") if isinstance(candidate, dict) else None
    if not isinstance(uid, str) or not uid:
        raise PluginError(full_name, "the candidate has no uid, a non-empty string")
    if item["group"] == "jobs":
        if option is not None:
            raise PluginError(full_name, "the job %s takes no option, and %r is given" % (uid, option))
    elif option not in _option_ids(full_name, uid, candidate):
        raise PluginError(full_name, "%r is not an option of the decision %s" % (option, uid))
    function = getattr(importlib.import_module(full_name), "plan", None)
    if function is None:
        raise PluginError(full_name, "it has no plan")
    try:
        value = function(tables, context, candidate, option)
    except PluginError:
        raise
    except Exception as error:
        raise PluginError(full_name, "plan failed (%s: %s)" % (type(error).__name__, error)) from None
    try:
        return items.check_plan(uid, plain.to_plain(value, "plan"))
    except (plain.PlainError, ValueError) as error:
        raise PluginError(full_name, str(error)) from None
