/// The one class that builds the shapes of the API contract from a record that carries the head of a candidate list (AD-28). It has
/// two parts. The warning part turns a record of a warnings object into the humidity contract's Warning (contract/humidity.json);
/// Epic 7's Humidity area (Story 7.2), the strip (Story 10.4) and a settled decision's copy (Story 10.2) serve a warning from here.
/// The item part, from Story 9.2, turns a record of OcuCandidate into the decisions contract's OpenDecision, SettledDecision,
/// FailedDecision and DecisionRow, its Rows and the strip contract's Job, and gives the texts that a press writes to a product record.
///
/// THE WARNING PART. The result, in this key order: the head (uid, kind, subject, state as stored; issueUid and listedAt as JSON
/// null when empty), cause (only when the state is failed), title, facts, source, dataTime, assumption and softGoods (only when there
/// is one). A failed record is served from its row as it stood: its cause, its facts as stored and no soft goods. The warning has
/// no row, option or action (AD-19).
///
/// The facts of each head object are in XData WarningFacts, keyed by object name, in the order they are served. A fact has a
/// name, a column of the record and a format: at (the column's instant as stored, in the fact's at), count (a figure made by
/// Formatter.Count) and humidity (a figure made by Formatter.Humidity). A figure is {text, value}, its value the stored number as
/// a string. A new format is added here only when a head object needs one.
///
/// Every text comes from the kind's catalog (Renderer), and every figure from Formatter. The catalog of a kind supplies:
///   <kind>.warning.title        the title; its parameters are the fact names that have a figure, each taking the figure's text
///   <kind>.warning.assumption   the assumption
///   <kind>.<fact>.name          the name of each fact
///   <kind>.<fact>.note          an optional note of a fact (Renderer.Has); a fact with none has an empty notes list
///   <kind>.<fact>.one           the singular of a count fact
///   <kind>.<fact>.many          the plural of a count fact
///
/// The soft goods block comes from the one loaded subclass of OcuDocket.Flow.SoftGoods, asked for a warning that is not failed.
/// With no subclass loaded, or an empty answer, the warning has none; with two or more loaded the shape raises an error that
/// names each of them. The shape reads no clock, calls no product API and writes nothing: its only SQL is one SELECT.
///
/// THE ITEM PART. A record of OcuCandidate holds the head, the cause and one attribute detail: the canonical JSON that
/// ocudocket.items:fields made of the item a kinds or jobs plug-in found (its facts, options and figures as catalog keys and typed
/// numbers, its group kinds or jobs and whether the module has a plan). Item reads the record by uid and serves it as it stands:
///   a decision (group kinds) open: OpenDecision, with the link /ocudocket/api/v1/decisions/<uid>/rows and its weeks when held;
///     failed: FailedDecision, its cause and the sentence FailureKey gives (items.failed.decision-<cause>, or its -no-reset form), no rows; settled: SettledDecision, from the
///     settled extras the caller gives {chosenOption, approvedBy, channel, approvedAt, logEntry}, no rows; any other state: none;
///   a job (group jobs) open, confirmed or failed: Job (list when the module has no plan; confirm only when open with a plan; its
///     agree and progress texts only then, and asksFirst only with a plan; no rows link and the sentence FailureKey gives
///     (items.failed.job-<cause>, or its -no-reset form) when failed); any other state: none.
/// JobEffect gives the effect lines a job states, JobTexts the choice, the answer sentence and the title of a Confirm of a job.
/// Copy builds the copy that the decision log keeps of a settled decision: the SettledDecision of an open (or settled) decision
/// as it is served at the moment it is approved, with the extras the log entry gives, never worked out again once written (AD-9).
/// ItemOf shapes a row, DecisionRowOf a row of the decision list, and RowsOf the rows of an item that the plug-in works again each
/// time (items:rows; rows are never stored, AD-27). RecordTexts gives the texts the analysis process writes to the options and the
/// task of the product's issue.
/// The deadline text and the as-of date come from the context (AD-3: no clock). asksFirst is true for a money amount at or above
/// the large amount (the context's setting large-amount, else the setting's declared default) that is not a leave-as-is option's.
/// A figure is made from a typed value: money by MoneyFigure, a number by Number, a count by Count with the words <unit>.one and
/// <unit>.many, a date by Date, and a text as it is. An instant is a parameter of a record text only (.record, written with its
/// date and "UTC"): a served sentence never holds a clock time (AD-15), so the renderer refuses one there and the item is internal.
/// Every key is <kind>.<thing>.<part> (AD-15). The catalog of a kind supplies, besides the keys the item names itself (a fact's key,
/// an effect's, a column's, a note's, and a count's words):
///   <kind>.decision.title       the title of a decision; its parameters are the item's params
///   <kind>.rows.label           the text of the link to the rows
///   <kind>.option.<id>.name     the name of the option; .agree and .progress its two button texts; .record the text written to the
///                               product's option (record form, at most 512 characters); .short and .reason for the recommended one
///   <kind>.option.<id>.result   optional: the sentence that the answer to an Approve of the option serves (ResultSentence), in the
///                               screen's form, with the option's params; an option with none is answered with its own name
///   <kind>.rows.hide            optional: the words of the link while its rows are open (hideLabel of the RowsLink)
///   <kind>.weeks.label          the label of the week table, when there is one
///   <kind>.weeks.hide           optional: the words of the week table's link while it is open (hideLabel of the WeekTable)
///   <kind>.job.title            the title of a job; <kind>.job.figures its figures line; <kind>.job.sentence its optional sentence;
///                               <kind>.job.agree and <kind>.job.progress
///   <kind>.job.confirmed        the log entry's choice of a job with a plan ("Confirmed: 7 lots"), with the job's params
///   <kind>.job.result           optional: the sentence that the answer to a Confirm serves (JobTexts), in the screen's form; a job
///                               with none is answered with items.confirmed.job and its title
/// and OcuDocket.Text.Items the failure sentences items.failed.<decision|job>-<action|product>, each with a form ending in -no-reset
/// for an install with no saved copy (FailureKey). A parameter of an option is the item's
/// params with the option's own laid over them.
///
/// Refusals: Warning and Item answer an error status coded with OcuDocket.Api.CodedError (CodeOf reads the code): internal for an
/// object that carries no head and for anything the shaping throws (a provider that throws, a missing catalog key, a settled
/// decision with no extras: its text is kept), not-found for a uid with no record and, for Item, a record that is not served in its
/// state.
Class OcuDocket.Flow.Shape Extends %RegisteredObject
{

/// The names of the head, in the order they are served. The head is copied in one loop over these.
Parameter HeadNames = "uid,kind,subject,state,issueUid,listedAt";

/// The names served as JSON null when the stored value is empty: two of the head, and the cause of a failure.
Parameter NullableNames = "issueUid,listedAt,cause";

/// The custom object of the decisions and jobs.
Parameter CandidateObject = "OcuCandidate";

/// The class that tells whether the instance has a saved copy (its CapturedAt method), as OcuDocket.Api.ErrorWriter reads it.
Parameter SavedCopyClass = "OcuDocket.Core.SavedCopy";

/// The path of the API, up to the area.
Parameter ApiPath = "/ocudocket/api/v1/";

/// The extra columns each head object is read with, after the head and the cause: what the shape needs of the record besides the
/// facts of WarningFacts.
XData RowColumns [ MimeType = application/json ]
{
{
  "OcuHumidPeriod": ["source", "dataTime"],
  "OcuCandidate": ["detail"]
}
}

/// The facts of each head object: its name, the column of the record and the format (at, count or humidity).
XData WarningFacts [ MimeType = application/json ]
{
{
  "OcuHumidPeriod": [
    {"name": "start", "format": "at", "column": "start"},
    {"name": "length", "format": "count", "column": "hours"},
    {"name": "highest", "format": "humidity", "column": "highest"}
  ]
}
}

/// The warning of the record with the uid in the table of the object: an error status when there is none. The row is read by
/// SQL from SC_Data.<objectName> by uid. Refusals carry a code (OcuDocket.Api.CodedError.CodeOf reads it): internal for an
/// object that is not a head object and for anything WarningOf throws (its text is kept in the status), not-found for a uid with
/// no row. warning is empty when the status is an error.
ClassMethod Warning(objectName As %String, uid As %String, context As OcuDocket.Core.Context = "", Output warning As %DynamicObject) As %Status
{
    Set warning = ""
    Set code = "", text = ""
    Try {
        If '..IsHead(objectName) {
            Set code = "internal", text = "The object " _ objectName _ " does not carry the head of a candidate list."
        } Else {
            Set row = ..ReadRow(objectName, uid, .code, .text)
            If code = "" Set warning = ..WarningOf(objectName, row, context)
        }
    } Catch ex {
        Set warning = ""
        Set code = "internal", text = ..TextOf(ex)
    }
    If code = "" Quit $$$OK
    Quit ..Failure(code, text)
}

