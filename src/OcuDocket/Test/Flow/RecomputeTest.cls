Include (%DeepSee, %occErrors)

/// Pins OcuDocket.Flow.Recompute and OcuDocket.Flow.CandidateWriter on an installed instance of a stack. STACK ONLY, NEVER A
/// DEVELOPMENT SLOT: it switches step 1 on, restarts the change item twice, plants three test plug-ins in the instance's Python
/// package (while they exist the bridge refuses every other process), changes one byte of ocudocket/plain.py for one recompute
/// and puts it back, and writes and deletes records of the head object
/// OcuHumidPeriod and the readings object. It runs only where an install has ended and stops at once on any other instance, before
/// any change. The install's record ^OcuDocket.Config is put back, the files are removed, the change item is restarted again and
/// the fixture classes are removed when the class ends. The test plug-ins are written at run time and are never part of the
/// package: zz-test-warning (step 1) raises one candidate for each stored reading of the source zz-test (subject zz-test_<hour>)
/// or zz-half (subject zz-zz_<hour>), whose highest is the reading's humidity plus 0.004 (a third decimal the product does not
/// keep), and raises an error for one of the source zz-boom; zz-test-job (step 1) gives one job candidate, a valid job item of the interface
/// of ocudocket.items, when a reading has the source zz-job; and zz-test-later (step back-test, which is off) raises when it is imported.
/// One test also compiles, for its own run only, a cube declaration whose cube does not exist, so that the build of the own cubes
/// fails. Two tests hold the own fixture cube's build lock from another process (a job): one for fewer polls than the build has
/// tries, one for more.
Class OcuDocket.Test.Flow.RecomputeTest Extends %UnitTest.TestCase
{

XData FactSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends %Persistent
    {
    Property Label As %String;

    Property Amount As %Integer;
    }
}

XData CubeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends %DeepSee.CubeDefinition [ DependsOn = OcuDocket.Test.Flow.ZzRecomputeFact ]
    {
    XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
    {
    <cube xmlns="http://www.intersystems.com/deepsee" name="@CUBE@" displayName="@CUBE@" sourceClass="OcuDocket.Test.Flow.ZzRecomputeFact" owner="_SYSTEM" countMeasureName="FactCount" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
      <dimension name="Label" displayName="Label" hasAll="true" allCaption="All labels" allDisplayName="All labels">
        <hierarchy name="H1">
          <level name="Label" displayName="Label" sourceProperty="Label" />
        </hierarchy>
      </dimension>
      <measure name="Amount" displayName="Amount" sourceProperty="Amount" aggregate="SUM" />
    </cube>
    }
    }
}

XData DeclarationSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CubeDeclaration
    {
    Parameter Step = "0";
    Parameter CubeClass = "@CLASS@";
    Parameter OverCandidates = @OVER@;
    }
}

XData NoCubeSource [ MimeType = text/plain ]
{
    Class @NAME@ [ Abstract ]
    {
    ClassMethod %GetCubeName() As %String
    {
        Quit "@CUBE@"
    }
    }
}

/// A recompute command that records Apply's queued output in ^IRIS.TempOcuDocketTest("recompute","queued"), and whose queue of the
/// reconcile fails while ^IRIS.TempOcuDocketTest("recompute","queueFails") is set.
XData QueueSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Recompute
    {
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set sc = ..Apply(context, .changed, .queued)
        Set ^IRIS.TempOcuDocketTest("recompute", "queued") = queued
        Quit sc
    }
    ClassMethod QueueReconcile() As %Status
    {
        If $Get(^IRIS.TempOcuDocketTest("recompute", "queueFails")) Quit $$$ERROR($$$GeneralError, "The test queue of the reconcile fails.")
        Quit ##super()
    }
    }
}

XData WarningPlugin [ MimeType = text/plain ]
{
    import decimal

    STEP = "@STEP@"
    KIND = "zz-test-warning"


    def detect(tables, context, readings):
        found = []
        for reading in readings or []:
            if reading["source"] == "zz-boom":
                raise RuntimeError("the reading of the source zz-boom is refused")
            if reading["source"] not in ("zz-test", "zz-half"):
                continue
            hour = reading["readingHour"]
            stamp = hour[0:4] + hour[5:7] + hour[8:10] + "T" + hour[11:13] + hour[14:16] + "Z"
            prefix = "zz-test_" if reading["source"] == "zz-test" else "zz-zz_"
            highest = str(decimal.Decimal(reading["humidity"]) + decimal.Decimal("0.004"))
            found.append({"subject": prefix + stamp, "source": reading["source"], "start": hour, "hours": 12, "highest": highest, "dataTime": reading["dataTime"]})
        return found
}

XData JobPlugin [ MimeType = text/plain ]
{
    STEP = "@STEP@"
    KIND = "zz-test-job"


    def detect(tables, context, readings):
        from ocudocket import items
        item = {"subject": "all", "rows": {"columns": ["zz-test-job.col.total"], "main": 0, "rows": [{"kind": "total", "cells": [items.text("")]}]}, "amount": None}
        return [item for reading in (readings or []) if reading["source"] == "zz-job"][:1]
}

