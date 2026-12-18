Include Ensemble

/// The decisions area (contract/decisions.json). GET /v1/decisions serves the decision list (listDecisions), GET /v1/decisions/{uid}
/// one decision (getDecision) and GET /v1/decisions/{uid}/rows the rows behind its main number (getDecisionRows), all read by
/// OcuDocket.Flow.Lists and shaped by OcuDocket.Flow.Shape. These calls write nothing.
///
/// POST /v1/decisions/{uid}/approve (approveDecision) takes a press of an option (AD-9, AD-10). It refuses before any press record
/// or product call, in this order: changes stopped (changes-stopped), an instance that is not ready (not-ready; Area.NotReady), a body that is not exactly an optionId (a string) and an
/// amountShown (a two-place decimal string, or null; invalid-request), an unknown, withdrawn, unlisted or job uid (not-found), an
/// option the decision does not have (invalid-request), a decision that is not open (not-open) and an amount shown that is not the
/// option's served amount (not-open; a leave-as-is checks none). One press for a decision is in flight at a time: the area holds
/// the lock ^OcuDocket.Press("approve", uid) from its check to its answer, a held lock is not-open, and the lock is released on
/// every path. It then writes the press record through the press helper (OcuDocket.Flow.Press: who, the channel, the command,
/// what it rests on and the effect as stated) and has the product's call that takes a decision made with the option's product
/// number: the API's process cannot make it, so the area sends OcuDocket.Flow.CompleteCall through the gate, whose job makes it
/// (OcuDocket.Api.DecisionsComplete, the one caller of Issues.Complete). The product resumes the analysis process, which sends the
/// Approve command to the change item; the area writes no outcome. When the change item does not apply that command (the instance
/// stopped being ready after the area's readiness check, or the job does not start), no call is made and the change item ends the record failed: the area logs a warning
/// and answers from the record at once, without waiting for the deadline, as the contract's PressAnswer with the outcome failed (an
/// empty sentence, no log entry). A record that holds no outcome yet then answers as a press with no outcome does. When the product refuses the call, that job sends
/// OcuDocket.Flow.Refusal through the gate with the time left, and the change item ends the
/// record refused. The area answers from the press record only: applied or failed as the contract's PressAnswer, a refusal as its
/// code, and no outcome by the press deadline as no-outcome. The remaining sentence of an answer that cannot be worked is empty,
/// which the contract allows, and a warning is logged: an applied or failed record is never answered with an error.
Class OcuDocket.Api.Decisions Extends OcuDocket.Api.Area
{

Parameter Prefix = "decisions";

Parameter Step = "2a";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="List"/>
  <Route Url="/:uid" Method="GET" Call="One"/>
  <Route Url="/:uid/rows" Method="GET" Call="Rows"/>
  <Route Url="/:uid/approve" Method="POST" Call="Approve"/>
</Routes>
}

