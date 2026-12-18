Include %occStatus

/// Pins the cap of OcuDocket.Ops.LanguageServer's State sentence at 370 characters (DW-816), without a server that runs, a port
/// that is held or any time to wait. The cap was raised from 350 to 370 so that the longest state the template can make, 359
/// characters, comes through whole. State is private, so the tests call it through OcuDocket.Test.Ops.LanguageServerStateProbe,
/// which replaces only its three readings (Java process, port, activity log) and keeps the server's real port and address. Each
/// test sets the length of the probe's two records itself (RecordLength, worked out from the instance's port and address), so the
/// sentence has the length the test needs on any instance: TestAStateAboveTheOldCapComesThroughWhole builds a state of 358 or 359
/// characters and TestAStateAboveTheCapIsCutAtTheCap one of 371 or 372, just above the cap, so that a cap lowered below 359 or
/// raised by 2 or more goes red. Each test sets the length in a process-private global and kills it afterwards. It touches nothing
/// else.
Class OcuDocket.Test.Ops.LanguageServerStateTest Extends %UnitTest.TestCase
{

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocket.StateProbe
    Quit $$$OK
}

/// The sentence the probe makes, from the words of the template, with records of the given length, and the server's real port and
/// address, read here the way State reads them ("?" for one that is empty).
ClassMethod Sentence(length As %Integer) As %String
{
    Set definition = $System.external.getServer(##class(OcuDocket.Ops.LanguageServer).#Server)
    Set port = definition.Port, address = definition.BindToIPAddress
    Set record = "12:34:56 " _ $Translate($Justify("", length), " ", "r")
    Quit "When the installer stopped waiting, its Java process could not be read, its port " _ $Select(port = "": "?", 1: port) _ " on " _ $Select(address = "": "?", 1: address) _ " was in use by another socket, and its activity log showed, newest last: " _ record _ "; " _ record _ "."
}

/// The length of each of the two records that brings the sentence to the given length, or to one character under it when the two
/// records, which are always equally long, cannot reach it exactly.
ClassMethod RecordLength(target As %Integer) As %Integer
{
    Set over = target - $Length(..Sentence(0))
    Quit $Select(over < 0: 0, 1: over \ 2)
}

/// A state of 358 or 359 characters, the length of the longest state the template can make, is returned whole and ends with one
/// period, which a cap of 350 would turn into "...".
Method TestAStateAboveTheOldCapComesThroughWhole()
{
    Set ^||OcuDocket.StateProbe = ..RecordLength(359)
    Set expected = ..Sentence(^||OcuDocket.StateProbe)
    Do $$$AssertTrue(($Length(expected) '< 358) && ($Length(expected) '> 359), "the sentence is 358 or 359 characters, above the old cap of 350 and not above the cap of 370: " _ $Length(expected))
    Set state = ##class(OcuDocket.Test.Ops.LanguageServerStateProbe).Call()
    Do $$$AssertEquals(state, expected, "State returns the whole sentence")
    Do $$$AssertTrue(($Extract(state, *) = ".") && ($Extract(state, *-1) '= "."), "and it ends with one period, not ...")
}

/// A state of 371 or 372 characters, just above the cap, is cut to 370 characters, the last 3 of them "...".
Method TestAStateAboveTheCapIsCutAtTheCap()
{
    Set ^||OcuDocket.StateProbe = ..RecordLength(372)
    Set whole = ..Sentence(^||OcuDocket.StateProbe)
    Do $$$AssertTrue(($Length(whole) '< 371) && ($Length(whole) '> 372), "the sentence is 371 or 372 characters, just above the cap: " _ $Length(whole))
    Set state = ##class(OcuDocket.Test.Ops.LanguageServerStateProbe).Call()
    Do $$$AssertEquals($Length(state), 370, "State is cut to the cap of 370 characters")
    Do $$$AssertEquals(state, $Extract(whole, 1, 367) _ "...", "the first 367 characters, then ...")
    Do $$$AssertEquals($Extract(state, 1, 36), "When the installer stopped waiting, ", "it still opens with the owner's words")
}

}
