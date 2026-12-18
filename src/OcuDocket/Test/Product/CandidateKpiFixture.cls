/// A test helper, not a test: the issue KPI of a decision kind over the head object OcuCandidate (step 2a), for the tests of the
/// candidate chain. It is IssueKpiFixture with the steps 0, 1 and 2a, the test kind zz-test-decision (a catalog, an issue KPI declaration
/// that subclasses OcuDocket.Ops.CandidateKpiDeclaration, and records of OcuCandidate whose detail ocudocket.items:fields makes from
/// the item of XData DecisionItem) and, apart, the test job zz-test-job (a catalog, an issue KPI declaration and the item of XData
/// JobItem; Attach, Detach, Reset and PurgeIssues handle it too). Plant and Unplant write and remove the two test plug-ins (XData
/// DecisionPlugin and JobPlugin) in the instance's Python package, for a test that needs them; PlantJob, MakeJobRows and DropJobRows are the test job's own; TreeFiles gives the same plug-ins and the four classes as texts, for an install from a copy of the tree. Load, Unload and the rest are
/// IssueKpiFixture's; LoadHeads and UnloadHeads also hold the minimum days at HeldMinimum and put it back (HoldMinimum, ReleaseMinimum).
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it creates the permanent custom object OcuCandidate, deletes product issues, and writes the
/// setting minimum-days while it is loaded (the value to put back is in the instance global ^OcuDocketCandidateMinimum).
Class OcuDocket.Test.Product.CandidateKpiFixture Extends OcuDocket.Test.Product.IssueKpiFixture
{

Parameter Kind = "zz-test-decision";

Parameter KpiName = "OcuZzTestDecision";

Parameter Object = "OcuCandidate";

Parameter Catalog = "OcuDocket.Test.Product.ZzDecisionCatalog";

Parameter Declaration = "OcuDocket.Test.Product.ZzDecisionKpi";

Parameter Steps = "0 1 2a";

Parameter Step = "2a";

/// The uid of the test decision the tests write, and its subject.
Parameter Uid = "zz-test-decision__zz-test_20261211";

/// The test job: its kind, its catalog class, the issue KPI over its records (its name and its declaration class) and the uid of
/// its record.
Parameter JobKind = "zz-test-job";

Parameter JobCatalog = "OcuDocket.Test.Product.ZzJobCatalog";

Parameter JobKpiName = "OcuZzTestJob";

Parameter JobDeclaration = "OcuDocket.Test.Product.ZzJobKpi";

Parameter JobUid = "zz-test-job__zz-test_all";

/// The files of the test plug-ins (Plant), below the manager directory's python/ folder.
Parameter DecisionFile = "ocudocket/kinds/zz_test_decision.py";

Parameter JobFile = "ocudocket/jobs/zz_test_job.py";

/// The catalog of the test decision: the keys of the issue (every name, title and text longer than a product field) and the keys
/// that OcuDocket.Flow.Shape renders. The option cancel has a name of 80 characters and a record text of 700 with an instant.
XData CatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zz-test-decision";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zz-test-decision.issue.name": "Test decisions: the open or confirmed decisions of the test kind, counted for one issue each, under a name that is longer than the 128 characters of a product label.",
        "zz-test-decision.issue.counted": "A decision of the test kind is open or confirmed, so the product holds one issue for it until the decision is withdrawn, settled or failed, and this title is longer than the 128 characters of a product title.",
        "zz-test-decision.issue.text": "The decision {subject} is open. Check the covered parts and the lines on order before the deadline. Check the covered parts and the lines on order before the deadline. Check the covered parts and the lines on order before the deadline. Check the covered parts and the lines on order before the deadline. Check the covered parts and the lines on order before the deadline. Check the covered parts and the lines on order before the deadline. Check the covered parts and the lines on order before the deadline. Check the covered parts and the lines on order before the deadline. Check the covered parts and the lines on order before the deadline. ",
        "zz-test-decision.decision.title": "Stop buying {lines}.",
        "zz-test-decision.rows.label": "See the lines",
        "zz-test-decision.rows.hide": "Hide the lines",
        "zz-test-decision.weeks.label": "Week by week",
        "zz-test-decision.weeks.hide": "Hide the weeks",
        "zz-test-decision.fact.cover": "On order for the covered parts: {lines}.",
        "zz-test-decision.fact.share": "Covered parts.",
        "zz-test-decision.note.cover": "Covered means the stock lasts past the horizon.",
        "zz-test-decision.note.keep": "The lines stay on order.",
        "zz-test-decision.note.left": "Left out",
        "zz-test-decision.col.part": "Part",
        "zz-test-decision.col.value": "Value",
        "zz-test-decision.col.need": "Need",
        "zz-test-decision.effect.order": "Value on order for covered parts",
        "zz-test-decision.part.one": "part",
        "zz-test-decision.part.many": "parts",
        "zz-test-decision.line.one": "line",
        "zz-test-decision.line.many": "lines",
        "zz-test-decision.option.cancel.name": "Cancel the lines that can still be stopped, and keep the rest on order as it is.",
        "zz-test-decision.option.cancel.agree": "Agree to cancel {amount}",
        "zz-test-decision.option.cancel.progress": "Canceling {lines}\u2026",
        "zz-test-decision.option.cancel.result": "You canceled {lines}.",
        "zz-test-decision.option.cancel.record": "Canceled {lines} for {amount} on {when}. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record the choice. Cancel every line that can still be stopped and record t",
        "zz-test-decision.option.cancel.short": "Cancel the lines",
        "zz-test-decision.option.cancel.reason": "Cover is measured against the forecast.",
        "zz-test-decision.option.half.name": "Cancel half of the lines",
        "zz-test-decision.option.half.agree": "Agree to cancel {amount}",
        "zz-test-decision.option.half.progress": "Canceling half of the lines\u2026",
        "zz-test-decision.option.half.record": "Canceled half of the lines.",
        "zz-test-decision.option.keep.name": "Keep everything on order",
        "zz-test-decision.option.keep.agree": "Approve",
        "zz-test-decision.option.keep.progress": "Recording your choice\u2026",
        "zz-test-decision.option.keep.result": "You kept everything on order. Nothing was changed.",
        "zz-test-decision.option.keep.record": "Kept everything on order."
    }
    }
    }
}

