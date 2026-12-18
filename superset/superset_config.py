"""OcuDocket's Superset settings. The secret key comes from the environment; this file holds no secret."""
import json
import os
import sys

from sqlglot import Dialects

_key = os.environ.get("SUPERSET_SECRET_KEY", "")
if len(_key) < 32:
    sys.stderr.write(
        "Superset was not started: SUPERSET_SECRET_KEY is empty or shorter than 32 characters. "
        "Run ./install.sh, which generates it into .env.\n"
    )
    sys.exit(1)

SECRET_KEY = _key

# Superset parses every chart query with sqlglot. The generic dialect rejects SELECT TOP n, which the IRIS dialect writes for a
# row limit; the Teradata dialect parses it and keeps double-quoted identifiers as they are.
SQLGLOT_DIALECTS_EXTENSIONS = {"iris": Dialects.TERADATA}

# Anyone who opens Superset with no account is the role Public, which database.py's step report sets to exactly the permissions
# that the report needs. Public is not made from another role.
AUTH_ROLE_PUBLIC = "Public"
PUBLIC_ROLE_LIKE = None


# A caller who is not signed in reads the report through the chart-data call by names alone: the report's charts and its filter
# name the dataset's columns and metrics and write no SQL. So for such a caller the call is refused (403) unless it asks a table
# dataset, every SQL expression in it is the name of a column of that dataset, and it carries no WHERE or HAVING text of its own.
# A viewer with no account then reads the report's dataset and nothing else.
def chart_data_refusal(body, columns):
    """Why a chart-data request of a caller who is not signed in is refused (columns: its dataset's column names), or None."""
    source = body.get("datasource") if isinstance(body, dict) else None
    if not isinstance(source, dict) or source.get("type") != "table":
        return "it does not ask a table dataset"
    pending = [body]
    while pending:
        node = pending.pop()
        if isinstance(node, dict):
            for key, value in node.items():
                if key == "sqlExpression" and value and (not isinstance(value, str) or value not in columns):
                    return "it holds a SQL expression that is not a column of the dataset"
                if key in ("where", "having") and isinstance(value, str) and value.strip():
                    return "it holds a %s clause" % key.upper()
                pending.append(value)
        elif isinstance(node, list):
            pending.extend(node)
    return None


def FLASK_APP_MUTATOR(app):
    """Refuses, before Superset reads it, a chart-data request of a caller who is not signed in that chart_data_refusal refuses."""
    from flask import jsonify, request
    from flask_login import current_user

    def names_only():
        if request.method != "POST" or request.endpoint != "ChartDataRestApi.data" or current_user.is_authenticated:
            return None
        body = request.get_json(silent=True) if request.is_json else None
        if body is None and request.form.get("form_data"):
            try:
                body = json.loads(request.form["form_data"])
            except ValueError:
                return jsonify(message="Forbidden"), 403
        if body is None:
            return None
        from superset import db
        from superset.connectors.sqla.models import SqlaTable

        source = body.get("datasource") if isinstance(body, dict) else None
        dataset_id = source.get("id") if isinstance(source, dict) else None
        dataset = db.session.get(SqlaTable, dataset_id) if type(dataset_id) is int else None
        if dataset is None or chart_data_refusal(body, {column.column_name for column in dataset.columns}):
            return jsonify(message="Forbidden"), 403
        return None

    app.before_request(names_only)
