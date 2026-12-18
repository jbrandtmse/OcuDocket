/// Pins the order short parts decision (kind order-short-parts, step 3: python/ocudocket/kinds/order_short_parts.py,
/// OcuDocket.Text.OrderShortParts and OcuDocket.Ops.OrderShortPartsKpi) across the routes of a stack: the real plug-in over the
/// supplied dataset the stack installed, as of the as-of date the class sets (ListsCase.AsOf, Friday, December 11, 2026), with the
/// steps 0, 1, 2a and 3 on (the declarations run after them, so that the kind's issue KPI exists). One recompute writes the record of
/// the one candidate, order-short-parts__all, a reconcile raises its issue and records its issueUid, and the class lists the record
/// (ListNow) and reads the decision and its rows through the router. It asserts the title, the recommended short form, the money at
/// risk, the deadline, the amounts of the options, the facts (the parts, the too-soon day, the forecast note and the supplier with
/// its on-time share), the week table and the total of the rows against the catalog and expected/<dataset>/<as-of>/ (the kind's
/// order-short-parts.json and the step 1, 2a and 3 engine files, read through Rules.Bridge). A second test runs with step 3 off and asserts that
/// no record of the kind is written. So that no analysis is left waiting when the class ends, Pass waits until the issue it raises
/// waits on its workflow task (AwaitTask, at most TaskPolls checks 3 seconds apart), and each test keeps the real shipping rule and
/// the other step 3 decisions and jobs quiet (a withdrawn record of each, which the candidate writer does not write over; the
/// others are StepThreeCase's). The class sets what it
/// asserts on and puts it back when it ends: the steps, the minimum days, the plug-in features, the demo setting and the as-of date;
/// it removes the records of the kind (Clean) and the kind's issue KPI when the product did not hold it before the class ran. STACK
/// ONLY, NEVER A DEVELOPMENT SLOT: it switches steps on and writes records.
Class OcuDocket.Test.Flow.OrderShortPartsListTest Extends OcuDocket.Test.Flow.OrderShortPartsCase
{

/// The records of the real decisions that a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 short-today__PART016 order-short-parts__all move-suppliers__all";

/// StepThreeCase's preparation of the test, then a withdrawn record of the shipping rule decision
/// (QuietFixture), so that the reconciles of a test raise no issue for them and start no analysis that Clean would leave waiting.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#OtherUid, ..#OtherKind)
    Quit sc
}

