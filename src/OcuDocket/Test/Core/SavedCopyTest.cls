/// Pins OcuDocket.Core.SavedCopy against a temporary folder: the three values, what an absent or malformed file reads as,
/// the location of the sibling folder, and the one ready method (the ready marker on the Docker path, the step after the
/// install's passed record for the install that ended last on the IPM path). The installer's end record and the step's record in
/// ^OcuDocket.Config are put back as they were found. Each test makes its own folder, named after a temporary file it deletes, and
/// removes it.
Class OcuDocket.Test.Core.SavedCopyTest Extends %UnitTest.TestCase
{

Property Folder As %String;

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set ..Folder = ##class(%File).NormalizeDirectory(file)
    Do ##class(%File).CreateDirectoryChain(..Folder)
    Set ^||OcuDocketTest("folder") = ..Folder
    Kill ^||OcuDocketTest("installEnded")
    If $Data(^OcuDocket.Config("installEnded")) Set ^||OcuDocketTest("installEnded") = ^OcuDocket.Config("installEnded")
    Kill ^||OcuDocketTest("afterInstall")
    Merge ^||OcuDocketTest("afterInstall") = ^OcuDocket.Config("afterInstall")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketTest("folder")
    If $Data(^||OcuDocketTest("installEnded")) {
        Set ^OcuDocket.Config("installEnded") = ^||OcuDocketTest("installEnded")
    } Else {
        Kill ^OcuDocket.Config("installEnded")
    }
    Kill ^||OcuDocketTest("installEnded")
    Kill ^OcuDocket.Config("afterInstall")
    Merge ^OcuDocket.Config("afterInstall") = ^||OcuDocketTest("afterInstall")
    Kill ^||OcuDocketTest("afterInstall")
    Do ##class(%File).RemoveDirectoryTree(..Folder)
    Quit $$$OK
}

/// Writes one line to a file of the folder.
Method Put(name As %String, line As %String)
{
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(..Folder _ name)
    Do stream.WriteLine(line)
    Do $$$AssertStatusOK(stream.%Save(), "wrote " _ name)
}

Method TestNoFilesReadAsEmpty()
{
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).CapturedAt(), "", "no capture time file: empty")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).ResetNumber(), 0, "no reset number file: 0")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).RestoredAt(), "", "no restore time file: empty")
}

Method TestNoFolderReadsAsEmpty()
{
    Set ^||OcuDocketTest("folder") = ""
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).CapturedAt(), "", "no folder (the IPM path): no capture time")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).ResetNumber(), 0, "no folder: reset number 0")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).RestoredAt(), "", "no folder: no restore time")
}

Method TestValuesAreReadFromTheirOwnFiles()
{
    Do ..Put("capture-time", "2026-12-01T10:00:00Z")
    Do ..Put("reset-number", "1796119200")
    Do ..Put("restore-time", "2026-12-01T11:30:00Z")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).CapturedAt(), "2026-12-01T10:00:00Z", "the capture time")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).ResetNumber(), 1796119200, "the reset number")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).RestoredAt(), "2026-12-01T11:30:00Z", "the restore time")
}

Method TestSurroundingWhitespaceIsTrimmed()
{
    Do ..Put("capture-time", "  2026-12-01T10:00:00Z  ")
    Do ..Put("reset-number", $Char(9) _ "42" _ $Char(13))
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).CapturedAt(), "2026-12-01T10:00:00Z", "spaces are trimmed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).ResetNumber(), 42, "a tab and a carriage return are trimmed")
}

Method TestMalformedResetNumberReadsAsZero()
{
    Do ..Put("reset-number", "12x")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).ResetNumber(), 0, "digits and a letter: 0")
    Do ..Put("reset-number", "-5")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).ResetNumber(), 0, "a negative number: 0")
    Do ..Put("reset-number", "")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).ResetNumber(), 0, "an empty line: 0")
}

Method TestOnlyTheFirstLineIsRead()
{
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(..Folder _ "capture-time")
    Do stream.WriteLine("first")
    Do stream.WriteLine("second")
    Do $$$AssertStatusOK(stream.%Save(), "wrote two lines")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.SavedCopyFolder).CapturedAt(), "first", "the first line")
}

