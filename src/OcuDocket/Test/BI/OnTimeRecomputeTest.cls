/// Pins that every recompute sent through the gate to the change item rebuilds the cube OcuDocketOnTime (OcuDocket.BI.OnTime), with
/// no build call of its own: the cube declaration OcuDocket.Ops.OnTimeCube is a loaded declaration only while step 1 is on, its
/// OverCandidates is 0 and its cube class names OcuDocketOnTime; with step 1 off a Recompute ends applied and builds no on-time
/// cube (the killed cube stays without a fact); with step 1 on a Recompute sent after the cube's data is killed ends applied and
/// leaves one fact for each supply shipment, each time (twice, with the cube killed before each); and the Kpi area's OcuOnTime tile
/// then holds one row for each supplier, in uid order, whose name, share and two counts equal the engine owner's file
/// (Test.BI.OnTimeTest.Suppliers and Engine). It runs only on an installed instance of a throwaway stack (never on a development
/// slot) and stops with a failed assertion when no install has ended. It sets the step list "0 1" and runs the declarations, and
/// puts the step list back as it found it; the cube is left built, also after a failure.
Class OcuDocket.Test.BI.OnTimeRecomputeTest Extends %UnitTest.TestCase
{

Parameter Cube = "OcuDocketOnTime";

Parameter CubeClass = "OcuDocket.BI.OnTime";

Parameter Declaration = "OcuDocket.Ops.OnTimeCube";

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketOnTimeRecomputeSaved
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") {
        Quit $$$ERROR($$$GeneralError, "no install has ended on this instance")
    }
    Kill ^||OcuDocketOnTimeRecomputeSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketOnTimeRecomputeSteps = ^OcuDocket.Config("steps")
    Set ^||OcuDocketOnTimeRecomputeSaved = 1
    Set ^OcuDocket.Config("steps") = "0 1"
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Do $$$AssertStatusOK(sc, "the loaded declarations are applied")
    If $$$ISERR(sc) Quit sc
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).ListRecorded()
    Do $$$AssertStatusOK(sc, "the recorded storm warning is listed, as after a step 1 install")
    Quit sc
}

/// Leaves the cube built by the production path: when it holds no fact, one more Recompute goes through the gate with step 1 on,
/// whatever step list the last test left. Then puts the step list back as found. It does nothing when the class did not start.
Method OnAfterAllTests() As %Status
{
    If '$Get(^||OcuDocketOnTimeRecomputeSaved) Quit $$$OK
    Set ^OcuDocket.Config("steps") = "0 1"
    If ##class(OcuDocket.Test.Flow.RecomputeTest).Facts(..#CubeClass) = 0 {
        Do ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    }
    If $Data(^||OcuDocketOnTimeRecomputeSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketOnTimeRecomputeSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketOnTimeRecomputeSteps, ^||OcuDocketOnTimeRecomputeSaved
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Quit $$$OK
}

/// Whether the array of class names holds the class.
ClassMethod Holds(names As %DynamicArray, class As %String) As %Boolean
{
    Set found = 0, iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = class Set found = 1
    }
    Quit found
}

/// Kills the cube's data, sends one Recompute through the gate and asserts what it leaves: no fact before it, the outcome applied,
/// and one fact for each supply shipment after it. The label names the round in the assertion texts.
Method RebuildOnce(label As %String)
{
    Do $$$AssertStatusOK(##class(%DeepSee.Utils).%KillCube(..#Cube), label _ ": the cube's data is killed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Facts(..#CubeClass), 0, label _ ": the killed cube holds no fact")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Do $$$AssertStatusOK(sc, label _ ": the gate answers")
    Do $$$AssertEquals($IsObject($Get(outcome)) && (outcome.Outcome = "applied"), 1, label _ ": the recompute ends applied")
    Set shipments = ##class(OcuDocket.Test.BI.OnTimeTest).Count()
    Do $$$AssertTrue(shipments > 0, label _ ": the instance holds supply shipments")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Facts(..#CubeClass), shipments, label _ ": the recompute rebuilt one fact for each supply shipment")
}

Method TestTheCubeDeclarationIsLoadedOnlyWhileStepOneIsOn()
{
    Set ^OcuDocket.Config("steps") = "0"
    Set loaded = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration")
    Do $$$AssertNotTrue(..Holds(loaded, ..#Declaration), "with step 1 off the on-time cube is not a loaded cube declaration")
    Set ^OcuDocket.Config("steps") = "0 1"
    Set loaded = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration")
    Do $$$AssertTrue(..Holds(loaded, ..#Declaration), "with step 1 on the on-time cube is a loaded cube declaration")
    Do $$$AssertEquals(+$Parameter(..#Declaration, "OverCandidates"), 0, "it is a cube of the recompute's own, not over the candidate records")
    Do $$$AssertEquals($ClassMethod($Parameter(..#Declaration, "CubeClass"), "%GetCubeName"), ..#Cube, "its cube class names the on-time cube")
}

Method TestARecomputeWithStepOneOffBuildsNoOnTimeCube()
{
    Set ^OcuDocket.Config("steps") = "0"
    Do $$$AssertStatusOK(##class(%DeepSee.Utils).%KillCube(..#Cube), "step 1 off: the cube's data is killed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Facts(..#CubeClass), 0, "step 1 off: the killed cube holds no fact")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Do $$$AssertStatusOK(sc, "step 1 off: the gate answers")
    Do $$$AssertEquals($IsObject($Get(outcome)) && (outcome.Outcome = "applied"), 1, "step 1 off: the recompute ends applied")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Facts(..#CubeClass), 0, "step 1 off: the recompute builds no on-time cube")
}

Method TestEveryRecomputeRebuildsTheCubeToOneFactForEachSupplyShipment()
{
    Do ..RebuildOnce("first recompute")
    Do ..RebuildOnce("second recompute")
}

Method TestTheKpiAreaServesTheEnginesFiguresAfterARecomputeRebuiltTheCube()
{
    Do ..RebuildOnce("recompute before the tile")
    Set tile = ##class(OcuDocket.Test.BI.OnTimeTest).Tile()
    If '$$$AssertTrue($IsObject(tile), "the Kpi area serves the on-time tile") Quit
    Set suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers()
    Set engine = ##class(OcuDocket.Test.BI.OnTimeTest).Engine()
    Do $$$AssertTrue(engine.%Size() > 0, "the engine owner's file is read")
    Do $$$AssertEquals(suppliers.%Size(), 6, "the six suppliers")
    Do $$$AssertEquals(tile.rows.%Size(), suppliers.%Size(), "one row for each supplier")
    For i = 0:1:suppliers.%Size() - 1 {
        Set supplier = suppliers.%Get(i), row = tile.rows.%Get(i), key = "on-time." _ $ZConvert(supplier.uid, "L")
        Do $$$AssertEquals(row.name, supplier.name, "row " _ i _ " is " _ supplier.name _ ", in uid order")
        Do $$$AssertEquals(row.value.value _ "|" _ row.value.text, engine.%Get(key _ ".share") _ "|" _ engine.%Get(key _ ".share") _ "%", supplier.name _ "'s share is the engine's")
        Do $$$AssertEquals(row.counts.count.value _ " of " _ row.counts.total.value, engine.%Get(key _ ".on-time") _ " of " _ engine.%Get(key _ ".delivered"), supplier.name _ "'s two counts are the engine's")
    }
}

}
