/// The decision log: one entry for each action of the change item that someone approved, confirmed or changed, and for each such
/// action that failed. Write is the one writer of the table (AD-13): only the commands that run in the change item (the classes
/// that extend OcuDocket.Flow.Command) and the tests call it, and ci/tests/log-scope.test.sh pins that. The log call
/// (OcuDocket.Api.Log) reads the entries through Entries, and the decisions area serves a settled decision from Settled.
///
/// An entry holds its instant (the caller's, else the one clock read of OcuDocket.Core.Clock), the as-of date of the context,
/// who decided and through which channel (screen, mcp or API), the title, the choice and the effect as the command stated them at
/// the time, the figures of the effect, the result (done, failed or not-put-back) and, for a decision, its uid. The copy of a
/// settled decision is kept only for a done result: it is the SettledDecision that OcuDocket.Flow.Shape.Copy builds at the moment
/// of the write, with the id of the entry, and it is never worked out again. The record of the plan (for example a pack list) is
/// kept as the JSON text it came in, and served back as that text; the log never reads its fields.
///
/// The id of an entry is log- and its number zero-padded to 4 digits. The number comes from a counter global that is part of the
/// saved copy, so a restore of the saved copy empties the log and starts the numbers again (AD-12).
Class OcuDocket.Store.DecisionLog Extends %Persistent
{

/// The number of the entry: its place in the order in which the numbers were taken.
Property Number As %Integer;

/// The instant of the entry, ISO 8601 UTC.
Property At As %String(MAXLEN = 32);

/// The as-of date of the context at the write, YYYY-MM-DD.
Property AsOf As %String(MAXLEN = 10);

/// The full name of the account that decided, else the account's name (Store.Press Who).
Property Who As %String(MAXLEN = 128);

/// screen, mcp or API (Store.Press Channel).
Property Channel As %String(MAXLEN = 16);

/// done, failed or not-put-back.
Property Result As %String(MAXLEN = 16);

/// What was decided or changed, as stated at the time.
Property Title As %String(MAXLEN = 1024);

/// What was chosen, as stated at the time.
Property Choice As %String(MAXLEN = 1024);

/// The effect, as stated at the time.
Property Effect As %String(MAXLEN = 4096);

/// The figures of the effect as JSON: an array of {name, before, after}, each before and after a {text, value}.
Property Figures As %Stream.GlobalCharacter;

/// The copy of the settled decision as JSON, kept only for a done result of a decision; empty otherwise.
Property Copy As %Stream.GlobalCharacter;

/// The record of the plan as JSON, as it came in; empty when the entry has none.
Property Record As %Stream.GlobalCharacter;

/// The uid of the decision, when the entry has one.
Property Decision As %String(COLLATION = "EXACT", MAXLEN = 256);

Index NumberIndex On Number [ Unique ];

Index DecisionIndex On Decision;

/// The channels of an entry.
Parameter Channels = "screen,mcp,API";

/// The results of an entry as the writer takes them.
Parameter Results = "done,failed,not-put-back";

/// The id of the entry with the number: log- and the number, zero-padded to 4 digits.
ClassMethod IdOf(number As %Integer) As %String
{
    Quit "log-" _ $Translate($Justify(number, 4), " ", "0")
}

/// Writes one entry. entry is an object with these keys:
///   at           optional: the instant the caller read from OcuDocket.Core.Clock (the one it gave the executor); when empty the
///                writer reads the clock
///   who          the name of the account that decided, 1 to 128 characters, holding no clock time
///   channel      screen, mcp or API
///   result       done, failed or not-put-back
///   title        what was decided or changed, 1 to 1024 characters
///   choice       what was chosen, 1 to 1024 characters
///   effect       the effect as stated, 1 to 4096 characters
///   figures      an array of {name, before, after}, each before and after a {text, value} of strings, with no other key;
///                empty when absent
///   decision     optional: the uid of the decision the entry settles
///   chosenOption optional: the id of the option chosen; needed for a done result with a decision
///   record       optional: an object of plain data, kept as the JSON text it came in
/// The context gives the as-of date. Every field is checked before anything is written, and text over its length is refused with
/// its cause, never cut. For a done result with a decision the copy is built by OcuDocket.Flow.Shape.Copy, with the new id, who
/// as approvedBy, the channel and the instant as approvedAt. The entry is saved once: a refusal or an error keeps nothing, and the
/// number it took may be skipped. The writer does not refuse while changes are stopped. id is the id of the new entry; cause is
/// the text of a refusal and is empty on success.
ClassMethod Write(entry As %DynamicObject, context As OcuDocket.Core.Context, Output id As %String, Output cause As %String) As %Status
{
    Set id = "", cause = ""
    Try {
        Set number = 0
        Set cause = ..Invalid(entry, context, .at)
        If cause = "" {
            Set number = $Increment(^OcuDocket.Store.DecisionLogNumber)
            Set logId = ..IdOf(number)
            Set cause = ..CopyOf(entry, context, at, logId, .copy)
        }
        If cause = "" {
            Set row = ..%New()
            Set row.Number = number, row.At = at, row.AsOf = context.AsOf
            Set row.Who = entry.%Get("who"), row.Channel = entry.%Get("channel"), row.Result = entry.%Get("result")
            Set row.Title = entry.%Get("title"), row.Choice = entry.%Get("choice"), row.Effect = entry.%Get("effect")
            Set row.Decision = entry.%Get("decision")
            If entry.%IsDefined("figures") {
                Do entry.%Get("figures").%ToJSON(row.Figures)
            } Else {
                Do row.Figures.Write("[]")
            }
            If entry.%IsDefined("record") Do entry.%Get("record").%ToJSON(row.Record)
            If $IsObject(copy) Do copy.%ToJSON(row.Copy)
            Set sc = row.%Save()
            If $$$ISERR(sc) {
                Set cause = ..CauseOf(sc)
            } Else {
                Set id = logId
            }
        }
    } Catch exception {
        Set id = "", cause = ..CauseOf(exception.AsStatus())
    }
    If cause = "" Quit $$$OK
    Set id = ""
    Quit $$$ERROR($$$GeneralError, cause)
}

/// Whether Write would write the entry: 1 when it would, else 0 with cause the text of the refusal Write would give. It runs the
/// same checks as Write (the entry's fields and, for a done entry of a decision, the copy that Shape.Copy builds, with a
/// placeholder entry id), takes no number and saves nothing, so it is the check that a command makes before it applies a plan.
ClassMethod Check(entry As %DynamicObject, context As OcuDocket.Core.Context, Output cause As %String) As %Boolean
{
    Set cause = ""
    Try {
        Set cause = ..Invalid(entry, context, .at)
        If cause = "" Set cause = ..CopyOf(entry, context, at, ..IdOf(0), .copy)
    } Catch exception {
        Set cause = ..CauseOf(exception.AsStatus())
    }
    Quit (cause = "")
}

/// The copy of the settled decision that a done entry with a decision keeps, built by OcuDocket.Flow.Shape.Copy with the entry id
/// logId and the instant at, and the text of its refusal in the return value: empty when the copy was built or the entry keeps none
/// (copy is then empty).
ClassMethod CopyOf(entry As %DynamicObject, context As OcuDocket.Core.Context, at As %String, logId As %String, Output copy As %DynamicObject) As %String [ Private ]
{
    Set copy = ""
    If (entry.%Get("result") '= "done") || (entry.%Get("decision") = "") Quit ""
    Set extras = {"chosenOption": (entry.%Get("chosenOption")), "approvedBy": (entry.%Get("who")), "channel": (entry.%Get("channel")), "approvedAt": (at), "logEntry": (logId)}
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(entry.%Get("decision"), context, extras, .copy)
    If $$$ISERR(sc) {
        Set copy = ""
        Quit ..CauseOf(sc)
    }
    Quit ""
}

/// Every entry as stored, newest first (by number, descending), read through the number index so that the caller needs no SQL
/// privilege. Each holds id, at, asOf, who, channel, title, choice, effect, figures, result, decision (JSON null when empty) and
/// issueUid (the issueUid of the stored copy when it holds one as a non-empty string, else JSON null), and record only when the
/// entry has one.
ClassMethod Entries() As %DynamicArray
{
    Set list = []
    For number = +$Get(^OcuDocket.Store.DecisionLogNumber):-1:1 {
        Set row = ..NumberIndexOpen(number)
        If $IsObject(row) Do list.%Push(..EntryOf(row))
    }
    Quit list
}

/// The newest entry that holds a copy of the decision with the uid: 1 when there is one, else 0. copy is the copy as stored (the
/// SettledDecision), record the record of the entry (an object, or empty when it has none) and id the id of the entry.
ClassMethod Settled(uid As %String, Output copy As %DynamicObject, Output record As %DynamicObject, Output id As %String) As %Boolean
{
    Set copy = "", record = "", id = ""
    If uid = "" Quit 0
    For number = +$Get(^OcuDocket.Store.DecisionLogNumber):-1:1 {
        Set row = ..NumberIndexOpen(number)
        If $IsObject(row) && (row.Decision = uid) && (row.Copy.Size > 0) {
            Set copy = ..ObjectOf(row.Copy)
            If row.Record.Size > 0 Set record = ..ObjectOf(row.Record)
            Set id = ..IdOf(row.Number)
            Quit
        }
    }
    Quit (id '= "")
}

/// The entry of the row, as Entries serves it.
ClassMethod EntryOf(row As OcuDocket.Store.DecisionLog) As %DynamicObject [ Private ]
{
    Set entry = {}
    Do entry.%Set("id", ..IdOf(row.Number), "string")
    Do entry.%Set("at", row.At, "string")
    Do entry.%Set("asOf", row.AsOf, "string")
    Do entry.%Set("who", row.Who, "string")
    Do entry.%Set("channel", row.Channel, "string")
    Do entry.%Set("title", row.Title, "string")
    Do entry.%Set("choice", row.Choice, "string")
    Do entry.%Set("effect", row.Effect, "string")
    Do entry.%Set("figures", ..ObjectOf(row.Figures))
    Do entry.%Set("result", row.Result, "string")
    If row.Decision = "" {
        Do entry.%Set("decision", "", "null")
    } Else {
        Do entry.%Set("decision", row.Decision, "string")
    }
    Set issue = ""
    If row.Copy.Size > 0 {
        Set copy = ..ObjectOf(row.Copy)
        If copy.%GetTypeOf("issueUid") = "string" Set issue = copy.issueUid
    }
    If issue = "" {
        Do entry.%Set("issueUid", "", "null")
    } Else {
        Do entry.%Set("issueUid", issue, "string")
    }
    If row.Record.Size > 0 Do entry.%Set("record", ..ObjectOf(row.Record))
    Quit entry
}

/// The JSON of the stream as a dynamic object or array.
ClassMethod ObjectOf(stream As %Stream.GlobalCharacter) As %DynamicAbstractObject [ Private ]
{
    Do stream.Rewind()
    Quit ##class(%DynamicAbstractObject).%FromJSON(stream)
}

/// The text of the first thing that is wrong with the entry, or an empty string when it can be written. at is the instant of the
/// entry: the caller's, else the clock's.
ClassMethod Invalid(entry As %DynamicObject, context As OcuDocket.Core.Context, Output at As %String) As %String [ Private ]
{
    Set at = ""
    If '$IsObject(entry) || ($ClassName(entry) '= "%Library.DynamicObject") Quit "The entry is not an object."
    If '$IsObject(context) || '##class(OcuDocket.Core.Config).IsDate(context.AsOf) Quit "The context holds no as-of date."
    If entry.%IsDefined("at") && (entry.%Get("at") '= "") {
        If (entry.%GetTypeOf("at") '= "string") || '##class(OcuDocket.Text.Renderer).IsInstant(entry.%Get("at")) Quit "The field at is not an instant written YYYY-MM-DDThh:mm:ssZ."
        Set at = entry.%Get("at")
    } Else {
        Set at = ##class(OcuDocket.Core.Clock).Now()
    }
    Set problem = ..BadText(entry, "who", 128)
    If problem '= "" Quit problem
    If ##class(OcuDocket.Text.Renderer).HoldsClockTime(entry.%Get("who")) Quit "The field who holds a clock time, which no sentence may show."
    Set problem = ..BadText(entry, "title", 1024)
    If problem '= "" Quit problem
    Set problem = ..BadText(entry, "choice", 1024)
    If problem '= "" Quit problem
    Set problem = ..BadText(entry, "effect", 4096)
    If problem '= "" Quit problem
    If '$ListFind($ListFromString(..#Channels), entry.%Get("channel")) Quit "The field channel is not one of " _ ..#Channels _ "."
    If '$ListFind($ListFromString(..#Results), entry.%Get("result")) Quit "The field result is not one of " _ ..#Results _ "."
    If entry.%IsDefined("decision") && ((entry.%GetTypeOf("decision") '= "string") || ($Length(entry.%Get("decision")) > 256)) Quit "The field decision is not a text of at most 256 characters."
    If entry.%IsDefined("chosenOption") && (entry.%GetTypeOf("chosenOption") '= "string") Quit "The field chosenOption is not a text."
    If (entry.%Get("result") = "done") && (entry.%Get("decision") '= "") && (entry.%Get("chosenOption") = "") Quit "A done entry for a decision needs the chosenOption."
    If entry.%IsDefined("figures") {
        If entry.%GetTypeOf("figures") '= "array" Quit "The field figures is not an array."
        Set figures = entry.%Get("figures")
        Set bad = 0
        For index = 0:1:figures.%Size() - 1 {
            If '..IsLine(figures, index) {
                Set bad = 1
                Quit
            }
        }
        If bad Quit "The field figures holds a line that is not {name, before, after} with a text and a value in each figure."
    }
    If entry.%IsDefined("record") && (entry.%GetTypeOf("record") '= "object") Quit "The field record is not an object."
    Quit ""
}

/// The text of what is wrong with the field of the entry: it must be a text of 1 to max characters; empty when it is.
ClassMethod BadText(entry As %DynamicObject, key As %String, max As %Integer) As %String [ Private ]
{
    If entry.%GetTypeOf(key) '= "string" Quit "The field " _ key _ " is missing or is not a text."
    Set length = $Length(entry.%Get(key))
    If length = 0 Quit "The field " _ key _ " is empty."
    If length > max Quit "The field " _ key _ " is " _ length _ " characters long, and at most " _ max _ " are kept. Nothing was cut and nothing was written."
    Quit ""
}

/// Whether the figures array holds at the place a line {name, before, after} and nothing else (the contract's EffectLine): a name
/// that is a non-empty text and two figures.
ClassMethod IsLine(figures As %DynamicArray, place As %Integer) As %Boolean [ Private ]
{
    If figures.%GetTypeOf(place) '= "object" Quit 0
    Set line = figures.%Get(place)
    Quit (line.%Size() = 3) && (line.%GetTypeOf("name") = "string") && (line.%Get("name") '= "") && ..IsFigure(line, "before") && ..IsFigure(line, "after")
}

/// Whether the key of the line holds a figure: an object with a text and a value, both texts, and nothing else (the contract's
/// Figure).
ClassMethod IsFigure(line As %DynamicObject, key As %String) As %Boolean [ Private ]
{
    If line.%GetTypeOf(key) '= "object" Quit 0
    Set figure = line.%Get(key)
    Quit (figure.%Size() = 2) && (figure.%GetTypeOf("text") = "string") && (figure.%GetTypeOf("value") = "string")
}

/// The text of a refusal from its status: the texts of its errors without the translated ERROR #n prefix, and the code of a
/// coded refusal when nothing else says why.
ClassMethod CauseOf(status As %Status) As %String [ Private ]
{
    Set text = ""
    Do $System.Status.DecomposeStatus(status, .errors)
    For index = 1:1:+$Get(errors) {
        Set one = $Get(errors(index))
        If $Extract(one, 1, 7) = "ERROR #" Set one = $Piece(one, ": ", 2, *)
        If (one = "") || (one [ "OcuDocket coded error: ") Continue
        Set text = text _ $Select(text = "": "", 1: " ") _ one
    }
    If text = "" Set text = "The entry was refused" _ $Select(##class(OcuDocket.Api.CodedError).CodeOf(status) '= "": " with the code " _ ##class(OcuDocket.Api.CodedError).CodeOf(status), 1: "") _ "."
    Quit text
}

}
