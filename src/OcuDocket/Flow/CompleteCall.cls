/// The command that makes the product's call that takes a decision for the decisions area (OcuDocket.Api.Decisions), which the API's
/// process cannot make itself (see OcuDocket.Api.DecisionsComplete). It is no press of its own (PressId stays empty) and changes
/// nothing a reader sees. Run starts OcuDocket.Api.DecisionsComplete.Run in a job and answers at once, because the call waits for
/// the analysis process, which sends its Approve command to this same item. The job's process has the privileges of the change item's.
/// A job that has not started within StartWithin seconds is an error of the command (its outcome is failed, and no call is made). It
/// is never sent by an install (InstallOrder 0). A CompleteCall the change item does not apply made no call, so the change item ends
/// the press record in Target failed (Changes.EndUnmadeCall); an applied one leaves the record to the Approve command.
Class OcuDocket.Flow.CompleteCall Extends OcuDocket.Flow.Command
{

Parameter Step = "2a";

/// The seconds Run waits at most for the job to start.
Parameter StartWithin = 5;

/// The id of the press record the call is made for.
Property Target As %String;

/// The uid of the product's issue of the decision.
Property IssueUid As %String(MAXLEN = 256);

/// The product number of the option chosen.
Property OptionNumber As %String(MAXLEN = 16);

/// The whole seconds the press has left when the command is sent.
Property Left As %Integer;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Job ##class(OcuDocket.Api.DecisionsComplete).Run(..Target, ..IssueUid, ..OptionNumber, ..Left)::..#StartWithin
    If '$Test Quit $$$ERROR($$$GeneralError, "The job that makes the call for the press record " _ ..Target _ " could not be started.")
    Quit $$$OK
}

}