XData LaterPlugin [ MimeType = text/plain ]
{
    STEP = "@STEP@"
    KIND = "zz-test-later"
    raise RuntimeError("zz_test_later was imported while its step is off")


    def detect(tables, context, readings):
        return []
}

/// The fixture classes: a persistent class with rows, two cubes over it, and the declaration of each cube.
Parameter Fact = "OcuDocket.Test.Flow.ZzRecomputeFact";

Parameter OwnCube = "OcuDocket.Test.Flow.ZzRecomputeOwnCube";

Parameter OwnDeclaration = "OcuDocket.Test.Flow.ZzRecomputeOwnDeclaration";

Parameter CandidateCube = "OcuDocket.Test.Flow.ZzRecomputeCandidateCube";

Parameter CandidateDeclaration = "OcuDocket.Test.Flow.ZzRecomputeCandidateDeclaration";

/// The class that names a cube that does not exist, its cube name, and the declaration of it (OverCandidates 0): while it is
/// compiled, the build of the own cubes fails.
Parameter NoCube = "OcuDocket.Test.Flow.ZzRecomputeNoCube";

Parameter NoCubeName = "OcuZzRecomputeNoCube";

Parameter BrokenDeclaration = "OcuDocket.Test.Flow.ZzRecomputeBrokenDeclaration";

/// The recompute command that records Apply's queued output (QueueSource).
Parameter QueueCommand = "OcuDocket.Test.Flow.ZzRecomputeQueueCommand";

/// The files of the plug-ins, below the manager directory's python/ folder.
Parameter WarningFile = "ocudocket/warnings/zz_test_warning.py";

Parameter JobFile = "ocudocket/jobs/zz_test_job.py";

Parameter LaterFile = "ocudocket/warnings/zz_test_later.py";

/// The uid of the warning the test reading gives.
Parameter Uid = "zz-test-warning__zz-test_20261211T0900Z";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// The message header mark taken before the test: the Reconciles after it are the test's own.
Property Mark As %Integer [ InitialExpression = 0 ];

/// On an instance whose install has ended: pauses the reconciler, saves the install's record, switches step 1 on, runs the declarations, compiles the
/// fixtures, plants the three plug-ins and restarts the change item so that its job loads the package with them. On any other
/// instance it touches nothing. A failure puts everything back before it answers.
Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).PauseReconciler()
    If $$$ISERR(sc) {
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler()
        Quit sc
    }
    Kill ^||OcuDocketRecomputeConfig
    Merge ^||OcuDocketRecomputeConfig = ^OcuDocket.Config
    Set ^||OcuDocketRecomputeSaved = 1
    Set ^OcuDocket.Config("steps") = "0 1"
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).ListRecorded()
    If $$$ISOK(sc) Set sc = ..Fixtures()
    If $$$ISOK(sc) Set sc = ..Plant()
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $$$ISERR(sc) {
        Do ..TearDown()
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler()
        Quit sc
    }
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Set sc = ..TearDown()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler()
    Quit sc
}

/// Removes what the class made, in the order that keeps the bridge usable: its records, the bytes of ocudocket/plain.py if a test
/// left them changed, the plug-in files and a restart of the change item, the fixture classes, and the install's record. It does
/// nothing when nothing was saved. Everything is removed all the same; the status is Unplant's (the plug-in files and the web jobs'
/// recycle).
ClassMethod TearDown() As %Status
{
    If '$Get(^||OcuDocketRecomputeSaved) Quit $$$OK
    Do ..Purge()
    Do ##class(OcuDocket.Test.Rules.BridgeTest).UnchangeFile("ocudocket/plain.py")
    Set sc = ..Unplant()
    Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    Do ..KillCubes()
    Do ..Unbreak()
    For name = ..#OwnDeclaration, ..#CandidateDeclaration, ..#OwnCube, ..#CandidateCube, ..#Fact, ..#QueueCommand {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    }
    Kill ^IRIS.TempOcuDocketTest("recompute")
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketRecomputeConfig
    Kill ^||OcuDocketRecomputeConfig, ^||OcuDocketRecomputeSaved
    Quit sc
}

/// Compiles the fixtures: the fact class with two rows, a cube over it declared with OverCandidates 0 and one declared with 1.
ClassMethod Fixtures() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#Fact, $ClassMethod(fixture, "Source", $ClassName(), "FactSource", ..#Fact, "", "0"))
    If $$$ISOK(sc) Set sc = ..MakeCube(..#OwnCube, "OcuZzRecomputeOwn", ..#OwnDeclaration, 0)
    If $$$ISOK(sc) Set sc = ..MakeCube(..#CandidateCube, "OcuZzRecomputeCandidate", ..#CandidateDeclaration, 1)
    If $$$ISOK(sc) {
        Do ..KillCubes()
        Do ..ResetFacts()
    }
    Quit sc
}

/// Deletes the data of both fixture cubes, so that a cube built by an earlier run leaves no fact behind.
ClassMethod KillCubes()
{
    For class = ..#OwnCube, ..#CandidateCube {
        If ##class(%Dictionary.CompiledClass).%ExistsId(class) Do ##class(%DeepSee.Utils).%KillCube($ClassMethod(class, "%GetCubeName"))
    }
}

