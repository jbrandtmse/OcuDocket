Include Ensemble

/// The command that applies a job's plan (AD-10, AD-11, AD-19). The strip area (OcuDocket.Api.Strip) sends it straight to the change
/// item OcuDocket Changes through the gate after it has written the press record, so the command carries its press (Action.PressOf
/// takes the record its PressId names). It makes no call of the product's workflow (the call that takes a decision): a job's
/// issue has no workflow task (AD-19), and the reconcile that follows closes the issue of a job that is withdrawn. It reads the
/// record through the data API. The steps it shares with Approve are in OcuDocket.Flow.Action.
///
/// Run, in order:
///   1. It finds its press record, then refuses changes-stopped when changes are stopped, nothing written. The record of the
///      candidate is read through the product's data API (no SQL read of the product's tables): an unknown uid is refused with
///      not-found, a record that cannot be read for another reason takes the failed path, and a record that is not open, is not a
///      job or has no plan is refused with not-open.
///   2. It reads the KPI figures through the KPI gate, then checks again what the press rests on: the job is listed and still has
///      a Confirm (Lists.Job), the plug-in still returns it, and the amount it now gives (ocudocket_io.recompute:plan, which also
///      gives the plan; the job takes no option) is the amount shown. A check that fails is refused with not-open: nothing was
///      written, no product issue is spent, and the job stays open.
///   3. It works the texts (Shape.JobTexts), the effect text (each effect line the press stated, as log.effect.line, or the
///      answer sentence when the job stated none) and the log entry, which has no decision, and checks the entry (Action.Check)
///      before it applies anything. A text that cannot be worked, or an entry the writer would refuse, takes the failed path.
///   4. It applies the plan through the executor (Action.Execute). The executor puts every row back when one fails, so all of it
///      is applied or none (AD-11); there is no transaction. When changes were stopped meanwhile the executor refuses and nothing
///      is written. A failed or not-put-back result takes the failed path.
///   5. Done: it writes the log entry, confirms the candidate, recomputes once (which builds the own cubes and queues a reconcile),
///      reads the KPI figures again, fills the press record with the entry id, the sentence and the figures that moved, and
///      answers changed 1. The candidate is confirmed before the recompute, so that the candidate writer's match never finds it
///      open (AD-27). A recompute or KPI read that fails after the apply is logged and leaves the apply as it is. When the recompute
///      reports an error (it failed, or its reconcile was not queued) the KPI figures are not read again, so no figure is stated as
///      moved; the entry, the sentence and the effect are the done path's.
///
/// The failed path (Action.Failed) is followed by a queued reconcile (AD-7): it writes the failed or not-put-back entry after the
/// executor returned, fails the candidate with the cause action, fills the press record with the failure sentence of the action
/// cause (the FailureKey of ShapeClass: items.failed.job-action, or its -no-reset form where the instance has no saved copy) and no
/// figures, and answers changed 1 with an error that has no code, so the outcome is failed and the state version moves.
Class OcuDocket.Flow.Confirm Extends OcuDocket.Flow.Action
{

Parameter Step = "2a";

/// The class whose RecordConfirmed confirms the candidate once the apply is done: the candidate writer. A test names a subclass of it that fails.
Parameter Writer = "OcuDocket.Flow.CandidateWriter";

/// The class whose FailureKey gives the failure sentence of a failed press by the install kind: the shape of the items. A test names a
/// subclass of it that reads its saved copy from elsewhere.
Parameter ShapeClass = "OcuDocket.Flow.Shape";

/// The uid of the job's record.
Property CandidateUid As %String(MAXLEN = 50);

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
        Quit ..Fail(context, press, ##class(OcuDocket.Core.Clock).Now(), "failed", uid, uid, uid, "the record cannot be read: " _ $System.Status.GetOneStatusText(sc), .changed)
    }
    If '..HasPlan(record) Quit ..Refuse("not-open")
    Set at = ##class(OcuDocket.Core.Clock).Now()
    Set before = ""
    Set read = ..Figures(context, .before)
    If $$$ISERR(read) $$$LOGERROR("The KPI figures before the Confirm of " _ uid _ " could not be read: " _ $System.Status.GetErrorText(read))
    Set reason = ..Recheck(context, press, record, .plan, .recordOfPlan)
    If reason '= "" {
        $$$LOGWARNING("The Confirm of " _ uid _ " is refused: " _ reason)
        Quit ..Refuse("not-open")
    }
    Set title = uid, choice = uid, sentence = ""
    Set sc = ##class(OcuDocket.Flow.Shape).JobTexts(uid, context, .worked, .chosen, .named)
    If $$$ISERR(sc) {
        Set reason = "the texts cannot be worked: " _ $System.Status.GetOneStatusText(sc)
    } Else {
        Set sentence = worked, choice = chosen, title = named
    }
    If reason = "" {
        Set figures = ..StatedLines(press)
        Set entry = ..EntryOf(press, at, "done", "", title, choice, ..EffectText(figures, sentence), figures, "", recordOfPlan)
        If '..Check(entry, context, .cause) Set reason = "the log entry would be refused: " _ cause
    }
    If reason '= "" Quit ..Fail(context, press, at, "failed", uid, title, choice, reason, .changed)
    Set sc = ..Execute(plan, at, .result, .cause)
    If result = "refused" Quit sc
    If result '= "done" Quit ..Fail(context, press, at, result, uid, title, choice, "the executor ended " _ result _ ": " _ cause, .changed)
    Set changed = 1
    Do ..Log(entry, context, .logId)
    Set sc = $ClassMethod(..#Writer, "RecordConfirmed", objectName, uid, .written)
    If $$$ISERR(sc) $$$LOGERROR("The job " _ uid _ " was applied and could not be confirmed: " _ $System.Status.GetErrorText(sc))
    Set recomputed = ..RecomputeAfter(context)
    Set moved = []
    If $$$ISOK(read) && $$$ISOK(recomputed) {
        Set read = ..Figures(context, .after)
        If $$$ISOK(read) {
            Set moved = ..MovedOf(before, after)
        } Else {
            $$$LOGERROR("The KPI figures after the Confirm of " _ uid _ " could not be read: " _ $System.Status.GetErrorText(read))
        }
    }
    Do ..Fill(press, logId, sentence, moved)
    Quit $$$OK
}

