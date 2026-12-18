/// Pins OcuDocket.Ops.LanguageServer, the install's step that makes sure the External Language Server answers before the dataset
/// load and names a LOAD DATA failure of SQLCODE -219: Ready starts a stopped server for every plan that loads (all, main and bom)
/// and answers with its STEP line and the mark of the diagnostics, answers at once when the server already runs, does nothing
/// when the plan loads nothing, waits out a port that another socket holds and then starts the server, stops with the named
/// message and the server's state when the port stays held, stops with the named message and the state when the server cannot
/// start (after the budget and the pauses, 2 tries here), pauses only between tries (read from its source), and Named names the
/// files whose statement got -219 while it keeps the row check's text. The messages are compared with their literal texts.
/// SYSTEM STATE IT CHANGES: this test stops and starts the instance's External Language Server %Java Server, and
/// TestReadyStopsNamedWhenTheServerCannotAnswer sets its JavaHome to a folder that does not exist. Two tests hold the server's port:
/// the class starts a process, the holder (a Python script of the XData Holder, run by the instance's irispython), which holds a
/// socket on the server's address and port that nothing accepts on, and stops it when the test ends (OnAfterOneTest and OnAfterAllTests
/// release it and wait until the port is free or the server, which took it, runs; a port still held then is a failure, and the
/// holder's folder is kept). Every test restores the server's JavaHome and its running state and checks that
/// they are as before the class, and OnAfterAllTests restores them again, so that a later LOAD DATA test (DatasetZeroRowsTest)
/// finds the server as before. TestReadyStartsAStoppedServer, TestReadyProbesForEveryPlanThatLoads and
/// TestNamedNamesTheFilesWithMinus219 add rows to %SQL_Diag.Result and delete them again. Run it on a throwaway stack only,
/// never on the dev slot.
Class OcuDocket.Test.Ops.LanguageServerTest Extends %UnitTest.TestCase
{

/// The server's JavaHome before the test class ran.
Property JavaHome As %String;

/// Whether the server ran before the test class.
Property WasRunning As %Boolean;

/// The IDs of the rows the tests seeded.
Property Seeded As %String;

/// The scratch folder of the port holder that runs, empty when none was started.
Property HoldFolder As %String;

/// The holder of the server's port. It binds a socket to the address and port with SO_REUSEADDR, so that the TIME_WAIT sockets
/// that a stopped server leaves on its port (up to 60 s) do not stop it, listens with a backlog of 0 and fills that backlog with
/// connections of its own that it never accepts. So IRIS cannot open a server socket on the port (it reads the port as in use and
/// starts nothing), and a connect to the port is not answered: it waits out its timeout and fails with "Connection cannot be
/// established", as it does against a port that another socket holds. It writes the file held in its folder, and ends when the
/// file stop appears in the folder or after the given seconds. It reads no clock: the seconds are counted in waits of 0.2 s.
XData Holder [ MimeType = text/plain ]
{
import os
import socket
import sys
import time

folder = sys.argv[1]
polls = int(float(sys.argv[2]) * 5)
sock = socket.socket()
sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
for _ in range(50):
    try:
        sock.bind((sys.argv[3], int(sys.argv[4])))
        break
    except OSError:
        time.sleep(0.2)
else:
    sys.exit(1)
sock.listen(0)
fillers = []
for _ in range(3):
    filler = socket.socket()
    filler.setblocking(False)
    filler.connect_ex((sys.argv[3], int(sys.argv[4])))
    fillers.append(filler)
    time.sleep(0.2)
with open(os.path.join(folder, "held"), "w", encoding="utf-8") as handle:
    handle.write("held")
for _ in range(polls):
    if os.path.exists(os.path.join(folder, "stop")):
        break
    time.sleep(0.2)
for filler in fillers:
    filler.close()
sock.close()
}

Method OnBeforeAllTests() As %Status
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Set ..JavaHome = $System.external.getServer(server).JavaHome
    Set ..WasRunning = $System.external.isServerRunning(server)
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ..ReleasePort()
    Do ..Restore(1)
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ..ReleasePort()
    Do ..Restore()
    Quit $$$OK
}

