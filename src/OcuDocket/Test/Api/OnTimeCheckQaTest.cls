/// Pins the README side of task check 1 (OcuDocket.Ops.OnTimeKpi.ExpectedOf, marked by OcuDocket.Api.Marks): a supplier's row
/// compares three figures in one value, and the cube's counts can move only two of them (the share is worked from the counts), so
/// this class moves each of the README's three figures in turn and checks that the row of that supplier differs and the other five
/// match, and that the same row reads changed once an action has been applied. It also checks that a README figure written
/// with a different shape of the same number (for example a share written with a trailing zero) is compared by what OnTimeKpi
/// builds, so that the mark never rests on the figure's spelling alone. No cube is read or built: the values are built from the
/// engine owner's file (see OcuDocket.Test.Api.OnTimeCheckTest, whose helpers it uses). It runs only on an installed instance of a
/// throwaway stack (never on a development slot). It sets the step list "0 1" and runs the declarations, and puts the step list and
/// the action record back as it found them.
Class OcuDocket.Test.Api.OnTimeCheckQaTest Extends %UnitTest.TestCase
{

Parameter Declaration = "OcuDocket.Ops.OnTimeKpi";

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketOnTimeQaSteps, ^||OcuDocketOnTimeQaApplied, ^||OcuDocketOnTimeQaSaved
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") {
        Quit $$$ERROR($$$GeneralError, "no install has ended on this instance")
    }
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketOnTimeQaSteps = ^OcuDocket.Config("steps")
    If $Data(^OcuDocket.State("actionApplied")) Set ^||OcuDocketOnTimeQaApplied = ^OcuDocket.State("actionApplied")
    Set ^||OcuDocketOnTimeQaSaved = 1
    Set ^OcuDocket.Config("steps") = "0 1"
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Do $$$AssertStatusOK(sc, "the loaded declarations are applied (the catalog and the KPI definitions)")
    If $$$ISERR(sc) Quit sc
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).ListRecorded()
    Do $$$AssertStatusOK(sc, "the recorded storm warning is listed, as after a step 1 install")
    Quit sc
}

/// Puts the step list and the action record back as found. It does nothing when the class did not start.
Method OnAfterAllTests() As %Status
{
    If '$Get(^||OcuDocketOnTimeQaSaved) Quit $$$OK
    If $Data(^||OcuDocketOnTimeQaSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketOnTimeQaSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    If $Data(^||OcuDocketOnTimeQaApplied) {
        Set ^OcuDocket.State("actionApplied") = ^||OcuDocketOnTimeQaApplied
    } Else {
        Kill ^OcuDocket.State("actionApplied")
    }
    Kill ^||OcuDocketOnTimeQaSteps, ^||OcuDocketOnTimeQaApplied, ^||OcuDocketOnTimeQaSaved
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Kill ^OcuDocket.State("actionApplied")
    Quit $$$OK
}

/// The marks of the six rows when the README's figure part (share, on-time or delivered) of the supplier at index (from 0) is
/// replaced by the value, with the cube's own counts as the engine file gives them. changed is 1 when an action has been applied.
ClassMethod MarksWithReadmeFigure(part As %String, index As %Integer, value As %String, changed As %Boolean = 0) As %String
{
    Set engine = ##class(OcuDocket.Test.Api.OnTimeCheckTest).DefaultEngine()
    Set suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers()
    Set context = ##class(OcuDocket.Test.Api.OnTimeCheckTest).DefaultContext()
    Set figures = {}.%FromJSON(engine.%ToJSON())
    Do figures.%Set("on-time." _ $ZConvert(suppliers.%Get(index).uid, "L") _ "." _ part, value)
    Set rows = ##class(OcuDocket.Test.Api.OnTimeCheckTest).RowsOf(##class(OcuDocket.Test.Api.OnTimeCheckTest).ValuesOf(engine, suppliers), figures, context)
    If changed Set ^OcuDocket.State("actionApplied") = 1
    Quit ##class(OcuDocket.Test.Api.OnTimeCheckTest).Marks(##class(OcuDocket.Api.Marks).Check(1, rows, context))
}

/// The README's figure of the supplier at index, as the engine file gives it.
ClassMethod ReadmeFigure(part As %String, index As %Integer) As %String
{
    Set engine = ##class(OcuDocket.Test.Api.OnTimeCheckTest).DefaultEngine()
    Quit engine.%Get("on-time." _ $ZConvert(##class(OcuDocket.Test.BI.OnTimeTest).Suppliers().%Get(index).uid, "L") _ "." _ part)
}

Method TestTheUnchangedReadmeMatchesEverySupplier()
{
    Set share = ..ReadmeFigure("share", 0)
    Do $$$AssertEquals(..MarksWithReadmeFigure("share", 0, share), "matches,matches,matches,matches,matches,matches", "the engine file's own figures match")
}

Method TestAChangedReadmeShareDiffersForThatSupplierOnly()
{
    Set share = ..ReadmeFigure("share", 3)
    Do $$$AssertEquals(..MarksWithReadmeFigure("share", 3, $Select(share = 50: 51, 1: 50)), "matches,matches,matches,differs,matches,matches", "the fourth supplier's README share alone differs")
}

Method TestAChangedReadmeOnTimeCountDiffersForThatSupplierOnly()
{
    Set count = ..ReadmeFigure("on-time", 0)
    Do $$$AssertEquals(..MarksWithReadmeFigure("on-time", 0, count + 1), "differs,matches,matches,matches,matches,matches", "the first supplier's README on-time count alone differs")
}

Method TestAChangedReadmeDeliveredCountDiffersForThatSupplierOnly()
{
    Set count = ..ReadmeFigure("delivered", 5)
    Do $$$AssertEquals(..MarksWithReadmeFigure("delivered", 5, count + 1), "matches,matches,matches,matches,matches,differs", "the sixth supplier's README delivered count alone differs")
}

Method TestAReadmeRowThatDiffersIsChangedOnceAnActionHasBeenApplied()
{
    Set share = ..ReadmeFigure("share", 2)
    Do $$$AssertEquals(..MarksWithReadmeFigure("share", 2, $Select(share = 50: 51, 1: 50), 1), "matches,matches,changed,matches,matches,matches", "the third supplier's row is changed, the others still match")
}

Method TestAReadmeFigureWithAnotherShapeOfTheSameNumberStillMatches()
{
    Set share = ..ReadmeFigure("share", 1)
    Do $$$AssertEquals(..MarksWithReadmeFigure("share", 1, share _ "0"), "matches,matches,matches,matches,matches,matches", "a README share written with a trailing zero is the same share")
}

}
