/// Pins the guard that catches a load which leaves a table empty: Dataset.Load returns the check-failed message, naming the table,
/// its file, the 0 rows found and the rows the manifest says, when the product's loader returns OK and writes no row. The loader
/// writes nothing here because the dataset's one file has no name the loader reads: LoadData reports the LOAD DATA error of each
/// standard file that is missing and returns OK (measured), the same state as a LOAD DATA statement that fails on a file it was
/// given. The table is SC_Data.SLA, which the dataset never loads, so the test writes no product row. The dataset is made under
/// the package folders at run time, its file is planted where the fetch finds it with its hash (no request is made), the load
/// runs in a transaction that is rolled back, and both folders are removed again.
Class OcuDocket.Test.Product.DatasetZeroRowsTest Extends %UnitTest.TestCase
{

Parameter Id = "zz-zero-rows";

Parameter File = "zz-unread.csv";

Method OnAfterAllTests() As %Status
{
    Do ..RemoveFolders()
    Quit $$$OK
}

/// Removes the dataset's folder and its fetch folder.
ClassMethod RemoveFolders()
{
    For folder = ##class(OcuDocket.Product.Dataset).Folder(..#Id), ##class(OcuDocket.Product.Dataset).FetchFolder(..#Id) {
        If ##class(%File).DirectoryExists(folder) Do ##class(%File).RemoveDirectoryTree(folder)
    }
}

/// Writes the bytes to the file, creating its folder.
ClassMethod Put(path As %String, bytes As %String)
{
    Do ##class(%File).CreateDirectoryChain(##class(%File).GetDirectory(path))
    Set stream = ##class(%Stream.FileBinary).%New()
    $$$ThrowOnError(stream.LinkToFile(path))
    $$$ThrowOnError(stream.Write(bytes))
    $$$ThrowOnError(stream.%Save())
}

Method TestALoadThatLeavesATableEmptyFailsAndNamesIt()
{
    Set dataset = "OcuDocket.Product.Dataset"
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on the stack, so a failed load keeps the package folder") Quit
    Set table = "SC_Data.SLA"
    If '$$$AssertEquals(..Count(table), 0, "the table is empty before") Quit
    Set bytes = "a,b" _ $Char(10) _ "1,2" _ $Char(10) _ "3,4" _ $Char(10)
    Set hash = $ZConvert(##class(%xsd.hexBinary).LogicalToXSD($System.Encryption.SHAHash(256, bytes)), "L")
    Set manifest = {"name": "Zero rows", "source": {"repository": "https://github.com/zz/zz", "commit": "0123456789abcdef0123456789abcdef01234567"}, "files": []}
    Set entry = {"file": (..#File), "table": (table), "rows": 2, "loader": "LoadData", "path": ("zz/" _ ..#File), "sha256": (hash)}
    Do manifest.files.%Push(entry)
    Set tLevel = $TLevel
    Try {
        Do ..RemoveFolders()
        Do ..Put($ClassMethod(dataset, "Folder", ..#Id) _ "manifest.json", manifest.%ToJSON())
        Do ..Put($ClassMethod(dataset, "FetchFolder", ..#Id) _ "upstream/zz/" _ ..#File, bytes)
        TSTART
        Set sc = $ClassMethod(dataset, "Load", ..#Id)
        Set after = ..Count(table)
        TROLLBACK 1
        Do $$$AssertStatusNotOK(sc, "the load fails although the loader returned OK")
        Do $$$AssertEquals($System.Status.GetOneStatusText(sc), $ClassMethod(dataset, "Fill", $Parameter(dataset, "CheckFailedMessage"), entry, 0), "with the check-failed message that names the table, its file, 0 and the manifest's rows")
        Do $$$AssertEquals(after, 0, "the table holds no row")
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    While $TLevel > tLevel {
        TROLLBACK 1
    }
    Do ..RemoveFolders()
    Do $$$AssertEquals(..Count(table), 0, "the table is empty after")
}

/// The row count of the table.
ClassMethod Count(table As %String) As %Integer
{
    Quit ##class(OcuDocket.Product.Dataset).Count(table)
}

}