/// The Docker path: a folder is set, so the answer is whether the ready marker exists in it, whatever the installer's record says.
Method TestIsReadyOnTheDockerPathFollowsTheMarker()
{
    Set ^OcuDocket.Config("installEnded") = "2026-12-01T10:00:00Z"
    Set ^OcuDocket.Config("afterInstall") = "passed", ^OcuDocket.Config("afterInstall", "for") = "2026-12-01T10:00:00Z"
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a folder with no ready marker: not ready, even with the installer's record and a passed step record for it")
    Do ..Put("ready", "2026-12-01T10:00:05Z")
    Set ^OcuDocket.Config("afterInstall") = "failed"
    Do $$$AssertTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a folder with the ready marker: ready, whatever the step's record says")
    Kill ^OcuDocket.Config("installEnded")
    Do $$$AssertTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "the marker alone is enough on this path")
}

/// The IPM path: no folder, so the answer is whether the step after the install recorded passed for the install that ended last.
Method TestIsReadyOnTheIpmPathFollowsTheStepAfterTheInstall()
{
    Set ^||OcuDocketTest("folder") = ""
    Kill ^OcuDocket.Config("installEnded"), ^OcuDocket.Config("afterInstall")
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "no folder and no installer record: not ready")
    Set ^OcuDocket.Config("installEnded") = "2026-12-01T10:00:00Z"
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "no folder, the installer's record and no step record: not ready")
    Set ^OcuDocket.Config("afterInstall") = "passed", ^OcuDocket.Config("afterInstall", "for") = "2026-11-30T10:00:00Z"
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a passed record for an earlier install (a repeat install has ended since): not ready")
    Set ^OcuDocket.Config("afterInstall") = "failed", ^OcuDocket.Config("afterInstall", "for") = "2026-12-01T10:00:00Z"
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a failed record for this install: not ready")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "failed", "the outcome of the step reads failed")
    Set ^OcuDocket.Config("afterInstall") = "passed"
    Do $$$AssertTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a passed record for this install: ready")
    Kill ^OcuDocket.Config("installEnded")
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a passed record with no installer record: not ready")
}

/// The IPM path on an instance with durable data: ISC_DATA_DIRECTORY names a folder, but no sibling folder exists, so the
/// answer is the step after the install's record, whatever a marker path would say.
Method TestIsReadyWithNoSiblingFolderFollowsTheStepAfterTheInstall()
{
    Set ^||OcuDocketTest("folder") = ..Folder _ "absent/"
    Kill ^OcuDocket.Config("installEnded"), ^OcuDocket.Config("afterInstall")
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a sibling folder that does not exist and no installer record: not ready")
    Do ##class(OcuDocket.Core.Config).RecordInstallEnded()
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a sibling folder that does not exist and the installer's record alone: not ready")
    Set ^OcuDocket.Config("afterInstall") = "passed", ^OcuDocket.Config("afterInstall", "for") = ##class(OcuDocket.Core.Config).InstallEnded()
    Do $$$AssertTrue(##class(OcuDocket.Test.Core.SavedCopyFolder).IsReady(), "a sibling folder that does not exist and a passed record for this install: ready")
}

/// The sibling folder is the parent of ISC_DATA_DIRECTORY plus ocudocket/, and empty when the variable is unset.
Method TestFolderIsTheSiblingOfTheDataDirectory()
{
    Set dir = $SYSTEM.Util.GetEnviron("ISC_DATA_DIRECTORY")
    If dir = "" {
        Do $$$AssertEquals(##class(OcuDocket.Core.SavedCopy).Folder(), "", "ISC_DATA_DIRECTORY unset: no folder")
    } ElseIf $ZStrip(dir, ">", "/") = "/durable/iris" {
        Do $$$AssertEquals(##class(OcuDocket.Core.SavedCopy).Folder(), "/durable/ocudocket/", "the Docker install's layout: /durable/ocudocket/")
    } Else {
        Set parent = ##class(%File).ParentDirectoryName(##class(%File).NormalizeDirectory(dir))
        Do $$$AssertEquals(##class(OcuDocket.Core.SavedCopy).Folder(), ##class(%File).NormalizeDirectory(parent _ "ocudocket"), "the sibling ocudocket of " _ dir)
        Do $$$AssertTrue("/\"[$Extract(##class(OcuDocket.Core.SavedCopy).Folder(), *), "the folder ends with a separator")
    }
}

}
