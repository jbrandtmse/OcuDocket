Include %syPidtab

/// Pins OcuDocket.Rules.Bridge against the Python packages the package copied. It needs an instance that holds them, so it runs
/// on the stacks of the install tier and never on a development slot. The shipped steps (0) switch no plug-in on, so the scan
/// finds none; the install tier's --rules mode adds probe plug-ins and tools to a copy of the tree and checks them.
Class OcuDocket.Test.Rules.BridgeTest Extends %UnitTest.TestCase
{

/// The install's record of the plug-in features is put back as it was after each test, the probe files are removed, a package file
/// that a test changed is put back, and the digest mark the process kept on the ocudocket package is put back when a test took it away
/// or changed it (a test that takes the mark away leaves it in a process-private node, so a test that ends in an error still gives it back).
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketBridgeSaved
    Merge ^||OcuDocketBridgeSaved = ^OcuDocket.Config
    Do ..RemoveProbe()
    Do ##class(%File).Delete(..FileProbePath())
    Do ..UnchangeFile("ocudocket/plain.py")
    Set ..SavedMark = ..Mark()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketBridgeSaved
    Kill ^||OcuDocketBridgeSaved
    Do ..RemoveProbe()
    Do ##class(%File).Delete(..FileProbePath())
    Do ..UnchangeFile("ocudocket/plain.py")
    If $Data(^||OcuDocketBridgeLostMark) {
        Do ..SetMark(^||OcuDocketBridgeLostMark)
        Kill ^||OcuDocketBridgeLostMark
    }
    If (..SavedMark '= "") && (..Mark() '= ..SavedMark) Do ..SetMark(..SavedMark)
    Quit $$$OK
}

/// The digest mark of the ocudocket package in this process when the test began, or empty when the package was not loaded.
Property SavedMark As %String;

/// The probe file: one more file in a copied package folder (ocudocket_tools unless another is named). While it exists, a process
/// that loaded the packages without it is refused, and every other process on the stack too.
ClassMethod ProbePath(folder As %String = "ocudocket_tools") As %String
{
    Quit ##class(%File).NormalizeDirectory($SYSTEM.Util.ManagerDirectory() _ "python/" _ folder) _ "zz_bridge_probe.txt"
}

ClassMethod WriteProbe(folder As %String = "ocudocket_tools")
{
    Set stream = ##class(%Stream.FileBinary).%New()
    Set stream.Filename = ..ProbePath(folder)
    Do stream.Write("probe")
    Do stream.%Save()
}

/// The file the WriteFile and RemoveFile tests write (relative to the copied packages). Only those tests use it, and the hooks
/// delete it directly, so a failed assertion never leaves it behind.
ClassMethod FileProbeRelative() As %String
{
    Quit "ocudocket_tools/zz_bridge_file_probe.txt"
}

/// The absolute path of FileProbeRelative.
ClassMethod FileProbePath() As %String
{
    Quit ..PackagePath(..FileProbeRelative())
}

/// The absolute path of a file of the copied Python package, from its path relative to the package folder (the one path rule of
/// ReadFile, WriteFile and RemoveFile).
ClassMethod PackagePath(relative As %String) As %String
{
    Quit ##class(%File).NormalizeFilename($SYSTEM.Util.ManagerDirectory() _ "python/" _ relative)
}

/// Removes the probe file from every copied package folder.
ClassMethod RemoveProbe()
{
    For folder = "ocudocket", "ocudocket_io", "ocudocket_tools" {
        If ##class(%File).Exists(..ProbePath(folder)) Do ##class(%File).Delete(..ProbePath(folder))
    }
}

/// The bytes of a file of the copied package.
ClassMethod ReadFile(relative As %String) As %String
{
    Set in = ##class(%Stream.FileBinary).%New()
    Set sc = in.LinkToFile(..PackagePath(relative))
    If $$$ISERR(sc) Quit ""
    Set data = ""
    While 'in.AtEnd { Set data = data _ in.Read(30000) }
    Quit data
}

/// Writes a file of the copied Python package, then recycles the web jobs (RecycleWebJobs). A changed package runs only in new
/// processes (AD-1), and the Bridge refuses every call in a process that loaded other files, so a web job that loaded the package
/// before this write would answer every later request with an error. The status is the first error of the save or of the recycle.
ClassMethod WriteFile(relative As %String, data As %String) As %Status
{
    Set out = ##class(%Stream.FileBinary).%New()
    Set out.Filename = ..PackagePath(relative)
    Do out.Write(data)
    Set sc = out.%Save()
    If $$$ISERR(sc) Quit sc
    Quit ..RecycleWebJobs()
}