/// Puts the server's JavaHome back, starts it again when it was running, and deletes the rows the tests seeded. With check, it
/// then asserts that the JavaHome and the running state are those from before the class.
Method Restore(check As %Boolean = 0)
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Try {
        If $System.external.isServerRunning(server) && '..StopServer() Do $$$AssertFailure("the server kept its port after the stop")
    } Catch exception {
        Do $$$AssertFailure("the server could not be stopped: " _ exception.DisplayString())
    }
    Try {
        If $System.external.getServer(server).JavaHome '= ..JavaHome Do $System.external.modifyServer({"Name": (server), "JavaHome": (..JavaHome)})
    } Catch exception {
        Do $$$AssertFailure("the server's JavaHome could not be put back: " _ exception.DisplayString())
    }
    Try {
        If ..WasRunning && '$System.external.isServerRunning(server) Do $System.external.startServer(server)
    } Catch exception {
        Do $$$AssertFailure("the server could not be started again: " _ exception.DisplayString())
    }
    If check {
        Try {
            Do $$$AssertEquals($System.external.getServer(server).JavaHome, ..JavaHome, "the server's JavaHome is back")
            Do $$$AssertEquals(''$System.external.isServerRunning(server), ''..WasRunning, "the server runs again only when it ran before the class")
        } Catch exception {
            Do $$$AssertFailure("the server's state could not be read: " _ exception.DisplayString())
        }
    }
    Do ..DeleteSeeded()
}

/// Stops the server and waits until its port refuses a connection, at most 100 polls of 0.1 s; 1 when the port was let go.
/// stopServer can return while the old server still holds the port, and a probe in that moment fails at once with
/// "Communication failure on port" instead of starting a new server (measured: 3 of 6 probes right after a stop failed in
/// 0.01 s; stopServer took 0.01 to 8.08 s, and the port was free at most 0.06 s after it returned, in 16 of 16 runs).
Method StopServer() As %Boolean
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Do $System.external.stopServer(server)
    Set port = $System.external.getServer(server).Port, device = "|TCP|" _ (port + 1), up = 1
    For poll = 1:1:100 {
        Open device:("127.0.0.1":port):0
        Set up = $Test
        Close device
        If 'up Quit
        Hang 0.1
    }
    Quit 'up
}

/// The address the server binds to, as the install sees it.
ClassMethod Address() As %String
{
    Quit $System.external.getServer(##class(OcuDocket.Ops.LanguageServer).#Server).BindToIPAddress
}

/// The server's port.
ClassMethod Port() As %String
{
    Quit $System.external.getServer(##class(OcuDocket.Ops.LanguageServer).#Server).Port
}

/// Whether a server socket can be opened on the server's port now, the test IRIS makes before it starts the server.
ClassMethod PortIsFree() As %Boolean
{
    Set device = "|TCP|" _ (..Port() + 1)
    Open device:(:..Port():/BINDTO=..Address()):0
    Set free = ''$Test
    Close device
    Quit free
}

/// Holds the server's port with a process of its own for at most the seconds (the holder script, run by the instance's irispython
/// in a new scratch folder, like WeatherStandIn.Start), and waits up to 15 s until the port is held. OK when it is.
Method HoldPort(seconds As %Integer) As %Status
{
    Do ..ReleasePort()
    Set folder = ##class(%File).NormalizeDirectory("/tmp/ocd-port-holder-" _ $Job _ "-" _ $Extract($Translate($System.Util.CreateGUID(), "-"), 1, 12))
    Do ##class(%File).CreateDirectoryChain(folder)
    Set stream = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||Holder").Data
    Set script = ##class(%Stream.FileCharacter).%New()
    Set script.Filename = folder _ "holder.py"
    Do script.Write(stream.Read(stream.Size))
    Do script.%Save()
    Set ..HoldFolder = folder
    Set python = $System.Util.BinaryDirectory() _ "irispython"
    Set started = $ZF(-100, "/ASYNC", python, folder _ "holder.py", folder, seconds, ..Address(), ..Port())
    If started '= 0 Quit $$$ERROR($$$GeneralError, "The port holder did not start: " _ started)
    For poll = 1:1:75 {
        If ##class(%File).Exists(folder _ "held") Quit
        Hang 0.2
    }
    If '##class(%File).Exists(folder _ "held") Quit $$$ERROR($$$GeneralError, "The port holder did not hold the port within 15 seconds.")
    Quit $$$OK
}

/// Stops the holder, when one was started, and waits up to 20 s until the server's port is free or the server, which took the port
/// once the holder let go, runs. A port still held by then is a failure, and the holder's folder is deleted otherwise.
Method ReleasePort()
{
    If ..HoldFolder = "" Quit
    Set file = ##class(%Stream.FileCharacter).%New()
    Set file.Filename = ..HoldFolder _ "stop"
    Do file.Write("stop")
    Do file.%Save()
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    For poll = 1:1:100 {
        If ..PortIsFree() || $System.external.isServerRunning(server) Quit
        Hang 0.2
    }
    If '..PortIsFree() && '$System.external.isServerRunning(server) {
        Do $$$AssertFailure("the port holder did not let go of the port " _ ..Port() _ " within 20 s")
    } Else {
        Do ##class(%File).RemoveDirectoryTree(..HoldFolder)
    }
    Set ..HoldFolder = ""
}

/// Deletes the rows the tests seeded.
Method DeleteSeeded()
{
    For i = 1:1:$Length(..Seeded, ",") {
        Set id = $Piece(..Seeded, ",", i)
        If id '= "" Do $$$AssertStatusOK(##class(%SQL.Diag.Result).%DeleteId(id), "the seeded row " _ id _ " is deleted")
    }
    Set ..Seeded = ""
}

/// The highest ID in %SQL_Diag.Result, 0 when the table is empty.
ClassMethod LastId() As %Integer
{
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) FROM %SQL_Diag.Result")
    Quit $Select(rs.%Next(): +rs.%GetData(1), 1: 0)
}

/// The highest ID in the activity log of the External Language Server, 0 when it is empty.
ClassMethod LogId() As %Integer
{
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) FROM %Net_Remote.ActivityLog")
    Quit $Select(rs.%Next(): +rs.%GetData(1), 1: 0)
}

