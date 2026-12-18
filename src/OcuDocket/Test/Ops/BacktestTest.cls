/// Pins OcuDocket.Ops.Backtest.Result, the answer the README command prints (docs/readme/70-back-test.md), on an instance that
/// holds the Python packages, the copied expected/ folder and the verified CSV files of the installed dataset. The figures are read
/// from the installed copy of expected/<dataset>/<snapshot date>/backtest.json, never written here. The printed lines of Run, the README
/// command itself and the could-not-run line are pinned by ci/tier2/backtest.test.sh. It changes no state, but it needs the
/// install tier's stack, so it runs on a throwaway stack and never on a development slot.
Class OcuDocket.Test.Ops.BacktestTest Extends %UnitTest.TestCase
{

/// The figures object of the installed expected file of the installed dataset's snapshot date (the back-test does not depend on
/// the as-of date), or "" when the file cannot be read.
ClassMethod Figures() As %DynamicObject
{
    Set dataset = ##class(OcuDocket.Core.Config).Dataset()
    Set file = ##class(OcuDocket.Core.Config).PackageFolder() _ "expected/" _ dataset _ "/" _ ##class(OcuDocket.Core.Config).ManifestAsOf(dataset) _ "/backtest.json"
    If '##class(%File).Exists(file) Quit ""
    Set stream = ##class(%Stream.FileCharacter).%New()
    Set sc = stream.LinkToFile(file)
    If $$$ISERR(sc) Quit ""
    Set data = {}.%FromJSON(stream)
    Quit data.%Get("figures")
}

/// The tool's answer for the installed dataset: the delivered count and the three estimates, in order, each with the label of the
/// README table and the error of the expected file.
Method TestTheInstalledDatasetGivesTheCountAndTheThreeErrorsOfTheExpectedFile()
{
    Set figures = ..Figures()
    If '$IsObject(figures) {
        Do $$$AssertFailure("the installed copy of backtest.json for the snapshot date can be read")
        Quit
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Backtest).Result("", .result), "the back-test runs on the installed dataset")
    If '$IsObject(result) {
        Do $$$AssertFailure("the answer is an object")
        Quit
    }
    Do $$$AssertEquals(result.shipments, figures.%Get("backtest.delivered"), "the delivered shipments are the file's count")
    Do $$$AssertEquals(result.estimates.%Size(), 3, "three estimates")
    Set labels = $ListBuild("Ship date plus 3 days", "ETA field", "Requested delivery date")
    Set names = $ListBuild("backtest.ship-date-plus-3", "backtest.eta", "backtest.requested")
    For i = 1:1:3 {
        Set estimate = result.estimates.%Get(i - 1)
        Do $$$AssertEquals(estimate.figure, $List(names, i), "estimate " _ i _ " is " _ $List(names, i))
        Do $$$AssertEquals(estimate.label, $List(labels, i), "estimate " _ i _ " has the label of the README table")
        Do $$$AssertEquals(estimate.error, figures.%Get($List(names, i)), "the error of " _ $List(names, i) _ " is the file's")
    }
}

/// With no dataset named, the installed one is read: the answer is the one a named installed dataset gives.
Method TestNoDatasetNamedReadsTheInstalledDataset()
{
    Set installed = ##class(OcuDocket.Core.Config).Dataset()
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Backtest).Result("", .byDefault), "the default is answered")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Backtest).Result(installed, .named), "the installed dataset is answered by name")
    Do $$$AssertTrue($IsObject(byDefault) && $IsObject(named), "both answers are objects")
    If $IsObject(byDefault) && $IsObject(named) Do $$$AssertEquals(byDefault.%ToJSON(), named.%ToJSON(), "the two answers are the same")
}

/// A dataset that is not installed is an error status with plain text and an empty answer; nothing is thrown.
Method TestADatasetThatIsNotInstalledIsAnErrorStatusWithPlainText()
{
    Set result = "kept"
    Set sc = ##class(OcuDocket.Ops.Backtest).Result("nosuch", .result)
    Do $$$AssertStatusNotOK(sc, "the back-test cannot run on a dataset that is not installed")
    Do $$$AssertEquals(result, "", "the answer is empty")
    Set text = $SYSTEM.Status.GetOneStatusText(sc)
    Do $$$AssertTrue(text '= "", "the status has a text")
    Do $$$AssertNotTrue($Extract(text, 1, 7) = "ERROR #", "the text carries no ERROR # prefix")
    Do $$$AssertTrue(text [ "nosuch", "the text names the dataset that was asked for, not the installed one")
}

}
