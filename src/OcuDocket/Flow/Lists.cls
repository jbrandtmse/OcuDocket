/// The reads behind the decision list and the strip (Api.Decisions, Api.Strip): which records are listed, how they are grouped and
/// ordered, and the rows behind a decision's or a job's main number. It reads only: no record, no log entry, no press record and no
/// state is written, and it reads no clock (the as-of date is the context's). Every item is shaped by OcuDocket.Flow.Shape (AD-28).
///
/// The records are the listed ones (listedAt set) of every head object (AfterInstall.HeadObjects), of the kinds whose id is one of
/// the features the plug-in scan recorded (Rules.Bridge.Features). A request value (a uid) is matched in ObjectScript against the
/// records already read, and never reaches an SQL statement. The kind and the subject of a record come from the record.
///
/// DecisionList, Decision, Job, Strip and Rows are the reads of the areas. A refusal is a status coded with OcuDocket.Api.CodedError
/// (CodeOf reads it): not-found for a uid that is unknown, withdrawn, not listed, of a kind whose feature is absent, of the other
/// group, or not in a state that is served, and internal, with the text, for anything else. DecisionList and Strip throw on a
/// failure, which the area answers internal.
///
/// Rows are worked when they are read: Rows asks the Python rules core (ocudocket_io.recompute:rows) for the rows of the one plug-in
/// whose id is the record's kind. Python reads each table of the dataset's manifest, and the stored readings, back through TableRows,
/// one table at a time by its name, because the API's account has no SQL privilege on the product's data and a bridge argument cannot
/// carry the rows of every table. TableRows holds one constant statement for each table of a dataset's manifest and one for the
/// readings, and no other: a test fails when a manifest table has none.
Class OcuDocket.Flow.Lists Extends %RegisteredObject
{

/// The class that tells whether the instance has a saved copy (its CapturedAt method), as OcuDocket.Api.ErrorWriter reads it.
Parameter SavedCopyClass = "OcuDocket.Core.SavedCopy";

/// The job kinds that come first in the strip, in this order; every other job kind follows, by uid.
Parameter FixedJobs = "remove-expired-stock,pack-first-list,chase-overdue-shipments";

/// The sources of a warning, in the order the strip serves them: a live one before a recorded one.
Parameter WarningSources = "weather-source,recorded-sample";

/// The decision list: {count, noneLeft, groups}. count is a figure of the open decisions (the failed ones are listed and not
/// counted), noneLeft the sentence that says none is left (NoneLeftKey; null while one is), and groups the deadline groups in the order of
/// ocudocket.engine.deadlines:groups, each with its decisions as the contract's DecisionRow, and, for an empty Today, its line.
ClassMethod DecisionList(context As OcuDocket.Core.Context) As %DynamicObject
{
    Set forGroups = [], open = 0
    Kill byUid
    Set iterator = ..Listed().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If entry.group '= "kinds" Continue
        Set shown = ##class(OcuDocket.Flow.Shape).DecisionRowOf(entry.row, context)
        If '$IsObject(shown) Continue
        Set byUid(shown.uid) = shown
        If shown.state = "open" Set open = open + 1
        Do forGroups.%Push({"uid": (shown.uid), "deadline": (shown.deadline), "moneyAtRisk": (shown.moneyAtRisk.value)})
    }
    Set args = []
    Do args.%Push(forGroups)
    Do args.%Push(context.AsOf)
    $$$ThrowOnError(##class(OcuDocket.Rules.Bridge).Call("ocudocket.engine.deadlines:groups", args, .grouped))
    Set week = 0
    Set iterator = grouped.%GetIterator()
    While iterator.%GetNext(.index, .group) {
        If group.id '= "this-week" Continue
        Set inner = group.decisions.%GetIterator()
        While inner.%GetNext(.place, .one) {
            If byUid(one.uid).state = "open" Set week = week + 1
        }
    }
    Set groups = []
    Set iterator = grouped.%GetIterator()
    While iterator.%GetNext(.index, .group) {
        Set decisions = []
        Set inner = group.decisions.%GetIterator()
        While inner.%GetNext(.place, .one) {
            Do decisions.%Push(byUid(one.uid))
        }
        Set shown = {}
        Do shown.%Set("id", group.id, "string")
        Do shown.%Set("name", ##class(OcuDocket.Text.Renderer).Render("decisions.group." _ group.id), "string")
        Do shown.%Set("decisions", decisions)
        If (group.id = "today") && (decisions.%Size() = 0) {
            Do shown.%Set("empty", ..EmptyToday(week), "string")
        }
        Do groups.%Push(shown)
    }
    Set list = {}
    Do list.%Set("count", ..CountFigure(open))
    If open = 0 {
        Do list.%Set("noneLeft", ##class(OcuDocket.Text.Renderer).Render(..NoneLeftKey()), "string")
    } Else {
        Do list.%Set("noneLeft", "", "null")
    }
    Do list.%Set("groups", groups)
    Quit list
}

/// The catalog key of the sentence that says no decision is left: decision-list.none-left.demo on the online demo, otherwise
/// .local where the instance has a saved copy (which gives a reset the sentence points to) and .local-hidden, which names no reset,
/// where it has none (no capture time, an IPM install).
ClassMethod NoneLeftKey() As %String
{
    If ##class(OcuDocket.Core.Config).Demo() Quit "decision-list.none-left.demo"
    If $ClassMethod(..#SavedCopyClass, "CapturedAt") = "" Quit "decision-list.none-left.local-hidden"
    Quit "decision-list.none-left.local"
}

/// The figure of the number of open decisions: "1 decision", "{n} decisions", or "No decisions" with the value 0.
ClassMethod CountFigure(open As %Integer) As %DynamicObject [ Private ]
{
    If open = 0 Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Renderer).Render("decisions.count.none"), "0")
    Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Count(open, ##class(OcuDocket.Text.Renderer).Render("decisions.count.one"), ##class(OcuDocket.Text.Renderer).Render("decisions.count.many")), open _ "")
}

/// The line of an empty Today group: that nothing is due today, and, when week open decisions are due this week, how many.
ClassMethod EmptyToday(week As %Integer) As %String [ Private ]
{
    If week = 0 Quit ##class(OcuDocket.Text.Renderer).Render("decisions.today.none")
    If week = 1 Quit ##class(OcuDocket.Text.Renderer).Render("decisions.today.week-one")
    Quit ##class(OcuDocket.Text.Renderer).Render("decisions.today.week-many", {"count": (##class(OcuDocket.Text.Formatter).Number(week))})
}

/// The decision with the uid, as the contract shapes it by its state: an open or failed one from its record (Shape.ItemOf), a
/// settled one as the decision log keeps it (the copy, as stored, never worked again) with the record of its log entry, unchanged,
/// under the key record when the entry has one. A confirmed or withdrawn one, a job, a record that is not listed and a kind whose
/// feature is absent are not-found; a settled decision with no copy in the log is internal.
/// item is empty when the status is an error.
ClassMethod Decision(uid As %String, context As OcuDocket.Core.Context, Output item As %DynamicObject) As %Status
{
    Set item = ""
    Set code = "", text = ""
    Try {
        Set entry = ..Find(uid, "kinds")
        If '$IsObject(entry) {
            Set code = "not-found", text = "The decision " _ uid _ " is not listed."
        } ElseIf entry.row.state = "settled" {
            If ##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record) {
                Set item = copy
                If $IsObject(record) Do item.%Set("record", record)
            } Else {
                Set code = "internal", text = "The decision " _ uid _ " is settled, and the decision log holds no copy of it."
            }
        } Else {
            Set item = ##class(OcuDocket.Flow.Shape).ItemOf(entry.row, context)
            If '$IsObject(item) Set code = "not-found", text = "The decision " _ uid _ " is not served in its state."
        }
    } Catch exception {
        Set item = ""
        Set code = "internal", text = ##class(OcuDocket.Flow.Shape).TextOf(exception)
    }
    If code = "" Quit $$$OK
    Set item = ""
    Quit ##class(OcuDocket.Flow.Shape).Failure(code, text)
}

/// The job with the uid, as the strip serves it (Shape.ItemOf: an open, confirmed or failed one, from its record), and the effect it
/// states (Shape.JobEffect, an array of EffectLine, empty when it states none). A decision, a withdrawn or unlisted job, a uid that
/// is unknown and a job whose feature is absent are not-found. item and effect are empty when the status is an error.
ClassMethod Job(uid As %String, context As OcuDocket.Core.Context, Output item As %DynamicObject, Output effect As %DynamicArray) As %Status
{
    Set item = "", effect = ""
    Set code = "", text = ""
    Try {
        Set entry = ..Find(uid, "jobs")
        If '$IsObject(entry) {
            Set code = "not-found", text = "The job " _ uid _ " is not listed."
        } Else {
            Set item = ##class(OcuDocket.Flow.Shape).ItemOf(entry.row, context)
            If '$IsObject(item) {
                Set code = "not-found", text = "The job " _ uid _ " is not served in its state."
            } Else {
                Set effect = ##class(OcuDocket.Flow.Shape).JobEffect(entry.row)
            }
        }
    } Catch exception {
        Set code = "internal", text = ##class(OcuDocket.Flow.Shape).TextOf(exception)
    }
    If code = "" Quit $$$OK
    Set item = "", effect = ""
    Quit ##class(OcuDocket.Flow.Shape).Failure(code, text)
}

