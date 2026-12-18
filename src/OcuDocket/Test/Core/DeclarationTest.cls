/// Pins OcuDocket.Core.Declaration: the order of the loaded declarations (by the rank of their type, then by class name, with a
/// declaration of a step that is off left out), and that Run applies them in that order and stops at the first error, naming
/// the class. The declarations are made at run time by ClassFixture and removed again. The order is read with Ordered only, so
/// the shipped declarations are never applied here. Run is tried on probes of ranks 90 to 94, outside the seven types, so that
/// no shipped declaration, now or later, is in its range. Each test starts with only step 0 recorded, and the install-time
/// record ^OcuDocket.Config is put back as it was after each test.
Class OcuDocket.Test.Core.DeclarationTest Extends %UnitTest.TestCase
{

XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends @BASE@
    {
    Parameter Step = "@STEP@";
    ClassMethod Apply() As %Status
    {
        Set n = $Increment(^||OcuDocketTest("count"))
        Set ^||OcuDocketTest("applied", n) = $ClassName()
        Quit $$$OK
    }
    }
}

XData RankedSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Core.Declaration
    {
    Parameter Step = "@STEP@";
    Parameter Rank = @RANK@;
    ClassMethod Apply() As %Status
    {
        Set n = $Increment(^||OcuDocketTest("count"))
        Set ^||OcuDocketTest("applied", n) = $ClassName()
        Quit $$$OK
    }
    }
}

XData FailingSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Core.Declaration
    {
    Parameter Step = "@STEP@";
    Parameter Rank = @RANK@;
    ClassMethod Apply() As %Status
    {
        Set n = $Increment(^||OcuDocketTest("count"))
        Set ^||OcuDocketTest("applied", n) = $ClassName()
        Quit $$$ERROR($$$GeneralError, "the probe failed on purpose")
    }
    }
}

XData ThrowingSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Core.Declaration
    {
    Parameter Step = "@STEP@";
    Parameter Rank = @RANK@;
    ClassMethod Apply() As %Status
    {
        $$$ThrowStatus($$$ERROR($$$GeneralError, "OcuDocket was not installed: the probe threw on purpose"))
    }
    }
}

Parameter Package = "OcuDocket.Test.Core.Zz";

/// The probes of the order row: the class name's letter, the type base and the step.
ClassMethod Probes() As %List
{
    Quit $ListBuild($ListBuild("A", "OcuDocket.Ops.SettingDeclaration", "0"), $ListBuild("B", "OcuDocket.Ops.RoleDeclaration", "0"),
        $ListBuild("C", "OcuDocket.Ops.SeedDeclaration", "0"), $ListBuild("D", "OcuDocket.Ops.CubeDeclaration", "0"),
        $ListBuild("E", "OcuDocket.Ops.ProductionItemDeclaration", "0"), $ListBuild("F", "OcuDocket.Ops.KpiDeclaration", "0"),
        $ListBuild("G", "OcuDocket.Ops.CustomObjectDeclaration", "0"), $ListBuild("H", "OcuDocket.Ops.RoleDeclaration", "back-test"))
}

/// The probes of the Run rows: the class name's suffix, the rank and how Apply ends (0 succeeds, 1 fails, 2 throws).
ClassMethod Ranked() As %List
{
    Quit $ListBuild($ListBuild("RB", 91, 0), $ListBuild("RA", 91, 0), $ListBuild("RC", 90, 0), $ListBuild("RD", 92, 1), $ListBuild("RE", 93, 0), $ListBuild("RF", 94, 2))
}

/// Makes the class from the named XData of this class.
Method Make(name As %String, xdata As %String, step As %String, base As %String = "", rank As %Integer = 0) As %Status
{
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), xdata, name, "", step)
    Set text = $Replace($Replace(text, "@BASE@", base), "@RANK@", rank)
    Quit ##class(OcuDocket.Test.Core.ClassFixture).Create(name, text)
}

