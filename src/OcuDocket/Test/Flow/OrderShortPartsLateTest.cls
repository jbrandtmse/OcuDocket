/// Pins the order short parts decision as of Monday, December 21, 2026, across the routes of a stack: no order placed on
/// that day covers a short day through December 31, so the cautious option would order nothing and the kind leaves it out
/// (python/ocudocket/kinds/order_short_parts.py, OcuDocket.Text.OrderShortParts). The first test raises the decision with one
/// recompute and one reconcile and asserts what the router serves: the options full-order and order-nothing only, order-nothing
/// labeled cautious and leave-as-is with its one note, which is the catalog's text rendered with December 31, 2026 and the first
/// short day an order can cover. The second presses the left-out option through the router (POST of the Approve with the amount
/// 0.00) and asserts that the API answers 400 invalid-request before any press record, order, line or log entry is written and that
/// the decision stays open and listed. The third presses order-nothing, whose product number is 3 of the two options 1 and 3, and
/// asserts that the product takes it: the Approve is applied, the record is settled and no longer listed, one log entry is written
/// (the newest: its choice the served name of order nothing and its effect that nothing was changed) and no order or line is
/// created. The first derives the labels from the served values: order nothing is recommended exactly when the full order's amount
/// is at least the money at risk, and the full order is recommended otherwise. Each test keeps the real shipping rule and short
/// today decisions of the as-of date quiet. The
/// class extends OcuDocket.Test.Flow.OrderShortPartsCase, the raise, wait and clean pattern it shares with
/// OcuDocket.Test.Flow.OrderShortPartsListTest, whose tests pin December 11. The class sets what it asserts on and puts it back when it ends: the steps,
/// the minimum days, the plug-in features, the demo setting and the as-of date; it removes the records of the kind, the press
/// records and log entries of the decision written while it ran and the press nodes (Clean), and the kind's issue KPI when the
/// product did not hold it before the class ran. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps on and writes records.
Class OcuDocket.Test.Flow.OrderShortPartsLateTest Extends OcuDocket.Test.Flow.OrderShortPartsCase
{

/// The as-of date the class reads at: no order placed on it covers a short day through the end of December.
Parameter AsOf = "2026-12-21";

/// The last day of the as-of date's month, and the first short day of the supplied dataset that an order placed on the as-of date
/// can cover (the earliest worked-from day of the engine's order-by rule, ocudocket.engine.ordering.order_by_date, which the tier 1
/// test pins to the engine for every day from December 18 to 31).
Parameter Through = "2026-12-31";

Parameter CoverFrom = "2027-01-04";

/// The records of the real decisions that a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 short-today__PART004 short-today__PART016 order-short-parts__all move-suppliers__all chase-overdue-shipments__all";

/// The uids that start with this are the orders and lines the plan of the decision would create.
Parameter CreatedPrefix = "order-short-parts__all__";

/// The short today decisions the recompute raises as of the as-of date (one more than as of December 11).
Parameter ShortUids = "short-today__PART001 short-today__PART004";

/// Notes the newest press record and log entry (Clean removes the decision's newer ones), before the declarations run.
Method Prepared() As %Status
{
    Kill ^||OcuDocketOrderShortPartsLateMarks
    Set ^||OcuDocketOrderShortPartsLateMarks = $ListBuild(..LastId("press"), ..LastId("log"))
    Quit $$$OK
}

/// ShippingRuleCase's preparation of the test, then a withdrawn record of the shipping rule and of each short today decision
/// (QuietFixture), so that the reconciles of a test raise no issue for them and start no analysis that Clean would leave waiting.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#OtherUid, ..#OtherKind)
    For place = 1:1:$Length(..#ShortUids, " ") {
        If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet($Piece(..#ShortUids, " ", place), ..#ShortKind)
    }
    Quit sc
}

/// Forgets the marks, then OrderShortPartsCase's restore.
ClassMethod Restore()
{
    Kill ^||OcuDocketOrderShortPartsLateMarks
    Do ##super()
}

/// The id of the newest press record (which is "press") or log entry (which is "log"), or 0 when there is none.
ClassMethod LastId(which As %String) As %Integer
{
    Set sql = $Select(which = "press": "SELECT MAX(%ID) FROM OcuDocket_Store.Press", 1: "SELECT MAX(%ID) FROM OcuDocket_Store.DecisionLog")
    Set result = ##class(%SQL.Statement).%ExecDirect(, sql)
    If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
    Do result.%Next()
    Quit +result.%GetData(1)
}

/// OrderShortPartsCase's clean (ShippingRuleCase's and the issues of the kind's KPI), any order or line the plan of the decision created, the press nodes, and
/// the press records and log entries of the decision newer than the marks Prepared noted.
ClassMethod Clean()
{
    Do ##super()
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Set marks = $Get(^||OcuDocketOrderShortPartsLateMarks)
    If marks '= "" {
        Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE %ID > ? AND RestsOn %STARTSWITH ?", $List(marks, 1), "{""uid"":""" _ ..#OrderUid _ """")
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE %ID > ? AND Decision = ?", $List(marks, 2), ..#OrderUid)
        While result.%Next() {
            Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
        }
    }
    For object = "PurchaseOrderLine", "PurchaseOrder" {
        Kill uids
        Set sql = $Select(object = "PurchaseOrder": "SELECT uid FROM SC_Data.PurchaseOrder WHERE uid %STARTSWITH ?", 1: "SELECT uid FROM SC_Data.PurchaseOrderLine WHERE uid %STARTSWITH ?")
        Set result = ##class(%SQL.Statement).%ExecDirect(, sql, ..#CreatedPrefix)
        While result.%Next() {
            Set uids($Increment(uids)) = result.%GetData(1)
        }
        For index = 1:1:+$Get(uids) {
            Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(object), uids(index))
        }
    }
}

/// The answer of the POST of the body to the Approve of the uid, as an object, and its HTTP status code in status.
ClassMethod Post(uid As %String, body As %String, Output status As %String) As %DynamicObject
{
    Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/decisions/" _ uid _ "/approve", "POST", .httpStatus, .contentType, body, "")
    Set status = $Extract(httpStatus, 1, 3)
    Quit {}.%FromJSON(text)
}

/// The labels of the served option, joined by a bar, in the order the item serves them.
ClassMethod LabelsOf(option As %DynamicObject) As %String
{
    Set text = ""
    Set iterator = option.labels.%GetIterator()
    While iterator.%GetNext(.index, .label) {
        Set text = text _ $Select(text = "": "", 1: "|") _ label
    }
    Quit text
}

/// The number of rows the SQL statement counts, with one parameter. A statement that fails throws its SQL error.
ClassMethod CountOf(sql As %String, value As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, sql, value)
    If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
    Do result.%Next()
    Quit +result.%GetData(1)
}

