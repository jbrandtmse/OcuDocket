/// Pins the pure part of OcuDocket.Product.Dataset: what Plan() decides from the counts, which checks pass before the first
/// difference, the folder, and the stop message. It reads no table, writes no row and calls no loader: the manifest and the
/// counts are held in memory. The file-row tests write small CSV files into a temporary folder that each test removes. The load itself runs in the install tier's throwaway instances.
Class OcuDocket.Test.Product.DatasetTest Extends %UnitTest.TestCase
{

/// A manifest of three main tables (3, 10 and 5 rows) and a bill of materials table (39 rows), in that order.
ClassMethod Manifest() As %DynamicObject
{
    Quit {}.%FromJSON("{""files"":[" _
        "{""file"":""a.csv"",""table"":""SC_Data.Alpha"",""rows"":3,""loader"":""LoadData""}," _
        "{""file"":""b.csv"",""table"":""SC_Data.Beta"",""rows"":10,""loader"":""LoadData""}," _
        "{""file"":""c.csv"",""table"":""SC_Data.Gamma"",""rows"":5,""loader"":""LoadData""}," _
        "{""file"":""bom.csv"",""table"":""SC_Data.BOM"",""rows"":39,""loader"":""LoadBOM""}]}")
}

/// The counts of the four tables, in manifest order.
ClassMethod Counts(ByRef counts, a As %Integer, b As %Integer, c As %Integer, bom As %Integer)
{
    Kill counts
    Set counts("SC_Data.Alpha") = a, counts("SC_Data.Beta") = b, counts("SC_Data.Gamma") = c, counts("SC_Data.BOM") = bom
}

Method TestPlanLoadsWhatIsMissing()
{
    Set manifest = ..Manifest()
    Do ..Counts(.counts, 0, 0, 0, 0)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "all", "every table empty: load everything")
    Do ..Counts(.counts, 0, 0, 0, 39)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "main", "main tables empty, bill of materials at its count: load the main tables only")
    Do ..Counts(.counts, 3, 10, 5, 0)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "bom", "main tables at their counts, bill of materials empty: load the bill of materials only")
    Do ..Counts(.counts, 3, 10, 5, 39)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "none", "every table at its count: load nothing")
}

Method TestPlanRefusesAnyOtherState()
{
    Set manifest = ..Manifest()
    Do ..Counts(.counts, 3, 0, 5, 0)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "refuse:SC_Data.Beta", "main tables mixed, the first at its count: the first table that is not")
    Do ..Counts(.counts, 0, 10, 0, 0)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "refuse:SC_Data.Beta", "main tables mixed, the first empty: the first table that is not")
    Do ..Counts(.counts, 2, 10, 5, 0)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "refuse:SC_Data.Alpha", "a main table at another count")
    Do ..Counts(.counts, 3, 10, 5, 7)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "refuse:SC_Data.BOM", "a bill of materials that is neither empty nor at its count")
    Do ..Counts(.counts, 0, 0, 0, 7)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "refuse:SC_Data.BOM", "empty main tables and a bill of materials at another count")
}

Method TestFirstDifferenceStopsAtTheFirstOne()
{
    Set manifest = ..Manifest()
    Do ..Counts(.counts, 3, 11, 5, 39)
    Set first = ##class(OcuDocket.Product.Dataset).FirstDifference(manifest, .counts, .passed)
    Do $$$AssertEquals(first, "SC_Data.Beta", "the middle table is the first difference")
    Do $$$AssertEquals(passed, 1, "one check passed before it")
    Do $$$AssertEquals($Get(passed(1)), "SC_Data.Alpha", "the check before it is listed")
    Do $$$AssertEquals($Data(passed(2)), 0, "no check after the difference is listed")
    Do $$$AssertEquals($Data(passed(3)), 0, "no later table is listed")
}

Method TestFirstDifferenceOfAnEmptyBillOfMaterials()
{
    Set manifest = ..Manifest()
    Do ..Counts(.counts, 3, 10, 5, 0)
    Set first = ##class(OcuDocket.Product.Dataset).FirstDifference(manifest, .counts, .passed)
    Do $$$AssertEquals(first, "SC_Data.BOM", "a bill of materials at 0 after the load fails on its own table")
    Do $$$AssertEquals(passed, 3, "the three main tables passed")
}

