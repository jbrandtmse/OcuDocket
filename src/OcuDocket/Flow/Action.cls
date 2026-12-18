Include Ensemble

/// The base of the commands that apply a person's choice (AD-10): the steps that Approve and Confirm share.
/// A command of this kind finds its press record (PressOf: the one its own PressId names; the sender names it, the press helper
/// for a Confirm and OcuDocket.Product.Analysis for an Approve), reads the KPI figures before and after through the KPI gate
/// and compares them into the figures that moved (Figures, MovedOf), checks that the log entry would be written (Check) before it
/// applies anything, applies the plan through the one executor named by the Executor parameter (Execute), writes the log entry
/// (Log: the one place a command of this kind calls the decision log's writer, AD-13), recomputes once and queues a reconcile when
/// the recompute queued none (RecomputeAfter), and fills the press record with the entry, the answer sentence and the moved
/// figures (Fill). Approve also waits until the product's issue has left the workflow (AwaitAction), at most until the press
/// deadline less OutsideWait. When the command cannot go on after a write has been decided, Failed writes the failed entry, fails
/// the candidate with the cause action and fills the press record with the failure sentence. The change item (Changes.Handle)
/// then moves the state version and ends the record.
///
/// It keeps its writes: a command that wrote and then failed still moves the version (KeepsWrites 1), and an applied one records
/// that an action was applied (Action 1). A subclass sets its own Step and supplies Run.
Class OcuDocket.Flow.Action Extends OcuDocket.Flow.Command [ Abstract ]
{

Parameter KeepsWrites As BOOLEAN = 1;

Parameter Action As BOOLEAN = 1;

/// The class whose Apply applies a plan: the executor. A test names a subclass of it that fails a call.
Parameter Executor = "OcuDocket.Flow.Executor";

/// The seconds AwaitAction waits at most for the issue to leave the status workflow.
Parameter ActionWithin = 20;

/// The seconds AwaitAction keeps free before the press deadline for the work after the wait (the reload, the recompute, the KPI
/// read, the fill, and the change item ending the record). The wait ends by the deadline less this, checked every 0.2 s, so that
/// work has OutsideWait - 0.2 s. Reconcile.Budget + Client.Timeout + 5 + OutsideWait stays under Press.Deadline
/// (ReconcileRulesTest). ApproveTest measures both terms.
Parameter OutsideWait = 4;

/// The status of a refusal with the code (a code of contract/codes.json): nothing was written.
ClassMethod Refuse(code As %String) As %Status
{
    Quit ##class(OcuDocket.Api.CodedError).%New(code).AsStatus()
}

/// The press record this command works on: the one its PressId names, which the sender sets (the press helper for a Confirm, the
/// analysis process for an Approve, which takes it from the call that the press made). A command with no PressId is refused with
/// not-open and nothing is looked up: no record is chosen for it (only a direct call of the product's decision step makes that: no
/// press went through the API). A record that cannot be opened is an error, and nothing is written; a record that already holds an
/// outcome (a replayed command) is refused with not-open, and the command's PressId is cleared so that the change item leaves the
/// ended record as it is.
Method PressOf(uid As %String, Output press As OcuDocket.Store.Press) As %Status
{
    Set press = ""
    Set id = ..PressId
    If id = "" Quit ..Refuse("not-open")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    If '$IsObject(press) Quit $$$ERROR($$$GeneralError, "The press record " _ id _ " cannot be opened.")
    If press.Outcome '= "" {
        Set ..PressId = ""
        Quit ..Refuse("not-open")
    }
    Set ..PressId = id
    Quit $$$OK
}

/// Reads the candidate's record through the product's data API (no SQL read of the product's tables). A uid the product does not
/// hold is not-found, the client's code for a 404; any other error is the client's.
Method Read(objectName As %String, uid As %String, Output record As %DynamicObject) As %Status
{
    Quit ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf(objectName), uid, .record)
}