/// The number of press records of the product (all of them, so that a record of any decision is seen). A failed read throws its
/// SQL error.
ClassMethod Presses() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Press")
    If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
    Do result.%Next()
    Quit +result.%GetData(1)
}

/// The number of press records that rest on the decision with the uid.
ClassMethod PressesOf(uid As %String) As %Integer
{
    Quit ..CountOf("SELECT COUNT(*) FROM OcuDocket_Store.Press WHERE RestsOn %STARTSWITH ?", "{""uid"":""" _ uid _ """")
}

/// The number of log entries of the decision with the uid.
ClassMethod EntriesOf(uid As %String) As %Integer
{
    Quit ..CountOf("SELECT COUNT(*) FROM OcuDocket_Store.DecisionLog WHERE Decision = ?", uid)
}

/// The number of rows of the object (PurchaseOrder or PurchaseOrderLine) whose uid starts with the plan's created prefix.
ClassMethod CreatedCount(object As %String) As %Integer
{
    Set sql = $Select(object = "PurchaseOrder": "SELECT COUNT(*) FROM SC_Data.PurchaseOrder WHERE uid %STARTSWITH ?", 1: "SELECT COUNT(*) FROM SC_Data.PurchaseOrderLine WHERE uid %STARTSWITH ?")
    Quit ..CountOf(sql, ..#CreatedPrefix)
}

Method TestTheDecisionOffersTheFullOrderAndOrderNothingWithTheNoteAndNoCautiousOption()
{
    If '..Guard() Quit
    Set uid = ..#OrderUid
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set decision = answer.data
    Do $$$AssertEquals(decision.options.%Size(), 2, "two options")
    Do $$$AssertEquals(decision.options.%Get(0).id _ "|" _ decision.options.%Get(1).id, "full-order|order-nothing", "the full order and order nothing, in that order")
    Do $$$AssertEquals($IsObject(..OptionOf(decision, "cautious")), 0, "the cautious option is not offered")
    Set full = ..OptionOf(decision, "full-order")
    Set nothing = ..OptionOf(decision, "order-nothing")
    Set orderNothing = (+full.amount.value >= +decision.moneyAtRisk.value)
    Do $$$AssertEquals(..LabelsOf(nothing), $Select(orderNothing: "recommended|cautious|leave-as-is", 1: "cautious|leave-as-is"), "order nothing is labeled cautious and leave-as-is, and recommended when the full order costs the money at risk or more (the full order's amount " _ full.amount.value _ ", the money at risk " _ decision.moneyAtRisk.value _ ")")
    Do $$$AssertEquals(..LabelsOf(full), $Select(orderNothing: "", 1: "recommended"), "the full order is the recommended option otherwise")
    Do $$$AssertEquals(nothing.%GetTypeOf("amount"), "null", "order nothing has no amount")
    Set through = ##class(OcuDocket.Text.Formatter).Date(..#Through), coverFrom = ##class(OcuDocket.Text.Formatter).Date(..#CoverFrom)
    Set wanted = ##class(OcuDocket.Text.Renderer).Render("order-short-parts.note.no-cautious", {"through": (through), "coverFrom": (coverFrom)})
    Do $$$AssertEquals(nothing.notes.%Size(), 1, "order nothing carries one note")
    Do $$$AssertEquals(nothing.notes.%Get(0), wanted, "the note is the catalog's text with the month end and the first short day an order can cover")
    Do $$$AssertEquals(wanted, "An order placed today covers no short day through Thursday, December 31, 2026; the first short day it can cover is Monday, January 4, 2027.", "word for word")
    Do $$$AssertEquals(full.notes.%Size(), 0, "the full order carries no note")
    Set found = 0
    Set iterator = decision.facts.%GetIterator()
    While iterator.%GetNext(.index, .fact) {
        If fact.sentence [ ("for the short day of " _ coverFrom) Set found = 1
    }
    Do $$$AssertTrue(found, "a part fact names the same first short day as the one its order is worked from")
}

Method TestPressingTheLeftOutCautiousOptionIsRefusedBeforeAnythingIsWritten()
{
    If '..Guard() Quit
    Set uid = ..#OrderUid
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Do $$$AssertEquals(..StateOf(uid), "open", "the record is open")
    Do $$$AssertTrue(..Listed(uid), "and listed")
    Set presses = ..Presses(), pressesOf = ..PressesOf(uid), orders = ..CreatedCount("PurchaseOrder"), lines = ..CreatedCount("PurchaseOrderLine"), entries = ..EntriesOf(uid)
    Set answer = ..Post(uid, {"optionId": "cautious", "amountShown": "0.00"}.%ToJSON(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "400|invalid-request", "the API answers 400 invalid-request")
    Do $$$AssertEquals(..Presses(), presses, "no press record was written")
    Do $$$AssertEquals(..PressesOf(uid), pressesOf, "none rests on the decision")
    Do $$$AssertEquals(..CreatedCount("PurchaseOrder") _ "|" _ ..CreatedCount("PurchaseOrderLine"), orders _ "|" _ lines, "no order or line was created")
    Do $$$AssertEquals(..CreatedCount("PurchaseOrder") _ "|" _ ..CreatedCount("PurchaseOrderLine"), "0|0", "none holds the created prefix of the decision")
    Do $$$AssertEquals(..EntriesOf(uid), entries, "no log entry was written")
    Do $$$AssertEquals(..StateOf(uid), "open", "the record is still open")
    Do $$$AssertTrue(..Listed(uid), "and still listed")
}

Method TestTheProductTakesOrderNothingNumberedThreeOfTheTwoOptionsAndSettlesTheDecision()
{
    If '..Guard() Quit
    Set uid = ..#OrderUid
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Set nothing = ..OptionOf(..Get("/v1/decisions/" _ uid, .status).data, "order-nothing")
    Do $$$AssertEquals($Select($IsObject(nothing): nothing.productNumber, 1: ""), 3, "order nothing keeps its product number 3 beside the full order's 1")
    Set orders = ..CreatedCount("PurchaseOrder"), lines = ..CreatedCount("PurchaseOrderLine"), entries = ..EntriesOf(uid)
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set answer = ..Post(uid, {"optionId": "order-nothing", "amountShown": null}.%ToJSON(), .status)
    Set outcome = $Select($IsObject(answer.data): answer.data.outcome, 1: answer.code)
    Do $$$AssertEquals(status _ "|" _ outcome, "200|applied", "the product takes option 3 and the Approve is applied")
    Do $$$AssertEquals(..StateOf(uid), "settled", "the record is settled")
    Do $$$AssertNotTrue(..Listed(uid), "and no longer listed")
    Do $$$AssertEquals(..EntriesOf(uid), entries + 1, "one log entry was written")
    Set entry = ##class(OcuDocket.Test.Flow.DecisionPlanCase).Newest()
    If $$$AssertTrue($IsObject(entry), "the log holds an entry") {
        Do $$$AssertEquals(entry.decision _ "|" _ entry.result, uid _ "|done", "the newest entry is a done entry of the decision")
        Do $$$AssertEquals(entry.choice _ "|" _ entry.effect, $Select($IsObject(nothing): nothing.name, 1: "") _ "|" _ ..Text("log.effect.nothing-changed"), "its choice is the served name of order nothing and its effect says nothing was changed")
        Do $$$AssertEquals(entry.figures.%Size(), 0, "with no figures")
    }
    Do $$$AssertEquals(..CreatedCount("PurchaseOrder") _ "|" _ ..CreatedCount("PurchaseOrderLine"), orders _ "|" _ lines, "no order or line was created")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark), "the reconcile the Approve queued is settled")
}

}
