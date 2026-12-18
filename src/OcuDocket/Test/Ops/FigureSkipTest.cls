/// Pins the one line that says the figure comparison did not run (OcuDocket.Ops.Figures SkippedLine): its text; when SkipLine fills
/// it (for a generated dataset, and only when the package has no expected/<dataset>/<asOf>/ folder for it: never for a sourced
/// dataset such as the supplied one, and never for the second dataset, whose folder expected/second/2026-12-11/ holds one file per
/// owner); and that CompareFigures, with no figure to compare, writes it once for a generated dataset with no folder and never for
/// the supplied or the second dataset, and writes no CHECK line for it. It also pins that the repeat-install guard of CheckFigures
/// still stops a held instance of a generated dataset with no folder, and stops no held instance of the second dataset, and that
/// CompareFigures on the second dataset reads its files (a difference names expected/second/2026-12-11/step-1-engine.json). The
/// install-tier case second.sh pins the lines end to end, on a real install of the second dataset. It reads the package's own
/// expected/ and data/ folders, so it runs on a stack of the install tier (ci/tier.sh 2) and never on a development slot. The tests
/// that need a sourced or a generated dataset without reference figures write the manifest of data/zz-skip-sourced and
/// data/zz-skip-generated (copies of the supplied and the second dataset's manifests) and an empty expected/zz-skip-generated/ under
/// the package folder, and remove those three folders after every test, even after a failure. Four tests change the install's
/// record of the dataset, the as-of date and the steps for the length of the test (the comparison tests also write a temporary
/// file they delete), and the record is put back after every test.
Class OcuDocket.Test.Ops.FigureSkipTest Extends %UnitTest.TestCase
{

/// The install's record (the dataset, the as-of date and the steps) is put back as it was after each test.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Ops.FigureSkipTest).RemoveFolders()
    Kill ^||OcuDocketSkipSaved
    Merge ^||OcuDocketSkipSaved = ^OcuDocket.Config
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Ops.FigureSkipTest).RemoveFolders()
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketSkipSaved
    Kill ^||OcuDocketSkipSaved
    Quit $$$OK
}

/// The three folders of the tests that write one, under the package folder.
ClassMethod RemoveFolders()
{
    Set root = ##class(OcuDocket.Core.Config).PackageFolder()
    For folder = "data/zz-skip-sourced", "data/zz-skip-generated", "expected/zz-skip-generated" {
        If ##class(%File).DirectoryExists(root _ folder) Do ##class(%File).RemoveDirectoryTree(root _ folder)
    }
}

/// Writes the manifest of data/<id>/ as a copy of the manifest of the dataset from.
ClassMethod CopyManifest(id As %String, from As %String)
{
    Set root = ##class(OcuDocket.Core.Config).PackageFolder()
    Do ##class(%File).CreateDirectoryChain(root _ "data/" _ id)
    Do ##class(%File).CopyFile(root _ "data/" _ from _ "/manifest.json", root _ "data/" _ id _ "/manifest.json")
}

/// The exact line of the install, with the dataset's name as {dataset} and the as-of date as {asOf} (the owner-fixed text of the
/// story, written out here on purpose: the parameter is compared with it).
Method TestTheParameterIsTheLineTheStoryFixes()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.Figures", "SkippedLine"), "SKIP The figure comparison is skipped: the dataset {dataset} has no expected/ folder for {asOf}.", "the parameter holds the fixed text")
}

/// The second dataset has its folder for its snapshot date, with one file for each owner the install compares: it gets no line.
Method TestTheSecondDatasetWithItsExpectedFolderGetsNoLine()
{
    Set folder = ##class(OcuDocket.Core.Config).PackageFolder() _ "expected/second/2026-12-11"
    Do $$$AssertTrue(##class(%File).DirectoryExists(folder), "the package holds expected/second/2026-12-11")
    Set files = ##class(%ResultSet).%New("%File:FileSet")
    Do files.Execute(folder, "*", "Name")
    Set names = ""
    While files.Next() {
        Set names = names _ $Select(names = "": "", 1: ",") _ files.Get("ItemName")
    }
    Do $$$AssertEquals(names, "chase-overdue-shipments.json,move-suppliers.json,order-short-parts.json,pack-first-list.json,remove-expired-stock.json,shipping-rule.json,short-today.json,step-1-engine.json,step-2a-engine.json,step-3-engine.json,stop-buying.json", "exactly the eleven files")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Figures).SkipLine("second", "2026-12-11"), "", "no line")
}

/// The supplied dataset is sourced: it gets no line, with its folder for the as-of date and for another date that has none.
Method TestTheSuppliedDatasetGetsNoLineForItsDateOrForAnother()
{
    Do $$$AssertTrue(##class(%File).DirectoryExists(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/supplied"), "the package holds expected/supplied")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Figures).SkipLine("supplied", "2026-12-11"), "", "no line for its date")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Figures).SkipLine("supplied", "2026-12-20"), "", "no line for a date with no folder")
}

/// A sourced dataset with no expected/ folder at all behaves as it did before the second dataset: no line.
Method TestASourcedDatasetWithNoFiguresGetsNoLine()
{
    Do ..CopyManifest("zz-skip-sourced", "supplied")
    Set manifest = ""
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Dataset).Manifest("zz-skip-sourced", .manifest), "the copy's manifest is read, so the empty line is the sourced answer")
    Do $$$AssertNotTrue(##class(%File).DirectoryExists(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/zz-skip-sourced"), "the package has no expected/zz-skip-sourced folder")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Figures).SkipLine("zz-skip-sourced", "2026-12-11"), "", "no line")
}

