#!/usr/bin/env bash
# Tier 1, hermetic, no Docker, no Superset (QA, Story 8.5): superset/database.py and the engine spec
# superset/ocudocket_superset/__init__.py, run for real against in-memory stand-ins for Superset, its security manager and
# sqlalchemy-iris (the real packages are only in the Superset image). It pins that:
#   - database.py admin: makes the account admin with the Admin role and the password of SUPERSET_ADMIN_PASSWORD; on a repeat it
#     sets the password again to the new value, gives back a role it lost and the active flag, and makes no second account; with
#     no password it exits 1 with one line that names the variable and makes nothing; a failed make (add_user answering nothing)
#     exits 1 with a plain line;
#   - database.py connection: makes the database SCO data with the UUID of sco-data.uuid, the URI iris://ocudocket_bi:<password>
#     @iris:1972/SC with the password percent-encoded (it reads back to the password), allow_dml, allow_file_upload, allow_ctas
#     and allow_cvas off; a repeat with a new password updates the same row; a row of that name made by hand is taken over and
#     gets the UUID; with no password it makes nothing and says so;
#   - database.py report (Story 8.6): with the BI password it imports the bundle of superset/report/ (every file, by its path inside
#     the bundle, but none whose name starts with a dot, such as a .DS_Store) with Superset's own dashboard import, overwrite on, as
#     the account admin, and then sets the role Public, merged into the session and committed, to exactly
#     PUBLIC_PERMISSIONS plus the access permission of the dataset of the dashboard late-shipments: a permission added by hand is
#     taken away on a repeat, a repeat adds nothing, and nothing but those permissions is ever granted; with no BI password it
#     imports nothing, leaves Public alone, prints one line and exits 0; a failing import prints only the kind of error, a missing
#     permission or dashboard prints one plain line, and no password is ever printed;
#   - no password is ever on standard output or standard error, and a step that fails with an error whose text holds the password
#     prints only the kind of error (its class name), exit 1; a wrong or missing argument prints the usage and exits 1;
#   - the engine spec: the engine, the name, the forced limit, the alias in ORDER BY, exactly the five grains; P1W is whole weeks
#     from a Monday (1900-01-01) with the same number in all three places and floor division, so that every date of 1899-2030 falls
#     in a bucket that starts on a Monday and holds it; P1M and P1Y start on the first of the month and of the year; the compiler
#     keeps the ORDER BY next to TOP, in a subquery too (and only then: not with an offset, not without TOP, not when the dialect
#     wrote it itself, not when it is empty), and a second import of the module does not patch twice.
# Needs bash and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-supersetpython.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/driver.py" <<'PY'
import contextlib
import datetime
import io
import os
import re
import shutil
import sys
import types
import urllib.parse

root = sys.argv[1]
results = []


def check(name, ok, detail=""):
    results.append(("PASS " + name) if ok else ("FAIL " + name + (": " + detail if detail else "")))


# ---------- stand-ins ----------
class User:
    def __init__(self, username, role, password):
        self.username, self.roles, self.password, self.active, self.id = username, [role], password, True, id(self) % 100000


class Role:
    def __init__(self, name):
        self.name, self.permissions = name, []


class SecurityManager:
    auth_role_admin = "Admin"

    def __init__(self):
        self.roles, self.users, self.resets, self.updates = {}, {}, [], 0
        self.perm_views = {}
        self.break_find_user = None
        self.add_user_fails = False

    def find_role(self, name):
        return self.roles.get(name)

    def add_role(self, name):
        self.roles[name] = Role(name) if name == "Public" else name
        return self.roles[name]

    def find_permission_view_menu(self, permission, view):
        return self.perm_views.get((permission, view))

    def find_user(self, username=None):
        if self.break_find_user is not None:
            raise RuntimeError(self.break_find_user)
        return self.users.get(username)

    def add_user(self, username, first, last, email, role, password):
        if self.add_user_fails:
            return None
        self.users[username] = User(username, role, password)
        return self.users[username]

    def update_user(self, user):
        self.updates += 1

    def reset_password(self, uid, password):
        for user in self.users.values():
            if user.id == uid:
                user.password = password
                self.resets.append(password)


class Dashboard:
    rows = []
    slug = None
    datasources = []