Method OnBeforeAllTests() As %Status
{
    Set probes = ..Probes()
    For i = 1:1:$ListLength(probes) {
        Set probe = $List(probes, i)
        Do $$$AssertStatusOK(..Make(..#Package _ $List(probe, 1), "ProbeSource", $List(probe, 3), $List(probe, 2)), "the probe Zz" _ $List(probe, 1) _ " compiles")
    }
    Set ranked = ..Ranked()
    For i = 1:1:$ListLength(ranked) {
        Set probe = $List(ranked, i)
        Do $$$AssertStatusOK(..Make(..#Package _ $List(probe, 1), $Case($List(probe, 3), 1: "FailingSource", 2: "ThrowingSource", : "RankedSource"), "0", "", $List(probe, 2)), "the probe Zz" _ $List(probe, 1) _ " compiles")
    }
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Set probes = ..Probes()
    For i = 1:1:$ListLength(probes) {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Package _ $List($List(probes, i), 1))
    }
    Set ranked = ..Ranked()
    For i = 1:1:$ListLength(ranked) {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Package _ $List($List(ranked, i), 1))
    }
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSaved, ^||OcuDocketTest
    Merge ^||OcuDocketSaved = ^OcuDocket.Config
    Set ^OcuDocket.Config("steps") = "0"
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config, ^||OcuDocketTest
    Merge ^OcuDocket.Config = ^||OcuDocketSaved
    Kill ^||OcuDocketSaved
    Quit $$$OK
}

/// The names of the probes among the declarations of ranks first to last, as a comma separated list of their suffixes.
Method Suffixes(first As %Integer, last As %Integer) As %String
{
    Set suffixes = ""
    Set iterator = ##class(OcuDocket.Core.Declaration).Ordered(first, last).%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If $Extract(name, 1, $Length(..#Package)) = ..#Package Set suffixes = suffixes _ $Select(suffixes = "": "", 1: ",") _ $Extract(name, $Length(..#Package) + 1, *)
    }
    Quit suffixes
}

/// The suffixes of the classes that Run applied, in order.
Method Applied() As %String
{
    Set applied = ""
    For i = 1:1:+$Get(^||OcuDocketTest("count")) {
        Set applied = applied _ $Select(applied = "": "", 1: ",") _ $Extract(^||OcuDocketTest("applied", i), $Length(..#Package) + 1, *)
    }
    Quit applied
}

Method TestOrderedFollowsTheRanksThenTheNames()
{
    Do $$$AssertEquals(..Suffixes(1, 7), "B,G,C,E,D,F,A", "role, custom object, seed, production item, cube, KPI, setting; the back-test role is not loaded")
}

Method TestOrderedKeepsOnlyTheRanksAsked()
{
    Do $$$AssertEquals(..Suffixes(3, 5), "C,E,D", "ranks 3 to 5")
    Do $$$AssertEquals(..Suffixes(7, 7), "A", "rank 7 alone")
    Do $$$AssertEquals(..Suffixes(8, 89), "", "no rank between the types and the probes")
}

Method TestOrderedSortsByNameWithinARank()
{
    Do $$$AssertEquals(..Suffixes(90, 93), "RC,RA,RB,RD,RE", "rank 90, then rank 91 by name, then 92 and 93")
}

Method TestAStepSwitchedOnLoadsItsDeclaration()
{
    Set ^OcuDocket.Config("steps") = "0 back-test"
    Do $$$AssertEquals(..Suffixes(1, 1), "B,H", "with back-test recorded, the back-test role is loaded, after the other role by name")
}

Method TestRunAppliesTheDeclarationsInOrder()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Declaration).Run(90, 91), "ranks 90 and 91 apply")
    Do $$$AssertEquals(..Applied(), "RC,RA,RB", "in rank order, then by name")
}

Method TestRunStopsAtTheFirstErrorAndNamesTheClass()
{
    Set sc = ##class(OcuDocket.Core.Declaration).Run(90, 93)
    Do $$$AssertStatusNotOK(sc, "a failing declaration fails the run")
    Do $$$AssertEquals(..Applied(), "RC,RA,RB,RD", "the ranks after the failing one are not applied")
    Set text = $SYSTEM.Status.GetOneStatusText(sc)
    Do $$$AssertTrue(text [ (..#Package _ "RD"), "the error names the class")
    Do $$$AssertTrue(text [ "OcuDocket was not installed: the declaration ", "the error starts with the stop message")
    Do $$$AssertTrue(text [ "the probe failed on purpose", "and carries the declaration's own text")
}

Method TestADeclarationThatThrowsStopsTheRunWithTheStopMessage()
{
    Set sc = ##class(OcuDocket.Core.Declaration).Run(94, 94)
    Do $$$AssertStatusNotOK(sc, "a declaration that throws fails the run")
    Set text = $SYSTEM.Status.GetOneStatusText(sc)
    Do $$$AssertTrue(text [ (..#Package _ "RF"), "the error names the class")
    Do $$$AssertTrue(text [ "OcuDocket was not installed: the declaration ", "it is the stop message")
    Do $$$AssertEquals($Length(text, "OcuDocket was not installed: ") - 1, 1, "which says once that OcuDocket was not installed")
    Do $$$AssertTrue(text [ "the probe threw on purpose", "and carries the declaration's own text")
}

/// Runs the declarations of ranks first to last and keeps the status where the test can read it.
ClassMethod RunKeepingStatus(first As %Integer, last As %Integer)
{
    Set ^||OcuDocketTest("status") = ##class(OcuDocket.Core.Declaration).Run(first, last)
}

Method TestRunWritesNothingToTheTerminal()
{
    Set written = ##class(OcuDocket.Test.Api.Capture).Call($ClassName(), "RunKeepingStatus", .httpStatus, .contentType, 90, 90)
    Do $$$AssertStatusOK(^||OcuDocketTest("status"), "the run applies")
    Do $$$AssertEquals(written, "", "and writes nothing")
    Do $$$AssertEquals(..Applied(), "RC", "the probe of rank 90 was applied")
}

}
