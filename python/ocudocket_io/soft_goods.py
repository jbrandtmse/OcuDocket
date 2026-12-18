"""The Python end of the storm warning's soft goods block: what the instance's OcuDocket.Flow.SoftGoodsBlock calls.

block(dataset_folder, steps, context) answers the soft goods figure of the one engine module whose STEP is soft-goods, or None.
With the step off it answers None at once: no module is imported and no table is read. Two engine modules of the step are a
configuration error, and the answer is a PluginError naming both, before any table is read (the ObjectScript seam refuses two
providers the same way). With one, only the tables that module names in TABLES are read, each through table_rows (by table name
only; the default is tables.lists_rows, the instance's reader through OcuDocket.Flow.Lists, because the caller is an API process whose
account has no SQL privilege), and the answer is the storm warning's hook (warnings.storm_warning.soft_goods) over them. A module
that refuses the data with a ValueError gives no block: the answer is None, and the warning is served without one.
"""
import importlib

from ocudocket import plugins
from ocudocket.warnings import storm_warning
from ocudocket_io import manifest as manifest_module
from ocudocket_io import tables as tables_module


def _providers(package):
    """The full names of the package's modules whose STEP literal is soft-goods, in module-name order, read without importing."""
    found = []
    for full_name, _group, _name in plugins._modules((package,)):
        try:
            step = plugins._step_of(full_name)
        except plugins.PluginError:
            continue
        if step == storm_warning.SOFT_GOODS_STEP:
            found.append(full_name)
    return found


def _wanted(manifest, names):
    """The manifest with only the entries of the tables named; a table the manifest lacks raises ValueError naming it."""
    files = [entry for entry in manifest["files"] if entry["table"] in names]
    missing = sorted(set(names) - {entry["table"] for entry in files})
    if missing:
        raise ValueError("the dataset's manifest lists no table %s, which the soft goods module reads" % ", ".join(missing))
    return dict(manifest, files=files)


def block(dataset_folder, steps, context, table_rows=None, package=storm_warning.ENGINE):
    """The result of the one soft goods engine module, or None (see the module's description)."""
    if storm_warning.SOFT_GOODS_STEP not in steps:
        return None
    found = _providers(package)
    if not found:
        return None
    if len(found) > 1:
        raise plugins.PluginError(package, "two engine modules are of the step %s, and only one may be: %s" % (storm_warning.SOFT_GOODS_STEP, ", ".join(found)))
    names = importlib.import_module(found[0]).TABLES
    reader = table_rows if table_rows is not None else tables_module.lists_rows
    tables = tables_module.read(_wanted(manifest_module.load(dataset_folder), names), table_rows=reader)
    try:
        return storm_warning.soft_goods(tables, context, steps, package)
    except ValueError:
        return None