/// The sentence on the decisions that are left: decisions.left.none, .one or .many (with the count) of the number of listed open
/// decisions, the failed ones not counted, as DecisionList counts them. It throws when a record cannot be read.
ClassMethod Remaining(context As OcuDocket.Core.Context) As %String
{
    Set open = 0
    Set iterator = ..Listed().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If (entry.group = "kinds") && (entry.row.state = "open") Set open = open + 1
    }
    If open = 0 Quit ##class(OcuDocket.Text.Renderer).Render("decisions.left.none")
    If open = 1 Quit ##class(OcuDocket.Text.Renderer).Render("decisions.left.one")
    Quit ##class(OcuDocket.Text.Renderer).Render("decisions.left.many", {"n": (##class(OcuDocket.Text.Formatter).Number(open))})
}

/// The strip: {jobs, warnings}. The jobs are the listed jobs, open, confirmed or failed, as Shape.ItemOf shapes them, in the order
/// of JobOrder. The warnings are the listed open or failed warnings of every head object that holds warnings (Shape.WarningOf), a
/// weather-source one before a recorded-sample one, then by uid.
ClassMethod Strip(context As OcuDocket.Core.Context) As %DynamicObject
{
    Set jobs = []
    Kill ordered
    Set iterator = ..Listed().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If entry.group = "jobs" {
            Set job = ##class(OcuDocket.Flow.Shape).ItemOf(entry.row, context)
            If $IsObject(job) Do jobs.%Push(job)
        } ElseIf entry.group = "warnings" {
            If '$ListFind($ListBuild("open", "failed"), entry.row.state) Continue
            Set rank = $ListFind($ListFromString(..#WarningSources), entry.row.%Get("source"))
            Set ordered($Select(rank = 0: 3, 1: rank), entry.row.uid) = ##class(OcuDocket.Flow.Shape).WarningOf(entry.object, entry.row, context)
        }
    }
    Set warnings = []
    Set place = ""
    For {
        Set place = $Order(ordered(place))
        Quit:place=""
        Set uid = ""
        For {
            Set uid = $Order(ordered(place, uid))
            Quit:uid=""
            Do warnings.%Push(ordered(place, uid))
        }
    }
    Quit {"jobs": (..JobOrder(jobs)), "warnings": (warnings)}
}

/// The jobs (objects with kind and uid) in the order of the strip: the fixed kinds first (FixedJobs), each in its place, then every
/// other kind by uid. The jobs of one kind come by uid.
ClassMethod JobOrder(jobs As %DynamicArray) As %DynamicArray
{
    Set fixed = $ListFromString(..#FixedJobs)
    Kill ordered
    Set iterator = jobs.%GetIterator()
    While iterator.%GetNext(.index, .job) {
        Set rank = $ListFind(fixed, job.kind)
        If rank = 0 Set rank = $ListLength(fixed) + 1
        Set ordered(rank, job.uid) = job
    }
    Set result = []
    Set rank = ""
    For {
        Set rank = $Order(ordered(rank))
        Quit:rank=""
        Set uid = ""
        For {
            Set uid = $Order(ordered(rank, uid))
            Quit:uid=""
            Do result.%Push(ordered(rank, uid))
        }
    }
    Quit result
}

/// The rows behind the main number of the decision (group kinds) or the job (group jobs) with the uid, worked now by the rules core
/// (Shape.RowsOf of ocudocket_io.recompute:rows): total first, a left-out row last, and the as-of date. A decision has rows only
/// while it is open, and a job while it is open or confirmed; any other state, an unknown uid, a uid of the other group and a
/// subject the plug-in no longer returns are not-found. A bridge failure is internal. rows is empty when the status is an error.
ClassMethod Rows(uid As %String, group As %String, context As OcuDocket.Core.Context, Output rows As %DynamicObject) As %Status
{
    Set rows = ""
    Set code = "", text = ""
    Try {
        Set entry = ..Find(uid, group)
        If '$IsObject(entry) {
            Set code = "not-found", text = "The " _ $Select(group = "kinds": "decision", 1: "job") _ " " _ uid _ " is not listed."
        } ElseIf '$ListFind($Select(group = "kinds": $ListBuild("open"), 1: $ListBuild("open", "confirmed")), entry.row.state) {
            Set code = "not-found", text = "The candidate " _ uid _ " has no rows in its state."
        } Else {
            Set args = ##class(OcuDocket.Flow.Recompute).Arguments(context)
            Do args.%Push(entry.row.kind)
            Do args.%Push(entry.row.subject)
            Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:rows", args, .answer)
            If $$$ISERR(sc) {
                Set code = "internal", text = ##class(OcuDocket.Flow.Shape).TextOf(##class(%Exception.StatusException).CreateFromStatus(sc))
            } ElseIf 'answer.found {
                Set code = "not-found", text = "The plug-in " _ entry.row.kind _ " returns no candidate " _ uid _ " now."
            } Else {
                Set rows = ##class(OcuDocket.Flow.Shape).RowsOf(entry.row.kind, answer.rows, context)
            }
        }
    } Catch exception {
        Set rows = ""
        Set code = "internal", text = ##class(OcuDocket.Flow.Shape).TextOf(exception)
    }
    If code = "" Quit $$$OK
    Set rows = ""
    Quit ##class(OcuDocket.Flow.Shape).Failure(code, text)
}