/// The figure of every KPI the KPI area serves, as an object of the KPI's id to its figure {text, value}, read in one call through
/// the KPI gate (OcuDocket.Api.Kpi: the declarations, the raw values and each declaration's answer). A read that fails is an error.
ClassMethod Figures(context As OcuDocket.Core.Context, Output figures As %DynamicObject) As %Status
{
    Set figures = {}
    Set sc = $$$OK
    Try {
        Set declarations = ##class(OcuDocket.Api.Kpi).Declarations(0)
        Do ##class(OcuDocket.Api.Kpi).Gather(declarations, .values)
        Set iterator = declarations.%GetIterator()
        While iterator.%GetNext(.index, .class) {
            Set kpi = $ClassMethod(class, "Answer", values, context)
            Do figures.%Set(kpi.id, kpi.figure)
        }
    } Catch exception {
        Set figures = {}
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// The figures that moved, as an array of the contract's MovedFigure {id, figure}: each KPI of after whose value differs from its
/// value in before, with its figure after. A KPI that before does not hold is not compared. The array is empty when either read
/// is empty.
ClassMethod MovedOf(before As %DynamicObject, after As %DynamicObject) As %DynamicArray
{
    Set moved = []
    If '$IsObject(before) || '$IsObject(after) Quit moved
    Set iterator = after.%GetIterator()
    While iterator.%GetNext(.id, .figure) {
        If 'before.%IsDefined(id) Continue
        If before.%Get(id).%Get("value") '= figure.%Get("value") Do moved.%Push({"id": (id), "figure": (figure)})
    }
    Quit moved
}

/// Whether the entry would be written (DecisionLog.Check). cause is the text of the refusal.
ClassMethod Check(entry As %DynamicObject, context As OcuDocket.Core.Context, Output cause As %String) As %Boolean
{
    Quit ##class(OcuDocket.Store.DecisionLog).Check(entry, context, .cause)
}

/// Applies the plan through the class of the Executor parameter, with the instant at. result is the executor's: done, failed,
/// not-put-back or refused (changes were stopped), and cause its text for the event log. The status is the executor's.
Method Execute(plan As %DynamicObject, at As %String, Output result As %String, Output cause As %String) As %Status
{
    Quit $ClassMethod(..#Executor, "Apply", plan, at, .result, .cause)
}

/// Writes the entry to the decision log. id is the entry's id, empty when the writer refused it or failed: the refusal goes to the
/// event log and is returned, and the command goes on.
Method Log(entry As %DynamicObject, context As OcuDocket.Core.Context, Output id As %String) As %Status
{
    Set sc = ##class(OcuDocket.Store.DecisionLog).Write(entry, context, .id, .cause)
    If $$$ISERR(sc) {
        Set id = ""
        $$$LOGERROR("The decision log entry of " _ $Select(entry.%Get("decision") '= "": entry.%Get("decision"), 1: entry.%Get("title")) _ " was not written: " _ cause)
    }
    Quit sc
}

/// A log entry of this command's press: the decision uid (none for a job: its entry has no decision, so no copy is made), who and
/// the channel of the press record, the instant, the result, the texts and the figures, and the option's id and the plan's record
/// when they are given, with its pack list (if it has one) rendered once here by OcuDocket.Text.PackList; a record whose pack list
/// cannot be rendered becomes a text, which the entry check refuses. figures is an array of EffectLine.
ClassMethod EntryOf(press As OcuDocket.Store.Press, at As %String, result As %String, uid As %String, title As %String, choice As %String, effect As %String, figures As %DynamicArray, chosenOption As %String = "", record As %DynamicObject = "") As %DynamicObject
{
    Set entry = {"at": (at), "who": (press.Who), "channel": (press.Channel), "result": (result), "title": (title), "choice": (choice), "effect": (effect), "figures": (figures)}
    If uid '= "" Do entry.%Set("decision", uid)
    If chosenOption '= "" Do entry.%Set("chosenOption", chosenOption, "string")
    If $IsObject(record) Do entry.%Set("record", ##class(OcuDocket.Text.PackList).Rendered(record))
    Quit entry
}

/// The lines of the effect as the press stated them: the press record's StatedEffect as an array, empty when it holds none or
/// is not an array.
ClassMethod StatedLines(press As OcuDocket.Store.Press) As %DynamicArray
{
    Set lines = []
    Try {
        Set parsed = {}.%FromJSON(press.StatedEffect)
        If parsed.%IsA("%Library.DynamicArray") Set lines = parsed
    } Catch {
        Set lines = []
    }
    Quit lines
}

/// Waits until the product's issue with the uid no longer reads workflow (the product moves it to workflow action triggered about
/// 5 seconds after the choice, E-40), so that the reconcile that this command's recompute queues never closes the issue (the KPI
/// no longer counts a settled record: E-46) before the analysis process has read workflow action triggered and reported the
/// result. The wait ends at the earliest of: the status leaves workflow; ActionWithin seconds after it began; and the press
/// deadline of this command's press record (OcuDocket.Flow.Press.Deadline, counted from the record's PressedAt) less OutsideWait
/// seconds, so a status the product never moves cannot hold the press past its deadline. The cap bounds the wait only: the time
/// before it and after it (the recompute, the figures and the fill) is what OutsideWait allows for, and it can be longer under a
/// slow product. A command with no press record has no deadline cap. An empty uid, an issue the product does not hold and one
/// in another status return at once. A status that cannot
/// be read, and an issue that still reads workflow when the wait is cut, are logged as warnings and the command goes on.
Method AwaitAction(issueUid As %String)
{
    If issueUid = "" Quit
    Try {
        Set pressed = ..PressedSeconds()
        Set left = 1, why = ""
        For tries = 1:1:(..#ActionWithin * 5) {
            If ..IssueStatus(issueUid) '= ##class(OcuDocket.Product.Issues).#InWorkflow Set left = 0 Quit
            If (pressed '= "") && (##class(OcuDocket.Flow.Press).TimeLeft(pressed, ##class(OcuDocket.Flow.Press).#Deadline) <= ..#OutsideWait) {
                Set why = "the press deadline of " _ ##class(OcuDocket.Flow.Press).#Deadline _ " seconds, less " _ ..#OutsideWait _ " seconds outside the wait, came"
                Quit
            }
            Hang 0.2
        }
        If why = "" Set why = ..#ActionWithin _ " seconds passed"
        If left $$$LOGWARNING("The issue " _ issueUid _ " still reads workflow when " _ why _ "; the recompute goes on.")
    } Catch exception {
        $$$LOGWARNING("The status of the issue " _ issueUid _ " could not be read: " _ exception.DisplayString())
    }
}

/// The product's status of the issue with the uid (Issues.StatusOf). AwaitAction reads it only through this method, so that a test
/// can make the read fail.
Method IssueStatus(issueUid As %String) As %String
{
    Quit ##class(OcuDocket.Product.Issues).StatusOf(issueUid)
}

/// The instant of this command's press record (PressedAt) in the whole seconds that OcuDocket.Flow.Press.Seconds counts, so that
/// Press.TimeLeft measures the press deadline from it; empty when the command has no press record or the record cannot be read.
Method PressedSeconds() As %Integer
{
    If ..PressId = "" Quit ""
    Set press = ##class(OcuDocket.Store.Press).%OpenId(..PressId)
    If '$IsObject(press) || (press.PressedAt = "") Quit ""
    Quit ##class(OcuDocket.Flow.Press).SecondsOf(press.PressedAt)
}

/// The recompute that follows a change: one recompute (Recompute), then a reconcile queued when the recompute queued none
/// (QueueReconcile), also when the recompute failed. An error of either is logged and returned; the change is made and stays.
ClassMethod RecomputeAfter(context As OcuDocket.Core.Context) As %Status
{
    Set queued = 0
    Try {
        Set sc = ..Recompute(context, .queued)
    } Catch exception {
        Set queued = 0
        Set sc = exception.AsStatus()
    }
    If $$$ISERR(sc) $$$LOGERROR("The recompute after the command failed: " _ $System.Status.GetErrorText(sc))
    If 'queued {
        Set reconcile = ..QueueReconcile()
        If $$$ISOK(sc) Set sc = reconcile
    }
    Quit sc
}

/// The one recompute (AD-10): Recompute.Apply. queued is 1 only when Apply queued a reconcile (not when it wrote a record whose
/// reconcile it could not queue).
ClassMethod Recompute(context As OcuDocket.Core.Context, Output queued As %Boolean) As %Status
{
    Set queued = 0
    Quit ##class(OcuDocket.Flow.Recompute).Apply(context, .changed, .queued)
}

/// Queues a reconcile (AD-7: one follows every command that wrote a candidate). An error is logged and returned.
ClassMethod QueueReconcile() As %Status
{
    Set sc = ##class(OcuDocket.Flow.Gate).Queue(##class(OcuDocket.Flow.Reconcile).%New())
    If $$$ISERR(sc) $$$LOGERROR("The reconcile after the command was not queued: " _ $System.Status.GetErrorText(sc))
    Quit sc
}

/// The failed path: the command has decided to write and cannot finish. result is failed or not-put-back, the result of the entry,
/// and uid the candidate's uid. It writes the failed entry (after the executor returned, never inside a transaction), fails the
/// candidate with the cause action, and fills the press record with the sentence of the catalog key failureKey and no figures. It
/// does not recompute and queues no reconcile. The status is an error with no code, and changed is 1, so the outcome is failed and
/// the state version moves. The reason is text that may hold the text of a coded error (a read of the candidate that was refused,
/// for one): the colon after "OcuDocket coded error" is dropped so that the status carries no code
/// (OcuDocket.Api.CodedError.CodeOf would otherwise make it the code of a failed press).
Method Failed(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, at As %String, result As %String, uid As %String, title As %String, choice As %String, reason As %String, failureKey As %String, Output changed As %Boolean) As %Status
{
    Set changed = 1
    Set objectName = $Parameter("OcuDocket.Ops.OcuCandidateObject", "ObjectName")
    Set effect = ##class(OcuDocket.Text.Renderer).Render("log.failed." _ $Select(result = "not-put-back": "not-put-back", 1: "nothing-changed"))
    Set entry = ..EntryOf(press, at, result, ..DecisionOf(uid), title, choice, effect, [])
    Do ..Log(entry, context, .logId)
    Set sc = ##class(OcuDocket.Flow.CandidateWriter).RecordFailed(objectName, uid, "action", .written)
    If $$$ISERR(sc) $$$LOGERROR("The candidate " _ uid _ " could not be failed: " _ $System.Status.GetErrorText(sc))
    Do ..Fill(press, logId, ##class(OcuDocket.Text.Renderer).Render(failureKey), [])
    Quit $$$ERROR($$$GeneralError, "The command " _ $ClassName() _ " of " _ uid _ " failed: " _ $Replace(reason, "OcuDocket coded error: ", "OcuDocket coded error "))
}

/// The uid that this command's log entries name as their decision: the candidate's uid for a command of a decision, and none for
/// a command of a job (Confirm overrides it), whose entry has no decision and so makes no copy.
ClassMethod DecisionOf(uid As %String) As %String
{
    Quit uid
}

/// Fills the press record with the entry id, the sentence and the moved figures. An error is logged and returned.
ClassMethod Fill(press As OcuDocket.Store.Press, logEntry As %String, sentence As %String, moved As %DynamicArray) As %Status
{
    Set sc = ##class(OcuDocket.Store.Press).Fill(press.%Id(), logEntry, sentence, moved.%ToJSON())
    If $$$ISERR(sc) $$$LOGERROR("The press record " _ press.%Id() _ " was not filled: " _ $System.Status.GetErrorText(sc))
    Quit sc
}

}
