/// The refusal command of a press whose product call the product refused: the job that makes the product's call that takes a
/// decision (OcuDocket.Api.DecisionsComplete, which the decisions area has started through OcuDocket.Flow.CompleteCall, and the
/// strip's Confirm after it) sends it through the gate when that call answers an error, because the API process writes no press
/// outcome and the change item writes every one (AD-10). It is no press of its own: PressId stays empty, so the change
/// item neither ends nor counts a record for it, and it changes nothing a reader sees. It names the press record to end in Target
/// and the product's issue in IssueUid.
///
/// Run opens the Target record. A record that cannot be opened is an error (the command fails, and the change item logs it). A
/// record that has an outcome is left as it is, so an Approve that ran first is never overwritten. Otherwise Run ends the record
/// refused, with the code not-open when the product's issue no longer reads workflow (the decision was taken or the issue closed
/// meanwhile), else internal, also when the issue's status cannot be read. It is never sent by an install (InstallOrder 0), and
/// the change item refuses it with not-ready while the instance is not ready.
Class OcuDocket.Flow.Refusal Extends OcuDocket.Flow.Command
{

Parameter Step = "2a";

/// The id of the press record to end.
Property Target As %String;

/// The uid of the product's issue of the decision.
Property IssueUid As %String(MAXLEN = 256);

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Set record = ##class(OcuDocket.Store.Press).%OpenId(..Target)
    If '$IsObject(record) Quit $$$ERROR($$$GeneralError, "The press record " _ ..Target _ " cannot be opened.")
    If record.Outcome '= "" Quit $$$OK
    Quit ##class(OcuDocket.Store.Press).End(..Target, "refused", ..CodeOf(..IssueUid), .pressedAt)
}

/// The code of the refusal of a press whose issue is the issue with the uid: not-open when the issue does not read workflow now,
/// else internal.
ClassMethod CodeOf(issueUid As %String) As %String
{
    Set code = "internal"
    Try {
        If ##class(OcuDocket.Product.Issues).StatusOf(issueUid) '= ##class(OcuDocket.Product.Issues).#InWorkflow Set code = "not-open"
    } Catch {
        Set code = "internal"
    }
    Quit code
}

}
