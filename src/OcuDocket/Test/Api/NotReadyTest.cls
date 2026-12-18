/// Pins the readiness refusal of the three press areas (DW-751): while the instance is not ready (OcuDocket.Core.SavedCopy,
/// IsReady) an Approve, a Confirm and a change of the minimum days answer not-ready before the body is read, and so before any press
/// record. The probes are subclasses of Decisions, Strip and Settings whose SavedCopyClass is the double that reads the folder
/// ^||OcuDocketTest("folder") names, with no step (the router and the features never see them). An empty folder is the IPM path:
/// the answer follows the step after the install, recorded in ^OcuDocket.Config("installEnded") and ("afterInstall"), which each
/// test saves and puts back. A call made with no request has no body, so a press that passes the readiness check answers
/// invalid-request. The HTTP answers, the press records and the commands are pinned by DecisionsAreaTest, StripAreaTest and
/// SettingsAreaTest.
Class OcuDocket.Test.Api.NotReadyTest Extends %UnitTest.TestCase
{

XData DecisionsSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Api.Decisions
    {
    Parameter SavedCopyClass = "OcuDocket.Test.Core.SavedCopyFolder";
    Parameter Step = "";
    }
}

XData StripSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Api.Strip
    {
    Parameter SavedCopyClass = "OcuDocket.Test.Core.SavedCopyFolder";
    Parameter Step = "";
    }
}

XData SettingsSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Api.Settings
    {
    Parameter SavedCopyClass = "OcuDocket.Test.Core.SavedCopyFolder";
    Parameter Step = "";
    }
}

Parameter DecisionsProbe = "OcuDocket.Test.Api.ProbeNotReadyDecisions";

Parameter StripProbe = "OcuDocket.Test.Api.ProbeNotReadyStrip";

Parameter SettingsProbe = "OcuDocket.Test.Api.ProbeNotReadySettings";

/// The sentence of common.error.not-ready.
Parameter Golden = "Not applied. OcuDocket has not finished its install or its restart, so your press changed nothing. Wait, then press again.";

Method OnBeforeAllTests() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#DecisionsProbe, $ClassMethod(fixture, "Source", $ClassName(), "DecisionsSource", ..#DecisionsProbe, ""))
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Create", ..#StripProbe, $ClassMethod(fixture, "Source", $ClassName(), "StripSource", ..#StripProbe, ""))
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Create", ..#SettingsProbe, $ClassMethod(fixture, "Source", $ClassName(), "SettingsSource", ..#SettingsProbe, ""))
    Quit sc
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#DecisionsProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#StripProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#SettingsProbe)
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^||OcuDocketTest("folder") = ""
    Kill ^||OcuDocketTest("installEnded")
    If $Data(^OcuDocket.Config("installEnded")) Set ^||OcuDocketTest("installEnded") = ^OcuDocket.Config("installEnded")
    Kill ^||OcuDocketTest("afterInstall")
    Merge ^||OcuDocketTest("afterInstall") = ^OcuDocket.Config("afterInstall")
    Kill ^OcuDocket.Config("installEnded"), ^OcuDocket.Config("afterInstall")
    Kill ^||OcuDocketTest("changesStopped")
    If $Data(^OcuDocket.State("changesStopped")) Set ^||OcuDocketTest("changesStopped") = ^OcuDocket.State("changesStopped")
    Kill ^OcuDocket.State("changesStopped")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If $Get(^||OcuDocketTest("folder")) '= "" Do ##class(%File).RemoveDirectoryTree(^||OcuDocketTest("folder"))
    Kill ^||OcuDocketTest("folder")
    If $Data(^||OcuDocketTest("installEnded")) {
        Set ^OcuDocket.Config("installEnded") = ^||OcuDocketTest("installEnded")
    } Else {
        Kill ^OcuDocket.Config("installEnded")
    }
    Kill ^||OcuDocketTest("installEnded")
    Kill ^OcuDocket.Config("afterInstall")
    Merge ^OcuDocket.Config("afterInstall") = ^||OcuDocketTest("afterInstall")
    Kill ^||OcuDocketTest("afterInstall")
    If $Data(^||OcuDocketTest("changesStopped")) {
        Set ^OcuDocket.State("changesStopped") = ^||OcuDocketTest("changesStopped")
    } Else {
        Kill ^OcuDocket.State("changesStopped")
    }
    Kill ^||OcuDocketTest("changesStopped")
    Quit $$$OK
}