class Database:
    rows = []
    commits = 0

    def __init__(self, database_name=None):
        self.database_name, self.uuid, self.uri = database_name, None, None

    def set_sqlalchemy_uri(self, uri):
        self.uri = uri


class Query:
    def __init__(self, rows):
        self.rows = rows

    def filter_by(self, **kw):
        return Query([r for r in self.rows if all(getattr(r, k) == v for k, v in kw.items())])

    def one_or_none(self):
        assert len(self.rows) <= 1, "more than one row"
        return self.rows[0] if self.rows else None


class Session:
    merged = []

    def query(self, cls):
        return Query(list(cls.rows))

    def add(self, row):
        Database.rows.append(row)

    def merge(self, row):
        Session.merged.append(row)
        return row

    def commit(self):
        Database.commits += 1


sm = SecurityManager()


class App:
    appbuilder = types.SimpleNamespace(sm=sm)

    @contextlib.contextmanager
    def app_context(self):
        yield


def module(name, **attrs):
    m = types.ModuleType(name)
    m.__dict__.update(attrs)
    m.__path__ = []
    sys.modules[name] = m
    return m


class Flask:
    """flask.g: the object that holds the current user."""
    g = types.SimpleNamespace()


imports = []


class ImportDashboardsCommand:
    """Superset's own dashboard import: records what it was given, and makes the dashboard late-shipments (as the import does)."""
    fails = None
    makes_dashboard = True

    def __init__(self, contents, *args, **kwargs):
        self.contents, self.kwargs = contents, kwargs

    def run(self):
        if ImportDashboardsCommand.fails is not None:
            raise ImportDashboardsCommand.fails
        imports.append((self.contents, self.kwargs, getattr(Flask.g, "user", None)))
        if ImportDashboardsCommand.makes_dashboard and not Dashboard.rows:
            row = Dashboard()
            row.slug, row.datasources = "late-shipments", [types.SimpleNamespace(perm="[SCO data].[late_supplier_shipments](id:7)")]
            Dashboard.rows.append(row)


module("flask", g=Flask.g)
module("superset", db=types.SimpleNamespace(session=Session()))
module("superset.commands")
module("superset.commands.dashboard")
module("superset.commands.dashboard.importers")
module("superset.commands.dashboard.importers.dispatcher", ImportDashboardsCommand=ImportDashboardsCommand)
module("superset.models")
module("superset.models.dashboard", Dashboard=Dashboard)
module("superset.models.core", Database=Database)
module("superset.app", create_app=lambda: App())


def load(name, path):
    """The file, compiled from its source each time: no bytecode is read or written (a stale one would hide an edit made within
    the same second at the same size)."""
    mod = types.ModuleType(name)
    mod.__file__ = path
    sys.modules[name] = mod
    with open(path) as handle:
        exec(compile(handle.read(), path, "exec"), mod.__dict__)
    return mod


database = load("ocudocket_database", os.path.join(root, "superset", "database.py"))
wanted_uuid = open(os.path.join(root, "superset", "sco-data.uuid")).read().strip()


def run(*args, env=None):
    """database.main(["database.py", *args]) with the environment set to env; returns (exit code or None, stdout, stderr)."""
    for name in ("SUPERSET_ADMIN_PASSWORD", "OCUDOCKET_BI_PASSWORD"):
        os.environ.pop(name, None)
    os.environ.update(env or {})
    out, err, code = io.StringIO(), io.StringIO(), None
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        try:
            database.main(["database.py", *args])
        except SystemExit as stop:
            code = stop.code
    return code, out.getvalue(), err.getvalue()


# ---------- database.py admin ----------
pw1 = "Qa-1/a:b@c#d%e f"
code, out, err = run("admin", env={"SUPERSET_ADMIN_PASSWORD": pw1})
admin = sm.users.get("admin")
check("admin: a first start makes the account admin with the Admin role and the password of the environment",
      code is None and admin is not None and admin.roles == ["Admin"] and admin.password == pw1, "%r %r" % (code, admin))
check("admin: it says the account is ready, and prints no password",
      out == "The Superset account admin is ready.\n" and err == "" and pw1 not in out + err, repr(out + err))

