/// The cube OcuDocketOnTime: one fact for each supplier shipment, with the supplier (the level Supplier, whose members are named
/// by the supplier's name and serve the dashboard's pivot, and the level SupplierKey, whose member names are the supplier uids
/// and serve the KPI's expanded read, which answers only a member's name), whether the shipment is delivered, whether
/// it is on time and its purchase order. It serves the on-time share of each supplier (OcuDocket.Ops.OnTimeKpi), which counts
/// delivered shipments only, by the date part of the arrival against the date part of the requested arrival (Timeliness).
/// The committed date and the estimated arrival are never read, and neither is the clock or the as-of date: a shipment's place
/// in the cube depends on its own fields alone. The cube is built in full by the change item (OcuDocket.Product.Cubes.Build).
Class OcuDocket.BI.OnTime Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.SupplyShipment ]
{

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="OcuDocketOnTime" displayName="OcuDocketOnTime" sourceClass="SC.Data.SupplyShipment" owner="_SYSTEM" countMeasureName="Shipments" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
  <dimension name="Supplier" displayName="Supplier" hasAll="true" allCaption="All suppliers" allDisplayName="All suppliers">
    <hierarchy name="H1">
      <level name="Supplier" displayName="Supplier" sourceProperty="supplierId">
        <property name="Uid" displayName="Uid" sourceExpression="%source.supplierId" sort="asc" />
        <property name="Name" displayName="Name" sourceExpression="%cube.SupplierName(%source.supplierId)" isName="true" />
      </level>
    </hierarchy>
  </dimension>
  <dimension name="SupplierKey" displayName="SupplierKey" hasAll="true" allCaption="All suppliers" allDisplayName="All suppliers">
    <hierarchy name="H1">
      <level name="SupplierKey" displayName="SupplierKey" sourceProperty="supplierId" sort="asc" />
    </hierarchy>
  </dimension>
  <dimension name="Delivery" displayName="Delivery" hasAll="true" allCaption="All shipments" allDisplayName="All shipments">
    <hierarchy name="H1">
      <level name="Delivered" displayName="Delivered" sourceExpression="%cube.Delivery(%source.actualTimeOfArrival,%source.requestedTimeOfArrival)" />
    </hierarchy>
  </dimension>
  <dimension name="OnTime" displayName="OnTime" hasAll="true" allCaption="All shipments" allDisplayName="All shipments">
    <hierarchy name="H1">
      <level name="OnTime" displayName="OnTime" sourceExpression="%cube.Timeliness(%source.actualTimeOfArrival,%source.requestedTimeOfArrival)" />
    </hierarchy>
  </dimension>
  <dimension name="PurchaseOrder" displayName="PurchaseOrder" hasAll="true" allCaption="All purchase orders" allDisplayName="All purchase orders">
    <hierarchy name="H1">
      <level name="PurchaseOrder" displayName="PurchaseOrder" sourceExpression="%cube.PurchaseOrderOf(%source.uid)" />
    </hierarchy>
  </dimension>
</cube>
}

/// Where a shipment stands: OnTheWay when no arrival is recorded; otherwise Late when no requested arrival is recorded or when
/// the date part of the arrival follows the date part of the requested arrival; otherwise OnTime. Both arguments are the
/// logical YYYY-MM-DD HH:MM:SS values (or empty).
ClassMethod Timeliness(actual As %String, requested As %String) As %String
{
    If $Get(actual) = "" Quit "OnTheWay"
    If $Get(requested) = "" Quit "Late"
    If $Extract(actual, 1, 10) ] $Extract(requested, 1, 10) Quit "Late"
    Quit "OnTime"
}

/// Delivered when an arrival is recorded, else OnTheWay (the same two arguments as Timeliness).
ClassMethod Delivery(actual As %String, requested As %String) As %String
{
    Quit $Select(..Timeliness($Get(actual), $Get(requested)) = "OnTheWay": "OnTheWay", 1: "Delivered")
}

/// The name of the supplier whose uid it is, from the product's supplier table; the uid itself when the table has no such supplier.
ClassMethod SupplierName(uid As %String) As %String
{
    Set name = ""
    &sql(SELECT Name INTO :name FROM SC_Data.Supplier WHERE uid = :uid)
    If (SQLCODE '= 0) || (name = "") Quit uid
    Quit name
}

/// The purchase order that the lines of the shipment name (the lowest, when they name several), from the product's shipment line
/// table; empty when the shipment has no line.
ClassMethod PurchaseOrderOf(shipment As %String) As %String
{
    Set order = ""
    &sql(SELECT TOP 1 purchaseOrderId INTO :order FROM SC_Data.SupplyShipmentLine WHERE supplyShipmentId = :shipment ORDER BY purchaseOrderId)
    If SQLCODE '= 0 Quit ""
    Quit order
}

}