/// The error status of a refusal: the code (OcuDocket.Api.CodedError) and, when there is one, the text.
ClassMethod Failure(code As %String, text As %String) As %Status
{
    Set status = ##class(OcuDocket.Api.CodedError).%New(code).AsStatus()
    If text '= "" Set status = $$$ADDSC(status, $$$ERROR($$$GeneralError, text))
    Quit status
}

/// The warning of the row (the record's attributes by name) of the object. It throws what the renderer, the formatter or the
/// soft goods provider throws, and an error when two or more soft goods providers are loaded.
ClassMethod WarningOf(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context = "") As %DynamicObject
{
    Set kind = row.%Get("kind")
    Set failed = (row.%Get("state") = "failed")
    Set facts = ..FactsOf(objectName)
    Set warning = {}
    Set names = ..#HeadNames
    For i = 1:1:$Length(names, ",") {
        Do ..SetValue(warning, $Piece(names, ",", i), row.%Get($Piece(names, ",", i)))
    }
    If failed Do ..SetValue(warning, "cause", row.%Get("cause"))
    Set params = {}
    Set shown = []
    Set iterator = facts.%GetIterator()
    While iterator.%GetNext(.index, .fact) {
        Set one = ..FactOf(kind, fact, row.%Get(fact.column) _ "")
        Do shown.%Push(one)
        If one.%IsDefined("figure") Do params.%Set(fact.name, one.figure.text, "string")
    }
    Do warning.%Set("title", ##class(OcuDocket.Text.Renderer).Render(kind _ ".warning.title", params))
    Do warning.%Set("facts", shown)
    Do warning.%Set("source", row.%Get("source"))
    Do warning.%Set("dataTime", row.%Get("dataTime"))
    Do warning.%Set("assumption", ##class(OcuDocket.Text.Renderer).Render(kind _ ".warning.assumption"))
    If 'failed {
        Set block = ..SoftGoodsOf(objectName, row, context)
        If $IsObject(block) Do warning.%Set("softGoods", block)
    }
    Quit warning
}

/// One fact of the kind: {name, figure | at, notes}, from the stored value of its column.
ClassMethod FactOf(kind As %String, fact As %DynamicObject, value As %String) As %DynamicObject [ Private ]
{
    Set key = kind _ "." _ fact.name
    Set one = {"name": (##class(OcuDocket.Text.Renderer).Render(key _ ".name"))}
    If fact.format = "at" {
        Do one.%Set("at", value)
    } ElseIf fact.format = "count" {
        Set singular = ##class(OcuDocket.Text.Renderer).Render(key _ ".one")
        Set plural = ##class(OcuDocket.Text.Renderer).Render(key _ ".many")
        Set text = ##class(OcuDocket.Text.Formatter).Count(value, singular, plural)
        Do one.%Set("figure", ##class(OcuDocket.Text.Formatter).Figure(text, value))
    } ElseIf fact.format = "humidity" {
        Set text = ##class(OcuDocket.Text.Formatter).Humidity(value)
        Do one.%Set("figure", ##class(OcuDocket.Text.Formatter).Figure(text, value))
    } Else {
        Throw ##class(%Exception.General).%New("OcuDocket.Flow.Shape", 5001, , "The fact format " _ fact.format _ " is not one of at, count and humidity.")
    }
    Set notes = []
    If ##class(OcuDocket.Text.Renderer).Has(key _ ".note") Do notes.%Push(##class(OcuDocket.Text.Renderer).Render(key _ ".note"))
    Do one.%Set("notes", notes)
    Quit one
}

/// The soft goods block of the one loaded provider, or an empty string when none is loaded or it has none for the row.
ClassMethod SoftGoodsOf(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject [ Private ]
{
    Set providers = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Flow.SoftGoods")
    If providers.%Size() = 0 Quit ""
    If providers.%Size() > 1 {
        Set named = ""
        Set iterator = providers.%GetIterator()
        While iterator.%GetNext(.index, .name) {
            Set named = named _ $Select(named = "": "", 1: ", ") _ name
        }
        Throw ##class(%Exception.General).%New("OcuDocket.Flow.Shape", 5001, , "Two or more soft goods providers are loaded, and the warning takes one: " _ named)
    }
    Quit $ClassMethod(providers.%Get(0), "Block", objectName, row, context)
}

/// Sets the name of the object to the value as text, or to JSON null when the value is empty and the name is one of
/// NullableNames.
ClassMethod SetValue(target As %DynamicObject, name As %String, value As %String) [ Private ]
{
    If (value = "") && (("," _ ..#NullableNames _ ",") [ ("," _ name _ ",")) {
        Do target.%Set(name, "", "null")
    } Else {
        Do target.%Set(name, value _ "")
    }
}

/// The facts of the object, as an array of {name, format, column}.
ClassMethod FactsOf(objectName As %String) As %DynamicArray [ Private ]
{
    Set all = {}.%FromJSON(##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||WarningFacts").Data)
    If 'all.%IsDefined(objectName) Throw ##class(%Exception.General).%New("OcuDocket.Flow.Shape", 5001, , "The object " _ objectName _ " has no list of warning facts.")
    Quit all.%Get(objectName)
}

/// Whether the object is one of the head objects.
ClassMethod IsHead(objectName As %String) As %Boolean [ Private ]
{
    Set found = 0
    Set iterator = ##class(OcuDocket.Ops.AfterInstall).HeadObjects().%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = objectName Set found = 1
    }
    Quit found
}

/// The row of the record with the uid, by SQL, as an object of column name to stored text; empty with code not-found when there is
/// none and code internal with the text when it cannot be read.
ClassMethod ReadRow(objectName As %String, uid As %String, Output code As %String, Output text As %String) As %DynamicObject [ Private ]
{
    Set code = "", text = ""
    Set columns = ..ColumnsOf(objectName)
    If objectName = "OcuCandidate" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT * FROM SC_Data.OcuCandidate WHERE uid = ?", uid)
    } ElseIf objectName = "OcuHumidPeriod" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT * FROM SC_Data.OcuHumidPeriod WHERE uid = ?", uid)
    } Else {
        Set code = "internal", text = "The row " _ uid _ " of " _ objectName _ " cannot be read: no statement for the object."
        Quit ""
    }
    If result.%SQLCODE < 0 {
        Set code = "internal", text = "The row " _ uid _ " of " _ objectName _ " cannot be read: SQLCODE " _ result.%SQLCODE
        Quit ""
    }
    If 'result.%Next() {
        If result.%SQLCODE < 0 {
            Set code = "internal", text = "The row " _ uid _ " of " _ objectName _ " cannot be read: SQLCODE " _ result.%SQLCODE
            Quit ""
        }
        Set code = "not-found", text = "The object " _ objectName _ " has no record " _ uid _ "."
        Quit ""
    }
    Set row = {}
    For i = 1:1:$ListLength(columns) {
        Do row.%Set($List(columns, i), result.%Get($List(columns, i)) _ "")
    }
    Quit row
}

/// The item of the record of OcuCandidate with the uid, as the contract shapes it: an OpenDecision, a SettledDecision, a
/// FailedDecision or a Job, by the group and the state of the record (see the class doc). settled is the decision log's extras of a
/// settled decision, {chosenOption, approvedBy, channel, approvedAt, logEntry}; it is ignored for any other item. The context gives
/// the as-of date, the settings and nothing else. Refusals carry a code (CodeOf reads it): internal for an object that is not a head
/// object, for a record whose item cannot be shaped (the text is kept) and for a settled decision given no extras; not-found for a
/// uid with no row and for a record that is not served in its state (withdrawn; a confirmed decision; a settled job). item is empty
/// when the status is an error.
ClassMethod Item(uid As %String, context As OcuDocket.Core.Context = "", settled As %DynamicObject = "", Output item As %DynamicObject) As %Status
{
    Set item = ""
    Set code = "", text = ""
    Try {
        Set object = ..#CandidateObject
        If '..IsHead(object) {
            Set code = "internal", text = "The object " _ object _ " does not carry the head of a candidate list."
        } Else {
            Set row = ..ReadRow(object, uid, .code, .text)
            If code = "" {
                Set item = ..ItemOf(row, context, settled)
                If '$IsObject(item) Set code = "not-found", text = "The candidate " _ uid _ " is not served in its state."
            }
        }
    } Catch ex {
        Set item = ""
        Set code = "internal", text = ..TextOf(ex)
    }
    If code = "" Quit $$$OK
    Set item = ""
    Quit ..Failure(code, text)
}

/// The item of the row (the record's columns by name, as stored text): see Item. Empty when the record is not served in its state.
/// It throws what the renderer or the formatter throws, and an error when the row's detail is not the interface's, when a failed
/// record has no cause or when a settled decision is given no extras.
ClassMethod ItemOf(row As %DynamicObject, context As OcuDocket.Core.Context = "", settled As %DynamicObject = "") As %DynamicObject
{
    Set detail = ..DetailOf(row)
    Set group = detail.%Get("group")
    If group = "kinds" Quit ..DecisionOf(row, detail, context, settled)
    If group = "jobs" Quit ..JobOf(row, detail, context)
    Throw ..Fault("The detail of " _ row.%Get("uid") _ " names the group " _ group _ ", which is neither kinds nor jobs.")
}

/// The copy of a settled decision, for the decision log (Store.DecisionLog keeps it): the SettledDecision of the record with the
/// uid, shaped as Item shapes it with its state taken as settled. The record must be a decision (group kinds) that is open or
/// settled. settled is the log's extras {chosenOption, approvedBy, channel, approvedAt, logEntry}, and chosenOption must be the
/// id of one of the decision's options. The copy has no rows. Refusals carry a code (CodeOf reads it): not-found for a uid with no
/// record and for a record that is not a decision in a state that can be settled, invalid-request for a chosenOption that is not
/// an option of the decision, and internal, with the text, for anything else (extras that miss a key, a shaping that throws).
/// copy is empty when the status is an error.
ClassMethod Copy(uid As %String, context As OcuDocket.Core.Context, settled As %DynamicObject, Output copy As %DynamicObject) As %Status
{
    Set copy = ""
    Set code = "", text = ""
    Try {
        Set object = ..#CandidateObject
        If '..IsHead(object) {
            Set code = "internal", text = "The object " _ object _ " does not carry the head of a candidate list."
        } Else {
            Set row = ..ReadRow(object, uid, .code, .text)
            If code = "" {
                Set detail = ..DetailOf(row)
                If (detail.%Get("group") '= "kinds") || '$ListFind($ListBuild("open", "settled"), row.%Get("state")) {
                    Set code = "not-found", text = "The candidate " _ uid _ " is not a decision that can be settled."
                } ElseIf '$IsObject(settled) {
                    Set code = "internal", text = "The decision " _ uid _ " was given no decision log extras."
                } ElseIf (settled.%Get("chosenOption") '= "") && '..HasOption(detail, settled.%Get("chosenOption")) {
                    Set code = "invalid-request", text = "The decision " _ uid _ " has no option " _ settled.%Get("chosenOption") _ "."
                } Else {
                    Do row.%Set("state", "settled")
                    Set copy = ..ItemOf(row, context, settled)
                    If '$IsObject(copy) Set code = "not-found", text = "The candidate " _ uid _ " is not served in its state."
                }
            }
        }
    } Catch ex {
        Set copy = ""
        Set code = "internal", text = ..TextOf(ex)
    }
    If code = "" Quit $$$OK
    Set copy = ""
    Quit ..Failure(code, text)
}

/// The sentence that the answer to an Approve of the option of the decision with the uid serves: the catalog's
/// <kind>.option.<id>.result when the catalog holds it (Renderer.Has), else the option's own name (<kind>.option.<id>.name), both
/// rendered in the screen's form with the item's params and the option's laid over them, as OptionsOf renders an option. The
/// record is read as Copy reads it. Refusals carry a code (CodeOf reads it): not-found for a uid with no record or a record that is
/// not a decision, invalid-request for an option the decision does not have, and internal, with the text, for anything else. sentence
/// is empty when the status is an error.
ClassMethod ResultSentence(uid As %String, optionId As %String, context As OcuDocket.Core.Context, Output sentence As %String) As %Status
{
    Set sentence = ""
    Set code = "", text = ""
    Try {
        Set object = ..#CandidateObject
        If '..IsHead(object) {
            Set code = "internal", text = "The object " _ object _ " does not carry the head of a candidate list."
        } Else {
            Set row = ..ReadRow(object, uid, .code, .text)
            If code = "" {
                Set detail = ..DetailOf(row)
                If detail.%Get("group") '= "kinds" {
                    Set code = "not-found", text = "The candidate " _ uid _ " is not a decision."
                } ElseIf '..HasOption(detail, optionId) {
                    Set code = "invalid-request", text = "The decision " _ uid _ " has no option " _ optionId _ "."
                } Else {
                    Set kind = row.%Get("kind")
                    Set prefix = kind _ ".option." _ optionId
                    Set own = ..ParamsOf(kind, detail.%Get("params"), ..OptionIn(detail, optionId).%Get("params"))
                    Set key = $Select(##class(OcuDocket.Text.Renderer).Has(prefix _ ".result"): prefix _ ".result", 1: prefix _ ".name")
                    Set sentence = ..Say(kind, key, own)
                }
            }
        }
    } Catch ex {
        Set sentence = ""
        Set code = "internal", text = ..TextOf(ex)
    }
    If code = "" Quit $$$OK
    Set sentence = ""
    Quit ..Failure(code, text)
}

/// The effect a job states, before and after, as the contract's EffectLine {name, before, after} with the job's parameters: the
/// lines of its stored detail, or an empty array when it states none. It throws what the renderer or the formatter throws, and an
/// error when the row's detail is not the interface's.
ClassMethod JobEffect(row As %DynamicObject) As %DynamicArray
{
    Set detail = ..DetailOf(row)
    If 'detail.%IsDefined("effect") Quit []
    Quit ..EffectLinesOf(row.%Get("kind"), detail.%Get("effect"), ..ParamsOf(row.%Get("kind"), detail.%Get("params")))
}

/// The texts of a Confirm of the job with the uid: sentence is the answer's sentence, the catalog's <kind>.job.result when it holds
/// it (Renderer.Has), else items.confirmed.job with the job's title; choice is <kind>.job.confirmed, the log entry's choice; title is
/// the job's title, <kind>.job.title. All are rendered in the screen's form with the job's params. The record is read as
/// ResultSentence reads it. Refusals carry a code (CodeOf reads it): not-found for a uid with no record or a record that is not a
/// job, and internal, with the text, for anything else (a missing catalog key included). The three are empty when the status is an
/// error.
ClassMethod JobTexts(uid As %String, context As OcuDocket.Core.Context, Output sentence As %String, Output choice As %String, Output title As %String) As %Status
{
    Set sentence = "", choice = "", title = ""
    Set code = "", text = ""
    Try {
        Set object = ..#CandidateObject
        If '..IsHead(object) {
            Set code = "internal", text = "The object " _ object _ " does not carry the head of a candidate list."
        } Else {
            Set row = ..ReadRow(object, uid, .code, .text)
            If code = "" {
                Set detail = ..DetailOf(row)
                If detail.%Get("group") '= "jobs" {
                    Set code = "not-found", text = "The candidate " _ uid _ " is not a job."
                } Else {
                    Set kind = row.%Get("kind")
                    Set params = ..ParamsOf(kind, detail.%Get("params"))
                    Set title = ..Say(kind, kind _ ".job.title", params)
                    Set choice = ..Say(kind, kind _ ".job.confirmed", params)
                    Set sentence = $Select(##class(OcuDocket.Text.Renderer).Has(kind _ ".job.result"): ..Say(kind, kind _ ".job.result", params), 1: ##class(OcuDocket.Text.Renderer).Render("items.confirmed.job", {"title": (title)}))
                }
            }
        }
    } Catch ex {
        Set code = "internal", text = ..TextOf(ex)
    }
    If code = "" Quit $$$OK
    Set sentence = "", choice = "", title = ""
    Quit ..Failure(code, text)
}

