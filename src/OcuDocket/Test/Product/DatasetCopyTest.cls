/// Pins what the install says when a generated dataset's files cannot be copied into load/ (Story 21.4, R-11): Dataset.Fetch answers
/// the error CopyFailedMessage, filled with the path, and not the fetch text that names github.com. The class copies the second
/// dataset's folder to data/zz-copyfail under the package folder, makes load/ in fetched/zz-copyfail a plain file so that the copy
/// cannot write into it, and removes both folders before and after every test, even after a failure. It reads the package's own
/// data/ folder, so it runs on a stack of the install tier and never on a development slot. OcuDocket.Test.Product.DatasetTest pins
/// the text of each problem kind (ProblemText) with no folder; this class pins that Fetch reaches it.
Class OcuDocket.Test.Product.DatasetCopyTest Extends %UnitTest.TestCase
{

/// The id of the copy of the second dataset that the test uses.
Parameter Id = "zz-copyfail";

Method OnBeforeOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Product.DatasetCopyTest).RemoveFolders()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Product.DatasetCopyTest).RemoveFolders()
    Quit $$$OK
}

/// The two folders of the test, under the package folder: data/zz-copyfail and fetched/zz-copyfail.
ClassMethod RemoveFolders()
{
    Set root = ##class(OcuDocket.Core.Config).PackageFolder()
    For folder = "data/zz-copyfail", "fetched/zz-copyfail" {
        If ##class(%File).DirectoryExists(root _ folder) Do ##class(%File).RemoveDirectoryTree(root _ folder)
    }
}

/// A generated dataset whose load/ cannot be written (it is a file) stops Fetch with CopyFailedMessage for its first file, and the
/// text names no network.
Method TestAGeneratedCopyThatCannotBeWrittenStopsWithTheCopyText()
{
    Set root = ##class(OcuDocket.Core.Config).PackageFolder()
    Set id = ..#Id
    Do $$$AssertTrue(##class(%File).CopyDir(root _ "data/second", root _ "data/" _ id, 1), "the second dataset's folder is copied")
    Do $$$AssertTrue(##class(%File).Exists(root _ "data/" _ id _ "/manifest.json"), "the copy has its manifest")
    Do ##class(%File).CreateDirectoryChain(root _ "fetched/" _ id)
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(root _ "fetched/" _ id _ "/load")
    Do stream.Write("a file, not a folder")
    Do $$$AssertStatusOK(stream.%Save(), "load is a plain file")
    Kill stream
    Set manifest = ""
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Dataset).Manifest(id, .manifest), "the copy's manifest is read")
    Set first = manifest.files.%Get(0).file
    Set status = ##class(OcuDocket.Product.Dataset).Fetch(id)
    Do $$$AssertStatusNotOK(status, "the copy fails")
    Set text = $SYSTEM.Status.GetErrorText(status)
    Set want = "OcuDocket was not installed: the install could not write load/" _ first _ " while it copied the dataset's files from the dataset's own folder."
    Do $$$AssertTrue(text [ want, "the stop text is CopyFailedMessage with the first file's path: " _ text)
    Do $$$AssertEquals($Find(text, "github.com"), 0, "the text names no network address")
    Do $$$AssertEquals($Find(text, "{"), 0, "no placeholder is left")
}

}
