/// Pins that every supplier of the on-time KPI has its own row, matched by its uid and never by its name (OcuDocket.Ops.OnTimeKpi
/// over the level SupplierKey of OcuDocket.BI.OnTime). Test.BI.OnTimeMembers makes zz-ontime-a (the name of SUP-0002, with two
/// delivered shipments, one on time) and zz-ontime-b (two delivered shipments, none on time) and sends one Recompute through the
/// gate. Then the Kpi area's tile and task check 1, and CheckRows over the reader's values, hold eight rows in uid order: the six
/// suppliers as the engine owner's file has them, two rows with the one name, and a row for the supplier with none on time, each
/// with its own counts and key; task check 1 gives the six their README values, marked matches, and the two extra rows none
/// (marked differs). The class removes its rows afterwards and asserts that the six rows are back. It runs only on an
/// installed instance of a throwaway stack (never on a development slot) and stops with a failed assertion when no install has
/// ended. It sets the step list "0 1" and runs the declarations, and puts the step list back as it found it.
Class OcuDocket.Test.BI.OnTimeMembersTest Extends %UnitTest.TestCase
{

Parameter Declaration = "OcuDocket.Ops.OnTimeKpi";

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketOnTimeMembersSaved, ^||OcuDocketOnTimeMembersSteps
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") {
        Quit $$$ERROR($$$GeneralError, "no install has ended on this instance")
    }
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketOnTimeMembersSteps = ^OcuDocket.Config("steps")
    Set ^||OcuDocketOnTimeMembersSaved = 1
    Set ^OcuDocket.Config("steps") = "0 1"
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Do $$$AssertStatusOK(sc, "the loaded declarations are applied")
    If $$$ISERR(sc) Quit sc
    Set sc = ##class(OcuDocket.Test.BI.OnTimeMembers).Make()
    Do $$$AssertStatusOK(sc, "the two suppliers and their shipments are made and the recompute is applied")
    If $$$ISERR(sc) Do ##class(OcuDocket.Test.BI.OnTimeMembers).Remove()
    Quit sc
}

/// Removes the rows, asserts that the six suppliers' rows are back and puts the step list back as found. It does nothing when the
/// class did not start.
Method OnAfterAllTests() As %Status
{
    If '$Get(^||OcuDocketOnTimeMembersSaved) Quit $$$OK
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.BI.OnTimeMembers).Remove(), "the rows are removed and the recompute is applied")
    Set tile = ##class(OcuDocket.Test.BI.OnTimeTest).Tile()
    Do $$$AssertEquals($IsObject(tile) && (tile.rows.%Size() = 6), 1, "the tile has its six rows again")
    If $Data(^||OcuDocketOnTimeMembersSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketOnTimeMembersSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketOnTimeMembersSaved, ^||OcuDocketOnTimeMembersSteps
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Quit $$$OK
}

/// The uids of the eight suppliers in the order of the read: the product's six, then the two extra ones.
ClassMethod Uids() As %DynamicArray
{
    Set uids = [], suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers()
    For i = 0:1:suppliers.%Size() - 1 {
        Do uids.%Push(suppliers.%Get(i).uid)
    }
    Quit uids
}

