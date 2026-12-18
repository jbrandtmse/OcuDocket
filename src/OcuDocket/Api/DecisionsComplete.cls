Include Ensemble

/// The call that takes a decision, made for the decisions area (OcuDocket.Api.Decisions) in a job of its own. The API's process
/// cannot make a call to the product: the service account's password is kept where only the production's processes read it
/// (OcuDocket.Product.Client.Credentials). So the area sends OcuDocket.Flow.CompleteCall through the gate, and that command, which
/// runs in the change item, starts Run in a new job and answers at once. The call cannot be made in the change item itself: the
/// product resumes the analysis process, which sends the Approve command to that same item and waits for it. Run is the one place
/// that calls OcuDocket.Product.Issues.Complete (with the product number of the option), and it waits for the product's answer,
/// which takes about 5 seconds. When the product refuses the call, Run logs a warning and sends OcuDocket.Flow.Refusal through
/// the gate with the seconds left of the press, so that the change item ends the press record; Run writes nothing on the record.
Class OcuDocket.Api.DecisionsComplete Extends %RegisteredObject
{

/// Makes the call for the press record target. issueUid is the product's issue, optionNumber the option's product number and left
/// the whole seconds the press has left (the refusal is not sent when under 1). A refusal that is not sent, or that the change item
/// did not apply within left seconds, is logged as a warning: the record may then keep no outcome.
ClassMethod Run(target As %String, issueUid As %String, optionNumber As %String, left As %Integer)
{
    Try {
        Set sc = ##class(OcuDocket.Product.Issues).Complete(issueUid, optionNumber)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    If $$$ISOK(sc) Quit
    Do ..Warn("The product refused the call that takes a decision for the issue " _ issueUid _ ": " _ $System.Status.GetErrorText(sc))
    If left < 1 {
        Do ..Warn("No refusal was sent for the press record " _ target _ ": the press had no time left.")
        Quit
    }
    Set refusal = ##class(OcuDocket.Flow.Refusal).%New()
    Set refusal.Target = target, refusal.IssueUid = issueUid
    Set sent = ##class(OcuDocket.Flow.Gate).Send(refusal, .outcome, left)
    If $$$ISERR(sent) {
        Do ..Warn("The refusal of the press record " _ target _ " was not sent: " _ $System.Status.GetErrorText(sent))
    } ElseIf '$IsObject($Get(outcome)) || (outcome.Outcome '= "applied") {
        Do ..Warn("The refusal of the press record " _ target _ " was not applied within " _ left _ " seconds: " _ $Select($IsObject($Get(outcome)): outcome.Outcome, 1: "no outcome yet") _ ".")
    }
}

/// Writes the text to the event log as a warning; a log that cannot be written does not stop the job.
ClassMethod Warn(text As %String) [ Private ]
{
    Try {
        $$$LOGWARNING(text)
    } Catch {
    }
}

}