/// Deletes a file of the copied Python package when it exists (PackagePath), then recycles the web jobs (RecycleWebJobs): a web
/// job that loaded the package while the file existed refuses every call after the file is gone. The status is the first error of
/// the delete or of the recycle. A file that is not there is not an error.
ClassMethod RemoveFile(relative As %String) As %Status
{
    Set path = ..PackagePath(relative)
    If ##class(%File).Exists(path), '##class(%File).Delete(path) {
        Quit $$$ERROR($$$GeneralError, "The package file " _ relative _ " could not be deleted")
    }
    Quit ..RecycleWebJobs()
}

/// Closes every connection of every web gateway to this instance, so the web jobs that loaded the Python packages end and the next
/// request starts a new job that loads the packages as they are now (nothing reloads a module in a running process, AD-1). The
/// registry lists the active and the inactive gateways ("b"), because an instance whose container was recreated keeps entries under
/// its old host name; every entry is tried. The status is RecycleOutcome's: OK when at least one entry closed its connections, or
/// when no web job exists (nothing to close); otherwise the first error, so a recycle that reached no gateway while web jobs exist
/// is never ignored (that includes an instance whose registry lists no gateway while web jobs exist).
/// The command reaches the gateway through the older of the two transports of the registry's manager: the instance asks the
/// gateway over a plain HTTP request. The newer transport (a raw client of the web server's process, used from gateway build 1352)
/// answers #7913 after 5 seconds per attempt once the gateway holds many web jobs (measured after 18 requests at the same moment),
/// while the older one answers in a millisecond. The version is a property of the manager object in this process only, it is not
/// saved, and the transport follows it.
ClassMethod RecycleWebJobs() As %Status
{
    Set sc = $$$OK
    Try {
        Set managers = $SYSTEM.CSP.GetGatewayRegistry().GetGatewayMgrs("b")
        Set first = $$$OK, closed = 0
        For index = 1:1:managers.Count() {
            Set result = ..CloseOn(managers.GetAt(index))
            If $$$ISOK(result) {
                Set closed = closed + 1
            } ElseIf $$$ISOK(first) {
                Set first = result
            }
        }
        Set sc = ..RecycleOutcome(closed, first, $Select(closed: 0, 1: ..WebJobCount()))
    }
    Catch ex {
        Set sc = ex.AsStatus()
    }
    Quit sc
}

/// The version a gateway manager object is given before it sends a command. The transport follows the version (the older one for
/// a build below 1352), and 0.0.0 is below it. RecycleTransportTest pins that CloseOn sets it and that it takes effect.
Parameter Transport = "0.0.0";

/// Closes every connection of one gateway through its manager object, after setting the object's Version to the Transport
/// parameter so that the command goes over the older transport. The status is the manager's.
ClassMethod CloseOn(manager As %RegisteredObject) As %Status
{
    Set manager.Version = ..#Transport
    Quit manager.CloseConnections("*")
}

/// The status of a recycle from what RecycleWebJobs found: the number of registry entries that closed their connections, the first
/// error of an entry that did not (OK when none failed) and the number of web jobs (read only when no entry closed). It is OK when an
/// entry closed or when no web job exists, and an error otherwise: the first entry's error, or one of its own when no entry failed
/// (the registry lists no gateway).
ClassMethod RecycleOutcome(closed As %Integer, first As %Status, webJobs As %Integer) As %Status
{
    If closed || 'webJobs Quit $$$OK
    Quit $Select($$$ISERR(first): first, 1: $$$ERROR($$$GeneralError, "No web gateway is registered, and web jobs exist"))
}

/// The number of web jobs of this instance: the processes of the web gateway's connections, idle or serving a request.
ClassMethod WebJobCount() As %Integer
{
    Set jobs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM %SYS.ProcessQuery WHERE JobType = ?", $$$CSPSRV)
    If jobs.%SQLCODE < 0 Quit 1
    Do jobs.%Next()
    Quit +jobs.%Get("n")
}

