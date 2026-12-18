Include Ensemble

/// The command that applies a decision's choice (AD-9, AD-10, AD-11): the analysis process (OcuDocket.Product.Analysis) sends it to
/// the change item OcuDocket Changes when the product resumes the process with the option a person chose through the product's call
/// that takes a decision (OcuDocket.Product.Issues.Complete, made by a job that the decisions area has started, OcuDocket.Api.DecisionsComplete, after the area's own checks). The choice is the id
/// of one of the decision's options, never its product number. The steps it shares with Confirm are in OcuDocket.Flow.Action.
///
/// Run, in order:
///   1. The press record is the one the command's PressId names (Action.PressOf matches by press id, as Confirm does: the analysis
///      process takes the id from the call that the press made, and a command with no PressId, or whose record already holds an
///      outcome, is refused with not-open, nothing written; the change item ends that record with the outcome).
///      Changes stopped is refused with changes-stopped, nothing written. The record of the
///      candidate is read through the product's data API (Read: no new SQL read of the product's tables): an unknown uid is refused
///      with not-found (the product client's own code for a 404), a record that cannot be read for another reason takes the failed
///      path (the product's issue is spent), and a record that is not open, or is not a decision, is refused with not-open.
///   2. It reads the KPI figures through the KPI gate, then checks again what the press rests on: the record is listed, the option
///      is still one of the decision's, it is the option the press names, and the plug-in still returns the decision
///      (ocudocket_io.recompute:plan, which also gives the plan). Unless the option is a leave-as-is, the amount it now gives the
///      option is also the amount shown; a leave-as-is has no amount and none is checked. A check that fails takes the failed path.
///   3. It builds the log entry with its copy and checks it (Action.Check) before it applies anything. An entry the writer would
///      refuse takes the failed path, before any plan is applied. A leave-as-is is never asked first, and its plan is asked like
///      any option's: when that plan has no operation and no record, it makes no data call (the nothing-changed path below).
///   4. It applies the plan through the executor (Action.Execute), unless the option is a leave-as-is whose plan has no operation
///      and no record. The executor puts every row back when one fails, so all of it is applied or none (AD-11); there is no
///      transaction. When changes were stopped meanwhile the executor refuses and nothing is written. A failed or not-put-back
///      result takes the failed path.
///   5. Done: it writes the log entry, settles the candidate, waits until the product's issue no longer reads workflow
///      (Action.AwaitAction: the reconcile that follows closes the issue of a record the KPI no longer counts, and a close before
///      the process read workflow action triggered leaves the process no result to report), reloads the context (Context.Reload, AD-3: a plan
///      may have written a setting; a reload that fails is logged and the recompute still runs), recomputes once (which builds the own cubes),
///      reads the KPI figures again, fills the press record with the entry id, the sentence (Shape.ResultSentence) and the figures that moved, and
///      answers changed 1. A recompute or KPI read that fails after the apply is logged and leaves the apply as it is: the outcome stays
///      applied. When the recompute reports an error (it failed, or its reconcile was not queued) the KPI figures are not read again,
///      so no figure is stated as moved; the entry, the sentence and the effect are the done path's.
///      The effect of a leave-as-is whose plan has no operation and no record is the words log.effect.nothing-changed,
///      whatever the kind supplies; every other effect is the sentence of the option (Shape.ResultSentence).
///
/// The failed path (AD-9: the product's issue is spent; Fail, which is Action.Failed and then a queued reconcile as for Confirm,
/// AD-7): after the apply returned, if there was one, it writes a failed or not-put-back entry, fails the candidate with the cause
/// action, fills the press record with the failure sentence of the action cause (the FailureKey of ShapeClass:
/// items.failed.decision-action, or its -no-reset form where the instance has no saved copy) and no figures, waits as the done path does until the product's
/// issue no longer reads workflow (Action.AwaitAction, so that the analysis process can report the
/// failure before the reconcile closes the issue), queues a reconcile, and answers changed 1 with an error that has no code, so
/// the outcome is failed and the state version moves.
Class OcuDocket.Flow.Approve Extends OcuDocket.Flow.Action
{

Parameter Step = "2a";

/// The class whose RecordSettled settles the candidate once the apply is done: the candidate writer. A test names a subclass of it that fails.
Parameter Writer = "OcuDocket.Flow.CandidateWriter";

/// The class whose FailureKey gives the failure sentence of a failed press by the install kind: the shape of the items. A test names a
/// subclass of it that reads its saved copy from elsewhere.
Parameter ShapeClass = "OcuDocket.Flow.Shape";

/// The uid of the decision's record.
Property CandidateUid As %String(MAXLEN = 50);

/// The id of the option chosen.
Property OptionId As %String(MAXLEN = 64);

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Set uid = ..CandidateUid
    Set sc = ..PressOf(uid, .press)
    If $$$ISERR(sc) Quit sc
    If ##class(OcuDocket.Store.State).ChangesStopped() Quit ..Refuse("changes-stopped")
    Set objectName = $Parameter("OcuDocket.Ops.OcuCandidateObject", "ObjectName")
    Set sc = ..Read(objectName, uid, .record)
    If $$$ISERR(sc) {
        If ##class(OcuDocket.Api.CodedError).CodeOf(sc) = "not-found" Quit sc
        Quit ..Fail(context, press, ##class(OcuDocket.Core.Clock).Now(), "failed", uid, uid, ..OptionId, "the record cannot be read: " _ $System.Status.GetOneStatusText(sc), "", .changed)
    }
    If (record.%Get("state") '= "open") || '..IsDecision(record.%Get("detail")) Quit ..Refuse("not-open")
    Set at = ##class(OcuDocket.Core.Clock).Now()
    Set before = ""
    Set read = ..Figures(context, .before)
    If $$$ISERR(read) $$$LOGERROR("The KPI figures before the Approve of " _ uid _ " could not be read: " _ $System.Status.GetErrorText(read))
    Set reason = ..Recheck(context, press, record, .item, .option, .plan, .recordOfPlan)
    Set title = $Select($IsObject(item): item.title, 1: uid)
    Set choice = $Select($IsObject(option): option.name, 1: ..OptionId)
    Set leaveAsIs = $IsObject(option) && ..IsLeaveAsIs(option)
    Set nothing = 0
    Set figures = ..StatedLines(press)
    Set sentence = ""
    If reason = "" {
        Set sc = ##class(OcuDocket.Flow.Shape).ResultSentence(uid, ..OptionId, context, .sentence)
        If $$$ISERR(sc) Set reason = "the answer sentence cannot be worked: " _ $System.Status.GetOneStatusText(sc)
    }
    If reason = "" {
        Set nothing = leaveAsIs && ('$IsObject(recordOfPlan)) && (plan.operations.%Size() = 0)
        Set effect = $Select(nothing: ##class(OcuDocket.Text.Renderer).Render("log.effect.nothing-changed"), 1: sentence)
        Set entry = ..EntryOf(press, at, "done", uid, title, choice, effect, figures, ..OptionId, recordOfPlan)
        If '..Check(entry, context, .cause) Set reason = "the log entry would be refused: " _ cause
    }
    If reason '= "" Quit ..Fail(context, press, at, "failed", uid, title, choice, reason, record.%Get("issueUid"), .changed)
    If 'nothing {
        Set sc = ..Execute(plan, at, .result, .cause)
        If result = "refused" Quit sc
        If result '= "done" Quit ..Fail(context, press, at, result, uid, title, choice, "the executor ended " _ result _ ": " _ cause, record.%Get("issueUid"), .changed)
    }
    Set changed = 1
    Do ..Log(entry, context, .logId)
    Set sc = $ClassMethod(..#Writer, "RecordSettled", objectName, uid, .written)
    If $$$ISERR(sc) $$$LOGERROR("The decision " _ uid _ " was applied and could not be settled: " _ $System.Status.GetErrorText(sc))
    Do ..AwaitAction(record.%Get("issueUid"))
    Set reload = context.Reload()
    If $$$ISERR(reload) $$$LOGERROR("The context could not be reloaded after the Approve of " _ uid _ ": " _ $System.Status.GetErrorText(reload))
    Set recomputed = ..RecomputeAfter(context)
    Set moved = []
    If $$$ISOK(read) && $$$ISOK(recomputed) {
        Set read = ..Figures(context, .after)
        If $$$ISOK(read) {
            Set moved = ..MovedOf(before, after)
        } Else {
            $$$LOGERROR("The KPI figures after the Approve of " _ uid _ " could not be read: " _ $System.Status.GetErrorText(read))
        }
    }
    Do ..Fill(press, logId, sentence, moved)
    Quit $$$OK
}

/// The failed path of Action (the sentence is the FailureKey("decision", "action") of ShapeClass) followed by a queued reconcile (AD-7), as Confirm.Fail
/// does, with the done path's wait before it: a decision's issue, unlike a job's, has a workflow task, and the reconcile makes the
/// product close the issue of a record its KPI no longer counts, so it is queued only once the issue with the uid issueUid no
/// longer reads workflow (Action.AwaitAction; an empty issueUid, when the record could not be read, does not wait). The status is
/// Failed's.
Method Fail(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, at As %String, result As %String, uid As %String, title As %String, choice As %String, reason As %String, issueUid As %String, Output changed As %Boolean) As %Status
{
    Set sc = ..Failed(context, press, at, result, uid, title, choice, reason, $ClassMethod(..#ShapeClass, "FailureKey", "decision", "action"), .changed)
    Do ..AwaitAction(issueUid)
    Do ..QueueReconcile()
    Quit sc
}

/// The text of what no longer holds of the press, or empty when it all holds. It serves the decision as the API did (Lists.Decision,
/// in item) and finds the chosen option in it (option). It asks the plug-in once for the plan of every option, a leave-as-is
/// included (ocudocket_io.recompute:plan): the plan is in plan, and its record, an object or empty, in recordOfPlan. A plan that
/// cannot be worked, or a decision the plug-in no longer returns, fails a leave-as-is as it fails any option. Only an option that
/// is not a leave-as-is has its amount checked against the amount shown.
Method Recheck(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, record As %DynamicObject, Output item As %DynamicObject, Output option As %DynamicObject, Output plan As %DynamicObject, Output recordOfPlan As %DynamicObject) As %String
{
    Set item = "", option = "", plan = "", recordOfPlan = ""
    Set uid = ..CandidateUid
    Set rests = {}
    Try {
        Set rests = {}.%FromJSON(press.RestsOn)
    } Catch {
        Set rests = {}
    }
    Set sc = ##class(OcuDocket.Flow.Lists).Decision(uid, context, .item)
    If $$$ISERR(sc) Quit "the decision cannot be served now: " _ $System.Status.GetOneStatusText(sc)
    If record.%Get("listedAt") = "" Quit "the decision is not listed"
    Set option = ..OptionOf(item, ..OptionId)
    If '$IsObject(option) Quit "the decision has no option " _ ..OptionId
    If rests.%Get("optionId") '= ..OptionId Quit "the press names the option " _ rests.%Get("optionId") _ ", not " _ ..OptionId
    Set args = ##class(OcuDocket.Flow.Recompute).Arguments(context)
    Do args.%Push(record.%Get("kind"))
    Do args.%Push(record.%Get("subject"))
    Do args.%Push(..OptionId)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan", args, .answer)
    If $$$ISERR(sc) Quit "the plan cannot be worked: " _ $System.Status.GetOneStatusText(sc)
    If 'answer.found Quit "the plug-in no longer returns the decision"
    If '..IsLeaveAsIs(option) && (answer.%Get("amount") '= rests.%Get("amountShown")) Quit "the amount of the option is now " _ answer.%Get("amount") _ ", not the " _ rests.%Get("amountShown") _ " shown"
    Set plan = answer.plan
    If plan.%GetTypeOf("logRecord") = "object" Set recordOfPlan = plan.logRecord
    Quit ""
}

/// Whether the detail text is a decision's: its group is kinds.
ClassMethod IsDecision(detail As %String) As %Boolean [ Private ]
{
    Set found = 0
    Try {
        Set found = ({}.%FromJSON(detail).%Get("group") = "kinds")
    } Catch {
        Set found = 0
    }
    Quit found
}

/// The option of the served decision with the id, or empty.
ClassMethod OptionOf(item As %DynamicObject, id As %String) As %DynamicObject [ Private ]
{
    Set found = ""
    If id = "" Quit ""
    Set iterator = item.options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        If option.id = id Set found = option
    }
    Quit found
}

/// Whether the served option carries the label leave-as-is: it has no amount, so none is checked, and it is never asked first
/// (its plan is applied only when it has an operation or a record).
ClassMethod IsLeaveAsIs(option As %DynamicObject) As %Boolean [ Private ]
{
    Set found = 0
    Set iterator = option.labels.%GetIterator()
    While iterator.%GetNext(.index, .label) {
        If label = "leave-as-is" Set found = 1
    }
    Quit found
}

}