pw2 = "Qa-2/other"
admin.roles, admin.active = [], False
code, out, err = run("admin", env={"SUPERSET_ADMIN_PASSWORD": pw2})
check("admin: a repeat sets the password again to the new value, restores the role and the active flag, and makes no second account",
      code is None and len(sm.users) == 1 and admin.password == pw2 and sm.resets == [pw2] and admin.roles == ["Admin"] and admin.active
      and pw2 not in out + err, "users %d, resets %d, roles %r, active %r" % (len(sm.users), len(sm.resets), admin.roles, admin.active))

before = dict(sm.users)
sm.users.clear()
code, out, err = run("admin", env={})
check("admin: with no password it exits 1 with one line that names SUPERSET_ADMIN_PASSWORD, and makes nothing",
      code == 1 and out == "" and err.count("\n") == 1 and "SUPERSET_ADMIN_PASSWORD" in err and not sm.users, "%r %r" % (code, err))
code, out, err = run("admin", env={"SUPERSET_ADMIN_PASSWORD": ""})
check("admin: an empty password is the same as none", code == 1 and err.count("\n") == 1 and not sm.users, "%r %r" % (code, err))

sm.add_user_fails = True
code, out, err = run("admin", env={"SUPERSET_ADMIN_PASSWORD": pw1})
sm.add_user_fails = False
check("admin: an account that cannot be made exits 1 with one plain line and no password",
      code == 1 and err.count("\n") == 1 and "could not be made" in err and pw1 not in out + err, "%r %r" % (code, err))

sm.break_find_user = "boom " + pw1
code, out, err = run("admin", env={"SUPERSET_ADMIN_PASSWORD": pw1})
sm.break_find_user = None
check("a step that fails with the password in its error text prints only the kind of error, exit 1",
      code == 1 and out == "" and err == "Superset was not started: the step admin failed (RuntimeError).\n" and pw1 not in out + err, repr(err))

# ---------- database.py connection ----------
pw3 = "p@ss/w:rd#1%2F"
code, out, err = run("connection", env={"OCUDOCKET_BI_PASSWORD": pw3})
row = Database.rows[0] if Database.rows else None
check("connection: a first start makes the one database SCO data",
      code is None and len(Database.rows) == 1 and row.database_name == "SCO data", "%r rows %d" % (code, len(Database.rows)))
check("connection: it carries the fixed UUID of sco-data.uuid", row is not None and str(row.uuid) == wanted_uuid, str(getattr(row, "uuid", None)))
userinfo = row.uri.split("@")[0] if row else ""
prefix, _, encoded = userinfo.partition("iris://ocudocket_bi:")
check("connection: the URI is iris://ocudocket_bi:<password>@iris:1972/SC and the password reads back after percent-decoding",
      row is not None and row.uri.endswith("@iris:1972/SC") and prefix == "" and urllib.parse.unquote(encoded) == pw3 and pw3 not in row.uri
      and "@" not in encoded and "/" not in encoded, "")
check("connection: no DML, no file upload, no CTAS, no CVAS",
      row is not None and row.allow_dml is False and row.allow_file_upload is False and row.allow_ctas is False and row.allow_cvas is False,
      "")
check("connection: it commits, says the database is ready, and prints no password",
      Database.commits >= 1 and out == "The database SCO data is ready.\n" and err == "" and pw3 not in out + err, repr(out + err))

commits = Database.commits
pw4 = "second/pw"
code, out, err = run("connection", env={"OCUDOCKET_BI_PASSWORD": pw4})
check("connection: a repeat with a new password updates the same row (one row, new URI, same UUID)",
      code is None and len(Database.rows) == 1 and Database.rows[0] is row and urllib.parse.quote(pw4, safe="") in row.uri
      and str(row.uuid) == wanted_uuid and Database.commits > commits, "rows %d" % len(Database.rows))

Database.rows.clear()
hand = Database(database_name="SCO data")
hand.uuid = "00000000-0000-0000-0000-000000000000"
hand.allow_dml = True
Database.rows.append(hand)
code, out, err = run("connection", env={"OCUDOCKET_BI_PASSWORD": pw4})
check("connection: a database of that name made by hand is taken over: one row, the fixed UUID, DML off",
      code is None and len(Database.rows) == 1 and Database.rows[0] is hand and str(hand.uuid) == wanted_uuid and hand.allow_dml is False,
      "rows %d" % len(Database.rows))

