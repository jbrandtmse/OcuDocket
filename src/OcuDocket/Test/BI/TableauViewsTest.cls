/// Pins the three read-only views of the Tableau workbook (OcuDocket_BI_Tableau.Suppliers, LateShipments and OrdersAtStake, the
/// classes under OcuDocket.BI.Tableau) on an installed instance of the install tier that holds the supplied dataset at the as-of
/// date 2026-12-11 (never on a development slot); on any other install the class fails with a plain message. Like OnTimeTest it sets
/// the step list "0 1" (put back after) and applies the loaded declarations through Test.Product.KpiFixture.Declared. It pins: that
/// the schema holds exactly the three views and that each is a view class of the package; the suppliers; the late shipments (every
/// row the on-time cube's Timeliness calls Late and no other, for each supplier the count the on-time KPI's raw values give as
/// delivered less on time, the engine owner's file and the file of the views, the days late as the date difference and their sum
/// for each supplier); the orders at stake of each supplier against the ids of the file of the views (the first id that differs is
/// named); a grouped, ranked read (TOP n) and a GROUP BY on the supplier's name over LateShipments and over OrdersAtStake, which
/// gives the name as the supplier table stores it; and the edge rows of the I/O matrix with the uid shown for a supplier with no
/// name or no row and the columns of an order at stake (OcuDocket.Test.Product.TableauEdgeFixture, written inside a transaction
/// that is rolled back).
Class OcuDocket.Test.BI.TableauViewsTest Extends %UnitTest.TestCase
{

Parameter Schema = "OcuDocket_BI_Tableau";

Parameter Owner = "tableau-views";

Property Figures As %DynamicObject;

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketTableauSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketTableauSteps = ^OcuDocket.Config("steps")
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") {
        Quit $$$ERROR($$$GeneralError, "no install has ended on this instance")
    }
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    If (context.Dataset '= "supplied") || (context.AsOf '= "2026-12-11") {
        Quit $$$ERROR($$$GeneralError, "this test needs the supplied dataset at the as-of date 2026-12-11; the install holds " _ context.Dataset _ " at " _ context.AsOf)
    }
    Set ..Figures = ##class(OcuDocket.Api.Marks).Expected([(..#Owner)], context).%Get(..#Owner)
    If '$IsObject(..Figures) Quit $$$ERROR($$$GeneralError, "the file expected/supplied/2026-12-11/" _ ..#Owner _ ".json cannot be read")
    Set ^OcuDocket.Config("steps") = "0 1"
    Set sc = ##class(OcuDocket.Test.Product.KpiFixture).Declared()
    Do $$$AssertStatusOK(sc, "the loaded declarations apply and the cubes are built")
    Quit sc
}

Method OnAfterAllTests() As %Status
{
    If $Data(^||OcuDocketTableauSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketTableauSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketTableauSteps
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Quit $$$OK
}

/// The supplier uids of the file of the views, in uid order, as a $ListBuild list.
Method Suppliers() As %List
{
    Set list = "", iterator = ..Figures.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        If ($Piece(name, ".", 1) = "late") && ($Piece(name, ".", 3) = "shipments") Set list = list _ $ListBuild($ZConvert($Piece(name, ".", 2), "U"))
    }
    Quit list
}

/// The figure of the file for a supplier uid: "<kind>.<lowercase uid>.<what>".
Method Figure(kind As %String, uid As %String, what As %String) As %String
{
    Quit ..Figures.%Get(kind _ "." _ $ZConvert(uid, "L") _ "." _ what)
}

/// The count of rows of a view for one supplier: "late" or "stake".
ClassMethod CountFor(view As %String, uid As %String) As %Integer
{
    If view = "late" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_BI_Tableau.LateShipments WHERE SupplierId = ?", uid)
    } Else {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_BI_Tableau.OrdersAtStake WHERE SupplierId = ?", uid)
    }
    Do result.%Next()
    Quit +result.%Get("n")
}