/// The names of the eight suppliers in the order of the read.
ClassMethod Names() As %DynamicArray
{
    Set names = [], uids = ..Uids()
    For i = 0:1:uids.%Size() - 1 {
        Do names.%Push(##class(OcuDocket.BI.OnTime).SupplierName(uids.%Get(i)))
    }
    Quit names
}

/// The figure of a supplier's row as the engine owner's file has it, or of the figures given for a row of the extra suppliers.
ClassMethod ValueOf(engine As %DynamicObject, uid As %String, onTime As %Integer, delivered As %Integer) As %String
{
    Set key = "on-time." _ $ZConvert(uid, "L")
    If engine.%IsDefined(key _ ".share") Quit engine.%Get(key _ ".on-time") _ "|" _ engine.%Get(key _ ".delivered") _ "|" _ engine.%Get(key _ ".share")
    Quit onTime _ "|" _ delivered _ "|" _ ##class(OcuDocket.Text.Formatter).ShareFigure(onTime, delivered).value
}

/// The counts of the extra suppliers: a has one of two on time, b has none of two.
ClassMethod CountsOf(uid As %String, ByRef onTime As %Integer, ByRef delivered As %Integer)
{
    Set delivered = 2, onTime = $Select(uid = (##class(OcuDocket.Test.BI.OnTimeMembers).#Prefix _ "a"): 1, 1: 0)
}

Method TestTheTileHasOneRowForEachSupplierWithItsOwnCounts()
{
    Set tile = ##class(OcuDocket.Test.BI.OnTimeTest).Tile()
    If '$$$AssertTrue($IsObject(tile), "the Kpi area serves the on-time tile") Quit
    Set uids = ..Uids(), names = ..Names(), engine = ##class(OcuDocket.Test.BI.OnTimeTest).Engine()
    Do $$$AssertEquals(uids.%Size(), 8, "the instance holds eight suppliers")
    Do $$$AssertEquals(tile.rows.%Size(), 8, "the tile has eight rows")
    Do $$$AssertTrue(engine.%Size() > 0, "the engine owner's file is read")
    For i = 0:1:uids.%Size() - 1 {
        Set row = tile.rows.%Get(i)
        Do ..CountsOf(uids.%Get(i), .onTime, .delivered)
        Do $$$AssertEquals(row.name, names.%Get(i), "row " _ i _ " is " _ names.%Get(i) _ ", in uid order")
        Do $$$AssertEquals(row.counts.count.value _ "|" _ row.counts.total.value _ "|" _ row.counts.share.value, ..ValueOf(engine, uids.%Get(i), onTime, delivered), "row " _ i _ " (" _ uids.%Get(i) _ ") has its own counts")
    }
    Do $$$AssertEquals(names.%Get(1), names.%Get(6), "two rows have the name of SUP-0002")
    Set second = tile.rows.%Get(1)
    Do $$$AssertEquals(second.counts.count.value _ " of " _ second.counts.total.value, engine.%Get("on-time.sup-0002.on-time") _ " of " _ engine.%Get("on-time.sup-0002.delivered"), "SUP-0002 keeps its own counts")
    Set shared = tile.rows.%Get(6)
    Do $$$AssertEquals(shared.counts.count.value _ " of " _ shared.counts.total.value, "1 of 2", "zz-ontime-a has one of two on time")
    Do $$$AssertEquals(shared.value.text, ##class(OcuDocket.Text.Formatter).ShareFigure(1, 2).text, "and its own share")
    Set none = tile.rows.%Get(7)
    Do $$$AssertEquals(none.counts.count.value _ " of " _ none.counts.total.value, "0 of 2", "zz-ontime-b, with none on time, is listed with 0 of 2")
    Do $$$AssertEquals(none.value.text _ "|" _ none.value.value, ##class(OcuDocket.Text.Formatter).ShareFigure(0, 2).text _ "|" _ ##class(OcuDocket.Text.Formatter).ShareFigure(0, 2).value, "and its share is the Formatter's")
}

Method TestCheckRowsGivesEachSupplierItsOwnKey()
{
    Set uids = ..Uids(), names = ..Names(), engine = ##class(OcuDocket.Test.BI.OnTimeTest).Engine()
    Set rows = $ClassMethod(..#Declaration, "CheckRows", ##class(OcuDocket.Test.BI.OnTimeTest).Values(), ##class(OcuDocket.Test.Api.OnTimeCheckTest).DefaultContext())
    Do $$$AssertEquals(rows.%Size(), 8, "eight rows and none for the KPI as a whole")
    For i = 0:1:uids.%Size() - 1 {
        Set row = rows.%Get(i)
        Do ..CountsOf(uids.%Get(i), .onTime, .delivered)
        Do $$$AssertEquals(row.checked, names.%Get(i), "row " _ i _ " is " _ names.%Get(i))
        Do $$$AssertEquals(row.expectedKey, "on-time." _ $ZConvert(uids.%Get(i), "L"), "row " _ i _ " has the key of its uid")
        Do $$$AssertEquals(row.now.value, ..ValueOf(engine, uids.%Get(i), onTime, delivered), "row " _ i _ " holds its own three figures")
    }
    Do $$$AssertEquals(rows.%Get(1).expectedKey _ "|" _ rows.%Get(6).expectedKey, "on-time.sup-0002|on-time.zz-ontime-a", "the two rows with one name have two keys")
}

Method TestTaskCheckOneServesTheEightRowsInTheKpiArea()
{
    Set uids = ..Uids(), names = ..Names(), engine = ##class(OcuDocket.Test.BI.OnTimeTest).Engine()
    Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "TaskChecks")
    Set check = ##class(OcuDocket.Test.Api.KpiAreaTest).TaskOf({}.%FromJSON(body).data, 1)
    If '$$$AssertTrue($IsObject(check), "the task checks hold task 1") Quit
    Do $$$AssertEquals(check.rows.%Size(), 8, "task check 1 has eight rows")
    For i = 0:1:uids.%Size() - 1 {
        Set row = check.rows.%Get(i)
        Do ..CountsOf(uids.%Get(i), .onTime, .delivered)
        Do $$$AssertEquals(row.checked, names.%Get(i), "row " _ i _ " is " _ names.%Get(i) _ ", in uid order")
        Do $$$AssertEquals(row.now.value, ..ValueOf(engine, uids.%Get(i), onTime, delivered), "row " _ i _ " has its own counts")
        Set own = engine.%IsDefined("on-time." _ $ZConvert(uids.%Get(i), "L") _ ".share")
        Do $$$AssertEquals(row.%IsDefined("expected"), own, "row " _ i _ $Select(own: " has the README's value", 1: " has no README value, as its own key has none"))
        Do $$$AssertEquals(row.%Get("expected", {}).%Get("value") _ "|" _ row.mark, $Select(own: row.now.value _ "|matches", 1: "|differs"), "row " _ i _ $Select(own: " matches the README's value at its own key", 1: " is marked differs"))
    }
    Do $$$AssertEquals(check.rows.%Get(1).now.value '= check.rows.%Get(6).now.value, 1, "the two rows with one name have their own counts")
}

}