Database.rows.clear()
code, out, err = run("connection", env={})
check("connection: with no password it makes nothing and says so (exit 0)",
      code is None and not Database.rows and "OCUDOCKET_BI_PASSWORD is empty" in out and err == "", "%r %r" % (code, out))

Database.rows.clear()
sm.break_find_user = None
original = Database.set_sqlalchemy_uri


def explode(self, uri):
    raise ValueError("bad uri " + uri)


Database.set_sqlalchemy_uri = explode
code, out, err = run("connection", env={"OCUDOCKET_BI_PASSWORD": pw3})
Database.set_sqlalchemy_uri = original
check("connection: a failing step prints only the kind of error (ValueError), exit 1, no password",
      code == 1 and out == "" and err == "Superset was not started: the step connection failed (ValueError).\n" and pw3 not in out + err
      and urllib.parse.quote(pw3, safe="") not in err, repr(err))

# ---------- database.py report ----------
bundle = os.path.join(root, "superset", "report")
bundle_files = {}
for folder, _, names in os.walk(bundle):
    for name in (n for n in names if not n.startswith(".")):
        path = os.path.join(folder, name)
        bundle_files[os.path.relpath(path, bundle).replace(os.sep, "/")] = open(path).read()
fixed = [tuple(pair) for pair in database.PUBLIC_PERMISSIONS]
for pair in fixed + [("datasource_access", "[SCO data].[late_supplier_shipments](id:7)"), ("can_write", "Chart"), ("can_read", "Dataset")]:
    sm.perm_views[pair] = "pv:%s|%s" % pair
admin_user = sm.users["admin"] if "admin" in sm.users else None
if admin_user is None:
    run("admin", env={"SUPERSET_ADMIN_PASSWORD": pw1})
    admin_user = sm.users["admin"]
pw5 = "rep/ort:pw#5%"
merged_before, commits_before = len(Session.merged), Database.commits
code, out, err = run("report", env={"OCUDOCKET_BI_PASSWORD": pw5})
public = sm.roles.get("Public")
check("report: it saves the role Public (merged into the session, then a commit)",
      public is not None and public in Session.merged[merged_before:] and Database.commits > commits_before, "%d merged, %d commits" % (len(Session.merged) - merged_before, Database.commits - commits_before))
wanted = sorted("pv:%s|%s" % pair for pair in fixed) + ["pv:datasource_access|[SCO data].[late_supplier_shipments](id:7)"]
check("report: one import, with overwrite on, as the account admin",
      code is None and len(imports) == 1 and imports[0][1] == {"overwrite": True} and imports[0][2] is admin_user, "%r %r" % (code, [i[1] for i in imports]))
check("report: it imports every file of superset/report/, by its path inside the bundle, and nothing else",
      len(imports) == 1 and imports[0][0] == bundle_files and "metadata.yaml" in bundle_files and len(bundle_files) >= 7, "%d files" % len(bundle_files))
check("report: Public holds exactly the fixed list and the access to the report's dataset",
      public is not None and sorted(public.permissions) == wanted, "%r" % (getattr(public, "permissions", None),))
check("report: it says the report is ready and prints no password",
      out == "The report late-shipments is ready.\n" and err == "" and pw5 not in out + err, repr(out + err))
copy = os.path.join(os.path.dirname(os.path.abspath(__file__)), "copy")
shutil.copytree(bundle, os.path.join(copy, "report"))
for folder in (os.path.join(copy, "report"), os.path.join(copy, "report", "charts")):
    open(os.path.join(folder, ".DS_Store"), "wb").write(b"\x00\x00\x00\x01Bud1\xff\xfe")
here, database.HERE = database.HERE, copy
contents = database.report_contents()
database.HERE = here
check("report: a file whose name starts with a dot (a .DS_Store a file browser leaves) is not read into the bundle",
      contents == bundle_files, "%r" % sorted(set(contents) ^ set(bundle_files)))

public.permissions = list(public.permissions) + ["pv:can_write|Chart", "pv:can_read|Dataset"]
code, out, err = run("report", env={"OCUDOCKET_BI_PASSWORD": pw5})
check("report: a repeat imports again with overwrite on, takes a permission added by hand away, and adds nothing (still exactly the list)",
      code is None and len(imports) == 2 and imports[1][1] == {"overwrite": True} and sorted(public.permissions) == wanted and sm.roles["Public"] is public, "%r" % (public.permissions,))

