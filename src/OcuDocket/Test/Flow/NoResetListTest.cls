/// Pins that the decision list the API serves (OcuDocket.Flow.Lists.DecisionList) says in noneLeft the sentence of the key that
/// NoneLeftKey picks by the install kind: with no saved copy (an IPM install, which has no reset) the sentence that names no reset,
/// with a saved copy the local one. A probe subclass of Lists reads the folder that ^||OcuDocketTest("folder") names
/// (OcuDocket.Test.Core.SavedCopyFolder) for the saved copy, so no test depends on the instance's own; the folder is made and
/// removed by each test, and the demo setting is put back by the base class. The records come from OcuDocket.Test.Api.ListsCase.
/// The probe's source is NoResetTextTest's ListsSource.
Class OcuDocket.Test.Flow.NoResetListTest Extends OcuDocket.Test.Api.ListsCase
{

/// The probe of Lists.
Parameter ListsProbe = "OcuDocket.Test.Flow.ProbeNoResetListServed";

Property Folder As %String;

Method OnBeforeAllTests() As %Status
{
    Set sc = ##super()
    If $$$ISERR(sc) Quit sc
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Quit $ClassMethod(fixture, "Create", ..#ListsProbe, $ClassMethod(fixture, "Source", "OcuDocket.Test.Flow.NoResetTextTest", "ListsSource", ..#ListsProbe, ""))
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ListsProbe)
    Quit ##super()
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set ..Folder = ##class(%File).NormalizeDirectory(file)
    Do ##class(%File).CreateDirectoryChain(..Folder)
    Set ^||OcuDocketTest("folder") = ..Folder
    Quit ##super(testname)
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketTest("folder")
    Do ##class(%File).RemoveDirectoryTree(..Folder)
    Quit ##super(testname)
}

/// The sentence the served list holds in noneLeft, from the probe, with one failed decision listed (none is open).
Method NoneLeftServed() As %String
{
    $$$ThrowOnError(##class(OcuDocket.Core.Context).Load(.context))
    Set list = $ClassMethod(..#ListsProbe, "DecisionList", context)
    Do $$$AssertEquals(list.count.value, 0, "no decision is open")
    Quit list.noneLeft
}

Method TestTheServedListNamesNoResetWhereThereIsNoSavedCopy()
{
    If '..Guard() Quit
    Do ..Put("onlyfailed", "failed", "2026-12-11")
    Set ^OcuDocket.Config("demo") = 0
    Do $$$AssertEquals(..NoneLeftServed(), ##class(OcuDocket.Text.Renderer).Render("decision-list.none-left.local-hidden"), "a folder with no capture-time")
}

Method TestTheServedListKeepsTheLocalSentenceWhereThereIsASavedCopy()
{
    If '..Guard() Quit
    Do ..Put("onlyfailed", "failed", "2026-12-11")
    Set ^OcuDocket.Config("demo") = 0
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(..Folder _ "capture-time")
    Do stream.WriteLine("2026-12-11T14:00:00Z")
    Do $$$AssertStatusOK(stream.%Save(), "wrote capture-time")
    Do $$$AssertEquals(..NoneLeftServed(), ##class(OcuDocket.Text.Renderer).Render("decision-list.none-left.local"), "a capture time")
}

}