Method TestFirstDifferenceOfAMatchingDataset()
{
    Set manifest = ..Manifest()
    Do ..Counts(.counts, 3, 10, 5, 39)
    Set first = ##class(OcuDocket.Product.Dataset).FirstDifference(manifest, .counts, .passed)
    Do $$$AssertEquals(first, "", "no difference")
    Do $$$AssertEquals(passed, 4, "every table passed")
    Do $$$AssertEquals(passed(4), "SC_Data.BOM", "in manifest order")
}

/// (QA) A manifest of one main table and no bill of materials: nothing in the plan can wait for a bill of materials.
ClassMethod SingleManifest() As %DynamicObject
{
    Quit {}.%FromJSON("{""files"":[{""file"":""a.csv"",""table"":""SC_Data.Alpha"",""rows"":3,""loader"":""LoadData""}]}")
}

Method TestPlanOfADatasetWithNoBillOfMaterials()
{
    Set manifest = ..SingleManifest()
    Kill counts
    Set counts("SC_Data.Alpha") = 0
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "main", "the one table empty: load it, and no bill of materials step is planned")
    Set counts("SC_Data.Alpha") = 3
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "none", "the one table at its count: load nothing")
    Set counts("SC_Data.Alpha") = 2
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "refuse:SC_Data.Alpha", "the one table at another count: refuse")
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).BomCount(manifest, .counts), -1, "no bill of materials table: the count is -1")
}

Method TestPlanReadsAMissingCountAsEmpty()
{
    Set manifest = ..Manifest()
    Kill counts
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Plan(manifest, .counts), "all", "no count at all is read as every table empty")
}

Method TestFirstDifferenceAtEitherEnd()
{
    Set manifest = ..Manifest()
    Do ..Counts(.counts, 4, 10, 5, 39)
    Set first = ##class(OcuDocket.Product.Dataset).FirstDifference(manifest, .counts, .passed)
    Do $$$AssertEquals(first, "SC_Data.Alpha", "the first table differs: it is named")
    Do $$$AssertEquals(passed, 0, "no check passed")
    Do $$$AssertEquals($Data(passed(1)), 0, "and none is listed")
    Do ..Counts(.counts, 3, 10, 5, 38)
    Set first = ##class(OcuDocket.Product.Dataset).FirstDifference(manifest, .counts, .passed)
    Do $$$AssertEquals(first, "SC_Data.BOM", "the last table differs: it is named")
    Do $$$AssertEquals(passed, 3, "the three before it passed")
    Do $$$AssertEquals($Data(passed(4)), 0, "and the last is not listed")
    Kill counts
    Set first = ##class(OcuDocket.Product.Dataset).FirstDifference(manifest, .counts, .passed)
    Do $$$AssertEquals(first, "SC_Data.Alpha", "no count at all differs from every table's rows")
}

Method TestEntryOfAndBomCount()
{
    Set manifest = ..Manifest()
    Set entry = ##class(OcuDocket.Product.Dataset).EntryOf(manifest, "SC_Data.Gamma")
    Do $$$AssertEquals(entry.file, "c.csv", "the entry of a table is its own, not a neighbor's")
    Do $$$AssertEquals(entry.rows, 5, "with its own rows")
    Set entry = ##class(OcuDocket.Product.Dataset).EntryOf(manifest, "SC_Data.BOM")
    Do $$$AssertEquals(entry.loader, "LoadBOM", "the last table's entry is found")
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).EntryOf(manifest, "SC_Data.Nothing"), "", "a table that is not in the manifest has no entry")
    Do ..Counts(.counts, 3, 10, 5, 12)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).BomCount(manifest, .counts), 12, "the bill of materials count is the count of the table whose loader is LoadBOM")
}

Method TestRefusalNamesTheTableTheMessageFills()
{
    Set manifest = ..Manifest()
    Do ..Counts(.counts, 3, 0, 5, 0)
    Set plan = ##class(OcuDocket.Product.Dataset).Plan(manifest, .counts)
    Set entry = ##class(OcuDocket.Product.Dataset).EntryOf(manifest, $Piece(plan, ":", 2))
    Set text = ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "OtherStateTable"), entry)
    Do $$$AssertEquals(text, "The first table that does not match is SC_Data.Beta.", "the refusal's last sentence names the first table that does not match: " _ text)
    Set text = ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "NoDatasetMessage"), "", "", "second")
    Do $$$AssertTrue(($Find(text, "dataset second ") > 0) && ($Find(text, "{") = 0), "the no-dataset message names the id and leaves no placeholder: " _ text)
}