before_imports, before_permissions = len(imports), list(public.permissions)
public.permissions = ["pv:can_write|Chart"]
code, out, err = run("report", env={})
check("report: with no BI password it imports nothing, leaves Public alone, prints one line and exits 0",
      code is None and len(imports) == before_imports and public.permissions == ["pv:can_write|Chart"] and out.count("\n") == 1 and "OCUDOCKET_BI_PASSWORD is empty" in out and err == "",
      "%r %r %r" % (code, out, err))
code, out, err = run("report", env={"OCUDOCKET_BI_PASSWORD": ""})
check("report: an empty BI password is the same as none", code is None and len(imports) == before_imports and out.count("\n") == 1, "%r %r" % (code, out))

ImportDashboardsCommand.fails = ValueError("import broke on " + pw5)
code, out, err = run("report", env={"OCUDOCKET_BI_PASSWORD": pw5})
ImportDashboardsCommand.fails = None
check("report: a failing import prints only the kind of error (ValueError), exit 1, no password",
      code == 1 and out == "" and err == "Superset was not started: the step report failed (ValueError).\n" and pw5 not in out + err, repr(err))

del sm.perm_views[("can_read", "Chart")]
code, out, err = run("report", env={"OCUDOCKET_BI_PASSWORD": pw5})
sm.perm_views[("can_read", "Chart")] = "pv:can_read|Chart"
check("report: a permission that Superset does not have exits 1 with one plain line that names it and no password",
      code == 1 and err.count("\n") == 1 and "can_read" in err and "Chart" in err and pw5 not in out + err, "%r %r" % (code, err))

Dashboard.rows.clear()
ImportDashboardsCommand.makes_dashboard = False
code, out, err = run("report", env={"OCUDOCKET_BI_PASSWORD": pw5})
ImportDashboardsCommand.makes_dashboard = True
check("report: an import that leaves no dashboard late-shipments exits 1 with one plain line", code == 1 and err.count("\n") == 1 and "late-shipments" in err, "%r %r" % (code, err))

for args in ((), ("other",), ("admin", "extra")):
    code, out, err = run(*args)
    check("usage: arguments %r print the usage and exit 1" % (args,), code == 1 and err.count("\n") == 1 and "usage: database.py admin|connection|report" in err,
          "%r %r" % (code, err))

# ---------- the engine spec ----------
class IRISCompiler:
    dialect_text = ""
    sub = False
    top = True

    def order_by_clause(self, select, **kw):
        return self.dialect_text

    def is_subquery(self):
        return self.sub

    def _use_top(self, select):
        return self.top

    def process(self, clause, **kw):
        return clause


class LimitMethod:
    FORCE_LIMIT = "force_limit"
    WRAP_SQL = "wrap_sql"


class BaseEngineSpec:
    _time_grain_expressions = {}


module("sqlalchemy_iris")
module("sqlalchemy_iris.base", IRISCompiler=IRISCompiler)
module("superset.db_engine_specs")
module("superset.db_engine_specs.base", BaseEngineSpec=BaseEngineSpec, LimitMethod=LimitMethod)

spec_path = os.path.join(root, "superset", "ocudocket_superset", "__init__.py")
mod = load("ocudocket_superset", spec_path)
Spec = mod.IRISEngineSpec
patched = IRISCompiler.order_by_clause

check("engine spec: engine iris, the name InterSystems IRIS, the forced limit, the alias in ORDER BY",
      Spec.engine == "iris" and Spec.engine_name == "InterSystems IRIS" and Spec.limit_method == LimitMethod.FORCE_LIMIT
      and Spec.allows_alias_in_orderby is True, "")
grains = Spec._time_grain_expressions
check("engine spec: exactly the five grains None, P1D, P1W, P1M, P1Y", list(grains) == [None, "P1D", "P1W", "P1M", "P1Y"], repr(list(grains)))
check("engine spec: no grain leaves the column bare except None, and None is the column itself",
      grains[None] == "{col}" and all("{col}" in e and e != "{col}" for k, e in grains.items() if k), "")