/// Replaces the last byte of a file of the copied package with another one, so the file holds other bytes of the same length under
/// its name. The original bytes are kept in this process, and UnchangeFile puts them back.
ClassMethod ChangeFile(relative As %String) As %Status
{
    Set data = ..ReadFile(relative)
    If data = "" Quit $$$ERROR($$$GeneralError, "No bytes to change in " _ relative)
    Set ^||OcuDocketBridgeOriginal(relative) = data
    Quit ..WriteFile(relative, $Extract(data, 1, *-1) _ $Select($Extract(data, *) = "#": "%", 1: "#"))
}

/// Puts the bytes back that ChangeFile replaced, when it ran in this process and they were not put back yet. The kept bytes are
/// dropped only once they are written back.
ClassMethod UnchangeFile(relative As %String)
{
    If '$Data(^||OcuDocketBridgeOriginal(relative)) Quit
    If $$$ISOK(..WriteFile(relative, ^||OcuDocketBridgeOriginal(relative))) Kill ^||OcuDocketBridgeOriginal(relative)
}

/// Writes a file of the copied package again with the bytes it holds.
ClassMethod RewriteFile(relative As %String) As %Status
{
    Quit ..WriteFile(relative, ..ReadFile(relative))
}

/// The digest mark this process keeps on the ocudocket package (empty when the package is not loaded or has none). It reads
/// sys.modules and never imports the package.
ClassMethod Mark() As %String [ Language = python ]
{
    import sys

    package = sys.modules.get("ocudocket")
    return getattr(package, "bridge_digest", None) or ""
}

/// Sets the digest mark of the loaded package, or takes it away when the value is empty. With the package not loaded it does nothing.
ClassMethod SetMark(value As %String) [ Language = python ]
{
    import sys

    package = sys.modules.get("ocudocket")
    if package is None:
        return
    if value:
        package.bridge_digest = value
    elif hasattr(package, "bridge_digest"):
        del package.bridge_digest
}

Method TestTheShippedStepsLoadNoPlugInAndAddNoFeature()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Plugins(.list), "the scan runs")
    Do $$$AssertEquals(list.%ToJSON(), "[]", "and finds no plug-in")
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).RecordFeatures(), "the scan is recorded")
    Do $$$AssertEquals(##class(OcuDocket.Rules.Bridge).Features().%ToJSON(), "[]", "so the bridge adds no feature")
}

/// Features reads the install's record and never scans: with a record in place and the scan's steps changed, nothing moves until
/// RecordFeatures runs.
Method TestFeaturesReadTheRecordAndOnlyRecordFeaturesScans()
{
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-recorded"])
    Do $$$AssertEquals(##class(OcuDocket.Rules.Bridge).Features().%ToJSON(), "[""zz-recorded""]", "Features is the record")
    Set ^OcuDocket.Config("steps") = "0 back-test"
    Do $$$AssertEquals(##class(OcuDocket.Rules.Bridge).Features().%ToJSON(), "[""zz-recorded""]", "a change of the steps alone moves nothing")
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).RecordFeatures(), "RecordFeatures scans the steps that are on")
    Do $$$AssertEquals(##class(OcuDocket.Rules.Bridge).Features().%ToJSON(), "[]", "and records what the scan found")
}

/// R-2: a process whose package files changed after it loaded them refuses to run them, nothing is reloaded, and the same process
/// runs again once the files match its mark.
Method TestAProcessWhosePackageFilesChangedIsRefused()
{
    Set message = ##class(OcuDocket.Rules.Bridge).#RestartMessage
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "mark"], .result), "a call over the files this process loaded runs")
    Do $$$AssertNotEquals(..Mark(), "", "and the package keeps the digest of those files")
    Do ..WriteProbe()
    Set status = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "mark"], .result)
    Do $$$AssertStatusNotOK(status, "Call is refused once a file was added to a package folder")
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "with the restart message")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ message, "word for word: " _ $SYSTEM.Status.GetErrorText(status))
    Do $$$AssertEquals(result, "", "and no result")
    Set status = ##class(OcuDocket.Rules.Bridge).Tool("no_such_tool", [], .result)
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "Tool is refused with the same message")
    Set status = ##class(OcuDocket.Rules.Bridge).Plugins(.list)
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "Plugins is refused with the same message")
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-kept"])
    Do $$$AssertStatusNotOK(##class(OcuDocket.Rules.Bridge).RecordFeatures(), "RecordFeatures is refused")
    Do $$$AssertEquals(##class(OcuDocket.Rules.Bridge).Features().%ToJSON(), "[""zz-kept""]", "and the record stays as it was")
    Set status = ##class(OcuDocket.Ops.Installer).CheckPlugins()
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "the install's plug-in scan answers the restart message alone")
    Do $$$AssertNotTrue($SYSTEM.Status.GetErrorText(status) [ $Parameter("OcuDocket.Ops.Installer", "PluginMessage"), "with no plug-in named")
    Set status = ##class(OcuDocket.Ops.Figures).CheckFigures(0)
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "the figures check answers the restart message alone")
    Do $$$AssertNotTrue($SYSTEM.Status.GetErrorText(status) [ $Parameter("OcuDocket.Ops.Installer", "PluginMessage"), "with no plug-in named")
    Set status = ##class(OcuDocket.Ops.Figures).CompareFigures()
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "the figures comparison answers the restart message alone")
    Do $$$AssertNotTrue($SYSTEM.Status.GetErrorText(status) [ $Parameter("OcuDocket.Ops.Installer", "PluginMessage"), "with no plug-in named")
    Do ..RemoveProbe()
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "mark"], .result), "with the file removed again, the same process runs")
    For folder = "ocudocket", "ocudocket_io" {
        Do ..WriteProbe(folder)
        Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "mark"], .result)), "a file added to " _ folder _ " refuses the process too")
        Do ..RemoveProbe()
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "mark"], .result), "and with the files as they were, it runs")
}

