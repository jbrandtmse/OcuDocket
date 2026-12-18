/// The state of the running instance, kept in ^OcuDocket.State: the one writer of that global. The global lives in the same
/// database as the data, so a restore of the saved copy brings back the state the copy was captured with (a change number as
/// it was, and changes not stopped).
Class OcuDocket.Store.State Extends %RegisteredObject
{

/// The change number: how many changes have moved what a reader sees since the saved copy, 0 when none has. It is the second
/// part of the state version.
ClassMethod ChangeNumber() As %Integer
{
    Quit +$Get(^OcuDocket.State("changeNumber"))
}

/// Records that a change moved what a reader sees. Returns the new change number.
ClassMethod Moved() As %Integer
{
    Quit $Increment(^OcuDocket.State("changeNumber"))
}

/// Stops changes: from now on the instance accepts none, until a restore of the saved copy.
ClassMethod StopChanges()
{
    Set ^OcuDocket.State("changesStopped") = 1
}

/// Whether changes are stopped, 1 or 0.
ClassMethod ChangesStopped() As %Boolean
{
    Quit +$Get(^OcuDocket.State("changesStopped"))
}

/// Counts a press that ended applied or failed: the first press time is set once, and the latest press time moves to the
/// instant when it is later than the one held. The instant is ISO 8601 UTC with a trailing Z. An empty instant counts nothing.
ClassMethod Counted(at As %String)
{
    If at = "" Quit
    If $Get(^OcuDocket.State("firstPressAt")) = "" Set ^OcuDocket.State("firstPressAt") = at
    If at ] $Get(^OcuDocket.State("latestPressAt")) Set ^OcuDocket.State("latestPressAt") = at
}

/// The instant of the first counted press since the saved copy, or empty when none has been counted.
ClassMethod FirstPressAt() As %String
{
    Quit $Get(^OcuDocket.State("firstPressAt"))
}

/// The instant of the latest counted press since the saved copy, or empty when none has been counted.
ClassMethod LatestPressAt() As %String
{
    Quit $Get(^OcuDocket.State("latestPressAt"))
}

/// Records that a press of a command marked as an action ended applied.
ClassMethod RecordActionApplied()
{
    Set ^OcuDocket.State("actionApplied") = 1
}

/// Whether an action has been applied since the saved copy, 1 or 0.
ClassMethod ActionApplied() As %Boolean
{
    Quit +$Get(^OcuDocket.State("actionApplied"))
}

/// The instant the list starts fresh, ISO 8601 UTC with a trailing Z: the earlier of the latest counted press plus freshAfter
/// minutes and the first counted press plus freshCap minutes. Empty when the demo setting is off or nothing is counted. It is
/// worked from the stored press times alone and reads no clock.
ClassMethod StartsFreshAt(demo As %Boolean, freshAfter As %Integer, freshCap As %Integer) As %String
{
    If 'demo Quit ""
    Set first = ..FirstPressAt(), latest = ..LatestPressAt()
    If (first = "") || (latest = "") Quit ""
    Set byAfter = ..AddMinutes(latest, freshAfter)
    Set byCap = ..AddMinutes(first, freshCap)
    Quit $Select(byAfter ] byCap: byCap, 1: byAfter)
}

/// The instant, ISO 8601 UTC with a trailing Z, that lies the minutes after the given instant.
ClassMethod AddMinutes(instant As %String, minutes As %Integer) As %String
{
    Set horolog = $ZDateTimeH($Translate($Extract(instant, 1, 19), "T", " "), 3, 1)
    Set total = ($Piece(horolog, ",", 1) * 86400) + $Piece(horolog, ",", 2) + (minutes * 60)
    Quit $Translate($ZDateTime((total \ 86400) _ "," _ (total # 86400), 3, 1, 0), " ", "T") _ "Z"
}

}
