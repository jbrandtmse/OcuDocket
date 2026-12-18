/// Pins the short today decision (kind short-today, step 3: python/ocudocket/kinds/short_today.py, OcuDocket.Text.ShortToday and
/// OcuDocket.Ops.ShortTodayKpi) across the routes of a stack: the real plug-in over the supplied dataset the stack installed, as of the
/// as-of date the class sets (ListsCase.AsOf, Friday, December 11, 2026), with the steps 0, 1, 2a and 3 on (the declarations run after
/// them, so that the kind's issue KPI exists). One recompute writes the record of the part short today, a reconcile raises its issue and
/// records its issueUid, and the class lists the record (ListNow) and reads the decision and its rows through the router. It asserts
/// the title, the recommended short form, the money at risk, the deadline, the options' missing amounts and the overdue cell against
/// the catalog and expected/<dataset>/<as-of>/short-today.json (read through Rules.Bridge). A second test settles the first record
/// directly (with no Approve to complete its workflow) and closes its issue (CloseWaiting), makes a second part short by writing its
/// lots through the data API (each write read back), and asserts that the recompute writes a new record with its own issue while the
/// first stays settled (DW-420); the lots are put back and read back, whatever the recompute did, and the recompute's own cubes are
/// built again over them, since a write through the data API builds no cube. A third runs with step 3 off and asserts that no record
/// of the kind is written. So that no analysis is left waiting when the class ends, Pass waits until each issue it raises waits on
/// its workflow task (AwaitTask, at most TaskPolls checks 3 seconds apart), and each test keeps the real shipping rule decision quiet
/// (a withdrawn record of it, which the candidate writer does not write over). The class extends StepThreeCase, which holds those
/// helpers and keeps the other step 3 decisions and jobs quiet the same way. The class sets what it asserts on and puts it back
/// when it ends: the steps, the minimum days, the plug-in features, the demo setting and the as-of date; it removes the records of
/// the kind (Clean) and the kind's issue KPI when the product did not hold it before the class ran. STACK ONLY, NEVER A DEVELOPMENT
/// SLOT: it switches steps on, writes records and writes the lots of one part.
Class OcuDocket.Test.Flow.ShortTodayListTest Extends OcuDocket.Test.Flow.StepThreeCase
{

Parameter Kind = "short-today";

/// The owner of the step 3 engine file, which names the part short today.
Parameter EngineOwner = "step-3-engine";

/// The part a second record is made for (DW-420): the part with the fewest lots.
Parameter SecondPart = "PART016";

/// The records of the real decisions that a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 short-today__PART016 order-short-parts__all move-suppliers__all";

/// The real step 2a decision that the same recompute raises, kept quiet by each test.
Parameter OtherKind = "shipping-rule";

Parameter OtherUid = "shipping-rule__all";

/// Notes whether the product holds the kind's issue KPI, then ShippingRuleCase's preparation, then runs the declarations with the
/// steps on, so that the kind's issue KPI exists.
Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketShortTodayKpi
    If ##class(OcuDocket.Core.Config).InstallEnded() '= "" {
        Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.ShortTodayKpi).KpiNameOf())
        If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||OcuDocketShortTodayKpi = 1
    }
    Set sc = ##super()
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Quit sc
}

/// StepThreeCase's preparation of the test, then a withdrawn record of the shipping rule decision (QuietFixture), so that the
/// reconciles of a test raise no issue for it and start no analysis that Clean would leave waiting.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#OtherUid, ..#OtherKind)
    Quit sc
}

/// Removes the kind's issue KPI only when the product did not hold it before the class ran, then ShippingRuleCase's restore.
ClassMethod Restore()
{
    If $Get(^||OcuDocketShortTodayKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.ShortTodayKpi).KpiNameOf())
    Kill ^||OcuDocketShortTodayKpi
    Do ##super()
}

/// ShippingRuleCase's clean, and the issues of the kind's KPI.
ClassMethod Clean()
{
    Do ##super()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.ShortTodayKpi).KpiNameOf())
}

