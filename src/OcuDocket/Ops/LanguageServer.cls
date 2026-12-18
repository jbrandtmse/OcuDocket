/// The install's step before the dataset load: it makes sure the External Language Server that the product's loader uses
/// answers, and it names the failure when it does not. The loader runs one LOAD DATA statement per dataset file through that
/// server; when the server cannot be reached, each statement records SQLCODE -219 and writes no row, and the loader still returns
/// OK. Ready probes the server, which starts it when it is stopped and nothing else holds its port, for a time budget (Budget
/// seconds in which a try may start), and when it gives up it adds the server's state to the stop message: whether its Java
/// process runs, whether its port is in use and the newest records of its activity log. Named reads the diagnostics of the load
/// for the statements that still got -219. Installer.Install calls both, the one place the Docker path and the package manager's
/// path share (AD-17). Neither method writes to the terminal, and neither changes the server's configuration (AD-8): the caller
/// writes the line Ready returns.
Class OcuDocket.Ops.LanguageServer Extends %RegisteredObject
{

/// The server the loader uses when a statement names none.
Parameter Server = "%Java Server";

/// The seconds in which a try of the probe may start: a try starts only while the time since the first try, plus the pause that
/// comes before it, is under this budget, and nothing waits after the last try. A try lasts one of two ways. When nothing holds
/// the server's port, the try is a start by IRIS itself (the connect of %Net.Remote.Gateway issues the start only when it can
/// open a server socket on the port), and a start that cannot succeed lasts IRIS's confirmation wait, 60 s (about 25 such tries
/// measured 59.2 to 60.25 s, and one ended after about 18 s). When another socket holds the port, IRIS does not start the server:
/// the try only connects, for the server's ConnectionTimeout, 5 s, and then fails with "Connection cannot be established". Such a
/// hold clears when its owner lets go: a loopback connection whose local port is the server's port holds it for as long as it is
/// open and for 60 s after it closes (TIME_WAIT). Measured on the local Docker VM (16 CPUs, commit 288c2e90), probing about every
/// 6 s: the first try that started the server answered 67.3 s after the probing began, behind such a hold (the port was free
/// 61.31 s after the close in a second run). A start that succeeds takes 1.05 s (cold and warm, 0.6 CPU, 8 runs), and 24.21 s at
/// the slowest (0.6 CPU with about 20 busy loops, 3 runs, median 14.70 s). The budget is 2 times the clear-and-answer of 67.3 s,
/// 134.6 s, rounded up to the next 30 s: 150 s. With Ready's tries 15 s apart (see Pause), a hold that clears at 61.31 s is
/// answered by about 61.31 + 15 + 1.05 = 77.4 s, and by about 100.5 s with the slowest start, which the budget covers with
/// factors of 1.94 and 1.49; no measured case needs more. Worst case before the stop: a try may start until just before the
/// budget, so the stop comes at most one try after it, about 150 + 60.25 = 210.25 s (a server that cannot start: about
/// 3 x 60.25 + 2 x 10 = 200.75 s; a held port: about 140 s). A measured hold keeps a hosted Docker install under the install
/// tier's 300 s (at most 163 s measured without a hold, plus about 77 s); a hold that clears only near the end of the budget would
/// not (not measured).
Parameter Budget = 150;

/// The seconds between two tries: 2 times the server's ConnectionTimeout, which is 5 s as shipped. A chosen value. In the
/// held-port case it spaces the 5 s tries 15 s apart, so an answer comes at most about 15 s, plus the start, after the hold ends.
Parameter Pause = 10;

/// The line the install writes when the server answered. {seconds} is the whole seconds since the first try, {try} the number of
/// the try that was answered and {budget} the seconds of the budget it ran under.
Parameter StepLine = "STEP language-server answered after {seconds} s (try {try}, budget {budget} s)";

/// The stop message when the server never answered. {seconds} is the whole seconds from the first try to the end of the last,
/// and {cause} the text of the last error without its leading "ERROR #n: " and without a period or a space at its end, so that
/// the message ends with one period and a sentence after it (the install's RemainsMessage) reads apart. {state} is State's
/// sentence, at most 370 characters.
Parameter NotStartedMessage = "OcuDocket was not installed: the External Language Server {server}, which the dataset load needs, did not answer after {tries} tries in {seconds} s. Its last answer was: {cause}. {state}";

/// The stop message when a LOAD DATA statement still got SQLCODE -219 after the server had answered. {files} are the files of those
/// statements, in the order they ran; the text of the row check follows it.
Parameter LostMessage = "OcuDocket was not installed: LOAD DATA could not reach the External Language Server {server} (SQLCODE -219) for {files}.";

/// The start of every stop message of the install, which LostMessage replaces in the row check's text.
Parameter Lead = "OcuDocket was not installed: ";

/// Makes sure the server answers before a dataset load. When the plan loads nothing (it is not all, main or bom) it returns OK at
/// once, with mark and line empty, and no probe is made. Otherwise it probes: a gateway to the server, one call on it and its
/// disconnect (a stopped server is started by the first of these, the way the loader starts it). After a failed try it pauses
/// Pause seconds and probes again only when the time since the first try plus the pause is under budget, so a try starts only
/// while the elapsed time is under the budget and nothing waits after the last try. On the first answer, line is StepLine and
/// mark is the highest ID in %SQL_Diag.Result (0 when it is empty), which Named reads; the status is OK. When no try is answered
/// the status is NotStartedMessage filled in, with the state of the server (State), and mark and line empty. The state is read
/// only then.
ClassMethod Ready(plan As %String, Output mark As %String, Output line As %String, budget As %Integer = {..#Budget}) As %Status
{
    Set mark = "", line = ""
    If (plan '= "all") && (plan '= "main") && (plan '= "bom") Quit $$$OK
    Set since = ..LastLogId()
    Set started = ##class(OcuDocket.Core.Clock).Ticks(), answered = 0, last = $$$OK, attempt = 0
    For {
        Set attempt = attempt + 1
        Set last = ..Probe()
        If $$$ISOK(last) Set answered = 1 Quit
        If ((##class(OcuDocket.Core.Clock).Ticks() - started) + ..#Pause) '< budget Quit
        Hang ..#Pause
    }
    Set seconds = (##class(OcuDocket.Core.Clock).Ticks() - started) \ 1
    If 'answered {
        Set text = $Replace(..#NotStartedMessage, "{server}", ..#Server)
        Set text = $Replace(text, "{tries}", attempt)
        Set text = $Replace(text, "{seconds}", seconds)
        Set text = $Replace(text, "{cause}", $ZStrip(##class(OcuDocket.Ops.AfterInstall).Cause(last), ">W", "."))
        Quit $$$ERROR($$$GeneralError, $Replace(text, "{state}", ..State(since)))
    }
    Set line = $Replace(..#StepLine, "{seconds}", seconds)
    Set line = $Replace(line, "{try}", attempt)
    Set line = $Replace(line, "{budget}", budget)
    Set mark = ..LastId()
    Quit $$$OK
}

/// One probe of the server: a gateway to it, one call on it and its disconnect. OK when the call was answered, else the error;
/// a disconnect that fails does not change it.
ClassMethod Probe() As %Status [ Private ]
{
    Set sc = $$$OK, gateway = ""
    Try {
        Set gateway = $System.external.getGateway(..#Server)
        Do gateway.invoke("java.lang.System", "getProperty", "java.version")
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    If $IsObject(gateway) {
        Try { Do gateway.disconnect() } Catch {}
    }
    Quit sc
}

/// The highest ID in %SQL_Diag.Result, 0 when the table is empty.
ClassMethod LastId() As %Integer [ Private ]
{
    Set id = 0
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) FROM %SQL_Diag.Result")
    If rs.%Next() Set id = +rs.%GetData(1)
    Quit id
}

/// The highest ID in %Net_Remote.ActivityLog, the External Language Server's activity log, 0 when it is empty or cannot be read.
ClassMethod LastLogId() As %Integer [ Private ]
{
    Set id = 0
    Try {
        Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) FROM %Net_Remote.ActivityLog")
        If rs.%Next() Set id = +rs.%GetData(1)
    } Catch {
        Set id = 0
    }
    Quit id
}

/// The state of the server when Ready gave up, as one sentence of at most 370 characters, so that the stop message and the
/// install's RemainsMessage after it fit the 2000 characters of the Docker path's RESULT line. With an IPv4 address of up to 15
/// characters and a 5-digit port, the longest state the template can make is 359 characters: its 2 records are 89 characters
/// each (an 8-character time, a space and 80 characters). With the measured last answer, 54 characters, and RemainsMessage
/// naming all 5 custom objects (394 characters), a sentence at the cap comes to a RESULT text of 1023 characters, and the line
/// keeps the whole of it with room for a cause of about 1031 characters (DW-792). The sentence: "When the installer stopped
/// waiting, its Java process was running, was not running or could not be read, its port <port> on <address> was in use by
/// another socket, was free or could not be read, and its activity log had no record since the first try or showed, newest
/// last: <record>; <record>."
/// since is the highest ID of the log before the first try. Each part is read on its own, and a part that cannot be read says so.
ClassMethod State(since As %Integer) As %String [ Private ]
{
    Set port = "", address = ""
    Try {
        Set definition = $System.external.getServer(..#Server)
        Set port = definition.Port, address = definition.BindToIPAddress
    } Catch {
        Set port = "", address = ""
    }
    Set java = ..JavaRunning(port), free = ..PortFree(port, address), found = ..Records(since, .records)
    Set text = "When the installer stopped waiting, its Java process " _ $Select(java = "": "could not be read", java: "was running", 1: "was not running")
    Set text = text _ ", its port " _ $Select(port = "": "?", 1: port) _ " on " _ $Select(address = "": "?", 1: address) _ " "
    Set text = text _ $Select(free = "": "could not be read", free: "was free", 1: "was in use by another socket")
    Set text = text _ ", and its activity log " _ $Select(found = "": "could not be read", found = 0: "had no record since the first try", 1: "showed, newest last: " _ records)
    Set text = text _ "."
    If $Length(text) > 370 Set text = $Extract(text, 1, 367) _ "..."
    Quit text
}

/// Whether a process of the instance's machine runs the server's JVM, the class com.intersystems.gateway.JavaGateway followed by
/// the port, read from the command lines in /proc: 1 or 0, and empty when /proc does not exist or cannot be read. State reads it;
/// it is public so that a test can pin it against a running server.
ClassMethod JavaRunning(port As %String) As %String
{
    Set running = ""
    Try {
        If (port '= "") && ##class(%File).DirectoryExists("/proc/") {
            Set running = 0, needle = "com.intersystems.gateway.JavaGateway " _ port _ " "
            Set path = $ZSearch("/proc/*")
            While (path '= "") && 'running {
                If $Piece(path, "/", $Length(path, "/")) ? 1.N Set running = ..CommandLineHas(path _ "/cmdline", needle)
                Set path = $ZSearch("")
            }
        }
    } Catch {
        Set running = ""
    }
    Quit running
}

/// Whether the command line in the /proc file holds the text: its arguments are separated by a NUL, read as spaces, with a space
/// after the last one. 0 when the file cannot be read, as a process that ended since it was listed.
ClassMethod CommandLineHas(file As %String, needle As %String) As %Boolean [ Private ]
{
    Set found = 0, io = $IO, line = ""
    Try {
        Open file:("R"):0
        If $Test {
            Use file
            Read line#32000
        }
    } Catch {
        Set line = ""
    }
    Try {
        Use io
        Close file
    } Catch {}
    If line '= "" Set found = ($Translate(line, $Char(0), " ") _ " ") [ needle
    Quit found
}

/// Whether the server's port is free, tested the way IRIS tests it before a start: a server-mode open of a TCP device on the port,
/// bound to the server's address, which succeeds when no other socket holds the port, then closed. 1 when free, 0 when in use, and
/// empty when the port or the address is not known.
ClassMethod PortFree(port As %String, address As %String) As %String [ Private ]
{
    Set free = ""
    Try {
        If (port '= "") && (address '= "") {
            Set device = "|TCP|" _ (port + 1)
            Open device:(:port:/BINDTO=address):0
            Set free = ''$Test
            Close device
        }
    } Catch {
        Set free = ""
    }
    Quit free
}

/// The newest 2 records of the server's activity log after the ID since, oldest first, as "<hh:mm:ss> <text>" with the text cut to
/// 80 characters ("..." at its end), joined by "; ", in records. The result is the number of records found, and empty when the log
/// cannot be read. The log is %Net_Remote.ActivityLog, which IRIS's start of the server writes step by step.
ClassMethod Records(since As %Integer, Output records As %String) As %String [ Private ]
{
    Set records = "", found = 0
    Try {
        Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 2 DateTime, Text FROM %Net_Remote.ActivityLog WHERE GatewayName = ? AND ID > ? ORDER BY ID DESC", ..#Server, since)
        If rs.%SQLCODE < 0 {
            Set found = ""
        } Else {
            While rs.%Next() {
                Set text = $Translate(rs.%GetData(2), $Char(13, 10, 9), "   ")
                If $Length(text) > 80 Set text = $Extract(text, 1, 77) _ "..."
                Set record = $Piece($Piece(rs.%GetData(1), " ", 2), ".", 1) _ " " _ text
                Set records = record _ $Select(records = "": "", 1: "; ") _ records
                Set found = found + 1
            }
        }
    } Catch {
        Set records = "", found = ""
    }
    Quit found
}

/// The status sc of the dataset load, named when a LOAD DATA statement that ran after mark got SQLCODE -219. sc comes back
/// unchanged when it is OK, when mark is empty (the probe did not run) or when no such statement is found. Otherwise the error is
/// LostMessage with the files of those statements (the last part of the path in the first quoted string of each statement),
/// joined by ", ", a space, and the text of sc without its leading "OcuDocket was not installed: ".
ClassMethod Named(sc As %Status, mark As %String) As %Status
{
    If $$$ISOK(sc) || (mark = "") Quit sc
    Set files = ""
    Try {
        Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT statement FROM %SQL_Diag.Result WHERE ID > ? AND sqlcode = -219 ORDER BY ID", mark)
        While rs.%Next() {
            Set file = $Piece(rs.%GetData(1), "'", 2)
            Set file = $Piece(file, "/", $Length(file, "/"))
            If file = "" Set file = "?"
            Set files = files _ $Select(files = "": "", 1: ", ") _ file
        }
    } Catch exception {
        Set files = ""
    }
    If files = "" Quit sc
    Set cause = ##class(OcuDocket.Ops.AfterInstall).Cause(sc)
    If $Extract(cause, 1, $Length(..#Lead)) = ..#Lead Set cause = $Extract(cause, $Length(..#Lead) + 1, *)
    Set text = $Replace(..#LostMessage, "{server}", ..#Server)
    Quit $$$ERROR($$$GeneralError, $Replace(text, "{files}", files) _ " " _ cause)
}

}