XData DeclarationSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CandidateKpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KindId = "zz-test-decision";
    }
}

/// The issue KPI of the test job: the declaration of a job is the same as a decision's, over the same head object.
XData JobDeclarationSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CandidateKpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KindId = "zz-test-job";
    }
}

/// The catalog of the test job.
XData JobCatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zz-test-job";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zz-test-job.issue.name": "Test jobs: the open test jobs, one issue each.",
        "zz-test-job.issue.counted": "A job of the test kind is open, so the product holds one issue for it.",
        "zz-test-job.issue.text": "The job {subject} is open. It removes the lots that are expired and leaves one lot out.",
        "zz-test-job.job.title": "Remove expired stock",
        "zz-test-job.job.figures": "{lots} \u00b7 {amount}",
        "zz-test-job.job.sentence": "1 packaging lot is left out.",
        "zz-test-job.rows.label": "See the lots",
        "zz-test-job.rows.hide": "Hide the lots",
        "zz-test-job.job.agree": "Agree to remove {amount}",
        "zz-test-job.job.progress": "Removing {lots}\u2026",
        "zz-test-job.job.confirmed": "Confirmed: {lots}",
        "zz-test-job.effect.lots": "Expired stock",
        "zz-test-job.col.value": "Value",
        "zz-test-job.note.left": "Left out",
        "zz-test-job.lot.one": "lot",
        "zz-test-job.lot.many": "lots"
    }
    }
    }
}

/// The item of the test decision, as a kind's detect returns it: three options (recommended 343457.50, cautious 9999.99,
/// leave-as-is), two facts (one with its two counts), three rows (total, row, left out) and a week.
XData DecisionItem [ MimeType = application/json ]
{
{
  "subject": "all",
  "params": {
    "lines": {
      "count": 172,
      "unit": "zz-test-decision.line"
    },
    "amount": {
      "money": "343457.50"
    },
    "when": {
      "at": "2026-12-11T14:05:00Z"
    }
  },
  "facts": [
    {
      "key": "zz-test-decision.fact.cover",
      "figure": {
        "money": "415894.50"
      },
      "notes": [
        "zz-test-decision.note.cover"
      ]
    },
    {
      "key": "zz-test-decision.fact.share",
      "counts": {
        "count": 7,
        "total": 8
      },
      "figure": {
        "count": 7,
        "unit": "zz-test-decision.part"
      }
    }
  ],
  "rows": {
    "columns": [
      "zz-test-decision.col.part",
      "zz-test-decision.col.value"
    ],
    "main": 1,
    "rows": [
      {
        "kind": "total",
        "cells": [
          {
            "text": ""
          },
          {
            "money": "343457.50"
          }
        ]
      },
      {
        "kind": "row",
        "cells": [
          {
            "text": "Gingerbread"
          },
          {
            "money": "300000.00"
          }
        ],
        "changedBy": [
          "cancel"
        ]
      },
      {
        "kind": "left-out",
        "cells": [
          {
            "text": "Packaging"
          },
          {
            "money": "43457.50"
          }
        ],
        "note": "zz-test-decision.note.left"
      }
    ]
  },
  "deadline": "2026-12-13",
  "moneyAtRisk": "343457.50",
  "options": [
    {
      "id": "cancel",
      "productNumber": 1,
      "labels": [
        "recommended"
      ],
      "amount": "343457.50",
      "effect": [
        {
          "key": "zz-test-decision.effect.order",
          "before": {
            "money": "415894.50"
          },
          "after": {
            "money": "72437.00"
          }
        }
      ]
    },
    {
      "id": "half",
      "productNumber": 2,
      "labels": [
        "cautious"
      ],
      "amount": "9999.99",
      "params": {
        "amount": {
          "money": "9999.99"
        }
      }
    },
    {
      "id": "keep",
      "productNumber": 3,
      "labels": [
        "leave-as-is"
      ],
      "amount": null,
      "notes": [
        "zz-test-decision.note.keep"
      ]
    }
  ],
  "weeks": {
    "columns": [
      "zz-test-decision.col.need"
    ],
    "weeks": [
      {
        "week": "2026-12-14",
        "cells": [
          {
            "number": 12
          }
        ]
      }
    ]
  }
}
}

