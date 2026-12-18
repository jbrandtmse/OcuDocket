/// The date arithmetic that the build-time levels of OcuDocket's cubes share (Inventory, SalesOrders, SupplyShipments and
/// ShippableStock). A date is compared by its date part (the first 10 characters, YYYY-MM-DD), whatever time of day follows it.
/// The as-of date is the one that the install recorded (the context's AsOf), never the clock.
Class OcuDocket.BI.Dates Extends %RegisteredObject
{

/// The day number of the date part of a date or a date and time, or -1 for an empty or unreadable one.
ClassMethod Days(text As %String = "") As %Integer
{
    Set day = $Extract(text, 1, 10)
    If day = "" Quit -1
    Quit $ZDateH(day, 3, , , , , , , -1)
}

/// The day number of the as-of date: the date given, or the one that the install recorded when it is empty. -1 when unreadable.
ClassMethod AsOfDays(asOf As %String = "") As %Integer
{
    If asOf = "" Set asOf = ##class(OcuDocket.Core.Context).Recorded().AsOf
    Quit ..Days(asOf)
}

}
