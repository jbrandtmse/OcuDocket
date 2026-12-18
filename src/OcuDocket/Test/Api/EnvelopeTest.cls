/// Pins OcuDocket.Api.Envelope.Wrap: the five keys in order, each from its one source (the as-of date, the dataset and the state
/// version from the context it is given, never from the install-time record), and the payload carried unchanged. The install-time record
/// ^OcuDocket.Config is put back as it was after each test.
Class OcuDocket.Test.Api.EnvelopeTest Extends %UnitTest.TestCase
{

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSaved
    Merge ^||OcuDocketSaved = ^OcuDocket.Config
    Kill ^OcuDocket.Config
    Set ^OcuDocket.Config("asOf") = "2030-01-01"
    Set ^OcuDocket.Config("dataset") = "recorded-set"
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketSaved
    Kill ^||OcuDocketSaved
    Quit $$$OK
}

/// A context whose as-of date and dataset differ from the install-time record's.
ClassMethod ContextOf(asOf As %String, dataset As %String) As OcuDocket.Core.Context
{
    Set context = ##class(OcuDocket.Core.Context).%New()
    Set context.AsOf = asOf
    Set context.Dataset = dataset
    Quit context
}

Method TestWrapHasTheFiveKeysInOrder()
{
    Set envelope = ##class(OcuDocket.Api.Envelope).Wrap({"x":1}, ..ContextOf("2031-02-03", "envelope-test"))
    Set expected = "{""asOf"":""2031-02-03"",""asOfText"":""Monday, February 3, 2031"",""dataset"":""envelope-test"",""stateVersion"":""" _ ##class(OcuDocket.Core.StateVersion).Current() _ """,""data"":{""x"":1}}"
    Do $$$AssertEquals(envelope.%ToJSON(), expected, "asOf, asOfText, dataset, stateVersion and data, in that order")
}

/// The record says 2030-01-01 and recorded-set; the context says otherwise, and the context wins.
Method TestWrapTakesTheAsOfDateAndTheDatasetFromTheContext()
{
    Set envelope = ##class(OcuDocket.Api.Envelope).Wrap({}, ..ContextOf("2028-02-29", "other-set"))
    Do $$$AssertEquals(envelope.asOf, "2028-02-29", "asOf is the context's")
    Do $$$AssertEquals(envelope.asOfText, "Tuesday, February 29, 2028", "asOfText follows it")
    Do $$$AssertEquals(envelope.dataset, "other-set", "dataset is the context's")
    Do $$$AssertEquals(envelope.stateVersion, ##class(OcuDocket.Core.StateVersion).Current(), "the state version is the instance's")
}

/// A context made before the route ran says the version from before it, whatever the instance holds now.
Method TestWrapTakesTheStateVersionFromTheContext()
{
    Set context = ..ContextOf("2031-02-03", "envelope-test")
    Set other = $Select(##class(OcuDocket.Core.StateVersion).Current() = "7-3": "8-4", 1: "7-3")
    Set context.StateVersion = other
    Set envelope = ##class(OcuDocket.Api.Envelope).Wrap({}, context)
    Do $$$AssertEquals(envelope.stateVersion, other, "the state version is the context's")
    Do $$$AssertNotEquals(##class(OcuDocket.Core.StateVersion).Current(), other, "and not what Current() gives, which is another version here")
}

Method TestWrapFallsBackToTheCurrentVersionForAContextThatHoldsNone()
{
    Set envelope = ##class(OcuDocket.Api.Envelope).Wrap({}, ..ContextOf("2031-02-03", "envelope-test"))
    Do $$$AssertEquals(envelope.stateVersion, ##class(OcuDocket.Core.StateVersion).Current(), "a context with no state version says the current one")
}

Method TestWrapCarriesAnArrayPayload()
{
    Set envelope = ##class(OcuDocket.Api.Envelope).Wrap([1, 2], ..ContextOf("2031-02-03", "envelope-test"))
    Do $$$AssertEquals(envelope.data.%ToJSON(), "[1,2]", "an array payload is carried unchanged")
    Do $$$AssertEquals(envelope.%GetTypeOf("data"), "array", "and stays an array")
}

}