/// The item of the test job: a total row and a left-out row.
XData JobItem [ MimeType = application/json ]
{
{
  "subject": "all",
  "params": {
    "lots": {
      "count": 7,
      "unit": "zz-test-job.lot"
    },
    "amount": {
      "money": "19302.50"
    }
  },
  "facts": [],
  "effect": [
    {
      "key": "zz-test-job.effect.lots",
      "before": {
        "count": 8,
        "unit": "zz-test-job.lot"
      },
      "after": {
        "count": 1,
        "unit": "zz-test-job.lot"
      }
    }
  ],
  "rows": {
    "columns": [
      "zz-test-job.col.value"
    ],
    "main": 0,
    "rows": [
      {
        "kind": "total",
        "cells": [
          {
            "money": "19302.50"
          }
        ]
      },
      {
        "kind": "left-out",
        "cells": [
          {
            "money": "5298.00"
          }
        ],
        "note": "zz-test-job.note.left"
      }
    ]
  },
  "amount": "19302.50"
}
}

/// The test plug-in of the kind zz-test-decision (group kinds, step 2a): detect returns the fixture's decision item (@ITEM@ is
/// its JSON) and one copy of it for each extra subject (@SUBJECTS@ is their JSON list), except that a subject that starts with
/// zz-shared is returned only while the line zz-test-pol-1 is in SC_Data.PurchaseOrderLine (the plan of the option cancel deletes it,
/// so every such decision stops being returned together), that a subject that starts with zz-until is returned only while that line
/// is not in the table (the reverse: MakeRows withdraws it and the plan of cancel returns it again), and that a subject that starts with zz-follow has the money figures of its
/// copy (moneyAtRisk and its cell of the total row, each option's amount and the amount of its params) raised by 1000.00 for each of the lines zz-test-pol-1,
/// zz-test-lot-1 and zz-test-lot-2 that is in the table (a decision whose figures follow the rows other presses change), and that a
/// subject that starts with zz-days has the same figures raised by a further 100.00 for each day that the minimum days of the context's
/// settings are under 21 (0 when they are 21 or more or cannot be read: a decision whose figures follow the minimum days). plan gives, for the option cancel, a
/// set of the purchase order zz-test-po-1, a create of a line on it (a part and a whole quantity and value of a line the dataset holds, so that the part keeps its one price) and a delete of the line zz-test-pol-1 (rows that MakeRows
/// writes), and, for a subject that starts with zz-break, a third row that sets a quantity that is no number instead of the
/// delete, which the executor refuses before its call, so that the apply fails partway; for half a set of the order zz-test-po-2, and for keep nothing.
XData DecisionPlugin [ MimeType = text/plain ]
{
    import json
    from decimal import Decimal

    from ocudocket import items

    STEP = "@STEP@"
    KIND = "zz-test-decision"
    ITEM = r'''@ITEM@'''
    SUBJECTS = r'''@SUBJECTS@'''
    FOLLOWED = ("zz-test-pol-1", "zz-test-lot-1", "zz-test-lot-2")


    def plus(text, lines, extra=0):
        return format(Decimal(text) + Decimal(1000) * lines + Decimal(extra), "f")


    def under(context):
        try:
            return max(0, 21 - int(context["settings"]["minimum-days"])) * 100
        except (KeyError, TypeError, ValueError):
            return 0


    def detect(tables, context, readings):
        held = {row.get("ID") for row in (tables.get("SC_Data.PurchaseOrderLine") or [])}
        found = [json.loads(ITEM)]
        for subject in json.loads(SUBJECTS):
            if subject.startswith("zz-shared") and "zz-test-pol-1" not in held:
                continue
            if subject.startswith("zz-until") and "zz-test-pol-1" in held:
                continue
            one = dict(json.loads(ITEM), subject=subject)
            if subject.startswith(("zz-follow", "zz-days")):
                lines = len([uid for uid in FOLLOWED if uid in held])
                extra = under(context) if subject.startswith("zz-days") else 0
                one["moneyAtRisk"] = plus(one["moneyAtRisk"], lines, extra)
                one["rows"]["rows"][0]["cells"][one["rows"]["main"]] = {"money": one["moneyAtRisk"]}
                one["params"]["amount"]["money"] = plus(one["params"]["amount"]["money"], lines, extra)
                for option in one["options"]:
                    if option.get("amount") is not None:
                        option["amount"] = plus(option["amount"], lines, extra)
            found.append(one)
        return found


    def plan(tables, context, candidate, option):
        uid = candidate["uid"]
        if option == "cancel":
            product = (tables.get("SC_Data.Product") or [{}])[0].get("ID", "zz-product")
            created = {"purchaseOrderId": "zz-test-po-1", "productId": product, "lineNumber": "9", "status": "open"}
            for row in tables.get("SC_Data.PurchaseOrderLine") or []:
                if str(row.get("ID", "")).startswith("zz-") or Decimal(row["Quantity"]) <= 0:
                    continue
                quantity, value = Decimal(row["Quantity"]), Decimal(row["Value"])
                if quantity == quantity.to_integral_value() and value == value.to_integral_value():
                    created.update(productId=row["ProductId"], quantity=int(quantity), value=int(value))
                    break
            operations = [
                {"op": "set", "object": "PurchaseOrder", "uid": "zz-test-po-1", "values": {"orderStatus": "canceled"}},
                {"op": "create", "object": "PurchaseOrderLine", "uid": items.created_uid(uid, 2), "values": created},
                {"op": "delete", "object": "PurchaseOrderLine", "uid": "zz-test-pol-1"},
            ]
            if candidate["subject"].startswith("zz-break"):
                operations[2] = {"op": "set", "object": "PurchaseOrderLine", "uid": "zz-test-pol-1", "values": {"quantity": "not-a-number"}}
            return {"operations": operations, "logRecord": {"canceled": ["zz-test-pol-1"]}}
        if option == "half":
            return {"operations": [{"op": "set", "object": "PurchaseOrder", "uid": "zz-test-po-2", "values": {"orderStatus": "halved"}}], "logRecord": None}
        return {"operations": [], "logRecord": None}
}