/// R-1: files copied again with the same bytes are the same package: the process that loaded before the copy still runs.
Method TestThePackageFilesCopiedAgainAreNotRefused()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "again"], .result), "a call runs")
    Hang 1
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Rules.BridgeTest).RewriteFile("ocudocket/plain.py"), "a package file is written again with its own bytes")
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "again"], .result), "the next call runs")
    Do $$$AssertEquals(result, 1, "and answers")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Rules.BridgeTest).ChangeFile("ocudocket/plain.py"), "the same file is written with other bytes of the same length")
    Set status = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "again"], .result)
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "the next call is refused with the restart message")
    Do ##class(OcuDocket.Test.Rules.BridgeTest).UnchangeFile("ocudocket/plain.py")
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "again"], .result), "with its own bytes back, the process runs")
}

/// R-2 (E-90): a repeat rolled back by the package manager leaves its copied files. The mark is no global, so the rollback does not
/// reach it, and the process that loaded the packages without those files is refused.
Method TestARolledBackRepeatWhoseCopiedFilesStayedIsRefused()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "rolled"], .result), "a call runs")
    TStart
    Set ^OcuDocket.Config("zzRolledBack") = 1
    Do ..WriteProbe()
    TRollback 1
    Do $$$AssertEquals($Data(^OcuDocket.Config("zzRolledBack")), 0, "the transaction took its record back")
    Do $$$AssertTrue(##class(%File).Exists(..ProbePath()), "and the file stayed")
    Set status = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "rolled"], .result)
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "the next call is refused with the restart message")
}

/// R-2: a package loaded before the mark existed is refused and does not adopt the digest.
Method TestAPackageLoadedWithoutTheMarkIsRefused()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "unmarked"], .result), "a call runs")
    Set mark = ..Mark()
    Set ^||OcuDocketBridgeLostMark = mark
    Do ..SetMark("")
    Do $$$AssertEquals(..Mark(), "", "the package holds no mark")
    Set status = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "unmarked"], .result)
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "the next call is refused with the restart message")
    Do $$$AssertEquals(..Mark(), "", "and the refusal does not give the package a mark")
    Set status = ##class(OcuDocket.Ops.Installer).CheckPlugins()
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Stale(status), "the install's plug-in scan answers the restart message")
    Do $$$AssertNotTrue($SYSTEM.Status.GetErrorText(status) [ $Parameter("OcuDocket.Ops.Installer", "PluginMessage"), "with no plug-in named")
    Do ..SetMark(mark)
    Kill ^||OcuDocketBridgeLostMark
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "unmarked"], .result), "with its mark back, the process runs")
}

