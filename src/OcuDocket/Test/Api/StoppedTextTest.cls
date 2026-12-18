/// Pins the sentence of the changes-stopped refusal (OcuDocket.Api.ErrorWriter) by the install kind: with a saved copy (the
/// sibling folder holds capture-time, a Docker install) the answer is today's sentence, which ends in the reset; with none (no
/// folder, or a folder with no capture-time, an IPM install) it is common.stopped.no-reset, which names no reset. A code other than
/// changes-stopped is answered as the catalog gives it whatever the saved copy is. The code and the status stay changes-stopped and
/// 409. The writer is a probe subclass that reads a folder from ^||OcuDocketTest("folder") (OcuDocket.Test.Core.SavedCopyFolder),
/// so no test depends on the instance's own saved copy. Each test makes a temporary folder and removes it. It also pins the
/// sentences of an install with no saved copy and of a switched-off weather feed (Stories 30.7 and 30.10) as catalog entries with
/// their golden texts; those catalogs are on with steps 1, 2a and health-view, so each test switches them on (Steps) and puts the
/// recorded step list back. STACK ONLY, NEVER A DEVELOPMENT SLOT: it changes the step record.
Class OcuDocket.Test.Api.StoppedTextTest Extends %UnitTest.TestCase
{

XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Api.ErrorWriter
    {
    Parameter SavedCopyClass = "OcuDocket.Test.Core.SavedCopyFolder";
    }
}

Parameter Probe = "OcuDocket.Test.Api.ProbeStoppedWriter";

/// The sentence of the refusal where a reset exists, word for word.
Parameter WithReset = "Changes stopped. An action could not be completed or put back. A reset starts changes again.";

/// The sentence of the refusal where there is no reset, word for word.
Parameter NoReset = "Changes stopped. An action could not be completed or put back. This install has no reset: to make changes again, install OcuDocket again on a clean instance.";

/// The sentence of the banner where there is no reset (after its lead word), word for word: one line at 1024 px.
Parameter BannerNoReset = "An action could not be completed or put back. Install again on a clean instance.";

/// The steps the tests run under: the catalogs of the sentences they read (common and shell are step 0; humidity and checks 1;
/// items, the guide's Part 1 and the decision list 2a; feeds health-view).
Parameter Steps = "0 1 2a health-view";

Property Folder As %String;

Method OnBeforeAllTests() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Quit $ClassMethod(fixture, "Create", ..#Probe, $ClassMethod(fixture, "Source", $ClassName(), "ProbeSource", ..#Probe, ""))
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Probe)
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set ..Folder = ##class(%File).NormalizeDirectory(file)
    Do ##class(%File).CreateDirectoryChain(..Folder)
    Set ^||OcuDocketTest("folder") = ..Folder
    Kill ^||OcuDocketTest("steps")
    If $Data(^OcuDocket.Config("steps"))#2 Set ^||OcuDocketTest("steps") = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = ..#Steps
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If $Data(^||OcuDocketTest("steps"))#2 {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketTest("steps")
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketTest("steps"), ^||OcuDocketTest("folder")
    Do ##class(%File).RemoveDirectoryTree(..Folder)
    Quit $$$OK
}

/// Writes one line to a file of the folder.
Method Put(name As %String, line As %String)
{
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(..Folder _ name)
    Do stream.WriteLine(line)
    Do $$$AssertStatusOK(stream.%Save(), "wrote " _ name)
}

/// The answer to a refusal with the code: the parsed body, with the HTTP status line in status.
Method Answer(code As %String, Output status As %String) As %DynamicObject
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Call(..#Probe, "Write", .status, .contentType, code)
    Quit {}.%FromJSON(body)
}