/// The test plug-in of the job zz-test-job (group jobs, step 2a): detect returns the fixture's job item for the subject all and one
/// copy of it for each extra subject (@SUBJECTS@ is their JSON list), except that a subject that starts with zz-gone is returned
/// only while its line <subject>-lot-1 is in SC_Data.PurchaseOrderLine (the plan deletes it, so the condition stops holding), that a
/// subject that starts with zz-until is returned only while the line zz-test-pol-1 is not in the table (as in the decision plug-in), and
/// that a subject that starts with zz-noamount has no amount (a null amount), and that a subject that starts with zz-follow has
/// the amount of its copy (the item's amount and its cell of the total row, and the amount of its params) raised by 1000.00 for each of the lines zz-test-pol-1,
/// zz-test-lot-1 and zz-test-lot-2 that is in the table (a job whose amount follows the rows other presses change), and that a
/// subject that starts with zz-days has the same figures raised by a further 100.00 for each day that the minimum days of the
/// context's settings are under 21 (a job whose amount follows the minimum days). plan
/// deletes the lines <subject>-lot-1 and <subject>-lot-2 and never <subject>-lot-left, which is the row the job's rule leaves out, and its record names the uids it touches (the
/// subject all names the lines zz-test-lot-1, -2 and -left); for a subject that starts with zz-break the second row sets a quantity
/// that is no number instead, which the executor refuses before its call, so that the apply fails partway.
XData JobPlugin [ MimeType = text/plain ]
{
    import json
    from decimal import Decimal

    STEP = "@STEP@"
    KIND = "zz-test-job"
    ITEM = r'''@ITEM@'''
    SUBJECTS = r'''@SUBJECTS@'''
    FOLLOWED = ("zz-test-pol-1", "zz-test-lot-1", "zz-test-lot-2")


    def line(subject, place):
        return ("zz-test" if subject == "all" else subject) + "-lot-" + place


    def plus(text, lines, extra=0):
        return format(Decimal(text) + Decimal(1000) * lines + Decimal(extra), "f")


    def under(context):
        try:
            return max(0, 21 - int(context["settings"]["minimum-days"])) * 100
        except (KeyError, TypeError, ValueError):
            return 0


    def detect(tables, context, readings):
        held = {row.get("ID") for row in (tables.get("SC_Data.PurchaseOrderLine") or [])}
        found = [json.loads(ITEM)]
        for subject in json.loads(SUBJECTS):
            if subject.startswith("zz-gone") and line(subject, "1") not in held:
                continue
            if subject.startswith("zz-until") and "zz-test-pol-1" in held:
                continue
            one = dict(json.loads(ITEM), subject=subject)
            if subject.startswith("zz-noamount"):
                one["amount"] = None
            if subject.startswith(("zz-follow", "zz-days")):
                lines = len([uid for uid in FOLLOWED if uid in held])
                extra = under(context) if subject.startswith("zz-days") else 0
                one["amount"] = plus(one["amount"], lines, extra)
                one["rows"]["rows"][0]["cells"][one["rows"]["main"]] = {"money": one["amount"]}
                one["params"]["amount"]["money"] = plus(one["params"]["amount"]["money"], lines, extra)
            found.append(one)
        return found


    def plan(tables, context, candidate, option):
        subject = candidate["subject"]
        operations = [
            {"op": "delete", "object": "PurchaseOrderLine", "uid": line(subject, "1")},
            {"op": "delete", "object": "PurchaseOrderLine", "uid": line(subject, "2")},
        ]
        if subject.startswith("zz-break"):
            operations[1] = {"op": "set", "object": "PurchaseOrderLine", "uid": line(subject, "2"), "values": {"quantity": "not-a-number"}}
        return {"operations": operations, "logRecord": {"removed": [operation["uid"] for operation in operations]}}
}

/// Writes the rows the test decision's plans work on, through the data API, on the dataset's first supplier and product: the
/// purchase orders zz-test-po-1 and zz-test-po-2 and the line zz-test-pol-1 of the first. A row that exists is replaced. DropRows
/// is its other half.
ClassMethod MakeRows() As %Status
{
    Do ..DropRows()
    Set supplier = ..First("Supplier"), product = ..First("Product")
    If (supplier = "") || (product = "") Quit $$$ERROR($$$GeneralError, "The dataset holds no supplier or product.")
    Do ..PriceOf(product, .quantity, .value)
    Set order = ##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrder")
    Set sc = ##class(OcuDocket.Product.DataApi).Create(order, {"uid": "zz-test-po-1", "supplierId": (supplier), "orderStatus": "open", "orderValue": 100}, .reply)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.DataApi).Create(order, {"uid": "zz-test-po-2", "supplierId": (supplier), "orderStatus": "open", "orderValue": 50}, .reply)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrderLine"), {"uid": "zz-test-pol-1", "purchaseOrderId": "zz-test-po-1", "productId": (product), "lineNumber": "1", "status": "open", "quantity": (+quantity), "value": (+value)}, .reply)
    Quit sc
}