/// R-2 with a genuine second process (QA): a job imports the Python packages and stays alive, a file is added to a package folder,
/// and the job's next call is refused with the restart message, while a process started while the file is there runs normally.
/// Each process answers through a node of ^IRIS.Temp that this test makes and kills.
Method TestALongLivedSecondProcessRefusesAfterTheFilesChangeAndANewOneRuns()
{
    Set tag = $Job _ "-" _ $Increment(^||OcuDocketBridgeRun)
    Set node = $Name(^IRIS.Temp.OcuDocketBridgeTest(tag))
    Set freshNode = $Name(^IRIS.Temp.OcuDocketBridgeTest(tag _ "-fresh"))
    Kill @node, @freshNode
    Job ##class(OcuDocket.Test.Rules.BridgeTest).Worker(node, 1)
    Set loaded = ..WaitFor(node, "loaded", 90)
    Do $$$AssertTrue(loaded, "the long-lived process loaded the packages before the change")
    Do $$$AssertNotEquals($Get(@node@("pid")), $Job, "and it is another process")
    Do $$$AssertEquals($Get(@node@("first")), "ok", "its first call ran")
    Do $$$AssertNotEquals($Get(@node@("mark")), "", "and its first import kept the digest of the files as the mark")
    Do ..WriteProbe()
    Set @node@("go") = 1
    Set finished = ..WaitFor(node, "done", 90)
    Do $$$AssertTrue(finished, "the long-lived process made its second call")
    Do $$$AssertTrue($Get(@node@("second")) [ ##class(OcuDocket.Rules.Bridge).#RestartMessage, "which it refuses with the restart message: " _ $Get(@node@("second")))
    Job ##class(OcuDocket.Test.Rules.BridgeTest).Worker(freshNode, 0)
    Set freshDone = ..WaitFor(freshNode, "done", 90)
    Do $$$AssertTrue(freshDone, "a process started after the change made its call")
    Do $$$AssertEquals($Get(@freshNode@("first")), "ok", "and it runs normally")
    Do $$$AssertNotEquals($Get(@freshNode@("mark")), "", "its first import kept the digest as the mark")
    Do $$$AssertNotEquals($Get(@freshNode@("mark")), $Get(@node@("mark")), "which is the digest of the files it loaded, the probe included, not the other process's")
    Do ..RemoveProbe()
    Kill @node, @freshNode
}

/// The job of the test above: one call, a report (its process id, the answer and the digest mark it kept), and (when it is to wait) a second call after the test says go. It gives up
/// waiting after 90 seconds, and it always reports done.
ClassMethod Worker(node As %String, wait As %Boolean)
{
    Try {
        Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "worker"], .result)
        Set @node@("pid") = $Job
        Set @node@("first") = $Select($$$ISOK(sc): "ok", 1: $System.Status.GetErrorText(sc))
        Set @node@("mark") = ..Mark()
        Set @node@("loaded") = 1
        If wait {
            If ..WaitFor(node, "go", 90) {
                Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1, "worker"], .result)
                Set @node@("second") = $Select($$$ISOK(sc): "ok", 1: $System.Status.GetErrorText(sc))
            }
        }
    } Catch exception {
        Set @node@("error") = exception.DisplayString()
    }
    Set @node@("done") = 1
}

/// 1 when the node's key appears within the seconds (looked for ten times a second, with no clock read), else 0.
ClassMethod WaitFor(node As %String, key As %String, seconds As %Integer) As %Boolean
{
    For tries = 1:1:(seconds * 10) {
        If $Data(@node@(key)) Return 1
        Hang 0.1
    }
    Return ($Data(@node@(key)) > 0)
}

Method TestCallRefusesAModuleOutsideTheTwoPackages()
{
    For target = "os:getcwd", "ocudocket_tools.x:main", "ocudocket:main", "ocudocketx.plain:to_plain", "json:dumps", "ocudocket.plain", "ocudocket.plain:to_plain()", "ocudocket..plain:f", "ocudocket.Plain:f", "ocudocket.plain:_private" {
        Set status = ##class(OcuDocket.Rules.Bridge).Call(target, [], .result)
        Do $$$AssertStatusNotOK(status, target _ " is refused")
        Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ target, "naming it")
        Do $$$AssertNotTrue($SYSTEM.Status.GetErrorText(status) [ (target _ " failed:"), "before the Python side runs it")
        Do $$$AssertEquals(result, "", "with no result")
    }
    Set status = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.plugins:_modules", [["ocudocket.kinds"]], .result)
    Do $$$AssertStatusNotOK(status, "a private function, which would run with these arguments, is refused")
}