/// The option of the detail with the id, or an empty string.
ClassMethod OptionIn(detail As %DynamicObject, id As %String) As %DynamicObject [ Private ]
{
    Set found = ""
    Set iterator = detail.%Get("options").%GetIterator()
    While iterator.%GetNext(.index, .option) {
        If option.%Get("id") = id Set found = option
    }
    Quit found
}

/// Whether the options of the decision's detail hold an option with the id.
ClassMethod HasOption(detail As %DynamicObject, id As %String) As %Boolean [ Private ]
{
    Set found = 0
    If id = "" Quit 0
    Set iterator = detail.%Get("options").%GetIterator()
    While iterator.%GetNext(.index, .option) {
        If option.%Get("id") = id Set found = 1
    }
    Quit found
}

/// The row of the decision list for the row of an open or a failed decision: {uid, state, title, deadline, deadlineText, dueToday,
/// moneyAtRisk, recommended}, the recommended option's short text. Empty for a record in another state and for a job.
ClassMethod DecisionRowOf(row As %DynamicObject, context As OcuDocket.Core.Context = "") As %DynamicObject
{
    Set detail = ..DetailOf(row)
    If (detail.%Get("group") '= "kinds") || '$ListFind($ListBuild("open", "failed"), row.%Get("state")) Quit ""
    Set kind = row.%Get("kind")
    Set params = ..ParamsOf(kind, detail.%Get("params"))
    Set result = {}
    Do result.%Set("uid", row.%Get("uid") _ "", "string")
    Do result.%Set("state", row.%Get("state") _ "", "string")
    Do ..SetTiming(result, kind, detail, params, context)
    Set short = ""
    Set iterator = detail.%Get("options").%GetIterator()
    While iterator.%GetNext(.index, .option) {
        If ..HasLabel(option, "recommended") {
            Set short = ##class(OcuDocket.Text.Renderer).Render(kind _ ".option." _ option.%Get("id") _ ".short", ..ParamsOf(kind, detail.%Get("params"), option.%Get("params")))
        }
    }
    Do result.%Set("recommended", short, "string")
    Quit result
}

/// The rows of an item of the kind, as the contract's Rows: the as-of date and its text from the context, the column names, and
/// each row with its kind, one figure for each cell, the ids of the options that change it, for a left-out row its note and, for a row
/// that carries one, chasedAt, the instant its shipment was marked chased, served as the string it is given as (a row without it
/// serves no chasedAt). rows
/// is what ocudocket.items:rows answers ({columns, main, rows}); a key of another kind is refused with an exception. A cell that is
/// {"key": K} is the rendered text of the catalog key K of the kind, as the figure's text and its value.
ClassMethod RowsOf(kind As %String, rows As %DynamicObject, context As OcuDocket.Core.Context = "") As %DynamicObject
{
    Set asOf = ..AsOfOf(context)
    Set result = {}
    Do result.%Set("asOf", asOf, "string")
    Do result.%Set("asOfText", ##class(OcuDocket.Text.Formatter).Date(asOf), "string")
    Set columns = []
    Set iterator = rows.%Get("columns").%GetIterator()
    While iterator.%GetNext(.index, .key) {
        Do columns.%Push(..Say(kind, key, {}))
    }
    Do result.%Set("columns", columns)
    Set shown = []
    Set iterator = rows.%Get("rows").%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set one = {}
        Do one.%Set("kind", row.%Get("kind"), "string")
        Set cells = []
        Set inner = row.%Get("cells").%GetIterator()
        While inner.%GetNext(.place, .value) {
            If value.%IsDefined("key") {
                Set said = ..Say(kind, value.%Get("key"), {})
                Do cells.%Push(##class(OcuDocket.Text.Formatter).Figure(said, said))
            } Else {
                Do cells.%Push(..FigureOf(value))
            }
        }
        Do one.%Set("cells", cells)
        Do one.%Set("changedBy", ..Strings(row.%Get("changedBy")))
        If row.%IsDefined("note") Do one.%Set("note", ..Say(kind, row.%Get("note"), {}), "string")
        If row.%IsDefined("chasedAt") Do one.%Set("chasedAt", row.%Get("chasedAt"), "string")
        Do shown.%Push(one)
    }
    Do result.%Set("rows", shown)
    Quit result
}

/// The texts that the analysis process writes to the product's issue (AD-15, record form), for the record of a decision:
/// {title, options: [{productNumber, name, description, recommended}]}. The title is <kind>.decision.title cut to 128 characters,
/// the name of an option is cut to 64 characters and its description (<kind>.option.<id>.record) to 512, an instant parameter is
/// written with its date and "UTC", and recommended is true for the option that has the label recommended. It throws what the
/// renderer throws, and an error for a job.
ClassMethod RecordTexts(row As %DynamicObject) As %DynamicObject
{
    Set detail = ..DetailOf(row)
    If detail.%Get("group") '= "kinds" Throw ..Fault("The record " _ row.%Get("uid") _ " is not a decision, and a job has no options to write.")
    Set kind = row.%Get("kind")
    Set result = {"options": []}
    Do result.%Set("title", ##class(OcuDocket.Text.Renderer).RenderForRecord(kind _ ".decision.title", ..ParamsOf(kind, detail.%Get("params")), 128), "string")
    Set iterator = detail.%Get("options").%GetIterator()
    While iterator.%GetNext(.index, .option) {
        Set own = ..ParamsOf(kind, detail.%Get("params"), option.%Get("params"))
        Set prefix = kind _ ".option." _ option.%Get("id")
        Set one = {}
        Do one.%Set("productNumber", option.%Get("productNumber"), "number")
        Do one.%Set("name", ##class(OcuDocket.Text.Renderer).RenderForRecord(prefix _ ".name", own, 64), "string")
        Do one.%Set("description", ##class(OcuDocket.Text.Renderer).RenderForRecord(prefix _ ".record", own, 512), "string")
        Do one.%Set("recommended", ..HasLabel(option, "recommended"), "boolean")
        Do result.options.%Push(one)
    }
    Quit result
}

/// The catalog key of the sentence under a decision or a job that failed (group decision or job, cause action or product):
/// items.failed.<group>-<cause>, with -no-reset added when the instance has no saved copy (no capture time, an IPM install), because
/// only a saved copy gives a reset and the sentence of a Docker install ends in one. Approve and Confirm give it to the press record
/// as well, so that a failed press says what the item will say.
ClassMethod FailureKey(group As %String, cause As %String) As %String
{
    Set key = "items.failed." _ group _ "-" _ cause
    If $ClassMethod(..#SavedCopyClass, "CapturedAt") = "" Set key = key _ "-no-reset"
    Quit key
}

/// The decision of a row whose group is kinds, or an empty string when its state is none of open, failed and settled.
ClassMethod DecisionOf(row As %DynamicObject, detail As %DynamicObject, context As OcuDocket.Core.Context, settled As %DynamicObject) As %DynamicObject [ Private ]
{
    Set state = row.%Get("state")
    If '$ListFind($ListBuild("open", "failed", "settled"), state) Quit ""
    Set uid = row.%Get("uid"), kind = row.%Get("kind")
    If (state = "settled") && '$IsObject(settled) Throw ..Fault("The decision " _ uid _ " is settled, and no decision log extras were given for it.")
    If (state = "failed") && (row.%Get("cause") = "") Throw ..Fault("The decision " _ uid _ " failed, and its record holds no cause.")
    Set params = ..ParamsOf(kind, detail.%Get("params"))
    Set large = ..LargeAmountOf(context)
    Set item = {}
    Set names = ..#HeadNames
    For i = 1:1:$Length(names, ",") {
        Do ..SetValue(item, $Piece(names, ",", i), row.%Get($Piece(names, ",", i)))
    }
    Do ..SetTiming(item, kind, detail, params, context)
    Do item.%Set("facts", ..ItemFactsOf(kind, detail.%Get("facts"), params))
    Do item.%Set("options", ..OptionsOf(kind, detail.%Get("options"), params, large))
    If detail.%IsDefined("weeks") Do item.%Set("weeks", ..WeeksOf(kind, detail.%Get("weeks"), params))
    If state = "open" {
        Do item.%Set("rows", ..LinkOf(kind, params, "decisions", uid))
    } ElseIf state = "settled" {
        For each = "chosenOption", "approvedBy", "channel", "approvedAt", "logEntry" {
            If settled.%Get(each) = "" Throw ..Fault("The decision " _ uid _ " is settled, and its decision log extras hold no " _ each _ ".")
            Do item.%Set(each, settled.%Get(each) _ "", "string")
        }
    } Else {
        Do ..SetValue(item, "cause", row.%Get("cause"))
        Do item.%Set("failure", ##class(OcuDocket.Text.Renderer).Render(..FailureKey("decision", row.%Get("cause"))), "string")
    }
    Quit item
}

/// The job of a row whose group is jobs, or an empty string when its state is none of open, confirmed and failed.
ClassMethod JobOf(row As %DynamicObject, detail As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject [ Private ]
{
    Set state = row.%Get("state")
    If '$ListFind($ListBuild("open", "confirmed", "failed"), state) Quit ""
    Set uid = row.%Get("uid"), kind = row.%Get("kind")
    Set failed = (state = "failed")
    If failed && (row.%Get("cause") = "") Throw ..Fault("The job " _ uid _ " failed, and its record holds no cause.")
    Set acts = +detail.%Get("acts")
    Set confirm = (state = "open") && acts
    Set params = ..ParamsOf(kind, detail.%Get("params"))
    Set item = {}
    Set names = ..#HeadNames
    For i = 1:1:$Length(names, ",") {
        Do ..SetValue(item, $Piece(names, ",", i), row.%Get($Piece(names, ",", i)))
    }
    If failed {
        Do ..SetValue(item, "cause", row.%Get("cause"))
    } Else {
        Do item.%Set("cause", "", "null")
    }
    Do item.%Set("title", ##class(OcuDocket.Text.Renderer).Render(kind _ ".job.title", params), "string")
    Do item.%Set("list", 'acts, "boolean")
    Do item.%Set("figures", ##class(OcuDocket.Text.Renderer).Render(kind _ ".job.figures", params), "string")
    Set sentenced = ##class(OcuDocket.Text.Renderer).Has(kind _ ".job.sentence")
    If sentenced {
        Set needed = ##class(OcuDocket.Text.Renderer).Names(kind _ ".job.sentence")
        For i = 0:1:needed.%Size() - 1 {
            If 'params.%IsDefined(needed.%Get(i)) Set sentenced = 0
        }
    }
    If sentenced {
        Do item.%Set("sentence", ##class(OcuDocket.Text.Renderer).Render(kind _ ".job.sentence", params), "string")
    } Else {
        Do item.%Set("sentence", "", "null")
    }
    Do item.%Set("facts", ..ItemFactsOf(kind, detail.%Get("facts"), params))
    If failed {
        Do item.%Set("rows", "", "null")
    } Else {
        Do item.%Set("rows", ..LinkOf(kind, params, "strip", uid))
    }
    Set amount = $Select(detail.%GetTypeOf("amount") = "null": "", 1: detail.%Get("amount") _ "")
    If amount = "" {
        Do item.%Set("amount", "", "null")
    } Else {
        Do item.%Set("amount", ##class(OcuDocket.Text.Formatter).MoneyFigure(amount))
    }
    Do item.%Set("asksFirst", acts && ..AsksFirst(amount, 0, ..LargeAmountOf(context)), "boolean")
    Do item.%Set("confirm", confirm, "boolean")
    If confirm {
        Do item.%Set("agreeLabel", ##class(OcuDocket.Text.Renderer).Render(kind _ ".job.agree", params), "string")
        Do item.%Set("progressText", ##class(OcuDocket.Text.Renderer).Render(kind _ ".job.progress", params), "string")
    } Else {
        Do item.%Set("agreeLabel", "", "null")
        Do item.%Set("progressText", "", "null")
    }
    If failed {
        Do item.%Set("failure", ##class(OcuDocket.Text.Renderer).Render(..FailureKey("job", row.%Get("cause"))), "string")
    } Else {
        Do item.%Set("failure", "", "null")
    }
    Quit item
}

/// Sets title, deadline, deadlineText, dueToday and moneyAtRisk of a decision on the target. The deadline text and the day it is due
/// are worked from the as-of date of the context (AD-3: no clock).
ClassMethod SetTiming(target As %DynamicObject, kind As %String, detail As %DynamicObject, params As %DynamicObject, context As OcuDocket.Core.Context) [ Private ]
{
    Set asOf = ..AsOfOf(context)
    Set deadline = detail.%Get("deadline") _ ""
    Do target.%Set("title", ##class(OcuDocket.Text.Renderer).Render(kind _ ".decision.title", params), "string")
    Do target.%Set("deadline", deadline, "string")
    Do target.%Set("deadlineText", ##class(OcuDocket.Text.Formatter).Deadline(deadline, asOf), "string")
    Do target.%Set("dueToday", ($ZDateH(deadline, 3) <= $ZDateH(asOf, 3)), "boolean")
    Do target.%Set("moneyAtRisk", ##class(OcuDocket.Text.Formatter).MoneyFigure(detail.%Get("moneyAtRisk") _ ""))
}

/// The facts of an item: {sentence, figure?, counts?, notes}. A fact's parameters are the item's with its own laid over them.
ClassMethod ItemFactsOf(kind As %String, facts As %DynamicArray, params As %DynamicObject) As %DynamicArray [ Private ]
{
    Set found = []
    Set iterator = facts.%GetIterator()
    While iterator.%GetNext(.index, .fact) {
        Set own = ..Merged(params, ..ParamsOf(kind, fact.%Get("params")))
        Set one = {}
        Do one.%Set("sentence", ..Say(kind, fact.%Get("key"), own), "string")
        If fact.%IsDefined("figure") Do one.%Set("figure", ..FigureOf(fact.%Get("figure")))
        If fact.%IsDefined("counts") {
            Set counts = fact.%Get("counts")
            Set part = counts.%Get("count") _ "", whole = counts.%Get("total") _ ""
            Set two = {}
            Do two.%Set("share", ##class(OcuDocket.Text.Formatter).ShareFigure(part, whole))
            Do two.%Set("count", ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Number(part), part))
            Do two.%Set("total", ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Number(whole), whole))
            Do one.%Set("counts", two)
        }
        Do one.%Set("notes", ..NotesOf(kind, fact.%Get("notes"), own))
        Do found.%Push(one)
    }
    Quit found
}

/// The options of a decision, as the contract's Option.
ClassMethod OptionsOf(kind As %String, options As %DynamicArray, params As %DynamicObject, large As %String) As %DynamicArray [ Private ]
{
    Set found = []
    Set iterator = options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        Set own = ..Merged(params, ..ParamsOf(kind, option.%Get("params")))
        Set prefix = kind _ ".option." _ option.%Get("id")
        Set amount = $Select(option.%GetTypeOf("amount") = "null": "", 1: option.%Get("amount") _ "")
        Set one = {}
        Do one.%Set("id", option.%Get("id") _ "", "string")
        Do one.%Set("productNumber", option.%Get("productNumber"), "number")
        Do one.%Set("labels", ..Strings(option.%Get("labels")))
        Do one.%Set("name", ..Say(kind, prefix _ ".name", own), "string")
        Do one.%Set("effect", ..EffectLinesOf(kind, option.%Get("effect"), own))
        If amount = "" {
            Do one.%Set("amount", "", "null")
        } Else {
            Do one.%Set("amount", ##class(OcuDocket.Text.Formatter).MoneyFigure(amount))
        }
        Do one.%Set("asksFirst", ..AsksFirst(amount, ..HasLabel(option, "leave-as-is"), large), "boolean")
        Do one.%Set("agreeLabel", ..Say(kind, prefix _ ".agree", own), "string")
        Do one.%Set("progressText", ..Say(kind, prefix _ ".progress", own), "string")
        If ..HasLabel(option, "recommended") Do one.%Set("reason", ..Say(kind, prefix _ ".reason", own), "string")
        Do one.%Set("notes", ..NotesOf(kind, option.%Get("notes"), own))
        Do found.%Push(one)
    }
    Quit found
}

/// The effect lines of an option or a job, as the contract's EffectLine {name, before, after}: the name is the line's catalog key
/// rendered with the parameters, and each of before and after a figure. lines is the stored array of {key, before, after}.
ClassMethod EffectLinesOf(kind As %String, lines As %DynamicArray, params As %DynamicObject) As %DynamicArray [ Private ]
{
    Set effect = []
    Set iterator = lines.%GetIterator()
    While iterator.%GetNext(.place, .line) {
        Set shown = {}
        Do shown.%Set("name", ..Say(kind, line.%Get("key"), params), "string")
        Do shown.%Set("before", ..FigureOf(line.%Get("before")))
        Do shown.%Set("after", ..FigureOf(line.%Get("after")))
        Do effect.%Push(shown)
    }
    Quit effect
}

/// The week table of a decision, as the contract's WeekTable.
ClassMethod WeeksOf(kind As %String, weeks As %DynamicObject, params As %DynamicObject) As %DynamicObject [ Private ]
{
    Set result = {}
    Do result.%Set("label", ..Say(kind, kind _ ".weeks.label", params), "string")
    If ##class(OcuDocket.Text.Renderer).Has(kind _ ".weeks.hide") Do result.%Set("hideLabel", ..Say(kind, kind _ ".weeks.hide", params), "string")
    Set columns = []
    Set iterator = weeks.%Get("columns").%GetIterator()
    While iterator.%GetNext(.index, .column) {
        Do columns.%Push(..HeadingOf(kind, column, params))
    }
    Do result.%Set("columns", columns)
    Set shown = []
    Set iterator = weeks.%Get("weeks").%GetIterator()
    While iterator.%GetNext(.index, .week) {
        Set one = {}
        Do one.%Set("week", week.%Get("week") _ "", "string")
        Do one.%Set("weekText", ##class(OcuDocket.Text.Formatter).Date(week.%Get("week")), "string")
        Set cells = []
        Set inner = week.%Get("cells").%GetIterator()
        While inner.%GetNext(.place, .value) {
            Do cells.%Push(..FigureOf(value))
        }
        Do one.%Set("cells", cells)
        Do shown.%Push(one)
    }
    Do result.%Set("weeks", shown)
    Quit result
}

/// The heading of a week table column: the text of a key of the kind, or of {key, fallback}: the key's text when the catalog holds it
/// and it is a key of the kind, otherwise the fallback's, which must itself be a key of the kind that the catalog holds. A key and a
/// fallback that are neither refuse the item with an exception, and a raw key is never served.
ClassMethod HeadingOf(kind As %String, column, params As %DynamicObject) As %String [ Private ]
{
    If '$IsObject(column) Quit ..Say(kind, column, params)
    Set key = column.%Get("key"), fallback = column.%Get("fallback")
    Set prefix = kind _ "."
    If ($Extract(key, 1, $Length(prefix)) = prefix) && ##class(OcuDocket.Text.Renderer).Has(key) Quit ..Say(kind, key, params)
    If ($Extract(fallback, 1, $Length(prefix)) = prefix) && ##class(OcuDocket.Text.Renderer).Has(fallback) Quit ..Say(kind, fallback, params)
    Throw ..Fault("The week column " _ key _ " is not in the catalog of the kind " _ kind _ ", and neither is its fallback " _ fallback _ ".")
}

/// The link to the rows of an item: its label from <kind>.rows.label, its hideLabel from <kind>.rows.hide when the catalog has that
/// key, and the full path of the rows call of the area, the uid written as UTF-8 percent-encoding as the generated client's
/// encodeURIComponent writes it ($ZConvert leaves a slash as it is, so a slash is written %2F too), so that a uid with a space or a
/// character above ASCII stays one segment of the path.
ClassMethod LinkOf(kind As %String, params As %DynamicObject, area As %String, uid As %String) As %DynamicObject [ Private ]
{
    Set link = {}
    Do link.%Set("label", ..Say(kind, kind _ ".rows.label", params), "string")
    If ##class(OcuDocket.Text.Renderer).Has(kind _ ".rows.hide") Do link.%Set("hideLabel", ..Say(kind, kind _ ".rows.hide", params), "string")
    Do link.%Set("path", ..#ApiPath _ area _ "/" _ $Replace($ZConvert($ZConvert(uid, "O", "UTF8"), "O", "URL"), "/", "%2F") _ "/rows", "string")
    Quit link
}

/// The notes of a fact or an option: each key rendered.
ClassMethod NotesOf(kind As %String, keys As %DynamicArray, params As %DynamicObject) As %DynamicArray [ Private ]
{
    Set notes = []
    Set iterator = keys.%GetIterator()
    While iterator.%GetNext(.index, .key) {
        Do notes.%Push(..Say(kind, key, params))
    }
    Quit notes
}

/// The text of the catalog key with the parameters. A key that does not start with the kind and a dot is refused with an exception:
/// an item names the keys of its own kind.
ClassMethod Say(kind As %String, key As %String, params As %DynamicObject) As %String [ Private ]
{
    If $Extract(key, 1, $Length(kind) + 1) '= (kind _ ".") Throw ..Fault("The key " _ key _ " is not a key of the kind " _ kind _ ".")
    Quit ##class(OcuDocket.Text.Renderer).Render(key, params)
}

/// The figure {text, value} of a typed value: money, number, count, date or text. An instant is no figure.
ClassMethod FigureOf(value As %DynamicObject) As %DynamicObject [ Private ]
{
    If value.%IsDefined("money") Quit ##class(OcuDocket.Text.Formatter).MoneyFigure(value.%Get("money") _ "")
    If value.%IsDefined("number") {
        Set number = value.%Get("number") _ ""
        Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Number(number), number)
    }
    If value.%IsDefined("count") {
        Set number = value.%Get("count") _ ""
        Quit ##class(OcuDocket.Text.Formatter).Figure(..CountText(value), number)
    }
    If value.%IsDefined("date") {
        Set date = value.%Get("date") _ ""
        Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Date(date), date)
    }
    If value.%IsDefined("text") {
        Set text = value.%Get("text") _ ""
        Quit ##class(OcuDocket.Text.Formatter).Figure(text, text)
    }
    Throw ..Fault("The value " _ value.%ToJSON() _ " is not a money, a number, a count, a date or a text, so it is no figure.")
}

/// The text a typed value takes as a parameter of a sentence: money, number, count, date and text as their figure's text, and an
/// instant as it is.
ClassMethod TextOfValue(value As %DynamicObject) As %String [ Private ]
{
    If value.%IsDefined("at") Quit value.%Get("at") _ ""
    Quit ..FigureOf(value).text
}

/// The text of a count: the number with its noun, <unit>.one or <unit>.many of the catalog.
ClassMethod CountText(value As %DynamicObject) As %String [ Private ]
{
    Set unit = value.%Get("unit")
    Quit ##class(OcuDocket.Text.Formatter).Count(value.%Get("count") _ "", ##class(OcuDocket.Text.Renderer).Render(unit _ ".one"), ##class(OcuDocket.Text.Renderer).Render(unit _ ".many"))
}

/// The parameters of a sentence from an item's params of the kind (an object of name to typed value): an object of name to text, each a
/// string. A key value is the text KeyText gives it, or, for a key whose catalog entry holds placeholders, the entry rendered with the
/// other parameters of the same object (Lay). The second object's names are laid over the first's.
ClassMethod ParamsOf(kind As %String, first As %DynamicObject, second As %DynamicObject = "") As %DynamicObject [ Private ]
{
    Set params = {}
    Do ..Lay(kind, params, first)
    Do ..Lay(kind, params, second)
    Quit params
}

/// Lays the values of the source on the parameters (one level). Every value that is no key is laid as its text, and every key value
/// whose entry is not an entry of the kind with placeholders as KeyText gives it. Then each key value whose entry the catalog holds
/// and that holds placeholders is rendered with those texts of the source alone: a placeholder of it takes the text of another
/// parameter of the same object that is no such key, never a parameter of another object or another such key, and a placeholder
/// with no such parameter refuses the item, as Render refuses it.
ClassMethod Lay(kind As %String, params As %DynamicObject, source As %DynamicObject) [ Private ]
{
    If '$IsObject(source) Quit
    Set own = {}
    Set filled = []
    Set iterator = source.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        If 'value.%IsDefined("key") {
            Do own.%Set(name, ..TextOfValue(value), "string")
        } ElseIf ..HoldsPlaceholders(kind, value.%Get("key")) {
            Do filled.%Push(name)
        } Else {
            Do own.%Set(name, ..KeyText(kind, value.%Get("key")), "string")
        }
    }
    Set iterator = own.%GetIterator()
    While iterator.%GetNext(.name, .text) {
        Do params.%Set(name, text, "string")
    }
    For each = 0:1:filled.%Size() - 1 {
        Set name = filled.%Get(each)
        Do params.%Set(name, ##class(OcuDocket.Text.Renderer).Render(source.%Get(name).%Get("key"), own), "string")
    }
}

/// Whether the key is a key of the kind that its catalog holds and whose entry holds a placeholder: such a key is rendered by Lay
/// with the parameters of the same object, not by KeyText.
ClassMethod HoldsPlaceholders(kind As %String, key As %String) As %Boolean [ Private ]
{
    If $Extract(key, 1, $Length(kind) + 1) '= (kind _ ".") Quit 0
    If '##class(OcuDocket.Text.Renderer).Has(key) Quit 0
    Quit ##class(OcuDocket.Text.Renderer).Names(key).%Size() > 0
}

/// The text of a key parameter of an item of the kind, never the raw key. A key of the kind that its catalog holds renders as it is,
/// with no parameters, so its entry holds no placeholder here (Lay renders an entry with one, from the parameters of the same
/// object). Any other key (unknown, or of another kind) gives the unit word of the catalog (<kind>.unit.one or <kind>.unit.many) when the key ends in .one or .many and the catalog
/// holds that word, otherwise the catalog's <kind>.subject.fallback. A catalog that holds neither refuses the item with an exception
/// naming the kind.
ClassMethod KeyText(kind As %String, key As %String) As %String [ Private ]
{
    If ($Extract(key, 1, $Length(kind) + 1) = (kind _ ".")) && ##class(OcuDocket.Text.Renderer).Has(key) Quit ##class(OcuDocket.Text.Renderer).Render(key)
    Set last = $Piece(key, ".", *)
    Set word = kind _ ".unit." _ last
    If ((last = "one") || (last = "many")) && ##class(OcuDocket.Text.Renderer).Has(word) Quit ##class(OcuDocket.Text.Renderer).Render(word)
    Set fallback = kind _ ".subject.fallback"
    If ##class(OcuDocket.Text.Renderer).Has(fallback) Quit ##class(OcuDocket.Text.Renderer).Render(fallback)
    Throw ..Fault("The key parameter " _ key _ " is not in the catalog of the kind " _ kind _ ", and that catalog has no " _ kind _ ".subject.fallback.")
}

/// The parameters of the first object with those of the second laid over them, as a new object.
ClassMethod Merged(first As %DynamicObject, second As %DynamicObject) As %DynamicObject [ Private ]
{
    Set params = {}
    Do ..LayText(params, first)
    Do ..LayText(params, second)
    Quit params
}

ClassMethod LayText(params As %DynamicObject, source As %DynamicObject) [ Private ]
{
    Set iterator = source.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        Do params.%Set(name, value _ "", "string")
    }
}

/// A copy of an array of strings.
ClassMethod Strings(strings As %DynamicArray) As %DynamicArray [ Private ]
{
    Set copy = []
    Set iterator = strings.%GetIterator()
    While iterator.%GetNext(.index, .text) {
        Do copy.%Push(text _ "")
    }
    Quit copy
}

/// Whether the labels of the option hold the label.
ClassMethod HasLabel(option As %DynamicObject, label As %String) As %Boolean [ Private ]
{
    Set found = 0
    Set iterator = option.%Get("labels").%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = label Set found = 1
    }
    Quit found
}

/// Whether Approve or Confirm asks first: the amount is not empty, the option is not a leave-as-is, and the amount is at or above
/// the large amount (both decimal strings).
ClassMethod AsksFirst(amount As %String, leaveAsIs As %Boolean, large As %String) As %Boolean [ Private ]
{
    If (amount = "") || leaveAsIs Quit 0
    Quit (+amount >= +large)
}

/// The large amount, as the decimal string the setting holds: the context's setting large-amount, else the declared default.
ClassMethod LargeAmountOf(context As OcuDocket.Core.Context) As %String [ Private ]
{
    Set class = "OcuDocket.Ops.LargeAmountSetting"
    Set value = ""
    If $IsObject(context) && $IsObject(context.Settings) Set value = context.Settings.%Get($Parameter(class, "Key")) _ ""
    If value = "" Set value = $Parameter(class, "Default")
    If '$Match(value, "[0-9]+(\.[0-9]+)?") Throw ..Fault("The setting " _ $Parameter(class, "Key") _ " holds " _ value _ ", which is not an amount.")
    Quit value
}

/// The as-of date of the context. A shape that needs a date and has no context is an error: the shape reads no clock.
ClassMethod AsOfOf(context As OcuDocket.Core.Context) As %String [ Private ]
{
    If '$IsObject(context) || (context.AsOf = "") Throw ..Fault("The item needs a context with the as-of date.")
    Quit context.AsOf
}

/// The detail of the row as an object.
ClassMethod DetailOf(row As %DynamicObject) As %DynamicObject [ Private ]
{
    Set text = row.%Get("detail")
    If text = "" Throw ..Fault("The record " _ row.%Get("uid") _ " holds no detail.")
    Quit {}.%FromJSON(text)
}

/// The exception that carries the text of a refusal.
ClassMethod Fault(text As %String) As %Exception.General [ Private ]
{
    Quit ##class(%Exception.General).%New("OcuDocket.Flow.Shape", 5001, , text)
}

/// The columns a row of the object is read with: the head, the cause, the object's own (XData RowColumns) and the columns of its
/// facts when it has a warning's fact list.
ClassMethod ColumnsOf(objectName As %String) As %List [ Private ]
{
    Set columns = $ListFromString(..#HeadNames _ ",cause")
    Set all = {}.%FromJSON(##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||RowColumns").Data)
    If 'all.%IsDefined(objectName) Throw ..Fault("The object " _ objectName _ " has no list of columns to read.")
    Set iterator = all.%Get(objectName).%GetIterator()
    While iterator.%GetNext(.index, .name) {
        Set columns = columns _ $ListBuild(name)
    }
    If ..HasFacts(objectName) {
        Set iterator = ..FactsOf(objectName).%GetIterator()
        While iterator.%GetNext(.index, .fact) {
            Set columns = columns _ $ListBuild(fact.column)
        }
    }
    Quit columns
}

/// Whether the object has a list of warning facts.
ClassMethod HasFacts(objectName As %String) As %Boolean [ Private ]
{
    Quit {}.%FromJSON(##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||WarningFacts").Data).%IsDefined(objectName)
}

/// The text of an exception without the translated ERROR #n prefix.
ClassMethod TextOf(exception As %Exception.AbstractException) As %String
{
    Set text = $System.Status.GetErrorText(exception.AsStatus())
    If $Extract(text, 1, 7) = "ERROR #" Set text = $Piece(text, ": ", 2, *)
    Quit text
}

}