Method TestFolderIsUnderTheManagerDirectory()
{
    Set folder = ##class(OcuDocket.Product.Dataset).Folder("supplied")
    Set sep = $Extract(folder, *)
    Do $$$AssertEquals($Extract(folder, *-$Length("ocudocket" _ sep _ "data" _ sep _ "supplied" _ sep) + 1, *), "ocudocket" _ sep _ "data" _ sep _ "supplied" _ sep, "the folder ends with ocudocket/data/<id>/")
    Do $$$AssertEquals($Extract(folder, 1, $Length($SYSTEM.Util.ManagerDirectory())), $SYSTEM.Util.ManagerDirectory(), "it starts at the manager directory")
}

Method TestFetchedFilesAreUnderTheManagerDirectory()
{
    Set manager = $SYSTEM.Util.ManagerDirectory()
    Set fetch = ##class(OcuDocket.Product.Dataset).FetchFolder("supplied")
    Set files = ##class(OcuDocket.Product.Dataset).FilesFolder("supplied")
    Set sep = $Extract(fetch, *)
    Set tail = "ocudocket" _ sep _ "fetched" _ sep _ "supplied" _ sep
    Do $$$AssertEquals($Extract(fetch, *-$Length(tail) + 1, *), tail, "the fetch folder ends with ocudocket/fetched/<id>/")
    Do $$$AssertEquals($Extract(fetch, 1, $Length(manager)), manager, "and starts at the manager directory")
    Do $$$AssertEquals(files, fetch _ "load" _ sep, "the loader's folder is load/ in the fetch folder")
    Do $$$AssertEquals($Extract(##class(OcuDocket.Product.Dataset).Folder("supplied"), 1, $Length(manager)), manager, "the manifest's folder stays where it was")
    Do $$$AssertNotEquals(##class(OcuDocket.Product.Dataset).Folder("supplied"), files, "and is not the folder of the fetched files")
}

Method TestFetchMessagesNameTheFileAndItsAddress()
{
    Set problem = {"file":"salesOrders.csv","path":"dataset/salesOrders.csv","url":"https://example.invalid/the-address","problem":"hash"}
    Set hash = ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "HashMessage"), problem)
    Set failed = ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "FetchFailedMessage"), problem)
    Do $$$AssertTrue(($Find(hash, "dataset/salesOrders.csv") > 0) && ($Find(hash, "https://example.invalid/the-address") > 0) && ($Find(hash, "SHA-256 differs") > 0), "the hash message names the path and the address: " _ hash)
    Do $$$AssertTrue(($Find(failed, "dataset/salesOrders.csv") > 0) && ($Find(failed, "https://example.invalid/the-address") > 0) && ($Find(failed, "internet access to github.com") > 0), "the fetch-failed message names the path, the address and the need for internet access: " _ failed)
    Do $$$AssertEquals($Find(hash _ failed, "{"), 0, "no placeholder is left in either text")
    Do $$$AssertEquals($Extract(hash, 1, 29) _ $Extract(failed, 1, 29), "OcuDocket was not installed: " _ "OcuDocket was not installed: ", "both messages start as the earlier stop messages do")
}

/// ProblemText picks the stop text of each problem kind of the fetch and fills in the path and the URL: a hash problem and a fetch
/// problem as before, and a copy problem (the write of a generated dataset's file into load/) with its own text, which names the path
/// and no network address.
Method TestProblemTextGivesEachKindItsOwnText()
{
    Set base = {"file":"carriers.csv","path":"load/carriers.csv","url":"","problem":"copy"}
    Set copy = ##class(OcuDocket.Product.Dataset).ProblemText(base)
    Do $$$AssertEquals(copy, "OcuDocket was not installed: the install could not write load/carriers.csv while it copied the dataset's files from the dataset's own folder.", "the copy text")
    Do $$$AssertEquals($Find(copy, "github.com"), 0, "the copy text names no network")
    Do $$$AssertEquals($Find(copy, "{"), 0, "no placeholder is left")
    Set same = {"file":"salesOrders.csv","path":"dataset/salesOrders.csv","url":"https://example.invalid/the-address"}
    Set same.problem = "fetch"
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).ProblemText(same), ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "FetchFailedMessage"), same), "the fetch text is as before")
    Do $$$AssertTrue(##class(OcuDocket.Product.Dataset).ProblemText(same) [ "internet access to github.com", "and says internet access")
    Set same.problem = "hash"
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).ProblemText(same), ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "HashMessage"), same), "the hash text is as before")
}

