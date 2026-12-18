/// Pins task check 1 (OcuDocket.Ops.OnTimeKpi, served by OcuDocket.Api.Kpi.TaskChecks and marked by OcuDocket.Api.Marks): the
/// Kpi area's answer holds task 1, compared, with one row for each supplier in uid order, whose now and README texts and values
/// are built from the suppliers (Test.BI.OnTimeTest.Suppliers), the engine owner's file of the default dataset and as-of date
/// (DefaultEngine) and the catalog's counts text, each marked
/// matches; CheckRows over a values object that the test builds gives one row for each supplier, no row for the KPI as a whole
/// and the keys on-time.<uid in lower case>; a row whose on-time count is one more than the README's differs, and changed once an
/// action has been applied; ExpectedOf answers an empty string for a figure the README lacks; a member missing from the count
/// read counts 0; an unknown key shows the key as its name and has no expected value; a member with an empty key has no key and
/// no expected value; two members with one name keep their own keys; and on other data (the as-of date of the Monday file)
/// nothing is compared and no row has an expected value or a mark.
/// The cube comes only from the production path: the setup sends one Recompute through the gate to the change item, and no test
/// builds a cube. It runs only on an installed instance of a throwaway stack (never on a development slot) and stops with a
/// failed assertion when no install has ended. It sets the step list "0 1" and runs the declarations, and puts the step list and
/// the action record back as it found them.
Class OcuDocket.Test.Api.OnTimeCheckTest Extends %UnitTest.TestCase
{

Parameter Declaration = "OcuDocket.Ops.OnTimeKpi";

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketOnTimeCheckSteps, ^||OcuDocketOnTimeCheckApplied, ^||OcuDocketOnTimeCheckSaved
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") {
        Quit $$$ERROR($$$GeneralError, "no install has ended on this instance")
    }
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketOnTimeCheckSteps = ^OcuDocket.Config("steps")
    If $Data(^OcuDocket.State("actionApplied")) Set ^||OcuDocketOnTimeCheckApplied = ^OcuDocket.State("actionApplied")
    Set ^||OcuDocketOnTimeCheckSaved = 1
    Set ^OcuDocket.Config("steps") = "0 1"
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Do $$$AssertStatusOK(sc, "the loaded declarations are applied")
    If $$$ISERR(sc) Quit sc
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).ListRecorded()
    Do $$$AssertStatusOK(sc, "the recorded storm warning is listed, as after a step 1 install")
    If $$$ISERR(sc) Quit sc
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers the recompute")
    Do $$$AssertEquals($IsObject($Get(outcome)) && (outcome.Outcome = "applied"), 1, "the recompute ends applied")
    Quit $$$OK
}