/// The figure of the kind's file: order-short-parts.<name>.
ClassMethod Figure(name As %String) As %String
{
    Quit ..Figures(..#Kind).%Get(..#Kind _ "." _ name)
}

/// The product's name of the part whose catalog key code (such as part004) is given, read from SC_Data.Product by constant SQL;
/// a part the table lacks fails an assertion and answers an empty string.
Method ProductName(code As %String) As %String
{
    Set product = ##class(%SQL.Statement).%ExecDirect(, "SELECT name FROM SC_Data.Product WHERE uid = ?", $ZConvert(code, "U"))
    Set found = product.%Next()
    Do $$$AssertTrue(found, "the product row of " _ code _ " is read")
    Quit $Select(found: product.%GetData(1), 1: "")
}

Method TestTheRealRecomputeWritesTheDecisionAndItIsServedWithItsCatalogWordsAndWeekTable()
{
    If '..Guard() Quit
    Set uid = ..#OrderUid
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Do $$$AssertEquals(..Records(), 1, "one record of the kind")
    Do $$$AssertEquals(..StateOf(uid), "open", "the record is open")
    Do $$$AssertNotEquals(..IssueOf(uid), "", "and holds the product's issue")
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set decision = answer.data
    Do $$$AssertEquals(decision.title, "Order the parts that will run short", "its title is the catalog's")
    Do $$$AssertEquals(decision.moneyAtRisk.value, ..Figure("money-at-risk"), "its money at risk is the figure of the kind's file")
    Do $$$AssertEquals(decision.deadline, ..Figure("deadline"), "its deadline is the figure of the kind's file")
    Do $$$AssertEquals(decision.options.%Size(), 3, "three options")
    Set full = ..OptionOf(decision, "full-order")
    Set cautious = ..OptionOf(decision, "cautious")
    Set nothing = ..OptionOf(decision, "order-nothing")
    Do $$$AssertEquals(full.amount.value, ..Figure("full.cost"), "the full order's amount is the expected full cost")
    Do $$$AssertEquals(cautious.amount.value, ..Figure("cautious.cost"), "the cautious order's amount is the expected cautious cost")
    Do $$$AssertEquals(nothing.%GetTypeOf("amount"), "null", "order nothing has no amount")
    Do $$$AssertEquals(full.labels.%Get(0) _ "|" _ cautious.labels.%Get(0) _ "|" _ nothing.labels.%Get(0), "recommended|cautious|leave-as-is", "the full order is recommended")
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
        Do $$$AssertEquals(found.recommended, "Order the full shortfall: $" _ $FNumber(..Figure("full.cost"), ",", 2), "the recommended short form, word for word")
        Do $$$AssertEquals(found.title, "Order the parts that will run short", "the list serves the same title")
    }
    Set texts = ##class(OcuDocket.Flow.Shape).RecordTexts(##class(OcuDocket.Test.Flow.ShapeTest).RowOf(uid))
    Do $$$AssertEquals(texts.title, "Order the parts that will run short", "the title written to the product's issue is the same")
    Set facts = decision.facts
    Do $$$AssertEquals(facts.%Size(), 5, "five facts: the two parts, the too-soon day, the need and the supplier")
    Set first = ..ProductName("part004"), second = ..ProductName("part008")
    Do $$$AssertTrue((first '= "") && (facts.%Get(0).sentence [ first), "the first part fact names the product's name of the first short part")
    Do $$$AssertTrue((second '= "") && (facts.%Get(1).sentence [ ($FNumber(..Figures("step-2a-engine").%Get("supply.part008.short"), ",") _ " " _ second _ " short")), "the second names the product's name of the second short part and its shortfall of the step 2a engine file")
    Do $$$AssertEquals(facts.%Get(2).notes.%Size(), 1, "the too-soon fact has its note")
    Set plan = ..Figures("step-2a-engine")
    Do $$$AssertTrue(facts.%Get(3).notes.%Get(0) [ ($FNumber(plan.%Get("need.forecast.baskets"), ",") _ " baskets forecast against " _ $FNumber(plan.%Get("need.open-orders.baskets"), ",")), "the forecast note states the forecast against the open orders")
    Set supplier = facts.%Get(4), chosen = $ZConvert(..Figures("step-3-engine").%Get("supplier-choice.supplier"), "L")
    Do $$$AssertTrue(supplier.sentence [ "Ribbon & Box Packaging", "the supplier fact names the supplier")
    Do $$$AssertEquals(supplier.counts.share.value, ..Figures("step-1-engine").%Get("on-time." _ chosen _ ".share"), "its share is the engine file's on-time share")
    Do $$$AssertEquals(supplier.notes.%Size(), 1, "and it has the same-price note")
    Set weeks = decision.weeks
    Do $$$AssertEquals(weeks.label, "See supply against need by week", "the week table's label")
    Do $$$AssertEquals(weeks.columns.%Size(), 6, "six columns: three for each short part")
    Do $$$AssertEquals(weeks.weeks.%Size(), 8, "eight weeks through the horizon")
    Do $$$AssertEquals(weeks.weeks.%Get(0).week, ..#AsOf, "the first week starts on the as-of date")
    Do $$$AssertEquals(weeks.columns.%Get(0), first _ " needed", "a column is the part's own words: the product's name of the first short part and the heading")
    Set rows = ..Get("/v1/decisions/" _ uid _ "/rows", .status).data
    Do $$$AssertEquals(status, "200", "the rows are served")
    Set total = rows.rows.%Get(0)
    Do $$$AssertEquals(total.kind, "total", "the total row is first")
    Do $$$AssertEquals(total.cells.%Get(2).text, decision.moneyAtRisk.text, "its main cell, the rows' total, is the money at risk")
    Set sum = 0
    Set iterator = rows.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If index > 0 Set sum = sum + row.cells.%Get(2).value
    }
    Do $$$AssertEquals(sum, +decision.moneyAtRisk.value, "and the rows add up to it")
}

Method TestWithStep3OffNoRecordOfTheKindIsWritten()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = "0 1 2a"
    Do $$$AssertStatusOK(..Recompute(), "the recompute runs")
    Do $$$AssertEquals(..Records(), 0, "no record of the kind is written")
}

}
