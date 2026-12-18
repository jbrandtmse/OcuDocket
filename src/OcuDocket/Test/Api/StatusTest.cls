/// Pins OcuDocket.Api.Status: the eight payload fields, the state version as the reset number and the change number, a time that
/// does not exist as JSON null, changesStopped from the instance's state, the features as the union of the live area prefixes and
/// the plug-in ids the install recorded (the call never scans), and the server time from the clock. Whether the instance holds a saved copy does not matter to it. The
/// instance's state ^OcuDocket.State and the record ^OcuDocket.Config are put back as they were after each test.
Class OcuDocket.Test.Api.StatusTest Extends %UnitTest.TestCase
{

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketStateSaved
    Merge ^||OcuDocketStateSaved = ^OcuDocket.State
    Kill ^OcuDocket.State
    Kill ^||OcuDocketConfigSaved
    Merge ^||OcuDocketConfigSaved = ^OcuDocket.Config
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||OcuDocketStateSaved
    Kill ^||OcuDocketStateSaved
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketConfigSaved
    Kill ^||OcuDocketConfigSaved
    Quit $$$OK
}

Method TestGetHasTheEightFieldsInOrder()
{
    Set data = ##class(OcuDocket.Api.Status).Get()
    Set names = "", iterator = data.%GetIterator()
    While iterator.%GetNext(.key) {
        Set names = names _ $Select(names = "": "", 1: ",") _ key
    }
    Do $$$AssertEquals(names, "stateVersion,capturedAt,resetNumber,restoredAt,startsFreshAt,changesStopped,serverTime,features", "the eight fields, in order")
}