Method TestMessagesNameTheCause()
{
    Do $$$AssertTrue($Find($Parameter("OcuDocket.Product.Dataset", "OtherStateMessage"), "clean instance of the required image") > 0, "the stop message says to install on a clean instance of the required image")
    Do $$$AssertTrue($Find($Parameter("OcuDocket.Product.Dataset", "OtherStateMessage"), "containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3") > 0, "and names the image")
    Set entry = ..Manifest().files.%Get(1)
    Set text = ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "CheckFailedMessage"), entry, 9)
    Do $$$AssertTrue(($Find(text, "SC_Data.Beta") > 0) && ($Find(text, "b.csv") > 0) && ($Find(text, " 9 ") > 0) && ($Find(text, " 10.") > 0), "the failed-check message names the table, its file, the count found and the manifest's count: " _ text)
    Set line = ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "CheckLine"), entry)
    Do $$$AssertEquals($Extract(line, 1, 6), "CHECK ", "a passed check starts with CHECK and a space")
    Do $$$AssertTrue($Find(line, "SC_Data.Beta") > 0, "and names the table")
    Do $$$AssertEquals($Find(text _ line, "{"), 0, "no placeholder is left in either text")
}

Method TestManifestFindsNoDataset()
{
    Set sc = ##class(OcuDocket.Product.Dataset).Manifest("no-such-dataset", .manifest)
    Do $$$AssertTrue($$$ISERR(sc), "a dataset with no manifest is an error")
    Do $$$AssertTrue($Find($System.Status.GetErrorText(sc), "no-such-dataset") > 0, "the message names the id")
    Set sc = ##class(OcuDocket.Product.Dataset).Manifest("../x", .manifest)
    Do $$$AssertTrue($$$ISERR(sc), "an id that is not a plain name is an error")
}

Method TestAnIdIsAPlainName()
{
    Do $$$AssertTrue(##class(OcuDocket.Product.Dataset).IsPlainId("supplied"), "a name")
    Do $$$AssertTrue(##class(OcuDocket.Product.Dataset).IsPlainId("generated-2_a"), "a name with a hyphen, an underscore and a digit")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsPlainId("../x"), "a path up is not an id")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsPlainId("a/b"), "a path down is not an id")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsPlainId(""), "an empty id is not an id")
}

Method TestAManifestNeedsCompleteEntries()
{
    Do $$$AssertTrue(##class(OcuDocket.Product.Dataset).IsManifest(..Manifest()), "the manifest of three main tables and a bill of materials is usable")
    Set empty = {"files":[]}
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsManifest(empty), "an empty files list is not")
    Set notList = {"files":"x"}
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsManifest(notList), "a files value that is not a list is not")
    Set noFiles = {}
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsManifest(noFiles), "an object with no files is not")
    Set whole = {"file":"a.csv","table":"SC_Data.Alpha","rows":3,"loader":"LoadData"}
    Do $$$AssertTrue(##class(OcuDocket.Product.Dataset).IsEntry(whole), "a complete entry")
    Set outside = {"file":"a.csv","table":"Alpha","rows":3,"loader":"LoadData"}
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsEntry(outside), "a table outside SC_Data is not an entry")
    Set unknown = {"file":"a.csv","table":"SC_Data.Alpha","rows":3,"loader":"Other"}
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsEntry(unknown), "an unknown loader is not an entry")
    Set text = {"file":"a.csv","table":"SC_Data.Alpha","rows":"3","loader":"LoadData"}
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsEntry(text), "rows that are not a number are not an entry")
    Set noFile = {"table":"SC_Data.Alpha","rows":3,"loader":"LoadData"}
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Dataset).IsEntry(noFile), "an entry with no file is not an entry")
}

