/// The analysis process (OcuDocket.Product.Analysis) with a one second wait for the issue to read workflow action triggered, so
/// that a test reaches the report's refusal to report in seconds. It counts the sends it is asked to make (Sends) and keeps the
/// result each report was asked to give (Reported: 1 success, 0 failure, joined by commas), so a test sees what the process would
/// send and report. With FailSend set, every send is refused with an Ens error and nothing is sent, so a test reaches the branch
/// where the Approve cannot be sent. It keeps the last request it was asked to send (Request), also when the send is refused, so a
/// test reads the PressId the Approve carries. With FailStatus set, the read of the issue's status throws, so a test reaches the
/// report's poll that fails. With Statuses set, the reads answer those statuses in order (the last one repeats) instead of the
/// product's, and Reads counts every read, so a test sees how long the wait went on. It is never started in a production and is
/// never saved.
Class OcuDocket.Test.Product.AnalysisProbe Extends OcuDocket.Product.Analysis
{

/// The seconds the report waits for the issue to read workflow action triggered.
Parameter TriggeredWithin = 1;

/// Whether SendRequestAsync refuses to send (an error, nothing sent).
Property FailSend As %Boolean [ InitialExpression = 0 ];

/// Whether the read of the issue's status throws.
Property FailStatus As %Boolean [ InitialExpression = 0 ];

/// The statuses the reads of the issue's status answer, in order, joined by commas; the last one repeats. When it is empty, the
/// product's own read is used.
Property Statuses As %String;

/// How many reads of the issue's status the process made, failed or not.
Property Reads As %Integer [ InitialExpression = 0 ];

/// The last request the process asked to send.
Property Request As Ens.Request;

/// How many sends the process asked for, refused or not.
Property Sends As %Integer [ InitialExpression = 0 ];

/// The ok of each report the process asked for, in order, joined by commas.
Property Reported As %String;

/// The send of the business process, counted, and refused when FailSend is set.
Method SendRequestAsync(pTargetDispatchName As %String, pRequest As Ens.Request, pResponseRequired As %Boolean = 1, pCompletionKey As %String = "", pDescription As %String = "") As %Status
{
    Set ..Sends = ..Sends + 1
    Set ..Request = pRequest
    If ..FailSend Quit $System.Status.Error("<Ens>ErrGeneral", "the send was refused by the test")
    Quit ##super(pTargetDispatchName, pRequest, pResponseRequired, pCompletionKey, pDescription)
}

/// The status read of the process, counted. It throws when FailStatus is set, and answers the next of Statuses when that is set.
Method IssueStatus(uid As %String) As %String [ Private ]
{
    Set ..Reads = ..Reads + 1
    If ..FailStatus Throw ##class(%Exception.General).%New("StatusRead", 5001, , "the status read was refused by the test")
    If ..Statuses '= "" Quit $Piece(..Statuses, ",", $Select(..Reads > $Length(..Statuses, ","): $Length(..Statuses, ","), 1: ..Reads))
    Quit ##super(uid)
}

/// The report of the process, with the result it was asked to give kept first.
Method Report(ok As %Boolean, reason As %String = "") As %Status [ Private ]
{
    Set ..Reported = ..Reported _ $Select(..Reported = "": "", 1: ",") _ (+ok)
    Quit ##super(ok, reason)
}

/// The kind of the issue's record and its attributes as text in params (KindOf), for a test.
ClassMethod KindFor(issue As %DynamicObject, Output params As %DynamicObject) As %String
{
    Quit ..KindOf(issue, .params)
}

}
