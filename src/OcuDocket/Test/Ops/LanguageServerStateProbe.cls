/// A test double of OcuDocket.Ops.LanguageServer for OcuDocket.Test.Ops.LanguageServerStateTest (DW-816). State, the sentence of
/// the install's stop message that says what the server's state was, is private and reads the process list, the port and the
/// activity log of a live server, so a test of its cap cannot control its length through the public Ready. This subclass keeps
/// State itself and replaces only the three readings it makes: the Java process (could not be read), the port (in use by another
/// socket) and the activity log (two records whose text is as long as the process-private global ^||OcuDocket.StateProbe says, 80
/// characters when it is not set). Call is the one public door to State. It reads the server's real port and address, which are
/// the other two parts of the sentence. Nothing here changes the server, a table or a global outside the process.
Class OcuDocket.Test.Ops.LanguageServerStateProbe Extends OcuDocket.Ops.LanguageServer
{

/// State of the server for the ID since, with the three readings of this class.
ClassMethod Call(since As %Integer = 0) As %String
{
    Quit ..State(since)
}

/// The Java process could not be read.
ClassMethod JavaRunning(port As %String) As %String
{
    Quit ""
}

/// The port is in use by another socket.
ClassMethod PortFree(port As %String, address As %String) As %String [ Private ]
{
    Quit 0
}

/// Two records, each a time, a space and the text of the length in ^||OcuDocket.StateProbe (80 characters when it is not set), as
/// the real Records returns them for the newest two rows of the log, so a length above 80 shows what State does with a record the
/// real log would have cut.
ClassMethod Records(since As %Integer, Output records As %String) As %String [ Private ]
{
    Set text = $Translate($Justify("", $Get(^||OcuDocket.StateProbe, 80)), " ", "r")
    Set record = "12:34:56 " _ text
    Set records = record _ "; " _ record
    Quit 2
}

}