/// Deletes the rows MakeRows wrote, and every line that a plan created on them (their uids start with the decision kind): the lines
/// first, then the orders. A row that is not there is no error.
ClassMethod DropRows()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.PurchaseOrderLine WHERE uid %STARTSWITH ? OR uid = ?", ..#Kind _ "__", "zz-test-pol-1")
    While result.%Next() {
        Set lines($Increment(lines)) = result.%GetData(1)
    }
    For index = 1:1:+$Get(lines) {
        Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrderLine"), lines(index))
    }
    For uid = "zz-test-po-1", "zz-test-po-2" {
        Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrder"), uid)
    }
}

/// The prefix of the lines of a subject of the test job: zz-test for the subject all (its lines are zz-test-lot-1, -2 and -left), else the
/// subject.
ClassMethod JobLinePrefix(subject As %String) As %String
{
    Quit $Select(subject = "all": "zz-test", 1: subject)
}

/// Writes the lines the test job's plans work on, through the data API, on the purchase order zz-test-po-1 (made when it is not
/// there, on the dataset's first supplier): for the subject all and for each subject in the comma-separated text subjects, the
/// lines <prefix>-lot-1, <prefix>-lot-2 and <prefix>-lot-left (JobLinePrefix). A row that exists is replaced. DropJobRows is its
/// other half.
ClassMethod MakeJobRows(subjects As %String = "") As %Status
{
    Do ..DropJobRows()
    Set supplier = ..First("Supplier"), product = ..First("Product")
    If (supplier = "") || (product = "") Quit $$$ERROR($$$GeneralError, "The dataset holds no supplier or product.")
    Do ..PriceOf(product, .quantity, .value)
    Set sc = $$$OK
    Set order = ##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrder")
    If ..Held("PurchaseOrder", "zz-test-po-1") = "" Set sc = ##class(OcuDocket.Product.DataApi).Create(order, {"uid": "zz-test-po-1", "supplierId": (supplier), "orderStatus": "open", "orderValue": 100}, .reply)
    Set all = "all" _ $Select(subjects = "": "", 1: "," _ subjects)
    Set number = 10
    For place = 1:1:$Length(all, ",") {
        Set subject = $Piece(all, ",", place)
        If subject = "" Continue
        For part = "1", "2", "left" {
            Set number = number + 1
            If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrderLine"), {"uid": (..JobLinePrefix(subject) _ "-lot-" _ part), "purchaseOrderId": "zz-test-po-1", "productId": (product), "lineNumber": (number _ ""), "status": "open", "quantity": (+quantity), "value": (+value)}, .reply)
        }
    }
    Quit sc
}

/// Deletes the lines MakeJobRows wrote (the uids that contain -lot- on the order zz-test-po-1), and then the order when no line is
/// left on it. A row that is not there is no error.
ClassMethod DropJobRows()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.PurchaseOrderLine WHERE purchaseOrderId = ? AND uid [ ?", "zz-test-po-1", "-lot-")
    While result.%Next() {
        Set lines($Increment(lines)) = result.%GetData(1)
    }
    For index = 1:1:+$Get(lines) {
        Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrderLine"), lines(index))
    }
    If ..Held("PurchaseOrderLine", "", "zz-test-po-1") = "" Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrder"), "zz-test-po-1")
}

/// The uid of the row with the uid in the object's table, or empty when there is none. When uid is empty and an order is given, the
/// uid of the first line on that purchase order, or empty.
ClassMethod Held(object As %String, uid As %String, order As %String = "") As %String
{
    If uid '= "" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data." _ object _ " WHERE uid = ?", uid)
    } Else {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data." _ object _ " WHERE purchaseOrderId = ?", order)
    }
    Quit $Select(result.%Next(): result.%GetData(1), 1: "")
}

/// The quantity and the value that a line planted for the product carries: those of a line the dataset holds for it (not one of the
/// fixture's own, whose uids start with zz-), so that the planted line has the product's one price, as the engine requires of
/// every part (a second price stops the recompute of every kind that works on stock). A product with no such line gets 5 and 40.
ClassMethod PriceOf(product As %String, Output quantity As %String, Output value As %String)
{
    Set quantity = 5, value = 40
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 quantity, value FROM SC_Data.PurchaseOrderLine WHERE productId = ? AND quantity > 0 AND NOT (uid %STARTSWITH ?) ORDER BY uid", product, "zz-")
    If result.%Next() Set quantity = result.%Get("quantity"), value = result.%Get("value")
}

/// The uid of the first row of the object's table.
ClassMethod First(object As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data." _ object _ " ORDER BY uid")
    Quit $Select(result.%Next(): result.%GetData(1), 1: "")
}

/// A new copy of the item of the XData (DecisionItem or JobItem).
ClassMethod ItemOf(xdata As %String) As %DynamicObject
{
    Quit {}.%FromJSON(##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||" _ xdata).Data)
}

/// The test decision's item.
ClassMethod DecisionItem() As %DynamicObject
{
    Quit ..ItemOf("DecisionItem")
}

/// The stored amount of the option of the test decision (its money text, a two-place decimal string), empty for an option with none.
ClassMethod Amount(optionId As %String = "cancel") As %String
{
    Set found = ""
    Set iterator = ..DecisionItem().options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        If option.id = optionId Set found = option.%Get("amount")
    }
    Quit found
}

