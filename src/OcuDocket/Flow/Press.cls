/// The press helper: every press of a person or a tool goes through Run, which writes the press record first and then sends the
/// command through the gate, and answers from the record: the outcome the change item wrote on it, or no-outcome when the record
/// has none by the Deadline.
Class OcuDocket.Flow.Press Extends %RegisteredObject
{

/// The header that names the channel of a press.
Parameter ChannelHeader = "HTTP_X_OCUDOCKET_CHANNEL";

/// The seconds from the press record's write to the answer of Run, shared by the full-name lookup and the send. It is at least
/// 10 seconds under the web gateway's Server_Response_Timeout (PressTest), which leaves room for the parts outside the Deadline
/// that the last paragraph counts. A subclass may set another value, and Run reads the value of the class it is called on. The basis of 50:
/// the sum of a reconcile's budget 5 s, one product call's timeout 30 s, the decision call's 5 s and Action.OutsideWait 4 s is
/// 44 s, under 50 (ReconcileRulesTest). The cut of a wait comes at the deadline less OutsideWait, counted in whole seconds from the
/// record's write, so at 46 less the write's fraction of a second after it, and the issue leaves the status workflow at 40.04 to
/// 40.06 s after the write (Story 33.1's probe), before the cut (ReconcileRulesTest). Hosted runs answered a press queued behind the
/// slowest reconcile in 41.39 to 43.00 s (14 runs). 50 + 10 = 60, the gateway's timeout, so 50 is the largest deadline the 10 s rule
/// allows (PressTest): neither that rule nor the gateway's 60 s changes with it.
///
/// The margin of an answer under the gateway's timeout. The gateway counts from the arrival of the request, not from the record's
/// write, so the latest answer of Run comes at most before + Deadline + 2 s after the request arrived, where before is the time
/// from the arrival to the record's write and Run returns within the Deadline plus 2 s (ChangesTest). Before is about 0.3 s on a
/// hosted runner (an Approve queued behind the slowest reconcile answered 41.709 s after it was sent, against 41.412 s from the
/// record's write to the outcome, which also holds the answer's tail) and is counted as 1 s. So 1 + 50 + 2 = 53 s, which leaves 7 s
/// of the gateway's 60 s (PressMarginTest). The 10 s of the rule above is the margin of the Deadline itself, not of the answer.
Parameter Deadline = 50;

/// Runs a press that needs no check of its own: Open, then the send of the command through the gate for the time left of the
/// Deadline, then Answer on the record reopened. Applied is OK. A refused press returns the status of the CodedError of its code.
/// A failed press returns internal. A press with no outcome on the record (the command was not sent, or it had not finished when
/// the Deadline passed) returns the status of the CodedError no-outcome: the press may still be applied, and the record then
/// shows it. Run returns within the Deadline plus 2 seconds. restsOn is a JSON object or its text.
ClassMethod Run(command As OcuDocket.Flow.Command, restsOn As %DynamicAbstractObject, statedEffect As %String, Output press As OcuDocket.Store.Press) As %Status
{
    Set press = ""
    Set sc = ..Open(command, restsOn, statedEffect, .id, .started)
    If $$$ISERR(sc) Quit sc
    Set left = ..TimeLeft(started, ..#Deadline)
    If left >= 1 Set sent = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, left)
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Quit ..Answer(press)
}

/// The first steps of a press, which Run and the area of a decision share. While changes are stopped it returns the status of the
/// CodedError changes-stopped and writes nothing. Otherwise it writes and saves the press record (who and the channel are read
/// once), puts the account's full name on it, and sets the command's PressId. id is the id of the record and started the Seconds
/// value of the record's write, from which the Deadline counts. A record that cannot be written is internal.
ClassMethod Open(command As OcuDocket.Flow.Command, restsOn As %DynamicAbstractObject, statedEffect As %String, Output id As %String, Output started As %Integer) As %Status
{
    Set id = "", started = 0
    If ##class(OcuDocket.Store.State).ChangesStopped() Quit ##class(OcuDocket.Api.CodedError).%New("changes-stopped").AsStatus()
    Set started = ..Seconds()
    Set account = $USERNAME
    Set channel = ..Channel()
    Set sc = ##class(OcuDocket.Store.Press).Begin(account, channel, $ClassName(command), $Select($IsObject(restsOn): restsOn.%ToJSON(), 1: restsOn), statedEffect, .id)
    If $$$ISERR(sc) Quit ##class(OcuDocket.Api.CodedError).%New("internal").AsStatus()
    Do ..FindFullName(id, account, ..TimeLeft(started, ..#Deadline))
    Set command.PressId = id
    Quit $$$OK
}

/// Waits for the outcome of the press record: it reads the record every 0.2 seconds until the record holds an outcome or the
/// Deadline of the class, counted from started, has passed. press is the record as last read; the status is an error only when
/// the record cannot be opened (internal).
ClassMethod Await(id As %String, started As %Integer, Output press As OcuDocket.Store.Press) As %Status
{
    Set press = ""
    For {
        Set press = ""
        Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
        If '$IsObject(press) Quit
        If press.Outcome '= "" Quit
        If ..TimeLeft(started, ..#Deadline) < 1 Quit
        Hang 0.2
    }
    If '$IsObject(press) Quit ##class(OcuDocket.Api.CodedError).%New("internal").AsStatus()
    Quit $$$OK
}

/// The status of the press record: applied is OK. A refused press is the status of the CodedError of its code. A press with no
/// outcome is the status of the CodedError no-outcome: the press may still be applied, and the record then shows it. Any other
/// outcome, or a record that cannot be opened, is internal.
ClassMethod Answer(press As OcuDocket.Store.Press) As %Status
{
    If '$IsObject(press) Quit ##class(OcuDocket.Api.CodedError).%New("internal").AsStatus()
    If press.Outcome = "applied" Quit $$$OK
    If (press.Outcome = "refused") && (##class(OcuDocket.Api.ErrorWriter).StatusOf(press.Code) > 0) {
        Quit ##class(OcuDocket.Api.CodedError).%New(press.Code).AsStatus()
    }
    If press.Outcome = "" Quit ##class(OcuDocket.Api.CodedError).%New("no-outcome").AsStatus()
    Quit ##class(OcuDocket.Api.CodedError).%New("internal").AsStatus()
}

/// The whole seconds left of the deadline for a press that started at the Seconds value started: 0 when none is left. The clock
/// counts whole seconds, so the time left is at most a second out.
ClassMethod TimeLeft(started As %Integer, deadline As %Integer) As %Integer
{
    Set left = deadline - (..Seconds() - started)
    Quit $Select(left < 1: 0, 1: left \ 1)
}

/// The whole seconds since 1840-12-31 of the instant OcuDocket.Core.Clock.Now answers, which is the clock read for instants.
ClassMethod Seconds() As %Integer
{
    Quit ..SecondsOf(##class(OcuDocket.Core.Clock).Now())
}

/// The whole seconds since 1840-12-31 of an instant in the form OcuDocket.Core.Clock.Now answers (ISO 8601 UTC with a trailing
/// Z): the one conversion of an instant to the seconds that the press deadline counts.
ClassMethod SecondsOf(instant As %String) As %Integer
{
    Set horolog = $ZDateTimeH($Translate($Extract(instant, 1, 19), "T", " "), 3)
    Quit ($Piece(horolog, ",", 1) * 86400) + $Piece(horolog, ",", 2)
}

/// The seconds, with fractions, since a reading ticks of OcuDocket.Core.Clock.Ticks. A duration only: it is never recorded,
/// shown or compared with a stored instant.
ClassMethod Since(ticks As %Numeric) As %Numeric
{
    Quit ##class(OcuDocket.Core.Clock).Ticks() - ticks
}

/// The channel of the request: screen or mcp from its X-OcuDocket-Channel header, else API (also outside a request).
ClassMethod Channel() As %String
{
    Set header = ""
    If $IsObject($Get(%request)) Set header = %request.GetCgiEnv(..#ChannelHeader)
    Quit $Select((header = "screen") || (header = "mcp"): header, 1: "API")
}

/// Puts the account's full name on the press record: the one the change item reads from the security tables, which the API's
/// process cannot read, else the one the installer recorded. The record keeps the account's name when neither is found. The
/// lookup waits at most timeout seconds, and is not sent when timeout is less than 1.
ClassMethod FindFullName(id As %String, account As %String, timeout As %Integer = 1)
{
    Set lookup = ##class(OcuDocket.Flow.FullNameLookup).%New()
    Set lookup.Account = account, lookup.Target = id
    Set sc = $$$OK
    If timeout >= 1 Set sc = ##class(OcuDocket.Flow.Gate).Send(lookup, .outcome, timeout)
    If (timeout < 1) || $$$ISERR(sc) || '$IsObject($Get(outcome)) || (outcome.Outcome '= "applied") {
        Set fullName = ##class(OcuDocket.Core.Config).FullName(account)
        If fullName '= "" Do ##class(OcuDocket.Store.Press).SetWho(id, fullName)
    }
}

}
