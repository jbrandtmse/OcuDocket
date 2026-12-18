/// The cube of OcuDocket's stock KPIs over the product's lots: one fact for each lot of quantity above 0 (a lot of quantity 0 is not
/// stock), the measure Units (the sum of the quantity), the count measure Lots, and the level Expiry.Status: Expired, Within21,
/// Later or None. The level is worked at build time by ExpiryStatus from the as-of date that the install recorded, and never from
/// the clock, so a build on another day gives the same facts, and a change of the as-of date shows only after the next build.
Class OcuDocket.BI.Inventory Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.ProductInventory ]
{

/// The number of days after the as-of date that a lot still counts as expiring.
Parameter ExpiringDays = 21;

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="OcuDocketInventory" displayName="OcuDocketInventory" sourceClass="SC.Data.ProductInventory" owner="_SYSTEM" countMeasureName="Lots" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false" buildRestriction="quantity &gt; 0">
  <dimension name="Expiry" displayName="Expiry" hasAll="true" allCaption="All stock" allDisplayName="All stock">
    <hierarchy name="H1">
      <level name="Status" displayName="Status" sourceExpression="%cube.ExpiryStatus(%source.expirationDate)" />
    </hierarchy>
  </dimension>
  <measure name="Units" displayName="Units" sourceProperty="quantity" aggregate="SUM" />
</cube>
}

/// The expiry status of a lot from its expiry date (the date part of the date and time that the product holds is read): Expired
/// when the date is before the as-of date, Within21 from the as-of date to the as-of date plus 21 days, Later after that, and None
/// for an empty or unreadable date. An empty asOf is the as-of date that the install recorded (the context's AsOf). The clock is
/// never read.
ClassMethod ExpiryStatus(expiry As %String = "", asOf As %String = "") As %String
{
    Set expiryDays = ##class(OcuDocket.BI.Dates).Days(expiry)
    If expiryDays = -1 Quit "None"
    Set asOfDays = ##class(OcuDocket.BI.Dates).AsOfDays(asOf)
    If asOfDays = -1 Quit "None"
    If expiryDays < asOfDays Quit "Expired"
    If expiryDays <= (asOfDays + ..#ExpiringDays) Quit "Within21"
    Quit "Later"
}

}