/// The call: the decision list, replied in the envelope.
ClassMethod List() As %Status
{
    Quit ..Reply(##class(OcuDocket.Flow.Lists).DecisionList(..Context()))
}

/// The call: the decision with the uid. An error is answered by its code.
ClassMethod One(uid As %String) As %Status
{
    Set sc = ##class(OcuDocket.Flow.Lists).Decision(uid, ..Context(), .item)
    If $$$ISERR(sc) Quit sc
    Quit ..Reply(item)
}

/// The call: the rows behind the main number of the decision with the uid. An error is answered by its code.
ClassMethod Rows(uid As %String) As %Status
{
    Set sc = ##class(OcuDocket.Flow.Lists).Rows(uid, "kinds", ..Context(), .rows)
    If $$$ISERR(sc) Quit sc
    Quit ..Reply(rows)
}

/// The call: Approve of an option of the decision with the uid, as the class doc says.
ClassMethod Approve(uid As %String) As %Status
{
    If ##class(OcuDocket.Store.State).ChangesStopped() Quit ##class(OcuDocket.Api.CodedError).%New("changes-stopped").AsStatus()
    Set sc = ..NotReady()
    If $$$ISERR(sc) Quit sc
    Set sc = ..Body(.body)
    If $$$ISERR(sc) Quit sc
    Set sc = ..ReadPress(body, .optionId, .amountShown)
    If $$$ISERR(sc) Quit sc
    If $Length(uid) > ..#MostUid Quit ##class(OcuDocket.Api.CodedError).%New("not-found").AsStatus()
    Lock +^OcuDocket.Press("approve", uid):0
    If '$Test Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
    Try {
        Set sc = ..Pressed(uid, optionId, amountShown, ..Context())
    } Catch exception {
        If 'exception.%IsA("OcuDocket.Api.CodedError") $$$LOGERROR("The Approve of " _ uid _ " ended in an error: " _ exception.DisplayString())
        Set sc = $Select(exception.%IsA("OcuDocket.Api.CodedError"): exception.AsStatus(), 1: ##class(OcuDocket.Api.CodedError).%New("internal").AsStatus())
    }
    Lock -^OcuDocket.Press("approve", uid)
    Quit sc
}

/// The press the body holds: exactly the keys optionId (a non-empty string) and amountShown (Area.AmountShownOf). amountShown is
/// empty for null. A body that is anything else is invalid-request.
ClassMethod ReadPress(body As %DynamicObject, Output optionId As %String, Output amountShown As %String) As %Status
{
    Set optionId = "", amountShown = ""
    Set valid = (body.%Size() = 2) && (body.%GetTypeOf("optionId") = "string") && (body.%Get("optionId") '= "") && ..AmountShownOf(body, .amountShown)
    If 'valid Quit ##class(OcuDocket.Api.CodedError).%New("invalid-request").AsStatus()
    Set optionId = body.%Get("optionId")
    Quit $$$OK
}

/// The part of Approve that runs while the lock is held: the checks, the press record, the product's call and the answer.
ClassMethod Pressed(uid As %String, optionId As %String, amountShown As %String, context As OcuDocket.Core.Context) As %Status
{
    Set sc = ##class(OcuDocket.Flow.Lists).Decision(uid, context, .item)
    If $$$ISERR(sc) Quit sc
    Set option = ..OptionOf(item, optionId)
    If '$IsObject(option) Quit ##class(OcuDocket.Api.CodedError).%New("invalid-request").AsStatus()
    If item.state '= "open" Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
    If '..IsLeaveAsIs(option) && (amountShown '= $Select(option.%GetTypeOf("amount") = "object": option.amount.value, 1: "")) Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
    Set issueUid = item.%Get("issueUid")
    If issueUid = "" Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
    Set rests = {"uid": (uid), "optionId": (optionId)}
    Do rests.%Set("amountShown", amountShown, $Select(amountShown = "": "null", 1: "string"))
    Set command = ##class(OcuDocket.Flow.Approve).%New()
    Set command.CandidateUid = uid, command.OptionId = optionId
    Set sc = ##class(OcuDocket.Flow.Press).Open(command, rests, option.effect.%ToJSON(), .id, .started)
    If $$$ISERR(sc) Quit sc
    Set call = ##class(OcuDocket.Flow.CompleteCall).%New()
    Set call.Target = id, call.IssueUid = issueUid, call.OptionNumber = option.productNumber
    Set call.Left = ##class(OcuDocket.Flow.Press).TimeLeft(started, ##class(OcuDocket.Flow.Press).#Deadline)
    If call.Left >= 1 Set sent = ##class(OcuDocket.Flow.Gate).Send(call, .outcome, call.Left)
    If (call.Left < 1) || $$$ISERR(sent) Quit ##class(OcuDocket.Flow.Press).Answer(##class(OcuDocket.Store.Press).%OpenId(id))
    If $IsObject(outcome) && (outcome.Outcome '= "applied") {
        $$$LOGWARNING("The call that takes a decision for the press record " _ id _ " was not made: its command was " _ outcome.Outcome _ $Select(outcome.Code '= "": " (" _ outcome.Code _ ")", 1: "") _ ".")
        Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    } Else {
        Set sc = ##class(OcuDocket.Flow.Press).Await(id, started, .press)
        If $$$ISERR(sc) Quit sc
    }
    If '$IsObject(press) || ((press.Outcome '= "applied") && (press.Outcome '= "failed")) Quit ##class(OcuDocket.Flow.Press).Answer(press)
    Quit ..Reply(..PressAnswer(press, ..RemainingOf(context)))
}

/// The sentence on the decisions left, or an empty string when it cannot be worked (a warning is logged). The contract's PressAnswer
/// allows an empty remaining, and no catalog sentence would be true of a count that was not read.
ClassMethod RemainingOf(context As OcuDocket.Core.Context) As %String [ Private ]
{
    Set sentence = ""
    Try {
        Set sentence = ##class(OcuDocket.Flow.Lists).Remaining(context)
    } Catch exception {
        Set sentence = ""
        $$$LOGWARNING("The sentence on the decisions left could not be worked: " _ exception.DisplayString())
    }
    Quit sentence
}

/// The option of the served decision with the id, or empty.
ClassMethod OptionOf(item As %DynamicObject, id As %String) As %DynamicObject [ Private ]
{
    Set found = ""
    Set iterator = item.options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        If option.id = id Set found = option
    }
    Quit found
}

/// Whether the served option carries the label leave-as-is.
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
