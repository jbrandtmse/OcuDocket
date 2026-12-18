/// What the change item answers for a command: applied, failed or refused, the code of a refusal or of a coded error after a
/// write, and whether the command moved what a reader sees.
Class OcuDocket.Flow.Outcome Extends Ens.Response
{

/// applied, failed or refused.
Property Outcome As %String(VALUELIST = ",applied,failed,refused");

/// The code of contract/codes.json of a refusal, or of the coded error that a failed command which kept its writes met; empty
/// otherwise.
Property Code As %String;

/// Whether the command moved what a reader sees.
Property Changed As %Boolean [ InitialExpression = 0 ];

}