Method TestToolRefusesABadName()
{
    For name = "", "Zz", "1zz", "zz-probe", "zz.probe", "zz probe", "../x", "__init__" {
        Set status = ##class(OcuDocket.Rules.Bridge).Tool(name, [], .result)
        Do $$$AssertStatusNotOK(status, "the tool name '" _ name _ "' is refused")
        Do $$$AssertNotTrue($SYSTEM.Status.GetErrorText(status) [ "ocudocket_tools.", "before any module is imported")
    }
}

Method TestCallReturnsPlainData()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [{"a":[1,2,"x"],"b":null,"c":true}, "test"], .result), "a function of ocudocket is called")
    Do $$$AssertEquals(result.%ToJSON(), "{""a"":[1,2,""x""],""b"":null,""c"":true}", "its result is plain data")
}

Method TestAPythonErrorIsAPlainStatus()
{
    Set status = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.plain:to_plain", [1.5, "the-where"], .result)
    Do $$$AssertStatusNotOK(status, "a float is refused")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "the-where", "the error names the function")
    Set status = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.no_such_module:f", [], .result)
    Do $$$AssertStatusNotOK(status, "a module that does not exist is refused")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "ocudocket.no_such_module:f", "naming the target")
}

Method TestAToolThatDoesNotExistIsAPlainStatus()
{
    Set status = ##class(OcuDocket.Rules.Bridge).Tool("no_such_tool", [], .result)
    Do $$$AssertStatusNotOK(status, "an unknown tool is refused")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "ocudocket_tools.no_such_tool", "naming it")
}

/// With no web job to recycle (or a gateway that answers), WriteFile saves the file and returns OK, and RemoveFile deletes it
/// and returns OK.
Method TestWriteFileSavesAndRemoveFileDeletesAPackageFile()
{
    Set relative = ..FileProbeRelative()
    Set path = ..FileProbePath()
    Do $$$AssertNotTrue(##class(%File).Exists(path), "the probe file is not there to begin with")
    Do $$$AssertStatusOK(..WriteFile(relative, "file-probe"), "WriteFile returns OK")
    Do $$$AssertTrue(##class(%File).Exists(path), "the file exists afterwards")
    Do $$$AssertEquals(..ReadFile(relative), "file-probe", "and holds the bytes written")
    Do $$$AssertStatusOK(..RemoveFile(relative), "RemoveFile returns OK")
    Do $$$AssertNotTrue(##class(%File).Exists(path), "and the file is gone")
}

/// A file that is not there is not an error for RemoveFile.
Method TestRemoveFileOfAFileThatIsNotThereIsOK()
{
    Do $$$AssertNotTrue(##class(%File).Exists(..FileProbePath()), "the probe file is not there")
    Do $$$AssertStatusOK(..RemoveFile(..FileProbeRelative()), "RemoveFile returns OK")
}

/// RecycleOutcome: a recycle is OK when a registry entry closed its connections (whatever another entry answered) or when no web
/// job exists, and an error when nothing closed while web jobs exist: the first entry's error, or one of its own when the registry
/// lists no gateway. So a recycle that reached no gateway is never taken for a success.
Method TestARecycleThatClosedNothingWhileWebJobsExistIsAnError()
{
    Set failed = $$$ERROR($$$GeneralError, "zz-test: the entry did not answer")
    Do $$$AssertStatusOK(..RecycleOutcome(1, failed, 5), "an entry closed: OK, though another entry failed")
    Do $$$AssertStatusOK(..RecycleOutcome(0, failed, 0), "nothing closed and no web job: OK (the gateway is idle)")
    Do $$$AssertStatusOK(..RecycleOutcome(0, $$$OK, 0), "no gateway and no web job: OK")
    Set status = ..RecycleOutcome(0, failed, 3)
    Do $$$AssertStatusNotOK(status, "nothing closed while web jobs exist: an error")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "zz-test: the entry did not answer", "the first entry's error")
    Set status = ..RecycleOutcome(0, $$$OK, 3)
    Do $$$AssertStatusNotOK(status, "no gateway while web jobs exist: an error")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "No web gateway is registered", "naming it")
}

}