/// JavaRunning for the server's port after a stop, read up to 100 times 0.1 s apart until it is 0: StopServer waits only until the
/// port refuses a connection, and the JVM can still be exiting then.
ClassMethod JavaAfterStop() As %String
{
    Set running = 1
    For poll = 1:1:100 {
        Set running = ##class(OcuDocket.Ops.LanguageServer).JavaRunning(..Port())
        If 'running Quit
        Hang 0.1
    }
    Quit running
}

/// The scan of the machine's processes finds the JVM of a running server and does not find it once the server has stopped. It is
/// the only test in which State's Java part sees a running process.
Method TestJavaRunningSeesTheServersJvm()
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Do $$$AssertTrue(..StopServer(), "the server stopped and let its port go")
    Do $$$AssertEquals(..JavaAfterStop(), 0, "no JVM runs for the port while the server is stopped")
    Do $$$AssertTrue($System.external.startServer(server), "the server started")
    Do $$$AssertEquals(##class(OcuDocket.Ops.LanguageServer).JavaRunning(..Port()), 1, "the JVM of the running server is found")
    Do $$$AssertTrue(..StopServer(), "the server stopped and let its port go again")
    Do $$$AssertEquals(..JavaAfterStop(), 0, "no JVM is found once the server has stopped")
}

/// Adds one row to %SQL_Diag.Result with the statement and the code, and returns its ID.
Method Seed(statement As %String, sqlcode As %Integer) As %Integer
{
    Set id = ##class(%SQL.Diag.Result).addDiagResult(0)
    Set ..Seeded = ..Seeded _ $Select(..Seeded = "": "", 1: ",") _ id
    Do ##class(%SQL.Diag.Result).updateStatement(id, statement)
    Do ##class(%SQL.Diag.Result).updateResult(id, 0, sqlcode)
    Quit id
}

Method TestReadyStartsAStoppedServer()
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Do $$$AssertTrue(..StopServer(), "the server stopped and let its port go")
    Do $$$AssertNotTrue($System.external.isServerRunning(server), "the server is stopped")
    Set seeded = ..Seed("LOAD DATA FROM FILE '/zz/zz-mark.csv'", 0)
    Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready("all", .mark, .line)
    Do $$$AssertStatusOK(sc, "Ready answers OK")
    Do $$$AssertTrue($System.external.isServerRunning(server), "the probe started the server")
    Do $$$AssertTrue($Match(line, "^STEP language-server answered after [0-9]+ s \(try 1, budget 150 s\)$"), "the line is the step line, try 1: " _ line)
    Do $$$AssertEquals(mark, ..LastId(), "the mark is the highest ID of the diagnostics")
    Do $$$AssertTrue(mark >= seeded, "and it is at least the ID of a row that was there before: " _ mark _ " against " _ seeded)
}