/// Compiles a cube class named cubeName and the declaration of it whose OverCandidates is over.
ClassMethod MakeCube(class As %String, cubeName As %String, declaration As %String, over As %Boolean) As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set text = $Replace($ClassMethod(fixture, "Source", $ClassName(), "CubeSource", class, "", "0"), "@CUBE@", cubeName)
    Set sc = $ClassMethod(fixture, "Create", class, text)
    If $$$ISERR(sc) Quit sc
    Set text = $Replace($Replace($ClassMethod(fixture, "Source", $ClassName(), "DeclarationSource", declaration, "", "0"), "@CLASS@", class), "@OVER@", over)
    Quit $ClassMethod(fixture, "Create", declaration, text)
}

/// Compiles the class that names a cube that does not exist and a declaration of that cube with OverCandidates 0, so that the
/// build of the own cubes fails while they exist.
ClassMethod Break() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set text = $Replace($ClassMethod(fixture, "Source", $ClassName(), "NoCubeSource", ..#NoCube, "", "0"), "@CUBE@", ..#NoCubeName)
    Set sc = $ClassMethod(fixture, "Create", ..#NoCube, text)
    If $$$ISERR(sc) Quit sc
    Set text = $Replace($Replace($ClassMethod(fixture, "Source", $ClassName(), "DeclarationSource", ..#BrokenDeclaration, "", "0"), "@CLASS@", ..#NoCube), "@OVER@", 0)
    Quit $ClassMethod(fixture, "Create", ..#BrokenDeclaration, text)
}

/// Removes the classes Break compiled, when they exist.
ClassMethod Unbreak()
{
    For name = ..#BrokenDeclaration, ..#NoCube {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    }
}

/// The fact class holds exactly two rows.
ClassMethod ResetFacts()
{
    Do $ClassMethod(..#Fact, "%DeleteExtent")
    For label = "a", "b" {
        Set row = $ClassMethod(..#Fact, "%New")
        Set row.Label = label, row.Amount = 1
        Do row.%Save()
    }
}

/// The path of a file of the copied Python package (BridgeTest.PackagePath).
ClassMethod PackagePath(relative As %String) As %String
{
    Quit ##class(OcuDocket.Test.Rules.BridgeTest).PackagePath(relative)
}

/// Writes the three plug-in files.
ClassMethod Plant() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set bridge = "OcuDocket.Test.Rules.BridgeTest"
    Set sc = $ClassMethod(bridge, "WriteFile", ..#WarningFile, $ClassMethod(fixture, "Source", $ClassName(), "WarningPlugin", "", "", "1"))
    If $$$ISOK(sc) Set sc = $ClassMethod(bridge, "WriteFile", ..#JobFile, $ClassMethod(fixture, "Source", $ClassName(), "JobPlugin", "", "", "1"))
    If $$$ISOK(sc) Set sc = $ClassMethod(bridge, "WriteFile", ..#LaterFile, $ClassMethod(fixture, "Source", $ClassName(), "LaterPlugin", "", "", "back-test"))
    Quit sc
}

/// Removes the three plug-in files through BridgeTest.RemoveFile, which also recycles the web jobs. Every file is tried; the status
/// is the first error.
ClassMethod Unplant() As %Status
{
    Set sc = $$$OK
    For relative = ..#WarningFile, ..#JobFile, ..#LaterFile {
        Set removed = ##class(OcuDocket.Test.Rules.BridgeTest).RemoveFile(relative)
        If $$$ISERR(removed), $$$ISOK(sc) Set sc = removed
    }
    Quit sc
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Purge(), ..KillCubes(), ..ResetFacts()
    Set ..Mark = ..HeaderMark()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Unbreak(), ..Settle(..Mark), ..Purge(), ..ResetFacts()
    Quit $$$OK
}

/// Waits up to 20 seconds until every message header of the command class (Reconcile by default) after the mark is processed
/// (its status is no longer created, queued or delivered: a message that the change item is running is delivered). A reconcile
/// that the recompute queued builds the candidate cubes, so a check of that cube, and the end of a test, settle the queue first.
/// The status is an error when messages were still unprocessed at the last check, or when the message headers could not be read.
ClassMethod Settle(mark As %Integer, commandClass As %String = "OcuDocket.Flow.Reconcile") As %Status
{
    Set pending = 0, unread = 0
    For tries = 1:1:20 {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE MessageBodyClassName = ? AND ID > ? AND Status IN (1, 2, 3)", commandClass, mark)
        If result.%SQLCODE < 0 {
            Set unread = result.%SQLCODE
            Quit
        }
        Do result.%Next()
        Set pending = +result.n
        If pending = 0 Quit
        Hang 1
    }
    If unread Quit $$$ERROR($$$GeneralError, "The message headers of " _ commandClass _ " cannot be read: SQLCODE " _ unread _ ".")
    Quit $Select(pending = 0: $$$OK, 1: $$$ERROR($$$GeneralError, pending _ " message(s) of " _ commandClass _ " after the message header " _ mark _ " were still unprocessed after 20 seconds."))
}

/// Deletes every candidate record of a test kind and every reading of a test source, through the data API.
ClassMethod Purge()
{
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).DeleteWhere("OcuHumidPeriod", "kind LIKE 'zz-test-%'")
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).DeleteWhere("OcuHumidityReading", "source LIKE 'zz-%'")
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// A stored reading of the source, hour and humidity.
ClassMethod MakeReading(uid As %String, source As %String, hour As %String, humidity As %Numeric) As %Status
{
    Quit ##class(OcuDocket.Test.Product.ReadingsFixture).MakeReading(uid, source, hour, humidity)
}

/// An open record of the kind zz-test-other, which no plug-in returns and no recompute runs.
ClassMethod MakeOther(uid As %String) As %Status
{
    Set record = {"uid": (uid), "kind": "zz-test-other", "subject": "x", "state": "open", "source": "zz-other", "start": "2026-12-11T09:00:00Z", "hours": 12, "highest": 70, "dataTime": "2026-12-11T05:30:00Z"}
    Quit ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf("OcuHumidPeriod"), record, .reply)
}

/// The record of the warning uid: an object that holds found, and the columns state, issueUid, source, hours and highest.
ClassMethod Row(uid As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidPeriod", "state, issueUid, source, hours, highest", uid)
}

/// How many candidate records of the kind the head object holds.
ClassMethod Rows(kind As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidPeriod WHERE kind = ?", kind)
    Do result.%Next()
    Quit result.n
}

/// The highest message header id: the mark of Reconciles queued after it.
ClassMethod HeaderMark() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) AS m FROM Ens.MessageHeader")
    Do result.%Next()
    Quit +result.m
}

/// How many Reconcile messages were queued after the mark.
ClassMethod Reconciles(mark As %Integer) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE MessageBodyClassName = 'OcuDocket.Flow.Reconcile' AND ID > ?", mark)
    Do result.%Next()
    Quit result.n
}

/// The highest event log id: the mark of the entries written after it.
ClassMethod LogMark() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) AS m FROM Ens_Util.Log")
    Do result.%Next()
    Quit +result.m
}

/// How many event log entries written after the mark contain the text, character for character (no wildcard).
ClassMethod Logged(mark As %Integer, text As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND Text [ ?", mark, text)
    Do result.%Next()
    Quit result.n
}

/// How many fact rows the built cube class holds.
ClassMethod Facts(cubeClass As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM " _ $Translate(cubeClass, ".", "_") _ ".Fact")
    Do result.%Next()
    Quit result.n
}

/// The milliseconds between the creation and the processing of the latest Recompute message header: the time the change item
/// took for it. -1 when the header cannot be read. It reads no clock.
ClassMethod Milliseconds() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 DATEDIFF('ms', TimeCreated, TimeProcessed) AS ms FROM Ens.MessageHeader WHERE MessageBodyClassName = 'OcuDocket.Flow.Recompute' ORDER BY ID DESC")
    If result.%SQLCODE < 0 Quit -1
    If 'result.%Next() Quit -1
    Quit +result.ms
}

/// The outcome of a recompute sent through the gate, or of the command of the class when one is given. An outcome of none when
/// none came.
Method Run(command As %String = "OcuDocket.Flow.Recompute") As OcuDocket.Flow.Outcome
{
    Set sc = ##class(OcuDocket.Flow.Gate).Send($ClassMethod(command, "%New"), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    If '$IsObject(outcome) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Quit outcome
}

Method TestTheRecomputeIsSentFirstAtInstall()
{
    Set commands = ##class(OcuDocket.Ops.AfterInstall).InstallCommands()
    Do $$$AssertEquals(commands.%Get(0), "OcuDocket.Flow.Recompute", "the recompute is the first command the installer sends")
    Do $$$AssertEquals(+$Parameter("OcuDocket.Flow.Recompute", "InstallOrder"), 1, "its install order is 1")
    Do $$$AssertEquals(commands.%Get(1), "OcuDocket.Flow.Reconcile", "the reconcile is the second")
    Do $$$AssertEquals(+$Parameter("OcuDocket.Flow.Reconcile", "InstallOrder"), 2, "its install order is 2")
}

Method TestTheTimerIsPausedWhileTheClassRuns()
{
    If '..Guard() Quit
    Set item = $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.IssueKpiFixture).Paused() >= 1, "the class holds a pause of the reconciler, taken before it wrote any record")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "so the timer does not run, and cannot queue a reconcile that these tests would count")
}