/// Puts the step list and the action record back as found. It does nothing when the class did not start.
Method OnAfterAllTests() As %Status
{
    If '$Get(^||OcuDocketOnTimeCheckSaved) Quit $$$OK
    If $Data(^||OcuDocketOnTimeCheckSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketOnTimeCheckSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    If $Data(^||OcuDocketOnTimeCheckApplied) {
        Set ^OcuDocket.State("actionApplied") = ^||OcuDocketOnTimeCheckApplied
    } Else {
        Kill ^OcuDocket.State("actionApplied")
    }
    Kill ^||OcuDocketOnTimeCheckSteps, ^||OcuDocketOnTimeCheckApplied, ^||OcuDocketOnTimeCheckSaved
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Kill ^OcuDocket.State("actionApplied")
    Quit $$$OK
}

/// The context of the install with the supplied dataset and the default as-of date, which the comparison needs.
ClassMethod DefaultContext() As OcuDocket.Core.Context
{
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    Set context.Settings = {}
    Set context.Dataset = ##class(OcuDocket.Core.Config).#DefaultDataset
    Set context.AsOf = ##class(OcuDocket.Core.Config).#DefaultAsOf
    Quit context
}

/// The figures of the engine owner's file of the default dataset and as-of date.
ClassMethod DefaultEngine() As %DynamicObject
{
    Set found = ##class(OcuDocket.Api.Marks).Expected(["step-1-engine"], ..DefaultContext())
    Quit found.%Get("step-1-engine")
}

/// The raw values of the two KPIs, as the KPI reader gives them (each member named by the supplier's uid), built from the engine's
/// figures and the suppliers: no cube is read.
/// The on-time count of the supplier at index bump (from 0) is one more than the file's; -1 changes none.
ClassMethod ValuesOf(engine As %DynamicObject, suppliers As %DynamicArray, bump As %Integer = -1) As %DynamicObject
{
    Set onTime = [], delivered = []
    For i = 0:1:suppliers.%Size() - 1 {
        Set supplier = suppliers.%Get(i), key = "on-time." _ $ZConvert(supplier.uid, "L")
        Do onTime.%Push({"label":(supplier.uid), "value":((engine.%Get(key _ ".on-time") + $Select(i = bump: 1, 1: 0)) _ "")})
        Do delivered.%Push({"label":(supplier.uid), "value":((engine.%Get(key _ ".delivered") + 0) _ "")})
    }
    Quit {"OcuOnTime|supplier":(onTime), "OcuOnTimeDelivered|supplier":(delivered)}
}

/// The rows of task 1 for the values, each with the README's answer that ExpectedOf builds from the figures.
ClassMethod RowsOf(values As %DynamicObject, figures As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicArray
{
    Set rows = $ClassMethod(..#Declaration, "CheckRows", values, context)
    Set iterator = rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set expected = $ClassMethod(..#Declaration, "ExpectedOf", figures, row.expectedKey)
        If $IsObject(expected) Do row.%Set("expected", expected)
    }
    Quit rows
}

/// The text of a supplier's row built from the engine's figures and the catalog's counts text.
ClassMethod TextOf(engine As %DynamicObject, key As %String) As %String
{
    Set counts = ##class(OcuDocket.Text.Renderer).Render("kpis.tile.counts", {"count":(##class(OcuDocket.Text.Formatter).Number(engine.%Get(key _ ".on-time"))), "total":(##class(OcuDocket.Text.Formatter).Number(engine.%Get(key _ ".delivered")))})
    Quit engine.%Get(key _ ".share") _ "% " _ counts
}

/// The value of a supplier's row built from the engine's figures.
ClassMethod ValueOf(engine As %DynamicObject, key As %String) As %String
{
    Quit engine.%Get(key _ ".on-time") _ "|" _ engine.%Get(key _ ".delivered") _ "|" _ engine.%Get(key _ ".share")
}

/// The marks of the rows of a check, comma separated.
ClassMethod Marks(check As %DynamicObject) As %String
{
    Quit ##class(OcuDocket.Test.Api.KpiAreaTest).Marks(check)
}

Method TestTheKpiAreaServesTaskOneComparedWithOneRowForEachSupplier()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers()
    Do $$$AssertTrue(engine.%Size() > 0, "the engine owner's file is read")
    Do $$$AssertEquals(suppliers.%Size(), 6, "the six suppliers")
    Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "TaskChecks")
    Set check = ##class(OcuDocket.Test.Api.KpiAreaTest).TaskOf({}.%FromJSON(body).data, 1)
    If '$$$AssertTrue($IsObject(check), "the task checks hold task 1") Quit
    Do $$$AssertEquals(check.compared, 1, "the supplied default is compared")
    Do $$$AssertEquals(check.rows.%Size(), suppliers.%Size(), "one row for each supplier")
    For i = 0:1:suppliers.%Size() - 1 {
        Set supplier = suppliers.%Get(i), row = check.rows.%Get(i), key = "on-time." _ $ZConvert(supplier.uid, "L")
        Do $$$AssertEquals(row.checked, supplier.name, "row " _ i _ " is " _ supplier.name _ ", in uid order")
        Do $$$AssertEquals(row.now.text, ..TextOf(engine, key), supplier.name _ "'s text now is the engine's")
        Do $$$AssertEquals(row.expected.text, ..TextOf(engine, key), supplier.name _ "'s README text is the engine's")
        Do $$$AssertEquals(row.now.value, ..ValueOf(engine, key), supplier.name _ "'s value now holds the engine's three figures")
        Do $$$AssertEquals(row.expected.value, ..ValueOf(engine, key), supplier.name _ "'s README value holds the engine's three figures")
        Do $$$AssertEquals(row.mark, "matches", supplier.name _ " matches")
    }
}

Method TestCheckRowsGivesOneRowForEachSupplierAndNoRowForTheKpi()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers()
    Set rows = $ClassMethod(..#Declaration, "CheckRows", ..ValuesOf(engine, suppliers), ..DefaultContext())
    Do $$$AssertEquals(rows.%Size(), suppliers.%Size(), "one row for each supplier and none for the KPI")
    For i = 0:1:suppliers.%Size() - 1 {
        Set supplier = suppliers.%Get(i), row = rows.%Get(i)
        Do $$$AssertEquals(row.checked, supplier.name, "row " _ i _ " is " _ supplier.name)
        Do $$$AssertEquals(row.expectedKey, "on-time." _ $ZConvert(supplier.uid, "L"), supplier.name _ "'s key is on-time.<uid in lower case>")
        Do $$$AssertEquals($Extract(row.expectedKey, 1, 12), "on-time.sup-", supplier.name _ "'s key is a supplier's key of the engine file")
        Do $$$AssertEquals(row.now.text, ..TextOf(engine, row.expectedKey), supplier.name _ "'s now is the engine's text")
        Do $$$AssertEquals(row.now.value, ..ValueOf(engine, row.expectedKey), supplier.name _ "'s now holds the engine's three figures")
    }
}

Method TestARowWhoseCountDiffersIsMarkedDiffersAndChangedAfterAnAction()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers(), context = ..DefaultContext()
    Set rows = ..RowsOf(..ValuesOf(engine, suppliers, 1), engine, context)
    Set check = ##class(OcuDocket.Api.Marks).Check(1, rows, context)
    Do $$$AssertEquals(check.compared, 1, "the check compares")
    Do $$$AssertEquals(..Marks(check), "matches,differs,matches,matches,matches,matches", "the row with one more on-time count differs and the other five match")
    Set ^OcuDocket.State("actionApplied") = 1
    Set check = ##class(OcuDocket.Api.Marks).Check(1, rows, context)
    Do $$$AssertEquals(..Marks(check), "matches,changed,matches,matches,matches,matches", "once an action has been applied that row is changed")
}

