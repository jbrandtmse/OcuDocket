/// The cube of the shippable-stock KPI over the product's lots: one fact for each lot of quantity above 0 (a lot of quantity 0 is
/// not stock), the measure Units (the sum of the quantity), the count measure Lots, and the level Shipping.Status: Shippable,
/// Later or None. The level is worked at build time by ShipStatus from the as-of date that the install recorded and the minimum
/// days of the install's settings, and never from the clock, so a build on another day gives the same facts, and a change of the
/// as-of date or of the minimum days shows only after the next build. The cube never calls the rules core: ShipStatus restates the
/// shipping rule in one comparison, which the tests pin equal to the engine's.
Class OcuDocket.BI.ShippableStock Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.ProductInventory ]
{

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="OcuDocketShippableStock" displayName="OcuDocketShippableStock" sourceClass="SC.Data.ProductInventory" owner="_SYSTEM" countMeasureName="Lots" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false" buildRestriction="quantity &gt; 0">
  <dimension name="Shipping" displayName="Shipping" hasAll="true" allCaption="All stock" allDisplayName="All stock">
    <hierarchy name="H1">
      <level name="Status" displayName="Status" sourceExpression="%cube.ShipStatus(%source.expirationDate)" />
    </hierarchy>
  </dimension>
  <measure name="Units" displayName="Units" sourceProperty="quantity" aggregate="SUM" />
</cube>
}

/// The shipping status of a lot from its expiry date (the date part of the date and time that the product holds is read):
/// Shippable when the date is more than the minimum days after the as-of date, Later when it is not (the lot is expired or
/// expires within the minimum days), and None for an empty or unreadable date, or a minimum days that is not a whole number of
/// 0 or more. An empty asOf is the as-of date that the install recorded (the context's AsOf), and an empty minimumDays is the
/// install's setting minimum-days, else the setting's default. The clock is never read.
ClassMethod ShipStatus(expiry As %String = "", asOf As %String = "", minimumDays As %String = "") As %String
{
    Set expiryDays = ##class(OcuDocket.BI.Dates).Days(expiry)
    If expiryDays = -1 Quit "None"
    Set asOfDays = ##class(OcuDocket.BI.Dates).AsOfDays(asOf)
    If asOfDays = -1 Quit "None"
    If minimumDays = "" Set minimumDays = ..MinimumDays()
    If '$Match(minimumDays, "^[0-9]+$") Quit "None"
    If expiryDays > (asOfDays + minimumDays) Quit "Shippable"
    Quit "Later"
}

/// The minimum days of the install's settings (the setting minimum-days, read through the context), or the setting's default
/// when the settings cannot be read or hold no such record.
ClassMethod MinimumDays() As %String
{
    If $$$ISERR(##class(OcuDocket.Core.Context).ReadSettings(.settings)) Quit ..Chosen("")
    Quit ..Chosen(settings)
}

/// The minimum days that an object of setting uid to text gives: its minimum-days entry, or the setting's default when the
/// object is not an object or holds no such entry (or an empty one).
ClassMethod Chosen(settings As %DynamicObject = "") As %String
{
    Set default = $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Default")
    If '$IsObject(settings) Quit default
    Set value = settings.%Get($Parameter("OcuDocket.Ops.MinimumDaysSetting", "Key"))
    Quit $Select(value = "": default, 1: value)
}

}