Method TestTheRecomputeBuildsOnlyTheOwnCubes()
{
    If '..Guard() Quit
    Do ..KillCubes()
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildOwnCubes(), "the own cubes are built")
    Do $$$AssertEquals(..Facts(..#OwnCube), 2, "the own cube holds its two facts")
    Do $$$AssertEquals(..Facts(..#CandidateCube), 0, "and the candidate cube holds none")
}

/// The job that holds the build lock of a cube by its index, the one lock the product's cube build waits for (^DeepSee.Build).
/// It says so in ^IRIS.TempOcuDocketTest("lock", "held"), holds it for polls polls of one second, says "released", unlocks, and
/// says "ended". A lock it cannot take in 10 seconds is said in "failed", and it ends.
ClassMethod HoldBuildLock(index As %String, polls As %Integer)
{
    Lock +^DeepSee.Build(index):10
    Set locked = $TEST
    If locked {
        Set ^IRIS.TempOcuDocketTest("lock", "held") = 1
        For poll = 1:1:polls Hang 1
        Set ^IRIS.TempOcuDocketTest("lock", "released") = 1
        Lock -^DeepSee.Build(index)
    } Else {
        Set ^IRIS.TempOcuDocketTest("lock", "failed") = 1
    }
    Set ^IRIS.TempOcuDocketTest("lock", "ended") = 1
}

/// Builds the own cubes (Recompute.BuildCubes(0)) while another process holds the own fixture cube's build lock for polls polls
/// of one second, and answers the status of the build. Only step 0 is on for the call, so the fixture cube is the only own cube,
/// and the steps are put back. It waits until the holder has ended and clears the holder's flags.
Method BuildUnderLock(polls As %Integer) As %Status
{
    Kill ^IRIS.TempOcuDocketTest("lock")
    Set index = $$$DeepSeeIndex($ClassMethod(..#OwnCube, "%GetCubeName"))
    Job ..HoldBuildLock(index, polls)
    For wait = 1:1:300 {
        If $Get(^IRIS.TempOcuDocketTest("lock", "held")) || $Get(^IRIS.TempOcuDocketTest("lock", "failed")) Quit
        Hang 0.1
    }
    Set held = +$Get(^IRIS.TempOcuDocketTest("lock", "held"))
    Do $$$AssertTrue(held, "another process holds the build lock of the own cube " _ index)
    Set sc = $$$ERROR($$$GeneralError, "the holder did not take the lock")
    If held {
        Set hadSteps = $Data(^OcuDocket.Config("steps")), steps = $Get(^OcuDocket.Config("steps"))
        Set ^OcuDocket.Config("steps") = "0"
        Try {
            Set sc = ##class(OcuDocket.Flow.Recompute).BuildCubes(0)
        } Catch exception {
            Set sc = exception.AsStatus()
        }
        If hadSteps {
            Set ^OcuDocket.Config("steps") = steps
        } Else {
            Kill ^OcuDocket.Config("steps")
        }
    }
    For wait = 1:1:(polls * 2 + 60) {
        If $Get(^IRIS.TempOcuDocketTest("lock", "ended")) Quit
        Hang 0.5
    }
    Do $$$AssertTrue($Get(^IRIS.TempOcuDocketTest("lock", "ended")), "the holder ended")
    Kill ^IRIS.TempOcuDocketTest("lock")
    Quit sc
}

Method TestABuildLockedByAnotherProcessIsTriedAgainUntilItIsReleased()
{
    If '..Guard() Quit
    Do ..KillCubes()
    Do $$$AssertStatusOK(..BuildUnderLock(4), "the build ends OK after the holder released the lock")
    Do $$$AssertEquals(..Facts(..#OwnCube), 2, "the own cube holds its two facts")
}

Method TestABuildLockedPastEveryTryEndsInTheLockError()
{
    If '..Guard() Quit
    Do ..KillCubes()
    Set sc = ..BuildUnderLock(20)
    Do $$$LogMessage("the status of a build that stayed locked holds the error codes " _ $SYSTEM.Status.GetErrorCodes(sc))
    Do $$$AssertStatusNotOK(sc, "the build ends failed")
    Do $$$AssertTrue($SYSTEM.Status.Equals(sc, $$$NoCubeLock), "the error carries the lock code " _ $$$NoCubeLock)
}

Method TestACandidateIsWrittenOpenUpdatedWithdrawnAndNotWrittenAgain()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Set readingUid = "zz-recompute-reading"
    Do $$$AssertStatusOK(..MakeReading(readingUid, "zz-test", "2026-12-11T09:00:00Z", 93), "the reading is stored")
    Do ..Settle(..Mark)
    Do $$$AssertEquals(..Facts(..#CandidateCube), 0, "the candidate cube holds no fact before")
    Set otherUid = "zz-test-other__x"
    Do $$$AssertStatusOK(..MakeOther(otherUid), "an open record of a kind that does not run is stored")

    // New: the record is written open, the own cube is built, the candidate cube is not, one reconcile is queued.
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), version = ##class(OcuDocket.Core.StateVersion).Current(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$LogMessage("a recompute with the test warning took " _ ..Milliseconds() _ " ms by its message header")
    Do $$$AssertEquals(outcome.Outcome, "applied", "new: the recompute is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "new: it changed what a reader sees")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.found, 1, "new: the record " _ uid _ " exists")
    Do $$$AssertEquals(row.state, "open", "new: its state is open")
    Do $$$AssertEquals(row.source, "zz-test", "new: it holds the declared attribute source")
    Do $$$AssertEquals(+row.hours, 12, "new: and hours")
    Do $$$AssertEquals(+row.highest, 93, "new: and highest")
    Do $$$AssertEquals(row.issueUid, "", "new: and no issue")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "new: the state version moved once")
    Do $$$AssertNotEquals(##class(OcuDocket.Core.StateVersion).Current(), version, "new: the version reads other")
    Do $$$AssertEquals(..Reconciles(mark), 1, "new: one reconcile was queued")
    Do $$$AssertEquals(..Facts(..#OwnCube), 2, "new: the own cube's fact table holds its source rows")
    Do ..Settle(mark)
    Do $$$AssertEquals(..Facts(..#CandidateCube), 2, "new: the reconcile built the candidate cube")

    // Same again: equal values, nothing written.
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Outcome, "applied", "same again: applied")
    Do $$$AssertEquals(outcome.Changed, 0, "same again: nothing changed")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "same again: the state version did not move")
    Do $$$AssertEquals(..Reconciles(mark), 0, "same again: no reconcile was queued")

    // Changed values: the issue is kept, the highest follows the reading.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("OcuHumidPeriod"), uid, {"issueUid": "zz-recompute-issue"}), "the issue scaffold is written")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("OcuHumidityReading"), readingUid, {"humidity": 95}), "the reading changes")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Changed, 1, "changed values: the recompute changed something")
    Set row = ..Row(uid)
    Do $$$AssertEquals(+row.highest, 95, "changed values: highest follows the reading")
    Do $$$AssertEquals(row.state, "open", "changed values: the state stays open")
    Do $$$AssertEquals(row.issueUid, "zz-recompute-issue", "changed values: the issue is kept")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "changed values: the state version moved once")
    Do $$$AssertEquals(..Reconciles(mark), 1, "changed values: one reconcile was queued")

    // Not returned: the reading goes, the record is withdrawn and keeps its issue.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf("OcuHumidityReading"), readingUid), "the reading is deleted")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Changed, 1, "not returned: the recompute changed something")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state, "withdrawn", "not returned: the record is withdrawn")
    Do $$$AssertEquals(row.issueUid, "zz-recompute-issue", "not returned: the issue is kept")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "not returned: the state version moved once")
    Do $$$AssertEquals(..Reconciles(mark), 1, "not returned: one reconcile was queued")

    // Returned again: a withdrawn record is never written again.
    Do $$$AssertStatusOK(..MakeReading(readingUid, "zz-test", "2026-12-11T09:00:00Z", 99), "the reading comes back")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Outcome, "applied", "returned again: applied")
    Do $$$AssertEquals(outcome.Changed, 0, "returned again: nothing changed")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state, "withdrawn", "returned again: the record is still withdrawn")
    Do $$$AssertEquals(+row.highest, 95, "returned again: and holds the values it had")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "returned again: the state version did not move")
    Do $$$AssertEquals(..Reconciles(mark), 0, "returned again: no reconcile was queued")
    Do $$$AssertEquals(..Rows("zz-test-warning"), 1, "returned again: the kind still holds one record")

    // Other kinds: a record of a kind that did not run was neither read for the match nor withdrawn, in any of the runs.
    Set row = ..Row(otherUid)
    Do $$$AssertEquals(row.state, "open", "other kinds: the record of a kind that did not run is still open")
    Do $$$AssertEquals(+row.highest, 70, "other kinds: and holds the values it had")
}

Method TestAConfirmedRecordIsUpdatedInPlaceAndASettledOrFailedOneIsNeverWritten()
{
    If '..Guard() Quit
    Set path = ##class(OcuDocket.Product.DataApi).PathOf("OcuHumidPeriod")
    Set readingPath = ##class(OcuDocket.Product.DataApi).PathOf("OcuHumidityReading")
    Set base = "zz-test-warning__zz-test_20261211T"
    Set a = base _ "0900Z", b = base _ "1000Z", c = base _ "1100Z", d = base _ "1200Z"
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-a", "zz-test", "2026-12-11T09:00:00Z", 93), "reading A is stored")
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-b", "zz-test", "2026-12-11T10:00:00Z", 90), "reading B is stored")
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-c", "zz-test", "2026-12-11T11:00:00Z", 80), "reading C is stored")
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-d", "zz-test", "2026-12-11T12:00:00Z", 70), "reading D is stored")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Changed, 1, "four records are written")
    Do $$$AssertEquals(..Rows("zz-test-warning"), 4, "the kind holds four records")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "four writes move the state version once")
    Do $$$AssertEquals(..Reconciles(mark), 1, "and queue one reconcile, not one for each record")

    // A command or the reconciler, not the recompute, moves a record out of open, through the writer (AD-27); the test sets the
    // states through the data API in their place: A is confirmed with an issue, B and D settled, C failed.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(path, a, {"state": "confirmed", "issueUid": "zz-recompute-issue-a"}), "A is confirmed")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(path, b, {"state": "settled"}), "B is settled")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(path, c, {"state": "failed"}), "C is failed")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(path, d, {"state": "settled"}), "D is settled")

    // Returned with other values: the confirmed record follows, the settled and the failed one are not written.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(readingPath, "zz-recompute-a", {"humidity": 94}), "reading A changes")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(readingPath, "zz-recompute-b", {"humidity": 91}), "reading B changes")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(readingPath, "zz-recompute-c", {"humidity": 81}), "reading C changes")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Changed, 1, "confirmed: the recompute changed something")
    Set row = ..Row(a)
    Do $$$AssertEquals(row.state, "confirmed", "confirmed: the state is kept")
    Do $$$AssertEquals(row.issueUid, "zz-recompute-issue-a", "confirmed: the issue is kept")
    Do $$$AssertEquals(+row.highest, 94, "confirmed: the highest follows the reading")
    Set row = ..Row(b)
    Do $$$AssertEquals(row.state, "settled", "settled: the state is kept")
    Do $$$AssertEquals(+row.highest, 90, "settled: the record is not written")
    Set row = ..Row(c)
    Do $$$AssertEquals(row.state, "failed", "failed: the state is kept")
    Do $$$AssertEquals(+row.highest, 80, "failed: the record is not written")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
    Do $$$AssertEquals(..Reconciles(mark), 1, "one reconcile was queued")

    // Not returned: the confirmed record is withdrawn, the settled one stays settled.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete(readingPath, "zz-recompute-a"), "reading A is deleted")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete(readingPath, "zz-recompute-d"), "reading D is deleted")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Changed, 1, "not returned: the recompute changed something")
    Set row = ..Row(a)
    Do $$$AssertEquals(row.state, "withdrawn", "not returned: the confirmed record is withdrawn")
    Do $$$AssertEquals(row.issueUid, "zz-recompute-issue-a", "not returned: and keeps its issue")
    Do $$$AssertEquals(..Row(d).state, "settled", "not returned: the settled record stays settled")
    Do $$$AssertEquals(..Row(b).state, "settled", "the other settled record stays settled")
    Do $$$AssertEquals(..Row(c).state, "failed", "the failed record stays failed")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "not returned: the state version moved once")
    Do $$$AssertEquals(..Reconciles(mark), 1, "not returned: one reconcile was queued")
}

Method TestABridgeErrorChangesNothing()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-reading", "zz-test", "2026-12-11T09:00:00Z", 93), "the reading is stored")
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Changed, 1, "the record is written first")
    Do $$$AssertEquals(..Row(uid).state, "open", "and is open")

    // A reading the warning plug-in refuses, and a third fact row that a build would count.
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-boom", "zz-boom", "2026-12-11T10:00:00Z", 90), "the reading that makes detect raise is stored")
    Set row = $ClassMethod(..#Fact, "%New")
    Set row.Label = "c", row.Amount = 1
    Do row.%Save()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark(), logMark = ..LogMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Outcome, "failed", "a detect that raises fails the recompute")
    Do $$$AssertEquals(outcome.Changed, 0, "it changed nothing")
    Do $$$AssertEquals(..Row(uid).state, "open", "the open record is as it was")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the state version did not move")
    Do $$$AssertEquals(..Reconciles(mark), 0, "no reconcile was queued")
    Do $$$AssertEquals(..Facts(..#OwnCube), 2, "no cube was built")
    Do $$$AssertTrue(..Logged(logMark, "zz_test_warning") > 0, "the error is in the event log and names the plug-in")
}

/// The recompute command that records Apply's queued output, compiled, and its switches cleared. Answers the status of the compile.
ClassMethod MakeQueueCommand() As %Status
{
    Kill ^IRIS.TempOcuDocketTest("recompute")
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Quit $ClassMethod(fixture, "Create", ..#QueueCommand, $ClassMethod(fixture, "Source", $ClassName(), "QueueSource", ..#QueueCommand, "", "0"))
}

/// AC 3 (F-16): Apply answers queued 1 when it wrote a candidate and queued the reconcile. The command that records the output is
/// sent through the gate.
Method TestARecomputeThatWroteACandidateAnswersQueuedOne()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..MakeQueueCommand(), "a recompute command that records Apply's queued output is compiled")
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-reading", "zz-test", "2026-12-11T09:00:00Z", 93), "a reading for the warning is stored")
    Set mark = ..HeaderMark()
    Set outcome = ..Run(..#QueueCommand)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#QueueCommand)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the recompute is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "it changed one record")
    Do $$$AssertEquals($Get(^IRIS.TempOcuDocketTest("recompute", "queued")), 1, "queued is 1")
    Do $$$AssertEquals(..Reconciles(mark), 1, "and one reconcile was queued")
}

/// AC 3 (F-16): a write whose queue of the reconcile fails answers changed 1, queued 0 and the queue's error, so that a caller
/// (Action.RecomputeAfter) queues the reconcile itself.
Method TestARecomputeWhoseQueueOfTheReconcileFailsAnswersChangedOneAndQueuedZero()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..MakeQueueCommand(), "a recompute command whose queue can fail is compiled")
    Set ^IRIS.TempOcuDocketTest("recompute", "queueFails") = 1
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-reading", "zz-test", "2026-12-11T09:00:00Z", 93), "a reading for the warning is stored")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark(), logMark = ..LogMark()
    Set outcome = ..Run(..#QueueCommand)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#QueueCommand)
    Do $$$AssertEquals(outcome.Outcome, "failed", "the failed queue fails the recompute")
    Do $$$AssertEquals(outcome.Changed, 1, "it answers changed 1: the record is written")
    Do $$$AssertEquals(..Row(..#Uid).state, "open", "the record is open")
    Do $$$AssertEquals($Get(^IRIS.TempOcuDocketTest("recompute", "queued"), "none"), 0, "queued is 0")
    Do $$$AssertEquals(..Reconciles(mark), 0, "no reconcile was queued")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once for the written record")
    Do $$$AssertTrue(..Logged(logMark, "The test queue of the reconcile fails.") > 0, "the queue's error is in the event log")
}

Method TestACandidateWithNoHeadObjectWritesNothing()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-reading", "zz-test", "2026-12-11T09:00:00Z", 93), "a reading for the warning is stored")
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-job", "zz-job", "2026-12-11T09:00:00Z", 90), "a reading that gives a job candidate is stored")
    Do $$$AssertEquals(..Facts(..#OwnCube), 0, "the own cube holds no fact before")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark(), logMark = ..LogMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Outcome, "failed", "a candidate of a group no object holds fails the recompute")
    Do $$$AssertEquals(outcome.Changed, 0, "it changed nothing")
    Do $$$AssertEquals(..Rows("zz-test-warning"), 0, "the warning that was returned beside it is not written")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the state version did not move")
    Do $$$AssertEquals(..Reconciles(mark), 0, "no reconcile was queued")
    Do $$$AssertEquals(..Facts(..#OwnCube), 2, "the own cubes were built before the writer refused the candidate")
    Do $$$AssertTrue(..Logged(logMark, "zz-test-job") > 0, "the error is in the event log and names the kind")
}

Method TestAWriteErrorAfterAWriteStillQueuesTheReconcile()
{
    If '..Guard() Quit
    Set taken = "zz-test-warning__zz-zz_20261211T1000Z"
    Do $$$AssertStatusOK(..MakeOther(taken), "a record of a kind that does not run holds the uid of the second candidate, so the data API refuses its create")
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-reading", "zz-test", "2026-12-11T09:00:00Z", 93), "a reading for the first candidate is stored")
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-half", "zz-half", "2026-12-11T10:00:00Z", 90), "a reading for the second candidate is stored")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark()
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Outcome, "failed", "the refused create fails the recompute")
    Do $$$AssertEquals(outcome.Changed, 1, "and it answers a change: the record created before the refused one stays")
    Do $$$AssertEquals(..Row(..#Uid).state, "open", "the record created before the refused one stays open")
    Do $$$AssertEquals(..Row(taken).source, "zz-other", "the record of the other kind is not overwritten")
    Do $$$AssertEquals(..Reconciles(mark), 1, "one reconcile is still queued for the record that was created (AD-7)")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once for the record that was written (DW-181)")
}

Method TestAFailedCubeBuildStillWritesTheCandidateAndAnswersTheBuildError()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-reading", "zz-test", "2026-12-11T09:00:00Z", 93), "the reading is stored")
    Do $$$AssertStatusOK(..Break(), "a loaded cube declaration names a cube that does not exist, so the build of the own cubes fails")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark(), logMark = ..LogMark()
    Set outcome = ..Run()
    Do ..Unbreak()
    Do $$$AssertEquals(outcome.Outcome, "failed", "the failed build fails the recompute")
    Do $$$AssertEquals(outcome.Changed, 1, "and it answers a change: the candidate is written all the same")
    Do $$$AssertEquals(..Row(..#Uid).state, "open", "the candidate is written open")
    Do $$$AssertEquals(..Reconciles(mark), 1, "one reconcile is queued for it (AD-7)")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once for the written record (KeepsWrites)")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND UPPER(Text) [ ?", logMark, $ZConvert(..#NoCubeName, "U"))
    Do result.%Next()
    Do $$$AssertTrue(result.n > 0, "the build's error is in the event log and names the cube")
}

Method TestAStaleChangeItemChangesNothing()
{
    If '..Guard() Quit
    Set bridge = "OcuDocket.Test.Rules.BridgeTest"
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-reading", "zz-test", "2026-12-11T09:00:00Z", 93), "the reading is stored")
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Changed, 1, "the record is written while the change item runs the files on disk")
    Do $$$AssertStatusOK(..MakeReading("zz-recompute-later", "zz-test", "2026-12-11T10:00:00Z", 90), "a reading that would give a second record is stored")
    Do $$$AssertStatusOK($ClassMethod(bridge, "ChangeFile", "ocudocket/plain.py"), "a file of the package now holds other bytes than the change item loaded")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), mark = ..HeaderMark(), logMark = ..LogMark()
    Set outcome = ..Run()
    Do $ClassMethod(bridge, "UnchangeFile", "ocudocket/plain.py")
    Do $$$AssertEquals(outcome.Outcome, "failed", "the restart refusal fails the recompute; it is never read as no candidates")
    Do $$$AssertEquals(outcome.Changed, 0, "it changed nothing")
    Do $$$AssertEquals(..Rows("zz-test-warning"), 1, "the second record is not written")
    Do $$$AssertEquals(..Row(..#Uid).state, "open", "the first record is as it was")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the state version did not move")
    Do $$$AssertEquals(..Reconciles(mark), 0, "no reconcile was queued")
    Do $$$AssertTrue(..Logged(logMark, $Parameter("OcuDocket.Rules.Bridge", "RestartMessage")) > 0, "the restart text is in the event log")
    Set outcome = ..Run()
    Do $$$AssertEquals(outcome.Changed, 1, "with its bytes put back the change item runs again and writes the second record")
}

}