Method TestStateVersionAndResetNumberAgree()
{
    Set data = ##class(OcuDocket.Api.Status).Get()
    Do $$$AssertEquals(data.%GetTypeOf("resetNumber"), "number", "the reset number is a JSON number")
    Do $$$AssertEquals(data.stateVersion, data.resetNumber _ "-" _ ##class(OcuDocket.Store.State).ChangeNumber(), "the state version is the reset number and the change number")
    Do $$$AssertEquals(data.resetNumber, ##class(OcuDocket.Core.SavedCopy).ResetNumber(), "the reset number is the saved copy's")
}

Method TestAbsentTimesAreJsonNull()
{
    Set data = ##class(OcuDocket.Api.Status).Get()
    For name = "capturedAt", "restoredAt" {
        Set expected = $Select(name = "capturedAt": ##class(OcuDocket.Core.SavedCopy).CapturedAt(), 1: ##class(OcuDocket.Core.SavedCopy).RestoredAt())
        Do $$$AssertEquals(data.%GetTypeOf(name), $Select(expected = "": "null", 1: "string"), name _ " is null exactly when the saved copy has no such time")
    }
}

Method TestNothingIsDueAndChangesAreNotStopped()
{
    Set data = ##class(OcuDocket.Api.Status).Get()
    Do $$$AssertEquals(data.%GetTypeOf("startsFreshAt"), "null", "startsFreshAt is JSON null: nothing is due")
    Do $$$AssertEquals(data.%GetTypeOf("changesStopped"), "boolean", "changesStopped is a JSON boolean")
    Do $$$AssertEquals(data.changesStopped, ##class(OcuDocket.Store.State).ChangesStopped(), "and it is the instance's flag")
    Do $$$AssertEquals(data.changesStopped, 0, "false while the state is unset")
}

Method TestStartsFreshAtIsWorkedFromTheCountedPressTimesOnlyWhenTheDemoIsOn()
{
    Set ^OcuDocket.Config("freshAfter") = 5, ^OcuDocket.Config("freshCap") = 30
    Do ##class(OcuDocket.Store.State).Counted("2026-12-02T10:00:00Z")
    Set ^OcuDocket.Config("demo") = 0
    Do $$$AssertEquals(##class(OcuDocket.Api.Status).Get().%GetTypeOf("startsFreshAt"), "null", "the demo setting off: nothing is due")
    Set ^OcuDocket.Config("demo") = 1
    Set data = ##class(OcuDocket.Api.Status).Get()
    Do $$$AssertEquals(data.%GetTypeOf("startsFreshAt"), "string", "the demo setting on and a press counted: a time is due")
    Do $$$AssertEquals(data.startsFreshAt, "2026-12-02T10:05:00Z", "the latest counted press plus 5 minutes")
    Set ^OcuDocket.Config("freshCap") = 1
    Do $$$AssertEquals(##class(OcuDocket.Api.Status).Get().startsFreshAt, "2026-12-02T10:01:00Z", "a cap of 1 minute is earlier")
}

Method TestStateVersionFollowsTheChangeNumber()
{
    Set reset = ##class(OcuDocket.Core.SavedCopy).ResetNumber()
    Do $$$AssertEquals(##class(OcuDocket.Api.Status).Get().stateVersion, reset _ "-0", "before: the change part is 0")
    Do ##class(OcuDocket.Store.State).Moved()
    Do $$$AssertEquals(##class(OcuDocket.Api.Status).Get().stateVersion, reset _ "-1", "after a move: the change part is 1")
}

Method TestChangesStoppedFollowsTheState()
{
    Do ##class(OcuDocket.Store.State).StopChanges()
    Set data = ##class(OcuDocket.Api.Status).Get()
    Do $$$AssertEquals(data.%GetTypeOf("changesStopped"), "boolean", "changesStopped is a JSON boolean")
    Do $$$AssertEquals(data.changesStopped, 1, "and true once changes are stopped")
    Do $$$AssertEquals(data.%GetTypeOf("startsFreshAt"), "null", "startsFreshAt stays null")
}

Method TestFeaturesAreTheAreaPrefixesAndThePlugInIdsSortedOnce()
{
    Set data = ##class(OcuDocket.Api.Status).Get()
    Do $$$AssertEquals(data.%GetTypeOf("features"), "array", "features is an array")
    Do $$$AssertTrue(data.features.%ToJSON() [ """status""", "the status area is among them")
    Kill listed, expected
    Set previous = "", ordered = 1, repeated = 0
    Set iterator = data.features.%GetIterator()
    While iterator.%GetNext(.index, .feature) {
        If previous ] feature Set ordered = 0
        If $Data(listed(feature)) Set repeated = 1
        Set listed(feature) = "", previous = feature
    }
    Do $$$AssertTrue(ordered, "the features are sorted")
    Do $$$AssertNotTrue(repeated, "and each is listed once")
    For list = ##class(OcuDocket.Api.Area).Prefixes(), ##class(OcuDocket.Rules.Bridge).Features() {
        Set iterator = list.%GetIterator()
        While iterator.%GetNext(.index, .feature) {
            Do $$$AssertTrue($Data(listed(feature)), feature _ " is a feature")
            Set expected(feature) = ""
        }
    }
    Set count = 0, feature = ""
    For {
        Set feature = $Order(listed(feature))
        Quit:feature=""
        Set count = count + 1
        Do $$$AssertTrue($Data(expected(feature)), feature _ " is an area prefix or a plug-in id")
    }
    Do $$$AssertEquals(data.features.%Size(), count, "and nothing else")
}

/// The plug-in part of the features is the install's record: what is recorded appears, and nothing is scanned.
Method TestFeaturesFollowTheRecordedPlugInFeatures()
{
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-recorded", "soft-goods"])
    Set features = ##class(OcuDocket.Api.Status).Get().features
    Do $$$AssertTrue(features.%ToJSON() [ """zz-recorded""", "a recorded plug-in id is a feature")
    Do $$$AssertTrue(features.%ToJSON() [ """soft-goods""", "and so is soft-goods")
    Do $$$AssertTrue(features.%ToJSON() [ """status""", "beside the live area prefixes")
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures([])
    Set features = ##class(OcuDocket.Api.Status).Get().features
    Do $$$AssertEquals(features.%ToJSON() [ "zz-recorded", 0, "a feature that is no longer recorded is gone")
    Kill ^OcuDocket.Config("pluginFeatures")
    Do $$$AssertEquals(##class(OcuDocket.Api.Status).Get().features.%ToJSON() [ """status""", 1, "with no record, the area prefixes remain")
}

/// The status call holds the recorded context: it needs no manifest and no settings table.
Method TestGetWorksWithNoDataset()
{
    Set ^OcuDocket.Config("dataset") = "no-such-dataset"
    Kill ^OcuDocket.Config("asOf")
    Set sc = ##class(OcuDocket.Core.Context).Load(.loaded)
    Do $$$AssertStatusNotOK(sc, "a full load cannot read the manifest of this dataset")
    Set data = ##class(OcuDocket.Api.Status).Get()
    Do $$$AssertEquals(data.%Size(), 8, "the status payload still has its eight fields")
    Set context = ##class(OcuDocket.Api.Status).Context()
    Do $$$AssertEquals(context.Dataset, "no-such-dataset", "the context holds the recorded dataset")
    Do $$$AssertEquals(context.StateVersion, data.stateVersion, "and the state version the payload says")
}

/// The payload says the version of the request's context, which is the version the envelope carries, not the one the instance holds
/// when the payload is built.
Method TestGetSaysTheStateVersionOfTheRequestContext()
{
    New %ocuContext
    Set other = $Select(##class(OcuDocket.Core.StateVersion).Current() = "7-3": "8-4", 1: "7-3")
    Set %ocuContext = ##class(OcuDocket.Core.Context).Recorded()
    Set %ocuContext.StateVersion = other
    Set data = ##class(OcuDocket.Api.Status).Get()
    Do $$$AssertEquals(data.stateVersion, other, "the payload's version is the context's")
}

Method TestSetOrNull()
{
    Set object = {}
    Do ##class(OcuDocket.Api.Status).SetOrNull(object, "empty", "")
    Do ##class(OcuDocket.Api.Status).SetOrNull(object, "full", "2026-12-11T00:00:00Z")
    Do $$$AssertEquals(object.%GetTypeOf("empty"), "null", "empty text is JSON null")
    Do $$$AssertEquals(object.%ToJSON(), "{""empty"":null,""full"":""2026-12-11T00:00:00Z""}", "and text is a string")
}

Method TestServerTimeIsTheClocksInstant()
{
    Set before = ##class(OcuDocket.Core.Clock).Now()
    Set data = ##class(OcuDocket.Api.Status).Get()
    Set after = ##class(OcuDocket.Core.Clock).Now()
    Do $$$AssertTrue(data.serverTime ? 4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "serverTime is the clock's format: " _ data.serverTime)
    Do $$$AssertTrue((data.serverTime ] before) || (data.serverTime = before), "serverTime is not before the clock read that preceded it")
    Do $$$AssertTrue((after ] data.serverTime) || (after = data.serverTime), "serverTime is not after the clock read that followed it")
}

}