Method TestTheSchemaHoldsExactlyTheThreeViewsAndEachIsAViewClassOfThePackage()
{
    Set names = "", types = ""
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TABLE_NAME, TABLE_TYPE FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = ? ORDER BY TABLE_NAME", ..#Schema)
    While result.%Next() {
        Set names = names _ $Select(names = "": "", 1: ",") _ result.%Get("TABLE_NAME")
        Set types = types _ $Select(types = "": "", 1: ",") _ result.%Get("TABLE_TYPE")
    }
    Do $$$AssertEquals(names, "LateShipments,OrdersAtStake,Suppliers", "the schema " _ ..#Schema _ " holds exactly the three views")
    Do $$$AssertEquals(types, "VIEW,VIEW,VIEW", "and each is a view")
    Set found = 0
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT Name, ClassType FROM %Dictionary.CompiledClass WHERE Name %STARTSWITH ?", "OcuDocket.BI.Tableau.")
    While result.%Next() {
        Set found = found + 1
        Do $$$AssertEquals(result.%Get("ClassType"), "view", result.%Get("Name") _ " is a view class")
    }
    Do $$$AssertEquals(found, 3, "the package OcuDocket.BI.Tableau holds three classes")
}

Method TestTheSuppliersViewHoldsEverySupplierWithItsNameAsStored()
{
    Set view = ##class(%SQL.Statement).%ExecDirect(, "SELECT SupplierId, SupplierName FROM OcuDocket_BI_Tableau.Suppliers")
    Set shown = 0
    While view.%Next() {
        Set shown = shown + 1
        Set own = ##class(%SQL.Statement).%ExecDirect(, "SELECT %EXACT(name) AS name FROM SC_Data.Supplier WHERE %EXACT(uid) = ?", view.%Get("SupplierId"))
        Do $$$AssertTrue(own.%Next(), view.%Get("SupplierId") _ " is a supplier of the product")
        Do $$$AssertEquals(view.%Get("SupplierName"), own.%Get("name"), view.%Get("SupplierId") _ " has its stored name")
    }
    Set all = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Supplier")
    Do all.%Next()
    Do $$$AssertEquals(shown, all.%Get("n"), "the view holds every supplier")
    Do $$$AssertEquals(shown, 6, "the six suppliers")
}

/// Every shipment that the cube's Timeliness calls Late is a row of the view, and no other shipment is.
Method TestTheLateShipmentsAreTheShipmentsTheOnTimeCubeCallsLate()
{
    Kill late
    Set expectedCount = 0
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT %EXACT(uid) AS uid, actualTimeOfArrival AS actual, requestedTimeOfArrival AS requested FROM SC_Data.SupplyShipment")
    While rows.%Next() {
        If ##class(OcuDocket.BI.OnTime).Timeliness(rows.%Get("actual"), rows.%Get("requested")) = "Late" {
            Set late("k" _ rows.%Get("uid")) = ""
            Set expectedCount = expectedCount + 1
        }
    }
    Do $$$AssertTrue(expectedCount > 0, "some shipments are late")
    Set view = ##class(%SQL.Statement).%ExecDirect(, "SELECT ShipmentId FROM OcuDocket_BI_Tableau.LateShipments")
    Set shown = 0, extra = ""
    While view.%Next() {
        Set shown = shown + 1
        If '$Data(late("k" _ view.%Get("ShipmentId"))) && (extra = "") Set extra = view.%Get("ShipmentId")
        Kill late("k" _ view.%Get("ShipmentId"))
    }
    Set missing = $Order(late(""))
    Do $$$AssertEquals(extra, "", "the view holds no shipment that Timeliness does not call Late")
    Do $$$AssertEquals($Extract(missing, 2, *), "", "the view holds every shipment that Timeliness calls Late")
    Do $$$AssertEquals(shown, expectedCount, "the view holds one row for each late shipment")
}

/// For each supplier: rows of LateShipments = delivered less on time of the KPI's raw values = the engine owner's file = the file of
/// the views.
Method TestEachSuppliersLateCountIsTheKpisAndTheFilesFigure()
{
    Set values = ##class(OcuDocket.Test.BI.OnTimeTest).Values()
    Set onTime = values.%Get("OcuOnTime|supplier"), delivered = values.%Get("OcuOnTimeDelivered|supplier")
    If '$$$AssertTrue($IsObject(onTime) && $IsObject(delivered) && (onTime.%Size() = 6) && (delivered.%Size() = 6), "the two KPI reads give six suppliers each") Quit
    Set engine = ##class(OcuDocket.Test.BI.OnTimeTest).Engine()
    Do $$$AssertTrue(engine.%Size() > 0, "the engine owner's file is read")
    For i = 0:1:onTime.%Size() - 1 {
        Set uid = onTime.%Get(i).label, onTimeCount = onTime.%Get(i).value, total = 0
        For j = 0:1:delivered.%Size() - 1 {
            If delivered.%Get(j).label = uid Set total = delivered.%Get(j).value
        }
        Set rows = ..CountFor("late", uid)
        Do $$$AssertEquals(rows, total - onTimeCount, uid _ ": the late shipments are the KPI's delivered less its on-time count")
        Set key = "on-time." _ $ZConvert(uid, "L")
        Do $$$AssertEquals(rows, engine.%Get(key _ ".delivered") - engine.%Get(key _ ".on-time"), uid _ ": and step-1-engine.json's")
        Do $$$AssertEquals(rows, ..Figure("late", uid, "shipments"), uid _ ": and tableau-views.json's")
    }
}