/// Every plan of Dataset.Decide that loads something (all, main and bom) makes Ready probe: the server is started, the line is
/// the step line and the mark is the highest ID of the diagnostics.
Method TestReadyProbesForEveryPlanThatLoads()
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Set seeded = ..Seed("LOAD DATA FROM FILE '/zz/zz-plans.csv'", 0)
    For plan = "all", "main", "bom" {
        Do $$$AssertTrue(..StopServer(), "the server stopped and let its port go")
        Do $$$AssertNotTrue($System.external.isServerRunning(server), "the server is stopped before the plan " _ plan)
        Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready(plan, .mark, .line)
        Do $$$AssertStatusOK(sc, "Ready is OK for the plan " _ plan)
        Do $$$AssertTrue($System.external.isServerRunning(server), "the probe started the server for the plan " _ plan)
        Do $$$AssertTrue($Match(line, "^STEP language-server answered after [0-9]+ s \(try 1, budget 150 s\)$"), "the step line is written for the plan " _ plan _ ": " _ line)
        Do $$$AssertEquals(mark, ..LastId(), "and the mark is the highest ID of the diagnostics for the plan " _ plan)
        Do $$$AssertTrue(mark >= seeded, "at least the ID of a row that was there before, for the plan " _ plan _ ": " _ mark _ " against " _ seeded)
    }
}

/// A server that already runs and answers is probed once: the step line says try 1 after a few seconds at most (under
/// 5 s; a probe of a running server answers within the same second), the mark is set and the server still runs.
Method TestReadyAnswersAtOnceWhenTheServerRuns()
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.LanguageServer).Ready("all", .mark, .line), "a first Ready makes sure the server runs and answers")
    Do $$$AssertTrue($System.external.isServerRunning(server), "the server runs")
    Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready("all", .mark, .line)
    Do $$$AssertStatusOK(sc, "Ready is OK when the server already runs")
    Do $$$AssertTrue($Match(line, "^STEP language-server answered after [0-9]+ s \(try 1, budget 150 s\)$"), "the step line, try 1: " _ line)
    Set seconds = +$Piece($Piece(line, " after ", 2), " s", 1)
    Do $$$AssertTrue(seconds < 5, "after a few seconds at most: " _ seconds)
    Do $$$AssertEquals(mark, ..LastId(), "the mark is the highest ID of the diagnostics")
    Do $$$AssertTrue($System.external.isServerRunning(server), "and the server still runs")
}

Method TestReadyDoesNothingWhenNothingLoads()
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Do $$$AssertTrue(..StopServer(), "the server stopped and let its port go")
    For plan = "none", "refuse:SC_Data.Carrier" {
        Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready(plan, .mark, .line)
        Do $$$AssertStatusOK(sc, "Ready is OK for the plan " _ plan)
        Do $$$AssertEquals(line, "", "with no line for the plan " _ plan)
        Do $$$AssertEquals(mark, "", "and no mark for the plan " _ plan)
    }
    Do $$$AssertNotTrue($System.external.isServerRunning(server), "the server is still stopped")
}

/// Ready's loop, read from its source: a probe for each try, an end at the first answer, an end when the time since the first try
/// plus the pause is not under the budget, and then the pause, which is Ready's only wait. These are pinned here rather than by
/// time, because a try against a server that cannot start can end before IRIS's 60 s wait (one try in about 25 measured ended
/// after about 18 s), so no elapsed time tells a missing guard from a short try.
Method TestReadyPausesOnlyBetweenTries()
{
    Set text = ##class(OcuDocket.Test.Ops.InstallerTest).Source("Ready", "OcuDocket.Ops.LanguageServer")
    Set loop = $Find(text, "For {")
    Set probe = $Find(text, "Set last = ..Probe()")
    Set answered = $Find(text, "If $$$ISOK(last) Set answered = 1 Quit")
    Set guard = $Find(text, "If ((##class(OcuDocket.Core.Clock).Ticks() - started) + ..#Pause) '< budget Quit")
    Set pause = $Find(text, "Hang ..#Pause")
    Do $$$AssertTrue(loop > 0, "Ready tries in a loop")
    Do $$$AssertTrue((probe > loop) && (answered > probe), "each try probes and the first answer ends the tries")
    Do $$$AssertTrue(guard > answered, "after a failed try the loop ends unless the time since the first try plus the pause is under the budget")
    Do $$$AssertTrue(pause > guard, "and only then the pause")
    Do $$$AssertEquals($Length(text, "Hang "), 2, "and that pause is Ready's only wait")
}