Method TestASavedCopyKeepsTheResetSentence()
{
    Do ..Put("capture-time", "2026-12-11T14:00:00Z")
    Set answer = ..Answer("changes-stopped", .status)
    Do $$$AssertEquals(answer.code, "changes-stopped", "the code")
    Do $$$AssertEquals(answer.message, ..#WithReset, "the message is today's sentence, which names the reset")
    Do $$$AssertEquals($Extract(status, 1, 3), "409", "the status is 409: " _ status)
}

Method TestAFolderWithNoCaptureTimeAnswersTheNoResetSentence()
{
    Do $$$AssertEquals(##class(%File).DirectoryExists(..Folder), 1, "the folder is there, with no capture-time in it")
    Set answer = ..Answer("changes-stopped", .status)
    Do $$$AssertEquals(answer.code, "changes-stopped", "the code stays changes-stopped")
    Do $$$AssertEquals(answer.message, ..#NoReset, "the message names no reset and says to install again on a clean instance")
    Do $$$AssertEquals(answer.message [ "reset starts", 0, "it does not say a reset starts changes again")
    Do $$$AssertEquals($Extract(status, 1, 3), "409", "the status stays 409: " _ status)
}

Method TestNoFolderAnswersTheNoResetSentence()
{
    Set ^||OcuDocketTest("folder") = ""
    Set answer = ..Answer("changes-stopped", .status)
    Do $$$AssertEquals(answer.code, "changes-stopped", "the code stays changes-stopped")
    Do $$$AssertEquals(answer.message, ..#NoReset, "the message names no reset and says to install again on a clean instance")
    Do $$$AssertEquals(answer.message [ "reset starts", 0, "it does not say a reset starts changes again")
    Do $$$AssertEquals($Extract(status, 1, 3), "409", "the status stays 409: " _ status)
}

/// Another code is answered by its catalog entry, with no saved copy as with one.
Method TestAnotherCodeWithNoSavedCopyAnswersItsCatalogSentence()
{
    Set ^||OcuDocketTest("folder") = ""
    Set answer = ..Answer("not-open", .status)
    Do $$$AssertEquals(answer.code, "not-open", "the code")
    Do $$$AssertEquals(answer.message, ##class(OcuDocket.Text.Renderer).Render("common.error.not-open"), "the message is common.error.not-open")
    Set answer = ..Answer("internal", .status)
    Do $$$AssertEquals(answer.message, ##class(OcuDocket.Text.Renderer).Render("common.error.internal"), "internal is answered as the catalog gives it")
}

/// The sentences of the two stories (30.7 and 30.10) are catalog entries, each holding no figure and no "undo", and each of the
/// new ones is the golden text word for word. The refusal of an install with no saved copy keeps its longer sentence; the banner
/// says it in one line, and both name a clean instance and never say a reset starts changes.
Method TestTheNoResetSentencesAreCatalogEntriesWithTheirGoldenText()
{
    Set renderer = "OcuDocket.Text.Renderer"
    Set keys = $ListBuild("common.stopped.no-reset", "shell.banner.stopped-no-reset", "humidity.tile.no-live-off", "humidity.task.no-live-off", "items.failed.decision-action-no-reset", "items.failed.decision-product-no-reset", "items.failed.job-action-no-reset", "items.failed.job-product-no-reset", "checks.mark.changed-no-reset", "guide-part-one.nothing.local-no-reset", "feeds.line.no-attempt-off")
    For i = 1:1:$ListLength(keys) {
        Set key = $List(keys, i)
        Set text = $ClassMethod(renderer, "Render", key)
        Do $$$AssertTrue(text '= "", key _ " is a non-empty sentence")
        Do $$$AssertEquals(text ? .E1N.E, 0, key _ " holds no figure")
        Do $$$AssertEquals($ZConvert(text, "L") [ "undo", 0, key _ " never says undo")
    }
    Do $$$AssertEquals($ClassMethod(renderer, "Render", "common.stopped.no-reset"), ..#NoReset, "common.stopped.no-reset keeps its words")
    Do $$$AssertEquals($ClassMethod(renderer, "Render", "shell.banner.stopped-no-reset"), ..#BannerNoReset, "the banner with no reset is the one-line golden text")
    For key = "common.stopped.no-reset", "shell.banner.stopped-no-reset" {
        Set text = $ClassMethod(renderer, "Render", key)
        Do $$$AssertTrue($ZConvert(text, "L") [ "again on a clean instance", key _ " says to install again on a clean instance")
        Do $$$AssertEquals(text [ "reset starts", 0, key _ " never says a reset starts changes again")
    }
    Set lead = $ClassMethod(renderer, "Render", "shell.banner.stopped-lead")
    Do $$$AssertEquals(lead _ " " _ $ClassMethod(renderer, "Render", "shell.banner.stopped"), $ClassMethod(renderer, "Render", "common.error.changes-stopped"), "the banner with a reset says what the refusal with a reset says")
    Set golden = $ListBuild("items.failed.decision-action-no-reset", "This decision failed when it was approved. It cannot be approved again.", "items.failed.decision-product-no-reset", "This decision could not be made ready. It cannot be approved.", "items.failed.job-action-no-reset", "This job failed when it was confirmed. It cannot be confirmed again.", "items.failed.job-product-no-reset", "This job could not be made ready. It cannot be confirmed.", "checks.mark.changed-no-reset", "Changed since the install", "guide-part-one.nothing.local-no-reset", "Everything has been decided.", "feeds.line.no-attempt-off", "The live weather feed is switched off.")
    For i = 1:2:$ListLength(golden) {
        Do $$$AssertEquals($ClassMethod(renderer, "Render", $List(golden, i)), $List(golden, i + 1), $List(golden, i) _ " is the golden text")
    }
    Do $$$AssertEquals($ClassMethod(renderer, "Render", "feeds.line.no-attempt-off"), $ClassMethod(renderer, "Render", "humidity.tile.no-live-off"), "the feed health view's switched-off line has the tile's words")
}

}