Method TestDaysLateIsTheDateDifferenceAndTheirSumIsTheFiles()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_BI_Tableau.LateShipments WHERE ExpectedDate IS NOT NULL AND (DaysLate IS NULL OR DaysLate <= 0 OR DaysLate <> DATEDIFF('dd', ExpectedDate, ActualDate))")
    Do result.%Next()
    Do $$$AssertEquals(result.%Get("n"), 0, "every row with a due date has DaysLate above 0 and equal to the difference of its two dates")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_BI_Tableau.LateShipments WHERE (ExpectedDate IS NULL AND DaysLate IS NOT NULL) OR (ExpectedDate IS NOT NULL AND DaysLate IS NULL)")
    Do result.%Next()
    Do $$$AssertEquals(result.%Get("n"), 0, "a row has no days late exactly when it has no due date")
    Set suppliers = ..Suppliers()
    Do $$$AssertEquals($ListLength(suppliers), 6, "the file names six suppliers")
    For i = 1:1:$ListLength(suppliers) {
        Set uid = $List(suppliers, i)
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COALESCE(SUM(DaysLate), 0) AS days FROM OcuDocket_BI_Tableau.LateShipments WHERE SupplierId = ?", uid)
        Do result.%Next()
        Do $$$AssertEquals(+result.%Get("days"), ..Figure("late", uid, "days"), uid _ ": the days late add up to the file's")
    }
}

Method TestTheOrdersAtStakeOfEachSupplierAreTheFilesIds()
{
    Set suppliers = ..Suppliers()
    Do $$$AssertEquals($ListLength(suppliers), 6, "the file names six suppliers")
    For i = 1:1:$ListLength(suppliers) {
        Set uid = $List(suppliers, i)
        Kill want
        Set ids = ..Figure("at-stake", uid, "ids")
        For k = 1:1:$Length(ids, " ") {
            If $Piece(ids, " ", k) '= "" Set want("k" _ $Piece(ids, " ", k)) = ""
        }
        Set view = ##class(%SQL.Statement).%ExecDirect(, "SELECT SalesOrderId FROM OcuDocket_BI_Tableau.OrdersAtStake WHERE SupplierId = ?", uid)
        Set rows = 0, extra = ""
        While view.%Next() {
            Set rows = rows + 1
            If '$Data(want("k" _ view.%Get("SalesOrderId"))) && (extra = "") Set extra = view.%Get("SalesOrderId")
            Kill want("k" _ view.%Get("SalesOrderId"))
        }
        Set missing = $Extract($Order(want("")), 2, *)
        Do $$$AssertEquals(extra, "", uid _ ": the view holds no order that is not in the file (the first that differs)")
        Do $$$AssertEquals(missing, "", uid _ ": the view holds every order of the file (the first that differs)")
        Do $$$AssertEquals(rows, ..Figure("at-stake", uid, "orders"), uid _ ": the view holds one row for each order of the file")
        Set distinct = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(DISTINCT SalesOrderId) AS n FROM OcuDocket_BI_Tableau.OrdersAtStake WHERE SupplierId = ?", uid)
        Do distinct.%Next()
        Do $$$AssertEquals(distinct.%Get("n"), rows, uid _ ": and no order twice")
    }
}