/// A job's entry names no decision, so the writer makes no copy.
ClassMethod DecisionOf(uid As %String) As %String
{
    Quit ""
}

/// The failed path of Action followed by a queued reconcile (AD-7). The status is Failed's.
Method Fail(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, at As %String, result As %String, uid As %String, title As %String, choice As %String, reason As %String, Output changed As %Boolean) As %Status
{
    Set sc = ..Failed(context, press, at, result, uid, title, choice, reason, $ClassMethod(..#ShapeClass, "FailureKey", "job", "action"), .changed)
    Do ..QueueReconcile()
    Quit sc
}

/// Whether the record is one that a Confirm may act on: it reads open, it is a job (group jobs) and its module has a plan.
ClassMethod HasPlan(record As %DynamicObject) As %Boolean [ Private ]
{
    Set found = 0
    Try {
        Set detail = {}.%FromJSON(record.%Get("detail"))
        Set found = (record.%Get("state") = "open") && (detail.%Get("group") = "jobs") && +detail.%Get("acts")
    } Catch {
        Set found = 0
    }
    Quit found
}

/// The text of what no longer holds of the press, or empty when it all holds: the job is served now with a Confirm (Lists.Job),
/// the plug-in still returns it, and the amount it gives now is the amount shown (null is empty). It asks the plug-in once for the
/// plan (ocudocket_io.recompute:plan, with no option): the plan is in plan, and its record, an object or empty, in recordOfPlan.
Method Recheck(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, record As %DynamicObject, Output plan As %DynamicObject, Output recordOfPlan As %DynamicObject) As %String
{
    Set plan = "", recordOfPlan = ""
    Set rests = {}
    Try {
        Set rests = {}.%FromJSON(press.RestsOn)
    } Catch {
        Set rests = {}
    }
    Set sc = ##class(OcuDocket.Flow.Lists).Job(..CandidateUid, context, .item)
    If $$$ISERR(sc) Quit "the job cannot be served now: " _ $System.Status.GetOneStatusText(sc)
    If 'item.confirm Quit "the job has no Confirm now"
    Set args = ##class(OcuDocket.Flow.Recompute).Arguments(context)
    Do args.%Push(record.%Get("kind"))
    Do args.%Push(record.%Get("subject"))
    Do args.%Push("", "null")
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan", args, .answer)
    If $$$ISERR(sc) Quit "the plan cannot be worked: " _ $System.Status.GetOneStatusText(sc)
    If 'answer.found Quit "the plug-in no longer returns the job"
    If answer.%Get("amount") '= rests.%Get("amountShown") Quit "the amount of the job is now " _ answer.%Get("amount") _ ", not the " _ rests.%Get("amountShown") _ " shown"
    Set plan = answer.plan
    If plan.%GetTypeOf("logRecord") = "object" Set recordOfPlan = plan.logRecord
    Quit ""
}

/// The effect text of the entry: each stated effect line in words (log.effect.line: its name and its change from before to after),
/// joined by a space, or the sentence when the job stated none.
ClassMethod EffectText(lines As %DynamicArray, sentence As %String) As %String [ Private ]
{
    If lines.%Size() = 0 Quit sentence
    Set text = ""
    Set iterator = lines.%GetIterator()
    While iterator.%GetNext(.index, .line) {
        Set one = ##class(OcuDocket.Text.Renderer).Render("log.effect.line", {"name": (line.name), "change": (##class(OcuDocket.Text.Formatter).Change(line.before.text, line.after.text))})
        Set text = text _ $Select(text = "": "", 1: " ") _ one
    }
    Quit text
}

}