Method TestEveryManifestEntryCaseGivesItsUsableValue()
{
    Set stream = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||ManifestEntryCases").Data
    Set cases = [].%FromJSON(stream)
    Do $$$AssertTrue(cases.%Size() > 20, "the table holds its cases")
    For i = 0:1:cases.%Size() - 1 {
        Set row = cases.%Get(i)
        Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).IsEntry(row.entry) + 0, row.usable + 0, row.%Get("case"))
    }
}

/// The cases of the manifest entry rule, shared with python/tests/test_readers.py, which reads this block from the class source:
/// each is {"case", "entry", "usable"}. OcuDocket.Product.Dataset.IsEntry and ocudocket_io.manifest.is_entry both give "usable".
XData ManifestEntryCases [ MimeType = application/json ]
{
[
    {"case": "a complete entry", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 3, "loader": "LoadData"}, "usable": true},
    {"case": "a bill of materials entry", "entry": {"file": "bom.csv", "table": "SC_Data.BOM", "rows": 39, "loader": "LoadBOM"}, "usable": true},
    {"case": "no rows", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 0, "loader": "LoadData"}, "usable": true},
    {"case": "extra path and sha256 keys", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 3, "loader": "LoadData", "path": "dataset/a.csv", "sha256": "0000000000000000000000000000000000000000000000000000000000000000"}, "usable": true},
    {"case": "a digit after the first letter", "entry": {"file": "a.csv", "table": "SC_Data.Supply2", "rows": 3, "loader": "LoadData"}, "usable": true},
    {"case": "a digit first", "entry": {"file": "a.csv", "table": "SC_Data.2x", "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "no table name", "entry": {"file": "a.csv", "table": "SC_Data.", "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "an underscore in the name", "entry": {"file": "a.csv", "table": "SC_Data.A_B", "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "a letter that is not ASCII", "entry": {"file": "a.csv", "table": "SC_Data.Caf\u00e9", "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "a table outside SC_Data", "entry": {"file": "a.csv", "table": "Other.Thing", "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "a table that is not text", "entry": {"file": "a.csv", "table": 7, "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "a lowercase loader", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 3, "loader": "loaddata"}, "usable": false},
    {"case": "an unknown loader", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 3, "loader": "Other"}, "usable": false},
    {"case": "no loader", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 3}, "usable": false},
    {"case": "no file", "entry": {"table": "SC_Data.Alpha", "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "a file that is a number", "entry": {"file": 12, "table": "SC_Data.Alpha", "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "rows true", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": true, "loader": "LoadData"}, "usable": false},
    {"case": "rows as text", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": "12", "loader": "LoadData"}, "usable": false},
    {"case": "rows below 0", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": -1, "loader": "LoadData"}, "usable": false},
    {"case": "rows with a fraction", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 1.5, "loader": "LoadData"}, "usable": false},
    {"case": "rows written 3.0", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 3.0, "loader": "LoadData"}, "usable": false},
    {"case": "rows written with an exponent", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 1e2, "loader": "LoadData"}, "usable": false},
    {"case": "rows written -0", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": -0, "loader": "LoadData"}, "usable": true},
    {"case": "rows written with a capital E", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": 1E2, "loader": "LoadData"}, "usable": false},
    {"case": "a table name that ends in a new line", "entry": {"file": "a.csv", "table": "SC_Data.Alpha\n", "rows": 3, "loader": "LoadData"}, "usable": false},
    {"case": "rows null", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "rows": null, "loader": "LoadData"}, "usable": false},
    {"case": "no rows key", "entry": {"file": "a.csv", "table": "SC_Data.Alpha", "loader": "LoadData"}, "usable": false},
    {"case": "an entry that is text", "entry": "a.csv", "usable": false},
    {"case": "an entry that is a number", "entry": 5, "usable": false},
    {"case": "an entry that is a list", "entry": ["a.csv", "SC_Data.Alpha", 3, "LoadData"], "usable": false},
    {"case": "an entry that is null", "entry": null, "usable": false}
]
}

/// The folder of the data files that the file-row tests write, removed after each test. It is empty until a test makes it.
Property Folder As %String;

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Folder '= "" && ##class(%File).DirectoryExists(..Folder) Do ##class(%File).RemoveDirectoryTree(..Folder)
    Set ..Folder = ""
    Quit $$$OK
}

