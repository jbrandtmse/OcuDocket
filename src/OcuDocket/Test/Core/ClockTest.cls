/// Pins OcuDocket.Core.Clock.Now: ISO 8601 in UTC, to the second, with a trailing Z, whatever the process's local time zone, and
/// the test offset ^OcuDocket.Clock("testOffset"), which is put back as it was after each test; and OcuDocket.Core.Clock.Ticks:
/// seconds with fractions for durations, which the test offset does not move. Needs an instance and nothing else.
Class OcuDocket.Test.Core.ClockTest Extends %UnitTest.TestCase
{

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketClockSaved
    Merge ^||OcuDocketClockSaved = ^OcuDocket.Clock
    Kill ^OcuDocket.Clock
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Clock
    Merge ^OcuDocket.Clock = ^||OcuDocketClockSaved
    Kill ^||OcuDocketClockSaved
    Quit $$$OK
}

/// The seconds from the start of day 0 of an instant written YYYY-MM-DDTHH:MM:SSZ.
ClassMethod SecondsOf(instant As %String) As %Integer
{
    Set horolog = $ZDateTimeH($Translate($Extract(instant, 1, *-1), "T", " "), 3)
    Quit ($Piece(horolog, ",", 1) * 86400) + $Piece(horolog, ",", 2)
}

/// An offset of 86400 s moves Now() by a day (at least 86,399 s against a reference read, so a second boundary does not matter),
/// across the day boundary, and a negative offset moves it back.
Method TestTestOffsetMovesNowByWholeSeconds()
{
    Set reference = $ZTimeStamp
    Set referenceSeconds = ($Piece(reference, ",", 1) * 86400) + $Piece(reference, ",", 2)
    Set ^OcuDocket.Clock("testOffset") = 86400
    Set moved = ##class(OcuDocket.Core.Clock).Now()
    Do $$$AssertTrue(moved ? 4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "Now() keeps its shape with an offset: " _ moved)
    Set difference = ..SecondsOf(moved) - referenceSeconds
    Do $$$AssertTrue(difference >= 86399, "Now() moved by at least 86,399 s: " _ difference)
    Do $$$AssertTrue(difference <= 86410, "and by no more than a day and a few seconds: " _ difference)
    Do $$$AssertTrue($Extract(moved, 1, 10) ] $ZDate($Piece(reference, ",", 1), 3), "the date moved to a later day")
    Set ^OcuDocket.Clock("testOffset") = -3600
    Set back = ##class(OcuDocket.Core.Clock).Now()
    Set difference = ..SecondsOf(back) - referenceSeconds
    Do $$$AssertTrue((difference <= -3599) && (difference >= -3610), "a negative offset moves Now() back: " _ difference)
    Kill ^OcuDocket.Clock("testOffset")
    Set after = ##class(OcuDocket.Core.Clock).Now()
    Set difference = ..SecondsOf(after) - referenceSeconds
    Do $$$AssertTrue((difference >= -1) && (difference <= 10), "with the node gone, Now() is the clock's again: " _ difference)
}


Method TestNowShape()
{
    Set now = ##class(OcuDocket.Core.Clock).Now()
    Do $$$AssertTrue(now ? 4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "Now() is YYYY-MM-DDTHH:MM:SSZ: " _ now)
}

/// The reads are made with the process's local time zone 14 hours east of UTC (or at UTC, when it is already 14 hours
/// east), so a local time written with a Z is red; the zone is put back after.
Method TestNowIsUtcAndCurrent()
{
    Set zone = $ZTimeZone
    Try {
        Set $ZTimeZone = $Select(zone = -840: 0, 1: -840)
        Set before = $ZTimeStamp
        Set now = ##class(OcuDocket.Core.Clock).Now()
        Set after = $ZTimeStamp
    } Catch {
        Set now = ""
    }
    Set $ZTimeZone = zone
    Do $$$AssertTrue(now ? 4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "Now() was read with the local time zone moved: " _ now)
    Quit:now=""
    Set horolog = $ZDateTimeH($Translate($Extract(now, 1, *-1), "T", " "), 3)
    Set seconds = ($Piece(horolog, ",", 1) - $Piece(before, ",", 1)) * 86400 + ($Piece(horolog, ",", 2) - $Piece(before, ",", 2))
    Set span = ($Piece(after, ",", 1) - $Piece(before, ",", 1)) * 86400 + ($Piece(after, ",", 2) - $Piece(before, ",", 2))
    Do $$$AssertTrue(seconds >= -1, "Now() is not before the clock read that preceded it: " _ seconds)
    Do $$$AssertTrue(seconds <= (span + 1), "Now() is not after the clock read that followed it: " _ seconds _ " of " _ span)
}

/// Two readings of Ticks around a Hang of 0.3 s differ by at least 0.25, and by a number of seconds with a fraction (a whole number
/// of seconds is what a reading that drops its fraction gives). The upper bound only tolerates a stalled runner.
Method TestTicksCountSecondsWithFractions()
{
    Set first = ##class(OcuDocket.Core.Clock).Ticks()
    Hang 0.3
    Set second = ##class(OcuDocket.Core.Clock).Ticks()
    Set difference = second - first
    Do $$$AssertTrue((difference >= 0.25) && (difference < 5) && ((difference # 1) '= 0), "the readings are 0.3 s apart, with a fraction: " _ difference)
}

/// A test offset of a day set between two readings does not show in their difference (a Ticks that added it would differ by a day).
Method TestTicksIgnoreTheTestOffset()
{
    Set first = ##class(OcuDocket.Core.Clock).Ticks()
    Set ^OcuDocket.Clock("testOffset") = 86400
    Set second = ##class(OcuDocket.Core.Clock).Ticks()
    Kill ^OcuDocket.Clock("testOffset")
    Do $$$AssertTrue(((second - first) >= 0) && ((second - first) < 5), "the readings are not a day apart: " _ (second - first))
}

}
