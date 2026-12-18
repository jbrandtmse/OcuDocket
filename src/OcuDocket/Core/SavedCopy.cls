/// Reads the sibling folder that holds the saved copy's times: the capture time, the reset number and the restore time,
/// and tells whether the instance is ready.
/// The folder is the parent of ISC_DATA_DIRECTORY plus ocudocket/. Where that variable is unset (the IPM path) there is
/// no folder and no saved copy.
Class OcuDocket.Core.SavedCopy Extends %RegisteredObject
{

/// The sibling folder with a trailing separator, or empty when there is none.
ClassMethod Folder() As %String
{
    Set dir = $SYSTEM.Util.GetEnviron("ISC_DATA_DIRECTORY")
    If dir = "" Quit ""
    Set parent = ##class(%File).ParentDirectoryName(##class(%File).NormalizeDirectory(dir))
    Quit ##class(%File).NormalizeDirectory(parent _ "ocudocket")
}

/// The first line of a file in the folder, trimmed, or empty when the folder or the file is absent.
ClassMethod Read(name As %String) As %String
{
    Set folder = ..Folder()
    If folder = "" Quit ""
    Set path = folder _ name
    If '##class(%File).Exists(path) Quit ""
    Set value = ""
    Try {
        Set stream = ##class(%Stream.FileCharacter).%New()
        Set sc = stream.LinkToFile(path)
        If $$$ISOK(sc) Set value = $ZStrip(stream.ReadLine(, .sc), "<>W")
    } Catch {
        Set value = ""
    }
    Quit value
}

/// Whether the instance is ready, by the one ready method. On the Docker path (the sibling folder exists; the before-start
/// command makes it before IRIS starts) the ready marker exists in the folder; the after-start command writes it last and the
/// before-start command removes it first. On the IPM path (no sibling folder, also where ISC_DATA_DIRECTORY is set for durable
/// data) the step after the install recorded passed for the install that ended last (Config.AfterInstallOutcome()), so the
/// instance is not ready before that step has run or after it has failed, and from the end of a repeat install until that
/// install's step has passed. While a repeat install is still running, the install that ended last is the earlier one, and its
/// record answers.
ClassMethod IsReady() As %Boolean
{
    Set folder = ..Folder()
    If (folder '= ""), ##class(%File).DirectoryExists(folder) Quit ##class(%File).Exists(folder _ "ready")
    Quit (##class(OcuDocket.Core.Config).AfterInstallOutcome() = "passed")
}

/// The time the saved copy was taken, ISO 8601 UTC, or empty when there is none.
ClassMethod CapturedAt() As %String
{
    Quit ..Read("capture-time")
}

/// The reset number: the capture time in epoch seconds, plus one for each restore. 0 when there is no saved copy.
ClassMethod ResetNumber() As %Integer
{
    Set value = ..Read("reset-number")
    If value ? 1.N Quit +value
    Quit 0
}

/// The time of the latest restore, ISO 8601 UTC, or empty when there has been none.
ClassMethod RestoredAt() As %String
{
    Quit ..Read("restore-time")
}

}
