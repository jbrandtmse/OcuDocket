/// The cube of the overdue shipments over the product's supplier shipments: one fact for each shipment, the count measure
/// Shipments, and the level Overdue.Status: Delivered (a delivery date is recorded), Overdue or OnTheWay. A shipment with no
/// delivery date is overdue when the whole days from its ship date to the as-of date are at least the longest delivery on record,
/// the most days from ship date to delivery date over the delivered shipments. With nothing delivered nothing is overdue. The
/// level is worked at build time by OverdueStatus from the as-of date that the install recorded, and never from the clock, and
/// the longest delivery is worked from the table once for each build (OnBuildCube), never carried over from an earlier one.
Class OcuDocket.BI.SupplyShipments Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.SupplyShipment ]
{

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="OcuDocketSupplyShipments" displayName="OcuDocketSupplyShipments" sourceClass="SC.Data.SupplyShipment" owner="_SYSTEM" countMeasureName="Shipments" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
  <dimension name="Overdue" displayName="Overdue" hasAll="true" allCaption="All shipments" allDisplayName="All shipments">
    <hierarchy name="H1">
      <level name="Status" displayName="Status" sourceExpression="%cube.OverdueStatus(%source.actualShipDate, %source.actualTimeOfArrival)" />
    </hierarchy>
  </dimension>
</cube>
}

/// The overdue status of a shipment: Delivered when a delivery date is recorded, else Overdue when the days from the ship date to
/// the as-of date are at least the longest delivery, else OnTheWay. A ship date that is empty or unreadable is never overdue.
/// An empty asOf is the as-of date that the install recorded (the context's AsOf). The longest is given in whole days, or "none"
/// for no delivery on record; an empty longest is worked from the table. The clock is never read.
ClassMethod OverdueStatus(shipped As %String = "", delivered As %String = "", asOf As %String = "", longest As %String = "") As %String
{
    If $Extract(delivered, 1, 10) '= "" Quit "Delivered"
    If longest = "" Set longest = ..LongestDeliveryDays()
    If longest = "none" Quit "OnTheWay"
    Set from = ##class(OcuDocket.BI.Dates).Days(shipped)
    Set today = ##class(OcuDocket.BI.Dates).AsOfDays(asOf)
    If (from = -1) || (today = -1) Quit "OnTheWay"
    Quit $Select((today - from) '< longest: "Overdue", 1: "OnTheWay")
}

/// The longest delivery on record: the most whole days from the ship date to the delivery date over the shipments that have both,
/// or "none" when no shipment was delivered. From the worked value during a build, else from the table.
ClassMethod LongestDeliveryDays() As %String
{
    If $Data(^IRIS.Temp.OcuDocketBI("SupplyShipments", "longest")) Quit ^IRIS.Temp.OcuDocketBI("SupplyShipments", "longest")
    Quit ..WorkLongest()
}

/// Works the longest delivery from the table (the date parts of the ship date and the delivery date, in whole days), starting from
/// the start value of Longer, so "none" when no shipment has both dates.
ClassMethod WorkLongest() As %String
{
    Set longest = ..Longer()
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT actualShipDate, actualTimeOfArrival FROM SC_Data.SupplyShipment")
    While rows.%Next() {
        Set longest = ..Longer(longest, rows.%GetData(1), rows.%GetData(2))
    }
    Quit longest
}

/// The longest delivery after one more shipment: the days from its ship date to its delivery date when that is the first pair
/// or longer than the longest so far, else the longest as it was ("none" stays "none" for a pair with an empty or unreadable date).
ClassMethod Longer(longest As %String = "none", shipped As %String = "", arrived As %String = "") As %String
{
    Set to = ##class(OcuDocket.BI.Dates).Days(arrived)
    Set from = ##class(OcuDocket.BI.Dates).Days(shipped)
    If (to = -1) || (from = -1) Quit longest
    Set days = to - from
    Quit $Select((longest = "none") || (days > longest): days, 1: longest)
}

/// Before a build: works the longest delivery once, for every fact of the build.
ClassMethod %OnBuildCube(pFactList As %List) As %Status
{
    Set ^IRIS.Temp.OcuDocketBI("SupplyShipments", "longest") = ..WorkLongest()
    Quit $$$OK
}

/// After a build: drops it, so a call outside a build reads the table.
ClassMethod %OnAfterBuildCube(pBuildStatus As %Status, pBuildErrors As %Boolean = 0) As %Status
{
    Kill ^IRIS.Temp.OcuDocketBI("SupplyShipments")
    Quit $$$OK
}

}
