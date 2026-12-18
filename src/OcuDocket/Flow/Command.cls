/// The base of every command: a change of state while the instance runs is one command, sent to the production item
/// OcuDocket Changes through the gate (OcuDocket.Flow.Gate) and run there by Run, one at a time in queue order. A concrete
/// command sets its Step and is found by subclass query (OcuDocket.Core.Subclasses.Loaded), so no list of commands is kept.
Class OcuDocket.Flow.Command Extends Ens.Request [ Abstract ]
{

Parameter RESPONSECLASSNAME = "OcuDocket.Flow.Outcome";

/// The step that switches the command on (OcuDocket.Core.Config.StepNames). An empty Step is off.
Parameter Step As STRING;

/// The install-time convention: 1 or more means the installer sends the command once after the install, in ascending order of
/// this value and then by class name, and the change item runs it before the instance is ready. 0 means it is never sent by
/// the installer. A command that is marked must be safe to repeat.
Parameter InstallOrder As INTEGER = 0;

/// Whether an applied press of this command records that an action was applied (OcuDocket.Store.State).
Parameter Action As BOOLEAN = 0;

/// 1 means the command keeps the writes it made before an error, so a failed run that reported changed 1 still moves the state
/// version and the outcome says Changed 1 (AD-14). 0 means the command is all or nothing: a command that does not end applied
/// changes nothing a reader sees, whatever it reported, and the version stays.
Parameter KeepsWrites As BOOLEAN = 0;

/// The id of the press record of this command (OcuDocket.Store.Press), empty for a feed or a reconcile.
Property PressId As %String;

/// Runs the command with the context the change item loaded for it. The status says what happened: OK means applied; a status
/// that carries a code of contract/codes.json (OcuDocket.Api.CodedError) means refused with that code, unless the class keeps its
/// writes and the run reported changed 1: that command wrote before it met the error, so it is failed, with the code. Any other
/// error means failed. changed is 1 when what a reader sees moved, which moves the state version.
Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status [ Abstract ]
{
}

}