/// A generated dataset whose expected/<id>/ folder exists but holds none for the as-of date gets the line; with the date's folder
/// it gets none.
Method TestAGeneratedDatasetWithAFolderButNoFolderForTheDateGetsTheLine()
{
    Set root = ##class(OcuDocket.Core.Config).PackageFolder()
    Do ..CopyManifest("zz-skip-generated", "second")
    Do ##class(%File).CreateDirectoryChain(root _ "expected/zz-skip-generated")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Figures).SkipLine("zz-skip-generated", "2026-12-11"), "SKIP The figure comparison is skipped: the dataset zz-skip-generated has no expected/ folder for 2026-12-11.", "the filled line")
    Do ##class(%File).CreateDirectoryChain(root _ "expected/zz-skip-generated/2026-12-11")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Figures).SkipLine("zz-skip-generated", "2026-12-11"), "", "no line with the date's folder")
}

/// A dataset with no readable manifest, or an id that is a path and not a plain name, gets no line, and no error.
Method TestADatasetWithNoManifestGetsNoLine()
{
    Do $$$AssertEquals(##class(OcuDocket.Ops.Figures).SkipLine("zz-skip-none", "2026-12-11"), "", "no line")
    Do $$$AssertEquals(##class(OcuDocket.Ops.Figures).SkipLine("../data/second", "2026-12-11"), "", "no line for an id that is a path to a real manifest")
}

/// The repeat-install guard (AR-15) is not weakened for a generated dataset with no folder: with the dataset recorded as
/// zz-skip-generated, and so no expected folder to read, an instance that held data before the install is stopped with the detail
/// that names the dataset and the as-of date, and a clean instance is not. The skip line is for the comparison after the load; the
/// gate before it keeps its stop.
Method TestAHeldInstanceOfAGeneratedDatasetWithNoFolderIsStillStoppedAndACleanOneIsNot()
{
    Do ..CopyManifest("zz-skip-generated", "second")
    Set ^OcuDocket.Config("dataset") = "zz-skip-generated"
    Set ^OcuDocket.Config("asOf") = "2026-12-11"
    Set ^OcuDocket.Config("steps") = "0 1"
    Set status = ##class(OcuDocket.Ops.Figures).CheckFigures(1)
    Do $$$AssertStatusNotOK(status, "a held instance of a generated dataset has no reference figure to be compared with")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "there are no reference figures for the dataset zz-skip-generated on 2026-12-11 to compare it with", "the stop names the dataset and the as-of date")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Figures).CheckFigures(0), "a clean instance of the dataset is not stopped")
}

/// A held instance of the second dataset is not stopped by the gate: with step 1 on, its step-1-engine.json is found.
Method TestAHeldInstanceOfTheSecondDatasetIsNotStopped()
{
    Set ^OcuDocket.Config("dataset") = "second"
    Set ^OcuDocket.Config("asOf") = "2026-12-11"
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Figures).CheckFigures(1), "a held instance of the second dataset finds its figures")
}

/// CompareFigures as the install runs it after the load, with step 0 alone on, so that no figure is compared: what it writes holds
/// the skip line once for a generated dataset with no folder, and never for the supplied dataset (sourced, with its folder) or the
/// second dataset (generated, with its folder), and no CHECK figure line for any of them.
Method TestCompareFiguresWritesTheSkipLineOnlyForAGeneratedDatasetWithNoFolder()
{
    Do ..CopyManifest("zz-skip-generated", "second")
    Set ^OcuDocket.Config("steps") = "0"
    Set ^OcuDocket.Config("asOf") = "2026-12-11"
    For dataset = "supplied", "second", "zz-skip-generated" {
        Set ^OcuDocket.Config("dataset") = dataset
        Set status = ..Compared(.output)
        Do $$$AssertStatusOK(status, dataset _ ": the comparison runs")
        Do $$$AssertNotTrue(output [ " says", dataset _ ": no figure is compared with step 0 alone")
        Do $$$AssertNotTrue(output [ "CHECK The figure", dataset _ ": no CHECK line is written for the figures")
        Set want = $Select(dataset = "zz-skip-generated": 1, 1: 0)
        Do $$$AssertEquals($Length(output, "SKIP The figure comparison is skipped:") - 1, want, dataset _ ": the skip line is written " _ want _ " time(s)")
    }
}

/// CompareFigures on the second dataset reads its files: with step 1 on and the stack's supplied tables, it stops at a figure that
/// differs, the stop names expected/second/2026-12-11/step-1-engine.json, and no SKIP line is written.
Method TestCompareFiguresOnTheSecondDatasetReadsItsFiles()
{
    Set ^OcuDocket.Config("dataset") = "second"
    Set ^OcuDocket.Config("asOf") = "2026-12-11"
    Set ^OcuDocket.Config("steps") = "0 1"
    Set status = ..Compared(.output)
    Do $$$AssertStatusNotOK(status, "the stack's tables are not the second dataset's, so a figure differs")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "expected/second/2026-12-11/step-1-engine.json", "the stop names the file of the second dataset")
    Do $$$AssertNotTrue(output [ "SKIP", "no SKIP line is written")
}

/// Runs CompareFigures with its output going to a temporary file, which it deletes after; returns the status and, in output, what
/// the call wrote.
ClassMethod Compared(Output output As %String) As %Status
{
    Set output = "", io = $IO, status = $$$OK
    Set file = ##class(%File).TempFilename("txt")
    Open file:("WNS"):5
    If '$Test Quit $$$ERROR($$$GeneralError, "The file " _ file _ " cannot be opened.")
    Try {
        Use file
        Set status = ##class(OcuDocket.Ops.Figures).CompareFigures()
    } Catch exception {
        Set status = exception.AsStatus()
    }
    Use io
    Close file
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(file)
    Set output = $Select(stream.Size > 0: stream.Read(stream.Size), 1: "")
    Kill stream
    Do ##class(%File).Delete(file)
    Quit status
}

}