/// The fix: another socket holds the server's port for 40 s (the old 3 tries gave up at 35 s with "Connection cannot be
/// established"). A try on a held port is not a start: it only connects, for 5 s, and fails. Tries are 15 s apart (5 s and the
/// 10 s pause), so the try after the hold ends starts the server, and Ready answers with a try after the first, no earlier than
/// the hold's first 35 s.
Method TestReadyWaitsOutAHeldPort()
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Do $$$AssertTrue(..StopServer(), "the server stopped and let its port go")
    Do $$$AssertStatusOK(..HoldPort(40), "the port is held for 40 s")
    Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready("all", .mark, .line)
    Do $$$AssertStatusOK(sc, "Ready is OK once the hold has ended: " _ $System.Status.GetErrorText(sc))
    Do $$$AssertTrue($Match(line, "^STEP language-server answered after [0-9]+ s \(try [0-9]+, budget 150 s\)$"), "the line is the step line with the budget: " _ line)
    Set seconds = +$Piece($Piece(line, " after ", 2), " s", 1)
    Set try = +$Piece($Piece(line, "(try ", 2), ",", 1)
    Do $$$LogMessage("held_port_answer_seconds=" _ seconds _ " try=" _ try)
    Do $$$AssertTrue(try > 1, "the answer came after the first try: " _ line)
    Do $$$AssertTrue(seconds >= 35, "after at least 35 s, where the 3 tries gave up: " _ line)
    Do $$$AssertTrue($System.external.isServerRunning(server), "and the server runs")
}

/// The port stays held, and Ready gives up with the budget 25: a try at 0 s and one at 15 s (5 s each, with the 10 s pause), and the
/// stop at about 20 s, because 20 s plus the pause is not under 25 (a second try needs the first to end before 15 s, a third the
/// two to take under 5 s, so each side has seconds of margin). The message is the literal not-started message with the
/// server's state: no Java process, the port in use by another socket, and no record in its activity log (a try on a held port
/// is not a start, so nothing is written).
Method TestReadyGivesUpWithTheStateWhenThePortStaysHeld()
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Do $$$AssertTrue(..StopServer(), "the server stopped and let its port go")
    Do $$$AssertTrue(..LogId() > 0, "the activity log already holds the records of the server's start and stop, which the bound of the state must leave out")
    Do $$$AssertStatusOK(..HoldPort(120), "the port is held for 120 s")
    Set started = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready("all", .mark, .line, 25)
    Set elapsed = ##class(OcuDocket.Core.Clock).Ticks() - started
    Do $$$LogMessage("held_port_give_up_seconds=" _ $FNumber(elapsed, "", 1))
    Do $$$AssertStatusNotOK(sc, "Ready is an error when the port stays held")
    Set text = $System.Status.GetOneStatusText(sc)
    Set head = "OcuDocket was not installed: the External Language Server %Java Server, which the dataset load needs, did not answer after 2 tries in "
    Do $$$AssertEquals($Extract(text, 1, $Length(head)), head, "the text is the not-started message with 2 tries: " _ text)
    Set seconds = $Piece($Extract(text, $Length(head) + 1, *), " s. ", 1)
    Do $$$AssertTrue(seconds ? 1.N, "the seconds are a whole number: " _ text)
    Do $$$AssertTrue((seconds >= ((elapsed \ 1) - 1)) && (seconds <= ((elapsed \ 1) + 1)), "and they are the seconds the tries took, " _ (elapsed \ 1) _ " s measured: " _ seconds)
    Set state = "When the installer stopped waiting, its Java process was not running, its port " _ ..Port() _ " on " _ ..Address() _ " was in use by another socket, and its activity log had no record since the first try."
    Do $$$AssertEquals(text, head _ seconds _ " s. Its last answer was: Remote Gateway Error: Connection cannot be established. " _ state, "then the last answer and the state of the server")
    Do $$$AssertEquals(mark, "", "mark is empty")
    Do $$$AssertEquals(line, "", "line is empty")
    Do $$$AssertTrue(elapsed < 31, "and it took under the budget plus one try, 25 + 6 s: " _ elapsed)
    Do $$$AssertNotTrue($System.external.isServerRunning(server), "the server did not start")
}