/// A temporary stream of the text.
ClassMethod Text(text As %String) As %Stream.TmpCharacter
{
    Set stream = ##class(%Stream.TmpCharacter).%New()
    Do stream.Write(text)
    Quit stream
}

/// Writes the files of a new folder, each as name > text, and returns the folder.
Method Write(ByRef files) As %String
{
    If ..Folder '= "" Do ##class(%File).RemoveDirectoryTree(..Folder)
    Set temporary = ##class(%File).TempFilename("dir")
    Do ##class(%File).Delete(temporary)
    Set ..Folder = ##class(%File).NormalizeDirectory(temporary)
    Do ##class(%File).CreateDirectoryChain(..Folder)
    Set name = ""
    For {
        Set name = $Order(files(name))
        If name = "" Quit
        Set stream = ##class(%Stream.FileCharacter).%New()
        $$$ThrowOnError(stream.LinkToFile(..Folder _ name))
        Do stream.Write(files(name))
        $$$ThrowOnError(stream.%Save())
    }
    Quit ..Folder
}

Method TestRecordsAreTheRowsBelowTheHeader()
{
    Set cr = $Char(13, 10)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Records(..Text("h,x" _ cr _ "1,a" _ cr _ "2,b" _ cr)), 2, "a header and two rows with CR LF line ends")
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Records(..Text("h" _ $Char(10) _ "1" _ $Char(10) _ "2")), 2, "line feeds only, and no line end after the last row: the last row counts")
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Records(..Text("h,x" _ cr)), 0, "a header and no row")
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Records(..Text("")), 0, "an empty file holds no row")
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Records(..Text("h" _ cr _ cr _ "1" _ cr _ "   " _ cr _ "2" _ cr _ cr)), 2, "a line with nothing on it is no row")
}

Method TestARecordMayHoldLineEndsInQuotes()
{
    Set cr = $Char(13, 10)
    Set text = "h,x" _ cr _ "1,""a" _ cr _ "b""" _ cr _ "2,""say """"hi"""" now""" _ cr _ "3,c" _ cr
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Records(..Text(text)), 3, "a quoted line end and doubled quotes do not start a row")
}

Method TestFirstFileMismatchNamesTheFirstFileThatDiffers()
{
    Set manifest = {}.%FromJSON("{""files"":[{""file"":""a.csv"",""table"":""SC_Data.Alpha"",""rows"":2,""loader"":""LoadData""},{""file"":""b.csv"",""table"":""SC_Data.Beta"",""rows"":1,""loader"":""LoadData""},{""file"":""c.csv"",""table"":""SC_Data.Gamma"",""rows"":4,""loader"":""LoadData""}]}")
    Set cr = $Char(13, 10)
    Set files("a.csv") = "h" _ cr _ "1" _ cr _ "2" _ cr
    Set files("b.csv") = "h" _ cr _ "1" _ cr _ "2" _ cr
    Set files("c.csv") = "h" _ cr
    Set folder = ..Write(.files)
    Set entry = ##class(OcuDocket.Product.Dataset).FirstFileMismatch(manifest, folder, .found)
    Do $$$AssertEquals(entry.table, "SC_Data.Beta", "the second file is the first that differs")
    Do $$$AssertEquals(found, 2, "with the rows its file holds")
    Set text = ##class(OcuDocket.Product.Dataset).Fill($Parameter("OcuDocket.Product.Dataset", "FileRowsMessage"), entry, found)
    Do $$$AssertTrue(($Find(text, "SC_Data.Beta (b.csv) has 2 data rows") > 0) && ($Find(text, "manifest says 1.") > 0) && ($Find(text, "{") = 0), "the message names the table, its file, the rows found and the manifest's: " _ text)
    Set files("b.csv") = "h" _ cr _ "1" _ cr
    Set files("c.csv") = "h" _ cr _ "1" _ cr _ "2" _ cr _ "3" _ cr _ "4" _ cr
    Set folder = ..Write(.files)
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).FirstFileMismatch(manifest, folder, .found), "", "every file at its rows: no mismatch")
    Kill files("c.csv")
    Set folder = ..Write(.files)
    Set entry = ##class(OcuDocket.Product.Dataset).FirstFileMismatch(manifest, folder, .found)
    Do $$$AssertEquals(entry.file, "c.csv", "a file that is missing is a mismatch")
    Do $$$AssertEquals(found, 0, "with no rows")
}

}