/// The orders at stake over all suppliers, taken together, are the engine's late sales orders (the veto U-162 ruling): the count of
/// distinct orders of the view is the engine owner's figure "sales.late-orders" (94 on the supplied data at 2026-12-11), and the set
/// is the union of the ids of the file of the views.
Method TestTheOrdersAtStakeOfAllSuppliersTogetherAreTheEnginesLateSalesOrders()
{
    Set engine = ##class(OcuDocket.Test.BI.OnTimeTest).Engine()
    Set late = engine.%Get("sales.late-orders")
    Do $$$AssertEquals(late, 94, "the engine owner's file holds 94 late sales orders at the as-of date")
    Kill want
    Set suppliers = ..Suppliers()
    For i = 1:1:$ListLength(suppliers) {
        Set ids = ..Figure("at-stake", $List(suppliers, i), "ids")
        For k = 1:1:$Length(ids, " ") {
            If $Piece(ids, " ", k) '= "" Set want("k" _ $Piece(ids, " ", k)) = ""
        }
    }
    Set wanted = 0, key = ""
    For {
        Set key = $Order(want(key))
        If key = "" Quit
        Set wanted = wanted + 1
    }
    Do $$$AssertEquals(wanted, late, "the union of the ids of the file of the views is the engine's late sales orders")
    Set view = ##class(%SQL.Statement).%ExecDirect(, "SELECT DISTINCT SalesOrderId FROM OcuDocket_BI_Tableau.OrdersAtStake")
    Set shown = 0, extra = ""
    While view.%Next() {
        Set shown = shown + 1
        If '$Data(want("k" _ view.%Get("SalesOrderId"))) && (extra = "") Set extra = view.%Get("SalesOrderId")
        Kill want("k" _ view.%Get("SalesOrderId"))
    }
    Do $$$AssertEquals(extra, "", "the view holds no order outside the engine's late sales orders (the first that differs)")
    Do $$$AssertEquals($Extract($Order(want("")), 2, *), "", "and every one of the engine's late sales orders is in the view (the first that differs)")
    Do $$$AssertEquals(shown, late, "the distinct orders of the view over all suppliers are the engine's late sales orders in number")
}

Method TestTheTopThreeSuppliersByLateShipmentsAreTheHighestOfTheFile()
{
    Set suppliers = ..Suppliers()
    For i = 1:1:$ListLength(suppliers) {
        Set count($List(suppliers, i)) = ..Figure("late", $List(suppliers, i), "shipments")
    }
    Set want = ""
    For rank = 1:1:3 {
        Set best = "", uid = ""
        For {
            Set uid = $Order(count(uid))
            If uid = "" Quit
            If (best = "") || (count(uid) > count(best)) Set best = uid
        }
        Set want = want _ $Select(want = "": "", 1: ",") _ best _ "=" _ count(best)
        Kill count(best)
    }
    Set got = ""
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 3 SupplierId, COUNT(*) AS n FROM OcuDocket_BI_Tableau.LateShipments GROUP BY SupplierId ORDER BY 2 DESC, 1")
    Do $$$AssertEquals(result.%SQLCODE, 0, "the grouped, ranked read with TOP runs")
    While result.%Next() {
        Set got = got _ $Select(got = "": "", 1: ",") _ result.%Get("SupplierId") _ "=" _ result.%Get("n")
    }
    Do $$$AssertEquals(got, want, "it gives the three highest counts of the file, highest first")
}