/// Two tries against a server that cannot start (its JavaHome a folder that does not exist), with the pause between them: the
/// budget 75 allows the second, which starts at about 70 s, and not a third. Basis of the time bounds: a failed try lasts at most
/// IRIS's wait for a server it has just started to answer, 60 s (the confirmation wait of %Net.Remote.Service's SpawnGateway;
/// tries measured 59.2 to 60.25 s, this test 129.3 to 130.5 s, also at 0.6 CPU), and a last try whose answer is "Connection cannot
/// be established" ran that whole wait. So the run takes at least 60 + 10 s and, without a pause after the last try, under
/// 2 x 60 + 2 x 10 s. The bounds are those less 5 s and 3 s: a correct run cannot fall outside them, even when the first try ends
/// early (one run: 88 s). The state names no Java process, the port free, and the newest records of the activity log (the
/// start's own steps), each a time and at most 80 characters of text. The Docker path's RESULT text that the message makes, the
/// 39 characters that docker/after-start.cos puts before it ("the package did not load: ERROR #5001: "), the text, a space and
/// RemainsMessage as Installer.Remains fills it for this instance's declarations, is at most the 2000 characters that line keeps.
/// The test logs not_started_seconds=, so a hosted run's log shows the measured time.
Method TestReadyStopsNamedWhenTheServerCannotAnswer()
{
    Set server = ##class(OcuDocket.Ops.LanguageServer).#Server
    Set wait = 60, pause = 10
    Do $$$AssertEquals(##class(OcuDocket.Ops.LanguageServer).#Pause, pause, "the pause between tries is the decided 10 s")
    Do $$$AssertTrue(..StopServer(), "the server stopped and let its port go")
    Do $System.external.modifyServer({"Name": (server), "JavaHome": "/nonexistent-ocudocket-java"})
    Set started = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ##class(OcuDocket.Ops.LanguageServer).Ready("all", .mark, .line, 75)
    Set elapsed = ##class(OcuDocket.Core.Clock).Ticks() - started
    Do $$$LogMessage("not_started_seconds=" _ $FNumber(elapsed, "", 1))
    Do $$$AssertStatusNotOK(sc, "Ready is an error when the server cannot start")
    Set text = $System.Status.GetOneStatusText(sc)
    Set head = "OcuDocket was not installed: the External Language Server %Java Server, which the dataset load needs, did not answer after 2 tries in "
    Do $$$AssertEquals($Extract(text, 1, $Length(head)), head, "the text is the not-started message with the server %Java Server and 2 tries: " _ text)
    Set rest = $Extract(text, $Length(head) + 1, *)
    Set seconds = $Piece(rest, " s. ", 1)
    Do $$$AssertTrue(seconds ? 1.N, "the seconds are a whole number: " _ rest)
    Do $$$AssertTrue((seconds >= ((elapsed \ 1) - 1)) && (seconds <= ((elapsed \ 1) + 1)), "and they are the seconds the tries took, " _ (elapsed \ 1) _ " s measured: " _ seconds)
    Set answer = $Piece(rest, " s. ", 2, *)
    Do $$$AssertEquals($Extract(answer, 1, 21), "Its last answer was: ", "then the last answer: " _ text)
    Do $$$AssertTrue(answer [ "Connection cannot be established", "which is the connection that cannot be established: " _ text)
    Set state = $Piece(answer, ". When the installer stopped waiting, ", 2, *)
    Set stateHead = "its Java process was not running, its port " _ ..Port() _ " on " _ ..Address() _ " was free, and its activity log showed, newest last: "
    Do $$$AssertEquals($Extract(state, 1, $Length(stateHead)), stateHead, "then the state of the server: " _ state)
    Do $$$AssertTrue(($Extract(answer, *) = ".") && ($Extract(answer, *-1) '= "."), "and the message ends with one period, so a sentence after it reads apart: " _ text)
    Set result = "the package did not load: ERROR #5001: " _ text _ " " _ ##class(OcuDocket.Ops.Installer).Remains()
    Do $$$AssertTrue($Length(result) '> 2000, "the Docker RESULT text with RemainsMessage is at most the 2000 characters the line keeps: " _ $Length(result))
    Set sentence = "When the installer stopped waiting, " _ state
    Do $$$AssertTrue($Length(sentence) '> 370, "the state is at most 370 characters: " _ $Length(sentence))
    Set records = $Extract(state, $Length(stateHead) + 1, *-1)
    Do $$$AssertTrue($Length(records, "; ") '> 2, "it shows at most 2 records: " _ records)
    For i = 1:1:$Length(records, "; ") {
        Do $$$AssertTrue($Match($Piece(records, "; ", i), "^[0-9]{2}:[0-9]{2}:[0-9]{2} .{1,80}$"), "record " _ i _ " is a time, a space and 1 to 80 characters: " _ $Piece(records, "; ", i))
    }
    Do $$$AssertEquals(mark, "", "mark is empty")
    Do $$$AssertEquals(line, "", "line is empty")
    Do $$$AssertTrue(elapsed >= (wait + pause - 5), "a last try that ran IRIS's whole 60 s wait and the pause before it took at least " _ (wait + pause - 5) _ " s: " _ elapsed)
    Do $$$AssertTrue(elapsed < ((2 * wait) + (2 * pause) - 3), "and there is no pause after the last try, under " _ ((2 * wait) + (2 * pause) - 3) _ " s: " _ elapsed)
}

Method TestNamedNamesTheFilesWithMinus219()
{
    Set rowCheck = "SC_Data.Carrier (zz-carriers.csv) holds 0 rows after the load, and the dataset's manifest says 3."
    Set failed = $$$ERROR($$$GeneralError, "OcuDocket was not installed: " _ rowCheck)
    Set first = ..Seed("LOAD DATA FROM FILE '/zz/zz-carriers.csv'", -219)
    Set second = ..Seed("LOAD DATA FROM FILE '/zz/zz-locations.csv'", -219)
    Set mark = first - 1
    Set lost = "OcuDocket was not installed: LOAD DATA could not reach the External Language Server %Java Server (SQLCODE -219) for "
    Set expected = lost _ "zz-carriers.csv, zz-locations.csv. " _ rowCheck
    Set named = ##class(OcuDocket.Ops.LanguageServer).Named(failed, mark)
    Do $$$AssertStatusNotOK(named, "the failure stays a failure")
    Do $$$AssertEquals($System.Status.GetOneStatusText(named), expected, "it is the lost message with both files in the order they ran, and the row check's text after it")
    Do $$$AssertEquals($System.Status.GetOneStatusText(##class(OcuDocket.Ops.LanguageServer).Named(failed, first)), lost _ "zz-locations.csv. " _ rowCheck, "a mark at the first row names the second file alone")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.LanguageServer).Named($$$OK, mark), "an OK status stays OK")
    Do $$$AssertEquals($System.Status.GetOneStatusText(##class(OcuDocket.Ops.LanguageServer).Named(failed, second)), "OcuDocket was not installed: " _ rowCheck, "a mark at the last row leaves the error unchanged")
    Set bare = ..Seed("LOAD DATA", -219)
    Do $$$AssertEquals($System.Status.GetOneStatusText(##class(OcuDocket.Ops.LanguageServer).Named(failed, bare - 1)), lost _ "?. " _ rowCheck, "a statement with no file in it is named with a question mark")
    Do $$$AssertEquals($System.Status.GetOneStatusText(##class(OcuDocket.Ops.LanguageServer).Named(failed, "")), "OcuDocket was not installed: " _ rowCheck, "an empty mark leaves the error unchanged")
    Do ..DeleteSeeded()
    Set other = ..Seed("LOAD DATA FROM FILE '/zz/zz-customers.csv'", -400)
    Do $$$AssertEquals($System.Status.GetOneStatusText(##class(OcuDocket.Ops.LanguageServer).Named(failed, other - 1)), "OcuDocket was not installed: " _ rowCheck, "a statement with -400 alone is not named")
}

}
