/// Pins that the constant statements of OcuDocket.Flow.Lists.TableRows read what the recompute's SQL reader reads (AD-21): through
/// the bridge, ocudocket_io.agreement:lists_differences reads every table of the dataset's manifest and the stored readings through
/// both readers and compares them row by row, every cell with the agreement's own rule (230 and 230.0 are one number), so a literal
/// that drifts from the table's statement, or a wrong select mode, is a difference here. STACK ONLY, NEVER A DEVELOPMENT SLOT: it
/// loads the step 1 declarations (the readings object exists) and puts the install record back.
Class OcuDocket.Test.Flow.ListsReaderTest Extends %UnitTest.TestCase
{

Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).LoadHeads()
    If $$$ISERR(sc) {
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).UnloadHeads()
        Quit sc
    }
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If ..Ready Do ##class(OcuDocket.Test.Product.IssueKpiFixture).UnloadHeads()
    Quit $$$OK
}

Method TestTheListsReaderGivesTheRowsOfTheSqlReaderCellForCell()
{
    Do $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
    If '..Ready Quit
    Set readings = ##class(OcuDocket.Flow.Recompute).Readings()
    Do $$$AssertTrue($IsObject(readings), "the readings object is loaded, so the readings are read too")
    Set folder = ##class(OcuDocket.Product.Dataset).Folder(##class(OcuDocket.Core.Config).Dataset())
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.agreement:lists_differences", [(folder), (readings)], .answer), "the comparison ran")
    Do $$$AssertEquals(answer.differences.%Size(), 0, "no difference: " _ answer.differences.%ToJSON())
    Do $$$AssertEquals(answer.tables, ..ManifestTables(folder) + 1, "every table of the manifest and the readings were compared")
    Do $$$AssertTrue(answer.rows >= ..ManifestRows(folder), "at least the rows the manifest counts were read")
}

/// The manifest's entries.
ClassMethod Entries(folder As %String) As %DynamicArray
{
    Set stream = ##class(%Stream.FileCharacter).%New()
    $$$ThrowOnError(stream.LinkToFile(##class(%File).NormalizeFilename("manifest.json", folder)))
    Quit {}.%FromJSON(stream).files
}

/// The number of tables the manifest names.
ClassMethod ManifestTables(folder As %String) As %Integer
{
    Quit ..Entries(folder).%Size()
}

/// The sum of the rows the manifest counts.
ClassMethod ManifestRows(folder As %String) As %Integer
{
    Set sum = 0
    Set iterator = ..Entries(folder).%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        Set sum = sum + entry.rows
    }
    Quit sum
}

}
