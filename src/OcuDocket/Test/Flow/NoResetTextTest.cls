/// Pins the catalog key that two classes pick by the install kind, so that an install with no saved copy (an IPM install, which
/// has no reset) is never sent to a reset: OcuDocket.Flow.Shape.FailureKey (the sentence under a decision or a job that failed:
/// items.failed.<decision|job>-<action|product>, with "-no-reset" added when there is no saved copy) and
/// OcuDocket.Flow.Lists.NoneLeftKey (the message that no decision is left: the demo's, the local one where there is a saved copy,
/// and the one with no sentence about a reset where there is none). A saved copy is a folder that holds capture-time: a probe
/// subclass of each class reads the folder that ^||OcuDocketTest("folder") names (OcuDocket.Test.Core.SavedCopyFolder), so no
/// test depends on the instance's own saved copy; each test makes a temporary folder and removes it, and puts back the demo setting
/// it changes. The catalogs of the keys (items and decision-list) are on with step 2a, so each test switches it on (Steps) and puts
/// the recorded step list back. The probes' sources (ShapeSource, ListsSource) are also the ones ShapeTest, NoResetListTest and
/// NoResetPressTest serve through. STACK ONLY, NEVER A DEVELOPMENT SLOT: it changes the step record.
Class OcuDocket.Test.Flow.NoResetTextTest Extends %UnitTest.TestCase
{

XData ShapeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Shape
    {
    Parameter SavedCopyClass = "OcuDocket.Test.Core.SavedCopyFolder";
    }
}

XData ListsSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Lists
    {
    Parameter SavedCopyClass = "OcuDocket.Test.Core.SavedCopyFolder";
    }
}

/// The probe of Shape, and the probe of Lists.
Parameter ShapeProbe = "OcuDocket.Test.Flow.ProbeNoResetShape";

Parameter ListsProbe = "OcuDocket.Test.Flow.ProbeNoResetLists";

/// The steps the tests run under: step 2a holds the catalogs of the keys.
Parameter Steps = "0 1 2a";

Property Folder As %String;

Method OnBeforeAllTests() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#ShapeProbe, $ClassMethod(fixture, "Source", $ClassName(), "ShapeSource", ..#ShapeProbe, ""))
    If $$$ISERR(sc) Quit sc
    Quit $ClassMethod(fixture, "Create", ..#ListsProbe, $ClassMethod(fixture, "Source", $ClassName(), "ListsSource", ..#ListsProbe, ""))
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ShapeProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ListsProbe)
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set ..Folder = ##class(%File).NormalizeDirectory(file)
    Do ##class(%File).CreateDirectoryChain(..Folder)
    Set ^||OcuDocketTest("folder") = ..Folder
    Kill ^||OcuDocketTest("demo")
    If $Data(^OcuDocket.Config("demo"))#2 Set ^||OcuDocketTest("demo") = ^OcuDocket.Config("demo")
    Kill ^||OcuDocketTest("steps")
    If $Data(^OcuDocket.Config("steps"))#2 Set ^||OcuDocketTest("steps") = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = ..#Steps
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If $Data(^||OcuDocketTest("demo"))#2 {
        Set ^OcuDocket.Config("demo") = ^||OcuDocketTest("demo")
    } Else {
        Kill ^OcuDocket.Config("demo")
    }
    If $Data(^||OcuDocketTest("steps"))#2 {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketTest("steps")
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketTest("demo"), ^||OcuDocketTest("steps"), ^||OcuDocketTest("folder")
    Do ##class(%File).RemoveDirectoryTree(..Folder)
    Quit $$$OK
}

/// Writes the capture time into the folder: the folder then stands for a saved copy.
Method Capture()
{
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(..Folder _ "capture-time")
    Do stream.WriteLine("2026-12-11T14:00:00Z")
    Do $$$AssertStatusOK(stream.%Save(), "wrote capture-time")
}

/// Asserts the key FailureKey gives for each group and cause, with the suffix that the install kind adds.
Method AssertFailureKeys(suffix As %String, what As %String)
{
    For group = "decision", "job" {
        For cause = "action", "product" {
            Do $$$AssertEquals($ClassMethod(..#ShapeProbe, "FailureKey", group, cause), "items.failed." _ group _ "-" _ cause _ suffix, what _ ": " _ group _ " " _ cause)
        }
    }
}

Method TestASavedCopyKeepsTheFailureKeysWithTheReset()
{
    Do ..Capture()
    Do ..AssertFailureKeys("", "a saved copy")
}

Method TestAFolderWithNoCaptureTimeGivesTheNoResetFailureKeys()
{
    Do $$$AssertEquals(##class(%File).DirectoryExists(..Folder), 1, "the folder is there, with no capture-time in it")
    Do ..AssertFailureKeys("-no-reset", "no capture time")
}

Method TestNoFolderGivesTheNoResetFailureKeys()
{
    Set ^||OcuDocketTest("folder") = ""
    Do ..AssertFailureKeys("-no-reset", "no folder")
}

/// Every key FailureKey can give is a sentence of the catalog.
Method TestEveryFailureKeyIsASentenceOfTheCatalog()
{
    For suffix = "", "-no-reset" {
        For group = "decision", "job" {
            For cause = "action", "product" {
                Set key = "items.failed." _ group _ "-" _ cause _ suffix
                Do $$$AssertTrue(##class(OcuDocket.Text.Renderer).Has(key), key _ " is in the catalog")
            }
        }
    }
}

Method TestTheDemoKeepsItsNoDecisionLeftKeyWhateverTheSavedCopyIs()
{
    Set ^OcuDocket.Config("demo") = 1
    Do $$$AssertEquals($ClassMethod(..#ListsProbe, "NoneLeftKey"), "decision-list.none-left.demo", "the demo, no capture time")
    Do ..Capture()
    Do $$$AssertEquals($ClassMethod(..#ListsProbe, "NoneLeftKey"), "decision-list.none-left.demo", "the demo, a capture time")
    Set ^||OcuDocketTest("folder") = ""
    Do $$$AssertEquals($ClassMethod(..#ListsProbe, "NoneLeftKey"), "decision-list.none-left.demo", "the demo, no folder")
}

Method TestALocalInstallWithASavedCopyKeepsTheLocalKey()
{
    Set ^OcuDocket.Config("demo") = 0
    Do ..Capture()
    Do $$$AssertEquals($ClassMethod(..#ListsProbe, "NoneLeftKey"), "decision-list.none-left.local", "not the demo, a capture time")
}

Method TestALocalInstallWithNoSavedCopyAnswersTheKeyThatNamesNoReset()
{
    Set ^OcuDocket.Config("demo") = 0
    Do $$$AssertEquals($ClassMethod(..#ListsProbe, "NoneLeftKey"), "decision-list.none-left.local-hidden", "not the demo, a folder with no capture-time")
    Set ^||OcuDocketTest("folder") = ""
    Do $$$AssertEquals($ClassMethod(..#ListsProbe, "NoneLeftKey"), "decision-list.none-left.local-hidden", "not the demo, no folder")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Render("decision-list.none-left.local-hidden") [ "reset", 0, "and the sentence of that key names no reset")
}

}
