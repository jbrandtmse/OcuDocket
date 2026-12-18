/// The clock reads of OcuDocket: Now for instants and Ticks for durations. Nothing else reads the clock.
Class OcuDocket.Core.Clock Extends %RegisteredObject
{

/// The current instant as ISO 8601 UTC with a trailing Z, to the second. When the node ^OcuDocket.Clock("testOffset") exists,
/// its whole seconds are added to the instant before it is written, so a day boundary is crossed correctly. Only tests set
/// that node, and each kills it afterwards.
ClassMethod Now() As %String
{
    Set stamp = $ZTimeStamp
    If $Data(^OcuDocket.Clock("testOffset")) {
        Set total = ($Piece(stamp, ",", 1) * 86400) + ($Piece(stamp, ",", 2) \ 1) + (+^OcuDocket.Clock("testOffset") \ 1)
        Set stamp = (total \ 86400) _ "," _ (total # 86400)
    }
    Quit $Translate($ZDateTime(stamp, 3, 1, 0), " ", "T") _ "Z"
}

/// Seconds with fractions from an arbitrary start, for durations only: only the difference of two readings means anything. It is
/// never an instant, so nothing records it, shows it, compares it with a stored time or uses it in a figure. The test offset
/// ^OcuDocket.Clock("testOffset") does not apply to it.
ClassMethod Ticks() As %Numeric
{
    Quit $ZHorolog
}

}