/// A copy of the item of the test decision or job as the test plug-ins return it for a subject that starts with zz-follow while
/// some of the lines zz-test-pol-1, zz-test-lot-1 and zz-test-lot-2 are in the data: the money figures (moneyAtRisk, the amount,
/// each option's amount, the amount of the params and the cell of the total row) of the item raised by 1000.00 for each of the lines. A record written from it
/// is the record the plug-in's own recompute would write, so a recompute that finds the same rows changes nothing.
ClassMethod FollowItem(item As %DynamicObject, lines As %Integer) As %DynamicObject
{
    Set found = {}.%FromJSON(item.%ToJSON())
    If found.%GetTypeOf("moneyAtRisk") = "string" Do found.%Set("moneyAtRisk", ..Raised(found.%Get("moneyAtRisk"), lines), "string")
    If found.%GetTypeOf("amount") = "string" Do found.%Set("amount", ..Raised(found.%Get("amount"), lines), "string")
    Set main = $Select(found.%GetTypeOf("moneyAtRisk") = "string": found.%Get("moneyAtRisk"), 1: found.%Get("amount"))
    Do found.rows.rows.%Get(0).cells.%Set(found.rows.%Get("main"), {"money": (main)})
    Do found.params.amount.%Set("money", ..Raised(found.params.amount.%Get("money"), lines), "string")
    If found.%IsDefined("options") {
        Set iterator = found.options.%GetIterator()
        While iterator.%GetNext(.index, .option) {
            If option.%GetTypeOf("amount") = "string" Do option.%Set("amount", ..Raised(option.%Get("amount"), lines), "string")
        }
    }
    Quit found
}

/// The money text raised by 1000.00 for each of the lines, with two places.
ClassMethod Raised(money As %String, lines As %Integer) As %String
{
    Quit $FNumber(money + (1000 * lines), "", 2)
}

/// The test job's item.
ClassMethod JobItem() As %DynamicObject
{
    Quit ..ItemOf("JobItem")
}

/// The stored part of the item of the kind and group, as ocudocket.items:fields makes it: the text of the detail attribute. A
/// refusal of the interface is an error status.
ClassMethod DetailOf(kind As %String, group As %String, item As %DynamicObject, acts As %Boolean, Output detail As %String) As %Status
{
    Set detail = ""
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.items:fields", [(kind), (group), (item), (acts)], .answer)
    If $$$ISOK(sc) Set detail = answer.detail
    Quit sc
}