/// The part the step 3 engine file says is short today, as its uid.
ClassMethod FirstPart() As %String
{
    Quit ..Figures(..#EngineOwner).%Get("short-today.parts")
}

/// The uid of the record of the part.
ClassMethod UidOf(part As %String) As %String
{
    Quit ..#Kind _ "__" _ part
}

/// The figure of the kind's file for the part: short-today.<part in lower case>.<name>.
ClassMethod Figure(part As %String, name As %String) As %String
{
    Quit ..Figures(..#Kind).%Get(..#Kind _ "." _ $ZConvert(part, "L") _ "." _ name)
}

/// Records the kind as the one plug-in feature the list may serve.
ClassMethod Features(decision As %Boolean)
{
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures([(..#Kind)])
}

/// Writes the record of the part short today and its issue (Pass), then lists the record, as the reconciler does when the issue's
/// analysis is ready.
ClassMethod Raise() As %Status
{
    Set uid = ..UidOf(..FirstPart())
    Set sc = ..Pass(uid)
    If $$$ISOK(sc) Set sc = ..ListNow(uid)
    Quit sc
}

/// Puts the quantity on every lot of the part through the data API, reading each write back by SQL. The quantities the lots held
/// are noted in saved(lot uid), whatever the writes answer. The status is the first error, or a mismatch of a read back.
ClassMethod SetLots(part As %String, quantity As %Numeric, ByRef saved) As %Status
{
    Kill saved
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, quantity FROM SC_Data.ProductInventory WHERE productId = ?", part)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The lots of " _ part _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set saved(result.%Get("uid")) = result.%Get("quantity")
    }
    Set sc = $$$OK
    Set lot = ""
    For {
        Set lot = $Order(saved(lot))
        Quit:lot=""
        Set sc = ..SetLot(lot, quantity)
        If $$$ISERR(sc) Quit
    }
    If $$$ISOK(sc) && ($Data(saved) = 0) Set sc = $$$ERROR($$$GeneralError, "The part " _ part _ " holds no lot.")
    Quit sc
}

/// Puts the quantity on the lot through the data API and reads it back by SQL.
ClassMethod SetLot(lot As %String, quantity As %Numeric) As %Status
{
    Set changes = {}
    Do changes.%Set("quantity", quantity, "number")
    Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("ProductInventory"), lot, changes)
    If $$$ISERR(sc) Quit sc
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT quantity FROM SC_Data.ProductInventory WHERE uid = ?", lot)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit $$$ERROR($$$GeneralError, "The lot " _ lot _ " cannot be read back.")
    If +result.%GetData(1) '= +quantity Quit $$$ERROR($$$GeneralError, "The lot " _ lot _ " reads " _ result.%GetData(1) _ " after it was set to " _ quantity _ ".")
    Quit $$$OK
}

/// Puts each lot of saved back to the quantity it held, each read back. The status is the first error; every lot is tried.
ClassMethod PutLotsBack(ByRef saved) As %Status
{
    Set sc = $$$OK
    Set lot = ""
    For {
        Set lot = $Order(saved(lot))
        Quit:lot=""
        Set one = ..SetLot(lot, saved(lot))
        If $$$ISERR(one) Set sc = $$$ADDSC(sc, one)
    }
    Quit sc
}

Method TestTheRealRecomputeWritesTheDecisionAndItIsServedWithItsCatalogWords()
{
    If '..Guard() Quit
    Set part = ..FirstPart()
    Set uid = ..UidOf(part)
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Do $$$AssertEquals(..Records(), 1, "one record of the kind: only the part short today")
    Do $$$AssertEquals(..StateOf(uid), "open", "the record is open")
    Do $$$AssertNotEquals(..IssueOf(uid), "", "and holds the product's issue")
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set decision = answer.data
    Do $$$AssertEquals(decision.title, "Candy Canes (12 ct) are short today", "its title is the catalog's title of the part")
    Do $$$AssertEquals(decision.title, ..Text(..#Kind _ "." _ $ZConvert(part, "L") _ ".title"), "the title is the part's own catalog key")
    Do $$$AssertEquals(decision.moneyAtRisk.value, ..Figure(part, "money-at-risk"), "its money at risk is the figure of the kind's file")
    Do $$$AssertEquals(decision.deadline, ..#AsOf, "its deadline is the as-of date")
    Do $$$AssertEquals(decision.options.%Size(), 2, "two options")
    Set revenue = ..OptionOf(decision, "by-revenue")
    Set oldest = ..OptionOf(decision, "oldest-first")
    Do $$$AssertEquals(revenue.%GetTypeOf("amount"), "null", "by-revenue has no amount")
    Do $$$AssertEquals(oldest.%GetTypeOf("amount"), "null", "oldest-first has no amount")
    Do $$$AssertEquals(revenue.labels.%Get(0) _ "|" _ oldest.labels.%Get(0), "recommended|leave-as-is", "by-revenue is recommended and oldest-first is leave-as-is")
    Do $$$AssertTrue(revenue.reason [ ("$" _ $FNumber(..Figure(part, "more-revenue"), ",", 2) _ " more revenue"), "the reason holds the extra revenue: " _ revenue.reason)
    Set list = ..Get("/v1/decisions", .status).data
    Set found = ""
    Set groups = list.groups.%GetIterator()
    While groups.%GetNext(.index, .group) {
        Set rows = group.decisions.%GetIterator()
        While rows.%GetNext(.place, .each) {
            If each.uid = uid Set found = each
        }
    }
    Do $$$AssertTrue($IsObject(found), "the list holds the decision")
    If $IsObject(found) {
        Do $$$AssertEquals(found.recommended, "Pack first the orders that earn the most per unit of Candy Canes (12 ct): " _ $FNumber(..Figure(part, "by-revenue.ship"), ",") _ " lines ship, " _ ..Figure(part, "by-revenue.wait") _ " wait", "the recommended short form, word for word")
        Do $$$AssertEquals(found.title, "Candy Canes (12 ct) are short today", "the list serves the same title")
    }
    Set texts = ##class(OcuDocket.Flow.Shape).RecordTexts(##class(OcuDocket.Test.Flow.ShapeTest).RowOf(uid))
    Do $$$AssertEquals(texts.title, "Candy Canes (12 ct) are short today", "the title written to the product's issue is the same")
    Set rows = ..Get("/v1/decisions/" _ uid _ "/rows", .status).data
    Do $$$AssertEquals(status, "200", "the rows are served")
    Set total = rows.rows.%Get(0)
    Do $$$AssertEquals(total.kind, "total", "the total row is first")
    Do $$$AssertEquals(total.cells.%Get(2).value, ..Figure(part, "on-the-way.units"), "its main cell is the units on the way")
    Do $$$AssertEquals(rows.rows.%Size() - 1, ..Figure(part, "on-the-way.shipments"), "one row for each shipment on the way")
    Set overdue = 0
    Set iterator = rows.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If (index > 0) && (row.cells.%Get(3).text = ..Text(..#Kind _ ".row.overdue")) Set overdue = overdue + 1
    }
    Do $$$AssertEquals(overdue, ..Figure(part, "overdue.shipments"), "each overdue shipment's arrival cell is the catalog's words")
}

/// Closes the issue through Issues.CloseOne, which cleans its workflow task and the process that waits on it. The second test
/// settles its first record directly (CandidateWriter.RecordSettled), without the workflow that an Approve completes before it
/// settles, so the issue still waits on its task, and a close of it by a later reconcile would leave that process waiting
/// (Flow.Approve, step 5). The status is an error when the issue does not wait on its workflow task (Waits), else the close's.
ClassMethod CloseWaiting(issue As %String) As %Status
{
    If '..Waits(issue) Quit $$$ERROR($$$GeneralError, "The issue " _ issue _ " does not wait on its workflow task, so it was not closed.")
    Quit ##class(OcuDocket.Product.Issues).CloseOne(issue)
}

Method TestASecondPartShortTodayGetsItsOwnRecordAndIssueWhileTheFirstStaysSettled()
{
    If '..Guard() Quit
    Set first = ..UidOf(..FirstPart())
    Set part = ..#SecondPart
    Set second = ..UidOf(part)
    Do $$$AssertStatusOK(..Raise(), "the first part's record is written, with its issue")
    Set firstIssue = ..IssueOf(first)
    Do $$$AssertNotEquals(firstIssue, "", "the first record holds an issue")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordSettled(..#Object, first, .written), "the first record is settled")
    Do $$$AssertEquals(written, 1, "and the settle was written")
    Do $$$AssertStatusOK(..CloseWaiting(firstIssue), "the first issue waits on its workflow task and is closed, so that its analysis ends")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(firstIssue), ##class(OcuDocket.Product.Issues).#Closed, "and the product reads it closed")
    Set sc = $$$ERROR($$$GeneralError, "The second part's lots were not set.")
    Set passed = $$$ERROR($$$GeneralError, "The second part was not made short.")
    Set listed = passed
    Try {
        Set sc = ..SetLots(part, 0, .saved)
        If $$$ISOK(sc) Set passed = ..Pass(second)
        Set listed = $Select($$$ISOK(passed): ..ListNow(second), 1: passed)
    } Catch ex {
        Set passed = ex.AsStatus()
        Set listed = passed
    }
    Set back = ..PutLotsBack(.saved)
    Set built = ##class(OcuDocket.Flow.Recompute).BuildOwnCubes()
    Do $$$AssertStatusOK(sc, "the second part's lots are set to 0, each read back")
    Do $$$AssertStatusOK(back, "the second part's lots are put back, each read back")
    Do $$$AssertStatusOK(built, "the recompute's own cubes are built again over the lots put back")
    Do $$$AssertStatusOK(passed, "the recompute writes the second record and its issue is raised")
    Do $$$AssertStatusOK(listed, "the second record is listed")
    Do $$$AssertEquals(..StateOf(second), "open", "the second part has a new open record")
    Do $$$AssertNotEquals(..IssueOf(second), "", "with its own issue")
    Do $$$AssertNotEquals(..IssueOf(second), firstIssue, "which is not the first record's")
    Do $$$AssertEquals(..StateOf(first), "settled", "the first record is still settled")
    Do $$$AssertEquals(..IssueOf(first), firstIssue, "with its issue")
    Set texts = ##class(OcuDocket.Flow.Shape).RecordTexts(##class(OcuDocket.Test.Flow.ShapeTest).RowOf(second))
    Do $$$AssertEquals(texts.title, ..Text(..#Kind _ "." _ $ZConvert(part, "L") _ ".title"), "the second record's title is its part's catalog title")
    Do $$$AssertEquals(..Records(), 2, "two records of the kind")
}

Method TestWithStep3OffNoRecordOfTheKindIsWritten()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = "0 1 2a"
    Do $$$AssertStatusOK(..Recompute(), "the recompute runs")
    Do $$$AssertEquals(..Records(), 0, "no record of the kind is written")
}

}