Method TestARowWhoseShareDiffersAlsoDiffers()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers(), context = ..DefaultContext()
    Set values = ..ValuesOf(engine, suppliers)
    Set delivered = values.%Get("OcuOnTimeDelivered|supplier").%Get(2)
    Do delivered.%Set("value", (delivered.value + 1) _ "")
    Set check = ##class(OcuDocket.Api.Marks).Check(1, ..RowsOf(values, engine, context), context)
    Do $$$AssertEquals(..Marks(check), "matches,matches,differs,matches,matches,matches", "a changed delivered count differs")
}

Method TestExpectedOfNeedsAllThreeFiguresAndAKey()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers()
    Set key = "on-time." _ $ZConvert(suppliers.%Get(0).uid, "L")
    Do $$$AssertTrue($IsObject($ClassMethod(..#Declaration, "ExpectedOf", engine, key)), "with all three figures the answer is a figure")
    For part = "share", "on-time", "delivered" {
        Set figures = {}.%FromJSON(engine.%ToJSON())
        Do figures.%Remove(key _ "." _ part)
        Do $$$AssertEquals($ClassMethod(..#Declaration, "ExpectedOf", figures, key), "", "without the " _ part _ " figure the answer is empty")
    }
    Set rows = ..RowsOf(..ValuesOf(engine, suppliers), figures, ..DefaultContext())
    Do $$$AssertEquals(rows.%Get(0).%IsDefined("expected"), 0, "a row whose README lacks a figure has no expected value")
    Set check = ##class(OcuDocket.Api.Marks).Check(1, rows, ..DefaultContext())
    Do $$$AssertEquals(check.rows.%Get(0).mark, "differs", "and it differs")
    Do $$$AssertEquals(##class(OcuDocket.Test.Api.KpiAreaTest).Marks(check), "differs,matches,matches,matches,matches,matches", "the other rows match")
    Do $$$AssertEquals($ClassMethod(..#Declaration, "ExpectedOf", engine, ""), "", "an empty key has no answer")
    Do $$$AssertEquals($ClassMethod(..#Declaration, "ExpectedOf", "", key), "", "no figures have no answer")
}

Method TestAMemberMissingFromTheCountReadCountsZero()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers(), context = ..DefaultContext()
    Set values = ..ValuesOf(engine, suppliers)
    Do values.%Get("OcuOnTime|supplier").%Remove(1)
    Set rows = $ClassMethod(..#Declaration, "CheckRows", values, context)
    Do $$$AssertEquals(rows.%Size(), suppliers.%Size(), "the total's members give the rows, so the row of the missing member stays")
    Set key = "on-time." _ $ZConvert(suppliers.%Get(1).uid, "L")
    Do $$$AssertEquals(rows.%Get(1).expectedKey, key, "it keeps its key")
    Do $$$AssertEquals(rows.%Get(1).now.value, "0|" _ (engine.%Get(key _ ".delivered") + 0) _ "|" _ ##class(OcuDocket.Text.Formatter).ShareFigure(0, engine.%Get(key _ ".delivered") + 0).value, "its count is 0 of the delivered shipments")
    Do $$$AssertEquals(rows.%Get(0).now.value, ..ValueOf(engine, "on-time." _ $ZConvert(suppliers.%Get(0).uid, "L")), "the others are unchanged")
}

Method TestAnUnknownKeyShowsTheKeyAsItsNameAndHasNoExpectedValue()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers(), context = ..DefaultContext()
    Set values = ..ValuesOf(engine, suppliers)
    Do values.%Get("OcuOnTime|supplier").%Get(0).%Set("label", "ZZ-NO-SUCH")
    Do values.%Get("OcuOnTimeDelivered|supplier").%Get(0).%Set("label", "ZZ-NO-SUCH")
    Set rows = ..RowsOf(values, engine, context)
    Do $$$AssertEquals(rows.%Get(0).checked, "ZZ-NO-SUCH", "the row shows the key as its name")
    Do $$$AssertEquals(rows.%Get(0).expectedKey, "on-time.zz-no-such", "its key is the key in lower case")
    Do $$$AssertEquals(rows.%Get(0).%IsDefined("expected"), 0, "the owner's file has no expected value for it")
    Do $$$AssertEquals(rows.%Get(1).expectedKey, "on-time." _ $ZConvert(suppliers.%Get(1).uid, "L"), "the others keep theirs")
}

Method TestAMemberWithAnEmptyKeyHasNoKeyAndNoExpectedValue()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers(), context = ..DefaultContext()
    Set values = ..ValuesOf(engine, suppliers)
    Do values.%Get("OcuOnTime|supplier").%Get(0).%Set("label", "")
    Do values.%Get("OcuOnTimeDelivered|supplier").%Get(0).%Set("label", "")
    Set rows = ..RowsOf(values, engine, context)
    Do $$$AssertEquals(rows.%Get(0).expectedKey, "", "the row of an empty key has no key")
    Do $$$AssertEquals(rows.%Get(0).%IsDefined("expected"), 0, "and no expected value")
    Do $$$AssertEquals(rows.%Get(1).expectedKey, "on-time." _ $ZConvert(suppliers.%Get(1).uid, "L"), "the others keep theirs")
}

Method TestTwoMembersWithOneNameKeepTheirOwnKeys()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers(), context = ..DefaultContext()
    Set uid = "zz-ontime-same", made = 0
    Try {
        Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf("Supplier"), uid)
        Set sc = ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf("Supplier"), {"uid":(uid), "name":(suppliers.%Get(1).name)}, .reply)
        Set made = $$$ISOK(sc)
        Do $$$AssertStatusOK(sc, "a second supplier with the name of " _ suppliers.%Get(1).uid _ " is made")
        Set values = ..ValuesOf(engine, suppliers)
        Do values.%Get("OcuOnTime|supplier").%Push({"label":(uid), "value":"1"})
        Do values.%Get("OcuOnTimeDelivered|supplier").%Push({"label":(uid), "value":"2"})
        Set rows = $ClassMethod(..#Declaration, "CheckRows", values, context)
        Do $$$AssertEquals(rows.%Size(), suppliers.%Size() + 1, "each member has its own row")
        Do $$$AssertEquals(rows.%Get(1).checked, rows.%Get(suppliers.%Size()).checked, "two rows show one name")
        Do $$$AssertEquals(rows.%Get(1).expectedKey, "on-time." _ $ZConvert(suppliers.%Get(1).uid, "L"), "the first keeps the uid's key")
        Do $$$AssertEquals(rows.%Get(suppliers.%Size()).expectedKey, "on-time." _ uid, "the second has its own key")
        Do $$$AssertEquals(rows.%Get(1).now.value, ..ValueOf(engine, rows.%Get(1).expectedKey), "the first keeps its own counts")
        Do $$$AssertEquals(rows.%Get(suppliers.%Size()).now.value, "1|2|" _ ##class(OcuDocket.Text.Formatter).ShareFigure(1, 2).value, "the second has its own counts")
    } Catch exception {
        Do $$$AssertFailure("the two-names case ended in an error: " _ exception.DisplayString())
    }
    If made Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf("Supplier"), uid)
}

Method TestOnOtherDataNothingIsComparedAndNothingIsMarked()
{
    Set engine = ..DefaultEngine(), suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers()
    Set context = ..DefaultContext()
    Set rows = ..RowsOf(..ValuesOf(engine, suppliers), engine, context)
    Set context.AsOf = "2026-12-14"
    Set check = ##class(OcuDocket.Api.Marks).Check(1, rows, context)
    Do $$$AssertEquals(check.compared, 0, "another as-of date is not compared")
    Do $$$AssertEquals(check.%Get("notCompared"), ##class(OcuDocket.Text.Renderer).Render("checks.task.other-data", {"date":(##class(OcuDocket.Text.Formatter).Date(##class(OcuDocket.Core.Config).#DefaultAsOf))}), "it carries the catalog's line")
    Do $$$AssertEquals(check.rows.%Size(), suppliers.%Size(), "the six rows stay")
    Set plain = 1, iterator = check.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If row.%IsDefined("expected") || row.%IsDefined("mark") Set plain = 0
        Do $$$AssertEquals(row.now.text, ..TextOf(engine, "on-time." _ $ZConvert(suppliers.%Get(index).uid, "L")), "row " _ index _ " keeps its text now")
    }
    Do $$$AssertTrue(plain, "no row has an expected value or a mark")
}

}