/// Writes the record of the uid through the data API with the item's detail: the kind, the state, the group (kinds or jobs) and
/// whether the module has a plan, and the listedAt and the cause when they are given. The subject is the part of the uid after its
/// two underscores.
ClassMethod RecordItem(uid As %String, kind As %String, state As %String, item As %DynamicObject, group As %String = "kinds", acts As %Boolean = 1, listedAt As %String = "", cause As %String = "") As %Status
{
    Set sc = ..DetailOf(kind, group, item, acts, .detail)
    If $$$ISERR(sc) Quit sc
    Set record = {"uid": (uid), "kind": (kind), "subject": ($Piece(uid, "__", 2)), "state": (state), "detail": (detail)}
    If listedAt '= "" Do record.%Set("listedAt", listedAt, "string")
    If cause '= "" Do record.%Set("cause", cause, "string")
    Quit ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf(..#Object), record, .reply)
}

/// Writes a record of the kind (the test decision unless another is given) with the test decision's item. The source is not used.
ClassMethod Record(uid As %String, kind As %String = {..#Kind}, state As %String = "open", source As %String = "") As %Status
{
    Quit ..RecordItem(uid, kind, state, ..DecisionItem())
}

/// Compiles the issue KPI declaration of the test job (its step is the fixture's). Attach does it, so Load does.
ClassMethod LoadJobDeclaration() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Quit $ClassMethod(fixture, "Create", ..#JobDeclaration, $ClassMethod(fixture, "Source", $ClassName(), "JobDeclarationSource", ..#JobDeclaration, "", ..#Step))
}

/// The source of a test plug-in (the XData DecisionPlugin or JobPlugin) with the item it detects, as the step 2a text.
ClassMethod PluginSource(xdata As %String, item As %DynamicObject, subjects As %String = "") As %String
{
    Set source = $ClassMethod("OcuDocket.Test.Core.ClassFixture", "Source", $ClassName(), xdata, "", "", ..#Step)
    Quit $Replace($Replace(source, "@ITEM@", item.%ToJSON()), "@SUBJECTS@", ..SubjectsJson(subjects))
}

/// The JSON list of the subjects (a comma-separated text), written with ASCII only (OcuDocket.Test.Flow.ShapeTest.Ascii): a
/// character above 127 is a \u escape.
ClassMethod SubjectsJson(subjects As %String) As %String
{
    Set list = []
    For place = 1:1:$Length(subjects, ",") {
        Set subject = $Piece(subjects, ",", place)
        If subject '= "" Do list.%Push(subject)
    }
    Quit ##class(OcuDocket.Test.Flow.ShapeTest).Ascii(list.%ToJSON())
}

/// The files that make the test decision kind and the test job part of an install, as a list of {path, text}, for a copy of the
/// tree that ci/tier3/settled-reset.test.sh installs from (the install lists them before its capture): the two plug-ins below python/
/// (the decision plug-in with a copy of its item for each subject in the comma-separated text subjects, the job plug-in for each in
/// jobSubjects) and the four classes below src/ (the two issue KPI declarations and the two catalogs), at the step 2a. They are the
/// texts Plant and Load write, so the XData stays their one source. Nothing is written to the instance.
ClassMethod TreeFiles(subjects As %String = "", jobSubjects As %String = "") As %DynamicArray
{
    Set files = []
    Do files.%Push({"path": ("python/" _ ..#DecisionFile), "text": (..PluginSource("DecisionPlugin", ..DecisionItem(), subjects))})
    Do files.%Push({"path": ("python/" _ ..#JobFile), "text": (..PluginSource("JobPlugin", ..JobItem(), jobSubjects))})
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    For class = $ListBuild(..#Declaration, "DeclarationSource"), $ListBuild(..#JobDeclaration, "JobDeclarationSource"), $ListBuild(..#Catalog, "CatalogSource"), $ListBuild(..#JobCatalog, "JobCatalogSource") {
        Set name = $List(class, 1)
        Do files.%Push({"path": ("src/" _ $Translate(name, ".", "/") _ ".cls"), "text": ($ClassMethod(fixture, "Source", $ClassName(), $List(class, 2), name, "", ..#Step))})
    }
    Quit files
}

/// Writes the files of the two test plug-ins into the instance's Python package; the decision plug-in also returns a copy of its
/// item for each extra subject in the comma-separated text subjects, and the job plug-in a copy of its item for each subject in
/// jobSubjects. The test-only kind and job exist only while the
/// files do, and they are never part of the package: a test plants them, runs what needs them and calls Unplant, and a process
/// that loaded the package before the files appeared (or the change item, until it is restarted) refuses to call it while they
/// exist. Every write closes the web gateway's connections (BridgeTest.WriteFile), so the web jobs that loaded the package before
/// the files existed end and the next request starts a new job.
ClassMethod Plant(subjects As %String = "", jobSubjects As %String = "") As %Status
{
    Set bridge = "OcuDocket.Test.Rules.BridgeTest"
    Set sc = $ClassMethod(bridge, "WriteFile", ..#DecisionFile, ..PluginSource("DecisionPlugin", ..DecisionItem(), subjects))
    If $$$ISOK(sc) Set sc = $ClassMethod(bridge, "WriteFile", ..#JobFile, ..PluginSource("JobPlugin", ..JobItem(), jobSubjects))
    Quit sc
}

/// Writes the file of the test job's plug-in only (see Plant), with a copy of its item for each subject in the comma-separated
/// text subjects, for a test whose recompute must not write the test decision.
ClassMethod PlantJob(subjects As %String = "") As %Status
{
    Quit $ClassMethod("OcuDocket.Test.Rules.BridgeTest", "WriteFile", ..#JobFile, ..PluginSource("JobPlugin", ..JobItem(), subjects))
}

/// Writes the file of the test decision's plug-in only (see Plant), for a test whose recompute must not write the test job.
ClassMethod PlantDecision(subjects As %String = "") As %Status
{
    Quit $ClassMethod("OcuDocket.Test.Rules.BridgeTest", "WriteFile", ..#DecisionFile, ..PluginSource("DecisionPlugin", ..DecisionItem(), subjects))
}

/// Removes the files of the two test plug-ins and recycles the web jobs (BridgeTest.RemoveFile), so that no web job keeps the
/// package it loaded while the files existed. Nothing is deleted for a file that is not there. Both files are tried; the status is
/// the first error.
ClassMethod Unplant() As %Status
{
    Set sc = $$$OK
    For relative = ..#DecisionFile, ..#JobFile {
        Set removed = $ClassMethod("OcuDocket.Test.Rules.BridgeTest", "RemoveFile", relative)
        If $$$ISERR(removed), $$$ISOK(sc) Set sc = removed
    }
    Quit sc
}

/// Compiles the three catalogs of the test kinds (the test warning's, the test decision's and the test job's) at the fixture's
/// step, with no issue KPI declaration and no issue KPI, so that records of the three kinds can be shaped while the product raises
/// no issue for them. UnloadCatalogs is its other half.
ClassMethod LoadCatalogs() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set warning = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Catalog")
    Set sc = $ClassMethod(fixture, "Create", warning, $ClassMethod(fixture, "Source", "OcuDocket.Test.Product.IssueKpiFixture", "CatalogSource", warning, "", ..#Step))
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Create", ..#Catalog, $ClassMethod(fixture, "Source", $ClassName(), "CatalogSource", ..#Catalog, "", ..#Step))
    If $$$ISOK(sc) Set sc = ..LoadJobCatalog()
    Quit sc
}

/// Removes the three catalogs LoadCatalogs compiled. Nothing happens for one that is not there.
ClassMethod UnloadCatalogs()
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove($Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Catalog"))
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Catalog)
    Do ..UnloadJobCatalog()
}

/// Compiles the catalog of the test job (its step is the fixture's). Attach does it, so Load does.
ClassMethod LoadJobCatalog() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Quit $ClassMethod(fixture, "Create", ..#JobCatalog, $ClassMethod(fixture, "Source", $ClassName(), "JobCatalogSource", ..#JobCatalog, "", ..#Step))
}

/// Removes the catalog of the test job.
ClassMethod UnloadJobCatalog()
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#JobCatalog)
}

/// The minimum days the fixture holds the setting at while it is loaded through Load or LoadHeads: a minimum days other than the
/// default (21) leaves the real shipping-rule decision (step 2a) with no condition, so that the real kind raises no decision or issue
/// beside the test kinds, and the tests that assert on every issue and analysis the product holds count the test kinds' only. A class
/// that loads IssueKpiFixture and then Attach holds nothing and runs at the setting it finds.
Parameter HeldMinimum = 14;

/// IssueKpiFixture's LoadHeads, with the minimum days held first (HoldMinimum).
ClassMethod LoadHeads() As %Status
{
    Set sc = ..HoldMinimum()
    If $$$ISOK(sc) Set sc = ##super()
    Quit sc
}

/// IssueKpiFixture's UnloadHeads, then the record of the quiet kind taken away (UnquietKinds) and the minimum days put back
/// (ReleaseMinimum).
ClassMethod UnloadHeads()
{
    Do ..UnquietKinds()
    Do ##super()
    Do ..ReleaseMinimum()
}

/// The real kind that raises a decision on the supplied dataset at the default settings and at any minimum days (HeldMinimum
/// cannot quiet it), and the uid of its one candidate.
Parameter QuietKind = "stop-buying";

Parameter QuietUid = "stop-buying__all";

/// Keeps the real stop buying decision (step 2a) from being raised beside the test kinds, so that the tests that assert on every
/// issue, analysis and workflow task the product holds count the test kinds' only. It writes a withdrawn record of the kind before
/// the first recompute, and the candidate writer writes nothing for a withdrawn record (AD-27). The record's detail is the empty
/// shell of a decision, written here and not by the rules core, so that no Python runs in the process before a test copies its
/// plug-in files (the bridge refuses a copy after the process loaded the package). It is never read as a decision. A test that asserts
/// on the real kind itself (StopBuyingListTest) does not load the fixture through LoadHeads, so it never meets this record.
/// UnquietKinds takes it away.
ClassMethod QuietKinds() As %Status
{
    Set sc = ##super()
    If $$$ISERR(sc) Quit sc
    If '##class(%Dictionary.ClassDefinition).%ExistsId("OcuDocket.Ops.StopBuyingKpi") Quit $$$OK
    Do ..UnquietKinds()
    Set record = {"uid": (..#QuietUid), "kind": (..#QuietKind), "subject": "all", "state": "withdrawn"}
    Do record.%Set("detail", {"acts": false, "deadline": "2026-12-11", "facts": [], "group": "kinds", "moneyAtRisk": "0.00", "options": [], "params": {}}.%ToJSON(), "string")
    Quit ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf(..#Object), record, .reply)
}

/// Removes the record QuietKinds wrote, when there is one.
ClassMethod UnquietKinds()
{
    Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(..#Object), ..#QuietUid)
}

/// Holds the minimum days at HeldMinimum when the setting holds the default, and notes the value to put back in the global
/// ^OcuDocketCandidateMinimum (a global of the instance, so that ReleaseMinimum puts it back from any session, as a script's cleanup
/// does). The note is made before the write, which is ShippingRuleCase.SetMinimum's (the data API, read back). A setting that is not
/// the default, or has no record, is left as it is and so is its note (a second load does not lose the value to put back); so is a
/// setting that cannot be read. The fixture then loads as it did before.
ClassMethod HoldMinimum() As %Status
{
    If ##class(OcuDocket.Core.Context).ReadSettings(.settings) '= 1 Quit $$$OK
    Set was = settings.%Get(##class(OcuDocket.Ops.MinimumDaysSetting).#Key)
    If was '= ##class(OcuDocket.Ops.MinimumDaysSetting).#Default Quit $$$OK
    Set ^OcuDocketCandidateMinimum = was
    If $$$ISERR(##class(OcuDocket.Test.Api.ShippingRuleCase).SetMinimum(..#HeldMinimum)) Do ..ReleaseMinimum()
    Quit $$$OK
}

/// Puts the minimum days back to the value HoldMinimum noted (ShippingRuleCase.SetMinimum). Nothing happens when it noted none, and
/// the note stays when the write back fails, so that a later call tries again.
ClassMethod ReleaseMinimum()
{
    If '$Data(^OcuDocketCandidateMinimum) Quit
    If $$$ISOK(##class(OcuDocket.Test.Api.ShippingRuleCase).SetMinimum(^OcuDocketCandidateMinimum)) Kill ^OcuDocketCandidateMinimum
}

/// IssueKpiFixture's Attach, with the steps of the fixture switched on first (the install's record is the one the other fixture
/// saved), and the catalog and the issue KPI declaration of the test job compiled before the declarations run.
ClassMethod Attach() As %Status
{
    Set ^OcuDocket.Config("steps") = ..#Steps
    Set sc = ..LoadJobCatalog()
    If $$$ISOK(sc) Set sc = ..LoadJobDeclaration()
    If $$$ISOK(sc) Set sc = ##super()
    Quit sc
}

/// IssueKpiFixture's Detach, with the KPI of the test job taken away first and its declaration and catalog last.
ClassMethod Detach()
{
    Do ##class(OcuDocket.Product.Kpis).Remove(..#JobKpiName)
    Do ##super()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#JobDeclaration)
    Do ..UnloadJobCatalog()
}

/// IssueKpiFixture's Reset, for the test job's KPI and issues too: its KPI definition goes first and is applied again last.
ClassMethod Reset() As %Status
{
    Do ##class(OcuDocket.Product.Kpis).Remove(..#JobKpiName)
    Set sc = ##super()
    If $$$ISOK(sc) Set sc = $ClassMethod(..#JobDeclaration, "Apply")
    Quit sc
}

/// IssueKpiFixture's PurgeIssues, and the issues of the test job's KPI.
ClassMethod PurgeIssues()
{
    Do ##super()
    Do ..ClearIssues(..#JobKpiName)
}

}