# P1W: whole weeks from a Monday.
m = re.fullmatch(r"DATEADD\('dd', (\d+) \* FLOOR\(DATEDIFF\('dd', '(\d{4}-\d\d-\d\d)', \{col\}\) / (\d+)\), '(\d{4}-\d\d-\d\d)'\)", grains["P1W"])
if not m:
    check("engine spec: P1W has the shape DATEADD(dd, n * FLOOR(DATEDIFF(dd, origin, col) / n), origin)", False, grains["P1W"])
else:
    step, origin_a, divisor, origin_b = m.groups()
    origin = datetime.date.fromisoformat(origin_a)
    check("engine spec: P1W counts 7-day steps with the same number twice and the same origin twice",
          step == "7" and divisor == "7" and origin_a == origin_b, grains["P1W"])
    check("engine spec: the P1W origin %s is a Monday" % origin_a, origin.weekday() == 0, str(origin.weekday()))
    worst = None
    day = datetime.date(1899, 1, 1)
    while day <= datetime.date(2030, 12, 31):
        start = origin + datetime.timedelta(days=int(step) * ((day - origin).days // int(divisor)))
        if start.weekday() != 0 or not (0 <= (day - start).days < 7):
            worst = (day, start)
            break
        day += datetime.timedelta(days=1)
    check("engine spec: every date of 1899-2030 falls in a P1W bucket that starts on a Monday and holds it (floor, also before 1900)",
          worst is None, str(worst))

# P1D, P1M, P1Y.
check("engine spec: P1D is the date part of the column", grains["P1D"] == "CAST({col} AS DATE)", grains["P1D"])
shapes = {}
for key, part in (("P1M", "dd"), ("P1Y", "dy")):
    mm = re.fullmatch(r"DATEADD\('dd', 1 - DATEPART\('(\w+)', \{col\}\), CAST\(\{col\} AS DATE\)\)", grains.get(key, ""))
    shapes[key] = (mm.group(1) if mm else None) == part
check("engine spec: P1M steps back by the day of the month and P1Y by the day of the year, from the date part",
      shapes == {"P1M": True, "P1Y": True}, repr(shapes))

# The compiler keeps the ORDER BY next to TOP.
def clause(**overrides):
    compiler = IRISCompiler()
    compiler.dialect_text = overrides.get("dialect", "")
    compiler.sub = overrides.get("sub", False)
    compiler.top = overrides.get("top", True)
    select = types.SimpleNamespace(_offset_clause=overrides.get("offset"), _order_by_clause=overrides.get("ordering", "m DESC"))
    return IRISCompiler.order_by_clause(compiler, select)


check("compiler: with TOP, no subquery, no offset and a dialect that left it out, the ORDER BY is put back", clause() == " ORDER BY m DESC", repr(clause()))
check("compiler: an ORDER BY the dialect wrote itself is returned as it is", clause(dialect=" ORDER BY x") == " ORDER BY x", repr(clause(dialect=" ORDER BY x")))
check("compiler: no ordering gives no clause", clause(ordering="") == "", repr(clause(ordering="")))
check("compiler: a subquery with TOP keeps its ORDER BY too (Superset's series limit ranks in one)", clause(sub=True) == " ORDER BY m DESC", repr(clause(sub=True)))
check("compiler: a subquery without TOP gets none", clause(sub=True, top=False) == "", repr(clause(sub=True, top=False)))
check("compiler: a query with an offset gets none", clause(offset=5) == "", repr(clause(offset=5)))
check("compiler: a query without TOP gets none", clause(top=False) == "", repr(clause(top=False)))

load("ocudocket_superset", spec_path)
check("compiler: a second import of the module does not wrap the compiler again", IRISCompiler.order_by_clause is patched, "")

print("\n".join(results))
PY

python3 -I "$tmp/driver.py" "$root" > "$tmp/out" 2> "$tmp/err"
rc=$?
cat "$tmp/out"
if [ "$rc" != 0 ] || [ -s "$tmp/err" ]; then
  echo "FAIL the driver ended with exit $rc: $(tail -n 3 "$tmp/err")"
  exit 1
fi
[ "$(grep -c '^PASS ' "$tmp/out")" -ge 35 ] || { echo "FAIL fewer than 35 cases ran: $(grep -c '^PASS ' "$tmp/out")"; exit 1; }
! grep -q '^FAIL ' "$tmp/out"