/// The code of each press of the three areas, in the order Approve, Confirm and change, joined by a comma.
Method Codes() As %String
{
    Set approve = $ClassMethod(..#DecisionsProbe, "Approve", "zz-not-ready")
    Set confirm = $ClassMethod(..#StripProbe, "Confirm", "zz-not-ready")
    Set change = $ClassMethod(..#SettingsProbe, "ChangeMinimumDays")
    Quit ##class(OcuDocket.Api.CodedError).CodeOf(approve) _ "," _ ##class(OcuDocket.Api.CodedError).CodeOf(confirm) _ "," _ ##class(OcuDocket.Api.CodedError).CodeOf(change)
}

Method TestAnIpmInstallWithNoStepRecordRefusesEveryPressNotReady()
{
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "no folder and no record: not ready")
    Do $$$AssertEquals(..Codes(), "not-ready,not-ready,not-ready", "Approve, Confirm and the change are refused not-ready")
    Set ^OcuDocket.Config("installEnded") = "2026-12-01T10:00:00Z"
    Do $$$AssertEquals(..Codes(), "not-ready,not-ready,not-ready", "an install that ended with no step record: not-ready")
}

Method TestAnIpmInstallWhoseStepFailedRefusesEveryPressNotReady()
{
    Set ^OcuDocket.Config("installEnded") = "2026-12-01T10:00:00Z"
    Set ^OcuDocket.Config("afterInstall") = "failed", ^OcuDocket.Config("afterInstall", "for") = "2026-12-01T10:00:00Z"
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a failed record for this install: not ready")
    Do $$$AssertEquals(..Codes(), "not-ready,not-ready,not-ready", "Approve, Confirm and the change are refused not-ready")
    Set ^OcuDocket.Config("afterInstall") = "passed", ^OcuDocket.Config("afterInstall", "for") = "2026-11-30T10:00:00Z"
    Do $$$AssertEquals(..Codes(), "not-ready,not-ready,not-ready", "a passed record for an earlier install: not-ready")
}

Method TestAnIpmInstallWhoseStepPassedReadsTheBodyAsBefore()
{
    Set ^OcuDocket.Config("installEnded") = "2026-12-01T10:00:00Z"
    Set ^OcuDocket.Config("afterInstall") = "passed", ^OcuDocket.Config("afterInstall", "for") = "2026-12-01T10:00:00Z"
    Do $$$AssertTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a passed record for this install: ready")
    Do $$$AssertEquals(..Codes(), "invalid-request,invalid-request,invalid-request", "each press goes on to its other checks: no body is invalid-request")
}

Method TestAReadyMarkerInTheFolderMakesTheInstallReady()
{
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set folder = ##class(%File).NormalizeDirectory(file)
    Do ##class(%File).CreateDirectoryChain(folder)
    Set ^||OcuDocketTest("folder") = folder
    Do $$$AssertEquals(..Codes(), "not-ready,not-ready,not-ready", "a folder with no ready marker: not-ready")
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(folder _ "ready")
    Do stream.WriteLine("ready")
    Do $$$AssertStatusOK(stream.%Save(), "wrote the ready marker")
    Do $$$AssertEquals(..Codes(), "invalid-request,invalid-request,invalid-request", "with the ready marker: each press goes on to its other checks")
}

/// Stopped changes come first (QA, DW-751): the matrix row "stopped and not ready", for all three areas.
Method TestStoppedChangesAnswerBeforeNotReady()
{
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "no folder and no record: not ready")
    Do ##class(OcuDocket.Store.State).StopChanges()
    Do $$$AssertEquals(..Codes(), "changes-stopped,changes-stopped,changes-stopped", "stopped and not ready: changes-stopped, as before")
    Kill ^OcuDocket.State("changesStopped")
    Do $$$AssertEquals(..Codes(), "not-ready,not-ready,not-ready", "changes running again and not ready: not-ready")
}

Method TestTheNotReadySentenceIsTheOneTheCatalogHolds()
{
    Set sentence = ##class(OcuDocket.Text.Renderer).Render("common.error.not-ready")
    Do $$$AssertEquals(sentence, ..#Golden, "the catalog's sentence")
    Do $$$AssertEquals($Locate($ZConvert(sentence, "L"), "undo|reset"), 0, "it says neither undo nor reset")
    Do $$$AssertEquals(##class(OcuDocket.Api.ErrorWriter).StatusOf("not-ready"), 409, "and the writer lists the code with 409")
    Do $$$AssertEquals(##class(OcuDocket.Api.ErrorWriter).MessageKey("not-ready"), "common.error.not-ready", "its message is the catalog's")
}

}
