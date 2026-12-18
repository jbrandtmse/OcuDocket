/// The cube of the late sales orders over the product's sales orders: one fact for each order, the count measure Orders, and the
/// level Late.Status: Late or NotLate. An order is late when its status is Open or PartialShip, it has an unshipped line and its
/// requested ship date is before the as-of date. A line is unshipped when no sales shipment line of quantity above 0 ships it, so a
/// shipment line of quantity 0 counts nowhere. The level is worked at build time by LateStatus from the as-of date that the install
/// recorded, and never from the clock, so a change of the as-of date shows only after the next build. The orders that have an
/// unshipped line are worked once for each build (OnBuildCube) from the order, order line and shipment line tables.
Class OcuDocket.BI.SalesOrders Extends %DeepSee.CubeDefinition [ DependsOn = (SC.Data.SalesOrder, SC.Data.SalesOrderLine, SC.Data.SalesShipmentLine) ]
{

/// The statuses of an order that has not shipped in full, separated by commas.
Parameter OpenStatuses = "Open,PartialShip";

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="OcuDocketSalesOrders" displayName="OcuDocketSalesOrders" sourceClass="SC.Data.SalesOrder" owner="_SYSTEM" countMeasureName="Orders" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
  <dimension name="Late" displayName="Late" hasAll="true" allCaption="All orders" allDisplayName="All orders">
    <hierarchy name="H1">
      <level name="Status" displayName="Status" sourceExpression="%cube.LateStatus(%source.uid, %source.orderStatus, %source.requestedShipDate)" />
    </hierarchy>
  </dimension>
</cube>
}

/// Whether a status is one of an order that has not shipped in full. The comparison is exact.
ClassMethod IsOpen(status As %String = "") As %Boolean
{
    Quit $ListFind($ListFromString(..#OpenStatuses, ","), status) > 0
}

/// The late status of an order: Late when its status is open or part-shipped, its requested ship date (the date part) is before the
/// as-of date and it has an unshipped line, else NotLate. An order due on the as-of date is not late, and neither is one with no
/// readable requested date. An empty asOf is the as-of date that the install recorded (the context's AsOf). An empty waiting
/// works whether the order has an unshipped line from the tables; 0 or 1 says so. The clock is never read.
ClassMethod LateStatus(uid As %String = "", status As %String = "", requested As %String = "", asOf As %String = "", waiting As %String = "") As %String
{
    If '..IsOpen(status) Quit "NotLate"
    Set due = ##class(OcuDocket.BI.Dates).Days(requested)
    Set today = ##class(OcuDocket.BI.Dates).AsOfDays(asOf)
    If (due = -1) || (today = -1) || (due '< today) Quit "NotLate"
    If waiting = "" Set waiting = ..Waiting(uid)
    Quit $Select(waiting: "Late", 1: "NotLate")
}

/// Whether the order has an unshipped line: from the set that the build worked, or, outside a build, from the tables.
ClassMethod Waiting(uid As %String) As %Boolean
{
    If uid = "" Quit 0
    Set worked = $Data(^IRIS.Temp.OcuDocketBI("SalesOrders"))
    If 'worked Do ..Work()
    Set found = $Data(^IRIS.Temp.OcuDocketBI("SalesOrders", uid)) # 2
    If 'worked Kill ^IRIS.Temp.OcuDocketBI("SalesOrders")
    Quit found
}

/// Works the set of orders that have an unshipped line: a line of an open or part-shipped order that no sales shipment line of
/// quantity above 0 ships. The set is the global ^IRIS.Temp.OcuDocketBI("SalesOrders", <order uid>).
ClassMethod Work()
{
    Kill ^IRIS.Temp.OcuDocketBI("SalesOrders"), open, shipped
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, orderStatus FROM SC_Data.SalesOrder")
    While rows.%Next() {
        Set uid = rows.%GetData(1)
        If (uid '= "") && ..IsOpen(rows.%GetData(2)) Set open(uid) = ""
    }
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT salesOrderLineId FROM SC_Data.SalesShipmentLine WHERE quantityShipped > 0")
    While rows.%Next() {
        Set line = rows.%GetData(1)
        If line '= "" Set shipped(line) = ""
    }
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, salesOrderId FROM SC_Data.SalesOrderLine")
    While rows.%Next() {
        Set order = rows.%GetData(2)
        If (order '= "") && $Data(open(order)) && '$Data(shipped(rows.%GetData(1))) Set ^IRIS.Temp.OcuDocketBI("SalesOrders", order) = ""
    }
    Set ^IRIS.Temp.OcuDocketBI("SalesOrders") = 1
}

/// Before a build: works the orders that have an unshipped line once, for every fact of the build.
ClassMethod %OnBuildCube(pFactList As %List) As %Status
{
    Do ..Work()
    Quit $$$OK
}

/// After a build: drops that set, so a call outside a build reads the tables.
ClassMethod %OnAfterBuildCube(pBuildStatus As %Status, pBuildErrors As %Boolean = 0) As %Status
{
    Kill ^IRIS.Temp.OcuDocketBI("SalesOrders")
    Quit $$$OK
}

}
