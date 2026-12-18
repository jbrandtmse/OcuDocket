"""The three steps of the Superset container's start, run inside Superset's app context: `admin` makes the account admin or sets
its password from SUPERSET_ADMIN_PASSWORD, `connection` makes or updates the database "SCO data" (the fixed UUID in
sco-data.uuid) from OCUDOCKET_BI_PASSWORD, and `report` imports the committed report (the bundle in report/, Superset's own
dashboard import, overwrite on, as admin) onto that connection and then sets the role Public to exactly PUBLIC_PERMISSIONS plus
the access to the report's dataset, so that a viewer with no account opens the report and changes nothing. All three are safe
to repeat. Nothing here prints a secret: a failure names only the kind of error."""
import os
import sys
import urllib.parse
import uuid

ADMIN = "admin"
DATABASE_NAME = "SCO data"
URI = "iris://ocudocket_bi:{password}@iris:1972/SC"
HERE = os.path.dirname(os.path.abspath(__file__))
REPORT_SLUG = "late-shipments"
PUBLIC_ROLE = "Public"
# What an anonymous viewer holds, and nothing else (measured: the least that opens the dashboard, reads its charts' data and
# applies its native filter). No write on a chart, dashboard, dataset or database, no SQL Lab, no access to every database or
# every dataset: the one dataset of the report is added by its own access permission.
PUBLIC_PERMISSIONS = (
    ("can_read", "Dashboard"),
    ("can_read", "Chart"),
    ("can_dashboard", "Superset"),
)


def fail(line):
    sys.stderr.write(line + "\n")
    sys.exit(1)


def make_admin(app):
    password = os.environ.get("SUPERSET_ADMIN_PASSWORD", "")
    if not password:
        fail("Superset was not started: SUPERSET_ADMIN_PASSWORD is empty. Run ./install.sh, which generates it into .env.")
    sm = app.appbuilder.sm
    role = sm.find_role(sm.auth_role_admin) or sm.add_role(sm.auth_role_admin)
    user = sm.find_user(username=ADMIN)
    if user is None:
        user = sm.add_user(ADMIN, "Superset", "Admin", "admin@localhost.invalid", role, password)
        if not user:
            fail("Superset was not started: the account admin could not be made.")
    else:
        if role not in user.roles:
            user.roles.append(role)
        user.active = True
        sm.update_user(user)
        sm.reset_password(user.id, password)
    print("The Superset account admin is ready.")


def make_connection(app):
    from superset import db
    from superset.models.core import Database

    password = os.environ.get("OCUDOCKET_BI_PASSWORD", "")
    if not password:
        print("The database SCO data was not made: OCUDOCKET_BI_PASSWORD is empty.")
        return
    wanted = uuid.UUID(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sco-data.uuid")).read().strip())
    found = db.session.query(Database).filter_by(uuid=wanted).one_or_none()
    if found is None:
        found = db.session.query(Database).filter_by(database_name=DATABASE_NAME).one_or_none()
    if found is None:
        found = Database(database_name=DATABASE_NAME)
        db.session.add(found)
    found.uuid = wanted
    found.database_name = DATABASE_NAME
    found.set_sqlalchemy_uri(URI.format(password=urllib.parse.quote(password, safe="")))
    found.allow_dml = False
    found.allow_file_upload = False
    found.allow_ctas = False
    found.allow_cvas = False
    found.expose_in_sqllab = True
    db.session.commit()
    print("The database SCO data is ready.")


def report_contents():
    """The files of the bundle in report/, keyed by their path inside it, as Superset's own bundle reader keys them. A file whose
    name starts with a dot (such as a .DS_Store a file browser leaves) is not part of the bundle and is not read."""
    root = os.path.join(HERE, "report")
    contents = {}
    for folder, _, names in os.walk(root):
        for name in sorted(n for n in names if not n.startswith(".")):
            path = os.path.join(folder, name)
            with open(path) as handle:
                contents[os.path.relpath(path, root).replace(os.sep, "/")] = handle.read()
    return contents


def make_report(app):
    from flask import g
    from superset import db
    from superset.commands.dashboard.importers.dispatcher import ImportDashboardsCommand
    from superset.models.dashboard import Dashboard

    if not os.environ.get("OCUDOCKET_BI_PASSWORD", ""):
        print("The report was not imported: OCUDOCKET_BI_PASSWORD is empty.")
        return
    sm = app.appbuilder.sm
    g.user = sm.find_user(username=ADMIN)
    ImportDashboardsCommand(report_contents(), overwrite=True).run()
    dashboard = db.session.query(Dashboard).filter_by(slug=REPORT_SLUG).one_or_none()
    if dashboard is None:
        fail("Superset was not started: the report has no dashboard %s." % REPORT_SLUG)
    wanted = []
    for permission, view in PUBLIC_PERMISSIONS + tuple(("datasource_access", dataset.perm) for dataset in dashboard.datasources):
        found = sm.find_permission_view_menu(permission, view)
        if found is None:
            fail("Superset was not started: the permission %s on %s does not exist." % (permission, view))
        wanted.append(found)
    role = sm.find_role(PUBLIC_ROLE) or sm.add_role(PUBLIC_ROLE)
    role.permissions = wanted
    db.session.merge(role)
    db.session.commit()
    print("The report %s is ready." % REPORT_SLUG)


def main(argv):
    if len(argv) != 2 or argv[1] not in ("admin", "connection", "report"):
        fail("usage: database.py admin|connection|report")
    from superset.app import create_app

    app = create_app()
    with app.app_context():
        try:
            if argv[1] == "admin":
                make_admin(app)
            elif argv[1] == "connection":
                make_connection(app)
            else:
                make_report(app)
        except SystemExit:
            raise
        except Exception as error:
            fail("Superset was not started: the step %s failed (%s)." % (argv[1], type(error).__name__))


if __name__ == "__main__":
    main(sys.argv)
