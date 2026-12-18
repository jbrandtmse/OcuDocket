/// Pins the owners of the install's figure gate (OcuDocket.Ops.Figures.CheckFigures) by running it, not by reading its source:
/// with step 1 on the gate finds the engine file of step 1 (step-1-engine.json) in the package's expected/ folder and lets a held
/// instance through; with step 1 off it finds none and stops a held instance. The first test pins the files of that folder, so the
/// other two pass for the gate's reasons only. It needs an instance that holds the Python packages
/// and the copied expected/ folder, and it changes the install's record of the steps for the length of each test, so it runs on
/// the stacks of the install tier (ci/tier.sh 2) and never on a development slot.
Class OcuDocket.Test.Ops.FigureGateTest Extends %UnitTest.TestCase
{

/// The install's record is put back as it was after each test.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketGateSaved
    Merge ^||OcuDocketGateSaved = ^OcuDocket.Config
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketGateSaved
    Kill ^||OcuDocketGateSaved
    Quit $$$OK
}

/// The package holds only fifteen expected files of the as-of date: backtest.json, the back-test's figures (read by the README check
/// and the tool's tests), the engine files of step 1, of step 2a and of step 3 (step-1-engine.json, step-2a-engine.json and
/// step-3-engine.json, the engine owner's), chase-overdue-shipments.json, the step 3 chase overdue shipments job's, humidity.json, the Humidity area's (the recorded weather sample's humid period),
/// move-suppliers.json, the step 3 move suppliers kind's, order-short-parts.json, the step 3 order short parts kind's, pack-first-list.json, the pack-first list's, remove-expired-stock.json, the step 2a job's, shipping-rule.json, the step 2a
/// shipping rule kind's, short-today.json, the step 3 short today kind's, soft-goods.json, the soft goods step's (read by task check 3
/// and python/tests/test_soft_goods_figures.py), stop-buying.json, the step 2a stop buying kind's, and tableau-views.json, the Tableau views' reference
/// figures (OcuDocket.Test.BI.TableauViewsTest reads this installed copy through OcuDocket.Api.Marks.Expected;
/// ci/install-tier/tableau.sh and python/tests/test_tableau_views.py read the tree's). No plug-in or engine owner is named
/// backtest, humidity, soft-goods or tableau-views, so the gate never reads those files; the gate reads the jobs' and the kinds' files only with step 2a
/// on, when the plug-in scan lists them. With the shipped steps (0) the scan lists no plug-in. A later file has to be named here,
/// so that it is not added by accident.
Method TestThePackageHoldsNoExpectedFileButTheEngineFiles()
{
    Set folder = ##class(OcuDocket.Core.Config).PackageFolder() _ "expected/supplied/" _ ##class(OcuDocket.Core.Config).AsOf() _ "/"
    Do $$$AssertTrue(##class(%File).Exists(folder _ "step-1-engine.json"), "the engine file of the as-of date is installed")
    Set rs = ##class(%File).FileSetFunc(folder, "*.json")
    While rs.%Next() {
        Set names(##class(%File).GetFilename(rs.Name)) = ""
    }
    Set held = "", name = ""
    For {
        Set name = $Order(names(name))
        Quit:name=""
        Set held = held _ $Select(held = "": "", 1: " ") _ name
    }
    Do $$$AssertEquals(held, "backtest.json chase-overdue-shipments.json humidity.json move-suppliers.json order-short-parts.json pack-first-list.json remove-expired-stock.json shipping-rule.json short-today.json soft-goods.json step-1-engine.json step-2a-engine.json step-3-engine.json stop-buying.json tableau-views.json", "the date's expected files are the back-test's, the chase overdue shipments job's, the Humidity area's, the pack-first list's, the remove-expired-stock job's, the shipping rule, short today, move suppliers, order short parts and stop buying kinds', the soft goods step's, the Tableau views' and the three engine files, and no other")
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Plugins(.list), "the plug-in scan runs")
    Do $$$AssertEquals(list.%Size(), 0, "and finds no plug-in")
}

Method TestWithStep1OnAHeldInstanceFindsTheEngineFileAndIsNotStopped()
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Figures).CheckFigures(1), "the engine owner of step 1 has a file, so a held instance has a figure to be compared with")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Figures).CheckFigures(0), "a clean instance is not stopped either")
}

Method TestWithStep1OffAHeldInstanceFindsNoFileAndIsStopped()
{
    Set ^OcuDocket.Config("steps") = "0"
    Set status = ##class(OcuDocket.Ops.Figures).CheckFigures(1)
    Do $$$AssertStatusNotOK(status, "with only step 0 on nothing of step-1-engine is read, so a held instance has nothing to be compared with")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "there are no reference figures", "and the stop says so")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Figures).CheckFigures(0), "a clean instance is not stopped")
}

}