/// The listed records of the head objects, in object and uid order, as {object, group, row}: row is the record as
/// CandidateWriter.Records reads it, and group is kinds or jobs (from the detail of a record of a candidate object) or warnings
/// (an object whose CandidateGroups names warnings). Only records whose kind is one of the recorded features, and whose listedAt is
/// set, are listed. A record whose detail is not JSON is not listed, and a warning of the event log (source OcuDocket.Flow.Lists,
/// method Listed) names its object and uid; the other records are listed as usual. It throws when a record cannot be read.
ClassMethod Listed() As %DynamicArray [ Private ]
{
    Set listed = []
    Set features = ##class(OcuDocket.Rules.Bridge).Features()
    Set heads = ##class(OcuDocket.Ops.AfterInstall).HeadObjects()
    Set iterator = heads.%GetIterator()
    While iterator.%GetNext(.index, .objectName) {
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).Records(objectName, features, .records))
        Set groups = $Parameter(##class(OcuDocket.Flow.CandidateWriter).DeclarationOf(objectName), "CandidateGroups")
        Set warnings = ((" " _ groups _ " ") [ " warnings ")
        Set inner = records.%GetIterator()
        While inner.%GetNext(.place, .row) {
            If row.%Get("listedAt") = "" Continue
            Set group = "warnings", spoiled = 0
            If 'warnings {
                Try {
                    Set group = {}.%FromJSON(row.%Get("detail")).%Get("group")
                } Catch exception {
                    Set spoiled = 1
                }
            }
            If spoiled {
                Try {
                    Do ##class(Ens.Util.Log).LogWarning("OcuDocket.Flow.Lists", "Listed", "A listed record of " _ objectName _ " with the uid " _ row.%Get("uid") _ " is skipped: its detail is not JSON")
                } Catch exception {
                }
                Continue
            }
            Set entry = {"object": (objectName), "row": (row)}
            Do entry.%Set("group", group, "string")
            Do listed.%Push(entry)
        }
    }
    Quit listed
}

