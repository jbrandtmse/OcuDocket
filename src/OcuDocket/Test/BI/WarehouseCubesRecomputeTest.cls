/// Pins that every recompute sent through the gate to the change item builds the four warehouse cubes (OcuDocket.BI.Inventory,
/// SalesOrders, SalesLines and SupplyShipments), with no build call of its own: each cube declaration (OcuDocket.Ops.InventoryCube,
/// SalesOrdersCube, SalesLinesCube and SupplyShipmentsCube) is a loaded declaration only while step 1 is on, its OverCandidates is 0
/// and its cube class names its cube; and with step 1 on one Recompute sent after the four cubes' data is killed ends applied and
/// leaves each cube one fact for each row of its source table (the stock cube leaves out the lots of quantity 0, as its
/// buildRestriction says). It runs only on an installed instance of a throwaway stack (never on a development slot) and stops with a
/// failed assertion when no install has ended. It sets the step list "0 1" and runs the declarations, and puts the step list back as
/// it found it; every cube is left built, also after a failure.
Class OcuDocket.Test.BI.WarehouseCubesRecomputeTest Extends %UnitTest.TestCase
{

/// The four warehouse cubes, one text each: declaration class, cube class, cube name and the SQL that counts the rows the cube holds.
Parameter Inventory = "OcuDocket.Ops.InventoryCube|OcuDocket.BI.Inventory|OcuDocketInventory|SELECT COUNT(*) FROM SC_Data.ProductInventory WHERE quantity > 0";

Parameter Orders = "OcuDocket.Ops.SalesOrdersCube|OcuDocket.BI.SalesOrders|OcuDocketSalesOrders|SELECT COUNT(*) FROM SC_Data.SalesOrder";

Parameter Lines = "OcuDocket.Ops.SalesLinesCube|OcuDocket.BI.SalesLines|OcuDocketSalesLines|SELECT COUNT(*) FROM SC_Data.SalesOrderLine";

Parameter Shipments = "OcuDocket.Ops.SupplyShipmentsCube|OcuDocket.BI.SupplyShipments|OcuDocketSupplyShipments|SELECT COUNT(*) FROM SC_Data.SupplyShipment";

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketWarehouseRecomputeSaved
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") {
        Quit $$$ERROR($$$GeneralError, "no install has ended on this instance")
    }
    Kill ^||OcuDocketWarehouseRecomputeSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketWarehouseRecomputeSteps = ^OcuDocket.Config("steps")
    Set ^||OcuDocketWarehouseRecomputeSaved = 1
    Set ^OcuDocket.Config("steps") = "0 1"
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Do $$$AssertStatusOK(sc, "the loaded declarations are applied")
    Quit sc
}

/// Leaves every warehouse cube built by the production path: when one holds no fact, one more Recompute goes through the gate with
/// step 1 on, whatever step list the last test left. Then puts the step list back as found. It does nothing when the class did not
/// start.
Method OnAfterAllTests() As %Status
{
    If '$Get(^||OcuDocketWarehouseRecomputeSaved) Quit $$$OK
    Set ^OcuDocket.Config("steps") = "0 1"
    Set empty = 0
    For name = "Inventory", "Orders", "Lines", "Shipments" {
        If ##class(OcuDocket.Test.Flow.RecomputeTest).Facts($Piece($Parameter($ClassName(), name), "|", 2)) = 0 Set empty = 1
    }
    If empty Do ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    If $Data(^||OcuDocketWarehouseRecomputeSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketWarehouseRecomputeSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketWarehouseRecomputeSteps, ^||OcuDocketWarehouseRecomputeSaved
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Quit $$$OK
}

/// The number the SQL counts.
ClassMethod Count(sql As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, sql)
    Do result.%Next()
    Quit +result.%GetData(1)
}

Method TestEachCubeDeclarationIsLoadedOnlyWhileStepOneIsOnAndNamesItsCube()
{
    For name = "Inventory", "Orders", "Lines", "Shipments" {
        Set spec = $Parameter($ClassName(), name)
        Set declaration = $Piece(spec, "|", 1), cubeClass = $Piece(spec, "|", 2), cube = $Piece(spec, "|", 3)
        Set ^OcuDocket.Config("steps") = "0"
        Do $$$AssertNotTrue(##class(OcuDocket.Test.BI.OnTimeRecomputeTest).Holds(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration"), declaration), name _ ": with step 1 off the declaration is not loaded")
        Set ^OcuDocket.Config("steps") = "0 1"
        Do $$$AssertTrue(##class(OcuDocket.Test.BI.OnTimeRecomputeTest).Holds(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration"), declaration), name _ ": with step 1 on the declaration is loaded")
        Do $$$AssertEquals($Parameter(declaration, "Step"), "1", name _ ": it is a cube of step 1")
        Do $$$AssertEquals(+$Parameter(declaration, "OverCandidates"), 0, name _ ": it is a cube of the recompute's own, not over the candidate records")
        Do $$$AssertEquals($Parameter(declaration, "CubeClass"), cubeClass, name _ ": it names its cube class")
        Do $$$AssertEquals($ClassMethod(cubeClass, "%GetCubeName"), cube, name _ ": the cube class names the cube")
    }
}

Method TestOneRecomputeBuildsTheFourCubesToOneFactForEachSourceRow()
{
    For name = "Inventory", "Orders", "Lines", "Shipments" {
        Set spec = $Parameter($ClassName(), name)
        Do $$$AssertStatusOK(##class(%DeepSee.Utils).%KillCube($Piece(spec, "|", 3)), name _ ": the cube's data is killed")
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Facts($Piece(spec, "|", 2)), 0, name _ ": the killed cube holds no fact")
    }
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do $$$AssertEquals($IsObject($Get(outcome)) && (outcome.Outcome = "applied"), 1, "the recompute ends applied")
    For name = "Inventory", "Orders", "Lines", "Shipments" {
        Set spec = $Parameter($ClassName(), name)
        Set rows = ..Count($Piece(spec, "|", 4))
        Do $$$AssertTrue(rows > 0, name _ ": the instance holds source rows")
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Facts($Piece(spec, "|", 2)), rows, name _ ": the recompute built one fact for each source row")
    }
}

}
