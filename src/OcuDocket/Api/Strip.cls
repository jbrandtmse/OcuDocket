Include Ensemble

/// The strip area (contract/strip.json). GET /v1/strip serves the to-do and watch strip (getStrip): the jobs in the server's fixed
/// order, then the warnings. GET /v1/strip/{uid}/rows serves the rows behind a job's main number (getJobRows). Both are read by
/// OcuDocket.Flow.Lists and shaped by OcuDocket.Flow.Shape, and write nothing.
///
/// POST /v1/strip/{uid}/confirm (confirmJob) takes a press of a job (AD-10, AD-19). It refuses before any press record, in this
/// order: changes stopped (changes-stopped), an instance that is not ready (not-ready; Area.NotReady), a body that is not exactly an amountShown (a two-place decimal string, or null;
/// invalid-request), a uid that is longer than a candidate uid or is not a listed job (not-found: unknown, withdrawn, unlisted or a
/// decision's), a job that has no Confirm (not-open: confirmed, failed, or with no plan) and an amount shown that is not the job's
/// served amount (not-open; null against null). One press for a job is in flight at a time: the area holds the lock
/// ^OcuDocket.Press("confirm", uid) from its check to its answer, a held lock is not-open, and the lock is released on every path.
/// It then writes the press record through the press helper (OcuDocket.Flow.Press: who, the channel, the command, what it rests on
/// and the effect the job states, as it was served) and sends OcuDocket.Flow.Confirm straight to the change item through the gate
/// for the time left of the press deadline. It makes no product call: a job's issue has no workflow task, so the call that takes
/// a decision is never made (AD-19). The area writes no outcome (AD-10). It answers from the press record only: applied or failed
/// as the contract's PressAnswer, with an empty remaining, a refusal as its code, and no outcome by the deadline as no-outcome.
Class OcuDocket.Api.Strip Extends OcuDocket.Api.Area
{

Parameter Prefix = "strip";

Parameter Step = "2a";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="Read"/>
  <Route Url="/:uid/rows" Method="GET" Call="Rows"/>
  <Route Url="/:uid/confirm" Method="POST" Call="Confirm"/>
</Routes>
}

/// The call: the strip, replied in the envelope.
ClassMethod Read() As %Status
{
    Quit ..Reply(##class(OcuDocket.Flow.Lists).Strip(..Context()))
}

/// The call: the rows behind the main number of the job with the uid. An error is answered by its code.
ClassMethod Rows(uid As %String) As %Status
{
    Set sc = ##class(OcuDocket.Flow.Lists).Rows(uid, "jobs", ..Context(), .rows)
    If $$$ISERR(sc) Quit sc
    Quit ..Reply(rows)
}

/// The call: Confirm of the job with the uid, as the class doc says.
ClassMethod Confirm(uid As %String) As %Status
{
    If ##class(OcuDocket.Store.State).ChangesStopped() Quit ##class(OcuDocket.Api.CodedError).%New("changes-stopped").AsStatus()
    Set sc = ..NotReady()
    If $$$ISERR(sc) Quit sc
    Set sc = ..Body(.body)
    If $$$ISERR(sc) Quit sc
    If (body.%Size() '= 1) || '..AmountShownOf(body, .amountShown) Quit ##class(OcuDocket.Api.CodedError).%New("invalid-request").AsStatus()
    If $Length(uid) > ..#MostUid Quit ##class(OcuDocket.Api.CodedError).%New("not-found").AsStatus()
    Lock +^OcuDocket.Press("confirm", uid):0
    If '$Test Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
    Try {
        Set sc = ..Pressed(uid, amountShown, ..Context())
    } Catch exception {
        If 'exception.%IsA("OcuDocket.Api.CodedError") $$$LOGERROR("The Confirm of " _ uid _ " ended in an error: " _ exception.DisplayString())
        Set sc = $Select(exception.%IsA("OcuDocket.Api.CodedError"): exception.AsStatus(), 1: ##class(OcuDocket.Api.CodedError).%New("internal").AsStatus())
    }
    Lock -^OcuDocket.Press("confirm", uid)
    Quit sc
}

/// The part of Confirm that runs while the lock is held: the checks, the press record, the send of the command and the answer.
ClassMethod Pressed(uid As %String, amountShown As %String, context As OcuDocket.Core.Context) As %Status
{
    Set sc = ##class(OcuDocket.Flow.Lists).Job(uid, context, .item, .effect)
    If $$$ISERR(sc) Quit sc
    If 'item.confirm Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
    If amountShown '= $Select(item.%GetTypeOf("amount") = "object": item.amount.value, 1: "") Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
    Set rests = {"uid": (uid)}
    Do rests.%Set("amountShown", amountShown, $Select(amountShown = "": "null", 1: "string"))
    Set command = ##class(OcuDocket.Flow.Confirm).%New()
    Set command.CandidateUid = uid
    Set sc = ##class(OcuDocket.Flow.Press).Run(command, rests, effect.%ToJSON(), .press)
    If $IsObject(press) && ((press.Outcome = "applied") || (press.Outcome = "failed")) Quit ..Reply(..PressAnswer(press, ""))
    Quit sc
}

}