/// The edge rows of the I/O matrix, through the views: the lateness edges and the unshipped, alternate and date edges of the orders
/// at stake. The rows are written inside a transaction and always rolled back.
Method TestTheEdgeRowsOfTheMatrixGiveTheirViewRows()
{
    Set supplier = ##class(OcuDocket.Test.Product.TableauEdgeFixture).#Supplier
    Set level = $TLevel
    TSTART
    Try {
        Set sc = ##class(OcuDocket.Test.Product.TableauEdgeFixture).Insert()
        Do $$$AssertStatusOK(sc, "the edge rows are written")
        If $$$ISOK(sc) {
            Set late = "", rows = 0
            Set view = ##class(%SQL.Statement).%ExecDirect(, "SELECT ShipmentId, SupplierName, ExpectedDate, DaysLate FROM OcuDocket_BI_Tableau.LateShipments WHERE SupplierId = ? ORDER BY ShipmentId", supplier)
            While view.%Next() {
                Set rows = rows + 1
                Set late = late _ $Select(late = "": "", 1: " ") _ view.%Get("ShipmentId") _ "=" _ $Select(view.%Get("DaysLate") = "": "none", 1: view.%Get("DaysLate"))
                Do $$$AssertEquals(view.%Get("SupplierName"), supplier, view.%Get("ShipmentId") _ ": a supplier with an empty name shows its uid")
                Do $$$AssertEquals(view.%Get("ExpectedDate") = "", view.%Get("DaysLate") = "", view.%Get("ShipmentId") _ ": a row has no due date exactly when it has no days late")
            }
            Do $$$AssertEquals(late, "ZZ-SH-LATE=1 ZZ-SH-NULLREQ=none", "arriving on the due date is on time, arriving the day after is one day late, no arrival is not late, and no due date is late with no days")
            Set view = ##class(%SQL.Statement).%ExecDirect(, "SELECT SupplierName FROM OcuDocket_BI_Tableau.Suppliers WHERE SupplierId = ?", supplier)
            Do $$$AssertTrue(view.%Next(), "the supplier with an empty name is a row of Suppliers")
            Do $$$AssertEquals(view.%Get("SupplierName"), supplier, "and Suppliers shows its uid as its name, as the other two views do")
            Set noRow = ##class(OcuDocket.Test.Product.TableauEdgeFixture).#NoRowSupplier
            Set view = ##class(%SQL.Statement).%ExecDirect(, "SELECT SupplierName, DaysLate FROM OcuDocket_BI_Tableau.LateShipments WHERE SupplierId = ?", noRow)
            Do $$$AssertTrue(view.%Next(), "a late shipment of a supplier with no row in the supplier table is a row of LateShipments")
            Do $$$AssertEquals(view.%Get("SupplierName") _ "=" _ view.%Get("DaysLate"), noRow _ "=2", "it shows the supplier's uid as its name, and two days late")
            Set stake = ""
            Set view = ##class(%SQL.Statement).%ExecDirect(, "SELECT SalesOrderId, CustomerId, RequestedShipDate, SupplierName FROM OcuDocket_BI_Tableau.OrdersAtStake WHERE SupplierId = ? ORDER BY SalesOrderId", supplier)
            While view.%Next() {
                Set stake = stake _ $Select(stake = "": "", 1: " ") _ view.%Get("SalesOrderId")
                Do $$$AssertEquals(view.%Get("CustomerId") _ "|" _ $ZDate(view.%Get("RequestedShipDate"), 3, , , , , , , "not a date") _ "|" _ view.%Get("SupplierName"), "ZZ-CUSTOMER|2026-12-02|" _ supplier, view.%Get("SalesOrderId") _ ": the row holds the order's customer, its requested ship date and the supplier's view name")
            }
            Do $$$AssertEquals(stake, ##class(OcuDocket.Test.Product.TableauEdgeFixture).#OrdersAtStake, "an open or part-shipped order of a basket with a non-alternate row, unshipped or shipped only by a line of quantity 0 and due in the window, is at stake; an alternate row, a shipped line, a closed order, a status that differs only in letter case and the two ends of the window are not")
        }
    } Catch ex {
        Do $$$AssertTrue(0, "the edge rows ran: " _ ex.DisplayString())
    }
    While $TLevel > level {
        TROLLBACK 1
    }
    Set left = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Supplier WHERE uid = ?", supplier)
    Do left.%Next()
    Do $$$AssertEquals(left.%Get("n"), 0, "the edge rows are rolled back")
}

Method TestAGroupByOnTheSupplierNameGivesTheNameAsTheSupplierTableStoresIt()
{
    Set groups = 0
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT SupplierName, COUNT(*) AS n FROM OcuDocket_BI_Tableau.LateShipments GROUP BY SupplierName")
    Do $$$AssertEquals(result.%SQLCODE, 0, "the read grouped by the supplier's name runs")
    While result.%Next() {
        Set groups = groups + 1
        Set own = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Supplier WHERE %EXACT(name) = ?", result.%Get("SupplierName"))
        Do own.%Next()
        Do $$$AssertEquals(own.%Get("n"), 1, "the group " _ result.%Get("SupplierName") _ " is a name as the supplier table stores it")
    }
    Do $$$AssertEquals(groups, 6, "there is one group for each of the six suppliers")
    Set groups = 0
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT SupplierName, COUNT(*) AS n FROM OcuDocket_BI_Tableau.OrdersAtStake GROUP BY SupplierName")
    Do $$$AssertEquals(result.%SQLCODE, 0, "the read of the orders at stake grouped by the supplier's name runs")
    While result.%Next() {
        Set groups = groups + 1
        Set own = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Supplier WHERE %EXACT(name) = ?", result.%Get("SupplierName"))
        Do own.%Next()
        Do $$$AssertEquals(own.%Get("n"), 1, "the group " _ result.%Get("SupplierName") _ " of the orders at stake is a name as the supplier table stores it")
    }
    Do $$$AssertEquals(groups, 6, "the orders at stake have one group for each of the six suppliers")
}

}
