/// The press record: what a person or a tool asked the instance to change, written before the command is sent. The press helper
/// (OcuDocket.Flow.Press) writes the record (Begin, SetWho); only the change item ends it: End writes the outcome, the code and
/// the instant it ended (Changes.EndPress, Changes.EndUnmadeCall for a press whose CompleteCall the change item did not apply, and the
/// refusal command OcuDocket.Flow.Refusal for a press whose product call the product refused), and the command that ran writes Fill (the log entry, the answer sentence and the figures it moved) and
/// Version (the state version the command moved to) on it. No code that runs in the API process ends or fills a record, so the
/// API answers from the record alone (AD-10). Pending says whether one named record is a record that a command of a class still works
/// on: it opens that one record, so it runs no SQL and walks nothing.
Class OcuDocket.Store.Press Extends %Persistent
{

/// The full name of the account that pressed, else the account's name.
Property Who As %String(MAXLEN = 128);

/// screen or mcp from the request's X-OcuDocket-Channel header, else API.
Property Channel As %String(MAXLEN = 16);

/// The class name of the command.
Property Command As %String(MAXLEN = 256);

/// What the press rests on, as JSON: {uid, amountShown} or {oldValue}.
Property RestsOn As %String(MAXLEN = 4096);

/// The effect the screen stated for the press.
Property StatedEffect As %String(MAXLEN = 1024);

/// The instant of the press, ISO 8601 UTC.
Property PressedAt As %String(MAXLEN = 32);

/// applied, failed or refused; empty until the change item ends the press.
Property Outcome As %String(MAXLEN = 16);

/// The code of contract/codes.json of a refusal, empty otherwise.
Property Code As %String(MAXLEN = 64);

/// The decision log entry of the press; empty until a command writes one.
Property LogEntry As %String(MAXLEN = 128);

/// The sentence the answer to the press serves, written by the command that ran (Fill); empty otherwise.
Property Sentence As %String(MAXLEN = 1024);

/// The KPI figures the press moved, as a JSON array of the contract's MovedFigure, written by the command that ran (Fill).
Property Moved As %String(MAXLEN = 4096);

/// The state version the command moved to, written by the change item once it moved the version (Version).
Property StateVersion As %String(MAXLEN = 32);

/// The instant the change item ended the press, ISO 8601 UTC.
Property EndedAt As %String(MAXLEN = 32);

/// Writes a new record with the instant of the press and saves it. The id of the record is in id.
ClassMethod Begin(who As %String, channel As %String, command As %String, restsOn As %String, statedEffect As %String, Output id As %String) As %Status
{
    Set id = ""
    Set record = ..%New()
    Set record.Who = who, record.Channel = channel, record.Command = command
    Set record.RestsOn = restsOn, record.StatedEffect = statedEffect
    Set record.PressedAt = ##class(OcuDocket.Core.Clock).Now()
    Set sc = record.%Save()
    If $$$ISOK(sc) Set id = record.%Id()
    Quit sc
}

/// Changes the name of the account on the record: the full name found for it.
ClassMethod SetWho(id As %String, who As %String) As %Status
{
    Set record = ..%OpenId(id)
    If '$IsObject(record) Quit $$$ERROR($$$GeneralError, "The press record cannot be opened.")
    Set record.Who = who
    Quit record.%Save()
}

/// Ends the record with the outcome and the code of a refusal, and the instant it ended. The instant of the press is in
/// pressedAt.
ClassMethod End(id As %String, outcome As %String, code As %String, Output pressedAt As %String) As %Status
{
    Set pressedAt = ""
    Set record = ..%OpenId(id)
    If '$IsObject(record) Quit $$$ERROR($$$GeneralError, "The press record cannot be opened.")
    Set record.Outcome = outcome, record.Code = code
    Set record.EndedAt = ##class(OcuDocket.Core.Clock).Now()
    Set pressedAt = record.PressedAt
    Quit record.%Save()
}

/// Writes the log entry id, the answer sentence and the moved figures (a JSON text) of the press: what the answer is made of. They
/// are written by the command that ran, before the change item ends the record.
ClassMethod Fill(id As %String, logEntry As %String, sentence As %String, moved As %String) As %Status
{
    Set record = ..%OpenId(id)
    If '$IsObject(record) Quit $$$ERROR($$$GeneralError, "The press record cannot be opened.")
    Set record.LogEntry = logEntry, record.Sentence = sentence, record.Moved = moved
    Quit record.%Save()
}

/// Writes the state version the command moved to.
ClassMethod Version(id As %String, version As %String) As %Status
{
    Set record = ..%OpenId(id)
    If '$IsObject(record) Quit $$$ERROR($$$GeneralError, "The press record cannot be opened.")
    Set record.StateVersion = version
    Quit record.%Save()
}

/// Whether the record with the id is a record of the command that has no outcome yet and rests on the uid. A record that is not
/// there, one of another command or another uid, and one that holds an outcome (a refused one included) answer 0; so does an empty
/// command, uid or id. The match is by the id alone: no other record is looked at. pressedAt is the record's PressedAt (the instant
/// of its Begin) when the answer is 1, else empty.
ClassMethod Pending(command As %String, uid As %String, id As %String, Output pressedAt As %String) As %Boolean
{
    Set pressedAt = ""
    If (command = "") || (uid = "") || (id = "") Quit 0
    Set record = ..%OpenId(id)
    If '$IsObject(record) Quit 0
    Set pending = (record.Command = command) && (record.Outcome = "") && (..UidOf(record.RestsOn) = uid)
    If pending Set pressedAt = record.PressedAt
    Quit pending
}

/// The uid that the RestsOn text names, empty when the text is not a JSON object or names none.
ClassMethod UidOf(restsOn As %String) As %String [ Private ]
{
    Set uid = ""
    Try {
        Set parsed = {}.%FromJSON(restsOn)
        If parsed.%GetTypeOf("uid") = "string" Set uid = parsed.%Get("uid")
    } Catch {
        Set uid = ""
    }
    Quit uid
}

}