/// The listed record with the uid that is of the group (kinds, jobs or warnings), or an empty string. The uid is only compared with
/// the uids of the records read.
ClassMethod Find(uid As %String, group As %String) As %DynamicObject [ Private ]
{
    Set found = ""
    Set iterator = ..Listed().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If (entry.row.uid = uid) && (entry.group = group) Set found = entry
    }
    Quit found
}

/// The rows of one table of the dataset, or of the stored readings, as an array of objects of the instance's column name to its text
/// (a NULL is JSON null), in the instance's order, written as JSON into the stream. The ocudocket_io.tables reader calls it, by the
/// table name, from the Python side of the rows call. Each branch runs one constant statement, the one the SQL reader of
/// ocudocket_io.tables runs for that table (the columns of its mapping, else all of them), in ODBC select mode, with no value
/// bound; a table with no branch is an error that names it. A statement that fails is an error with its SQLCODE.
ClassMethod TableRows(table As %String) As %Stream.TmpCharacter
{
    Set statement = ##class(%SQL.Statement).%New(1)
    If table = "SC_Data.Carrier" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT * FROM SC_Data.Carrier")
    } ElseIf table = "SC_Data.Customer" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, name FROM SC_Data.Customer")
    } ElseIf table = "SC_Data.DemandPlan" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, productId, startDate, timeFrameDays, quantity FROM SC_Data.DemandPlan")
    } ElseIf table = "SC_Data.InventoryThreshold" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT * FROM SC_Data.InventoryThreshold")
    } ElseIf table = "SC_Data.Location" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT * FROM SC_Data.Location")
    } ElseIf table = "SC_Data.ProductInventory" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, productId, quantity, expirationDate FROM SC_Data.ProductInventory")
    } ElseIf table = "SC_Data.Product" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, name, productCategory FROM SC_Data.Product")
    } ElseIf table = "SC_Data.PurchaseOrderLine" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, purchaseOrderId, productId, quantity, value, status, requestedShipDate, requestedDeliveryDate FROM SC_Data.PurchaseOrderLine")
    } ElseIf table = "SC_Data.PurchaseOrder" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, orderStatus, orderPlacedDate, requestedDeliveryDate, supplierId, requestedShipDate FROM SC_Data.PurchaseOrder")
    } ElseIf table = "SC_Data.SalesOrderLine" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, salesOrderId, productId, quantity, value FROM SC_Data.SalesOrderLine")
    } ElseIf table = "SC_Data.SalesOrder" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, orderStatus, requestedShipDate, customerId FROM SC_Data.SalesOrder")
    } ElseIf table = "SC_Data.SalesShipmentLine" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, salesOrderLineId, quantityShipped FROM SC_Data.SalesShipmentLine")
    } ElseIf table = "SC_Data.SalesShipment" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, actualShipDate, actualTimeOfArrival FROM SC_Data.SalesShipment")
    } ElseIf table = "SC_Data.Supplier" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, name FROM SC_Data.Supplier")
    } ElseIf table = "SC_Data.SupplyShipmentLine" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, supplyShipmentId, purchaseOrderLineId, productId, quantityShipped FROM SC_Data.SupplyShipmentLine")
    } ElseIf table = "SC_Data.SupplyShipment" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, supplierId, status, actualShipDate, actualTimeOfArrival, requestedTimeOfArrival, ocuChasedTime FROM SC_Data.SupplyShipment")
    } ElseIf table = "SC_Data.BOM" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, productId, itemId, quantity, isAlternate FROM SC_Data.BOM")
    } ElseIf table = "SC_Data.OcuHumidityReading" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT source, readingHour, humidity, readingType, dataTime FROM SC_Data.OcuHumidityReading")
    } Else {
        $$$ThrowStatus($$$ERROR($$$GeneralError, "The table " _ table _ " is not one that the lists read knows."))
    }
    If result.%SQLCODE < 0 {
        $$$ThrowStatus($$$ERROR($$$GeneralError, "The rows of " _ table _ " cannot be read: SQLCODE " _ result.%SQLCODE))
    }
    Set stream = ##class(%Stream.TmpCharacter).%New()
    Do ..ResultRows(result).%ToJSON(stream)
    Quit stream
}

/// Every row of the result as an object of the result's column name to its text (a NULL is JSON null), in the result's order. A
/// negative SQLCODE once the rows are read is the coded error internal.
ClassMethod ResultRows(result As %SQL.StatementResult) As %DynamicArray
{
    Set rows = []
    Set columns = result.%GetMetadata().columns
    While result.%Next() {
        Set row = {}
        For i = 1:1:columns.Count() {
            Set value = result.%GetData(i)
            Do row.%Set(columns.GetAt(i).colName, value, $Select(value = "": "null", 1: "string"))
        }
        Do rows.%Push(row)
    }
    If result.%SQLCODE < 0 Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Quit rows
}

}
