/// The change item OcuDocket Changes: one job, which runs each command's own Run in queue order. For each command it loads one
/// context, refuses the command with not-ready when the instance is not ready and the command is not install-time (Admits), runs
/// it, moves the state version when the command changed what a reader sees, ends the command's press record, and answers the
/// outcome. The handler always returns OK, so the production never retries a command. A failure's status goes to the event log
/// and never to the caller. A command that ends with a coded error (a code the API lists) is refused, with its code, unless its
/// class keeps its writes (KeepsWrites 1) and it reported changed 1: a refusal changes nothing, so that command wrote and then
/// failed, and its outcome is failed with the code, Changed 1, and the error in the event log. The version moves for an applied
/// command that reported changed 1, and for a failed command of a class whose KeepsWrites is 1 that reported changed 1, also when
/// it ended in an exception; a refused command, and a failed command that does not keep its writes, change nothing a reader sees.
/// Every command sent through the press helper is ended here (EndPress): the one writer of a press outcome in a command's own run.
/// A command that is no press of its own but ends another command's press record (OcuDocket.Flow.Refusal) writes that outcome in
/// its Run. A CompleteCall that does not end applied (the instance is not ready, or its job did not start) made no product call,
/// so no Approve will end its press record: the change item ends that record failed, with no code and no log entry, unless it holds
/// an outcome (EndUnmadeCall). The job keeps the reconcile's memory (each failing kind's last warning, OcuDocket.Flow.Reconcile.Warns, and the kind
/// its next run starts with, Reconcile.Order) in the private global ^||OcuDocketReconcile, and a started item starts it empty
/// (OnInit).
Class OcuDocket.Flow.Changes Extends Ens.BusinessOperation
{

XData MessageMap
{
<MapItems>
  <MapItem MessageType="OcuDocket.Flow.Command">
    <Method>Handle</Method>
  </MapItem>
</MapItems>
}

/// Starts a job's memory of the reconcile empty: a restarted item warns of a failing kind at once and takes the kinds in their
/// own order.
Method OnInit() As %Status
{
    Kill ^||OcuDocketReconcile
    Quit $$$OK
}

/// Whether the change item runs the command now: an install-time command (InstallOrder 1 or more) always, any other command
/// only when the instance is ready. The command is an object or a class name.
ClassMethod Admits(command As %RegisteredObject, ready As %Boolean) As %Boolean
{
    Set class = $Select($IsObject(command): $ClassName(command), 1: command)
    Quit ''ready || (+$Parameter(class, "InstallOrder") >= 1)
}

/// Runs one command and answers its outcome.
Method Handle(request As OcuDocket.Flow.Command, Output response As OcuDocket.Flow.Outcome) As %Status
{
    Set response = ##class(OcuDocket.Flow.Outcome).%New()
    Set outcome = "failed", code = "", changed = 0
    Try {
        If '..Admits(request, ##class(OcuDocket.Core.SavedCopy).IsReady()) {
            Set outcome = "refused", code = "not-ready"
        } Else {
            Set sc = ##class(OcuDocket.Core.Context).Load(.context)
            If $$$ISOK(sc) Set sc = request.Run(context, .changed)
            If $$$ISOK(sc) {
                Set outcome = "applied"
            } Else {
                Set code = ##class(OcuDocket.Api.CodedError).CodeOf(sc)
                If (code '= "") && (code '= "internal") && (##class(OcuDocket.Api.ErrorWriter).StatusOf(code) > 0) {
                    If changed && ..KeepsWrites(request) {
                        Set outcome = "failed"
                        $$$LOGERROR($System.Status.GetErrorText(sc))
                    } Else {
                        Set outcome = "refused"
                    }
                } Else {
                    Set code = ""
                    $$$LOGERROR($System.Status.GetErrorText(sc))
                }
            }
        }
    } Catch exception {
        Set outcome = "failed", code = ""
        $$$LOGERROR(exception.DisplayString())
    }
    If (outcome '= "applied") && ((outcome '= "failed") || '..KeepsWrites(request)) Set changed = 0
    If changed {
        Try {
            Do ##class(OcuDocket.Store.State).Moved()
        } Catch exception {
            $$$LOGERROR(exception.DisplayString())
        }
    }
    Do ..EndPress(request, outcome, code)
    If (outcome '= "applied") && request.%IsA("OcuDocket.Flow.CompleteCall") Do ..EndUnmadeCall(request)
    Set response.Outcome = outcome, response.Code = code, response.Changed = changed
    Quit $$$OK
}

/// Whether the command's class keeps the writes it made before an error (Command.KeepsWrites).
ClassMethod KeepsWrites(command As OcuDocket.Flow.Command) As %Boolean [ Private ]
{
    Quit +$Parameter($ClassName(command), "KeepsWrites")
}

/// Ends the command's press record with its outcome and counts the press: an applied or failed press counts toward the restore
/// instant, and an applied press of an action command records that an action was applied. The state version after the command
/// (the one Handle moved it to, or the unchanged one) is written on the record first, so a reader that sees the outcome sees the
/// version too. A command with no press does nothing.
Method EndPress(request As OcuDocket.Flow.Command, outcome As %String, code As %String)
{
    If request.PressId = "" Quit
    Try {
        Set sc = ##class(OcuDocket.Store.Press).Version(request.PressId, ##class(OcuDocket.Core.StateVersion).Current())
        If $$$ISERR(sc) $$$LOGERROR($System.Status.GetErrorText(sc))
        Set sc = ##class(OcuDocket.Store.Press).End(request.PressId, outcome, code, .pressedAt)
        If $$$ISERR(sc) {
            $$$LOGERROR($System.Status.GetErrorText(sc))
        } Else {
            If outcome '= "refused" Do ##class(OcuDocket.Store.State).Counted(pressedAt)
            If (outcome = "applied") && +$Parameter($ClassName(request), "Action") Do ##class(OcuDocket.Store.State).RecordActionApplied()
        }
    } Catch exception {
        $$$LOGERROR(exception.DisplayString())
    }
}

/// Ends the press record that a CompleteCall named in Target when the call was not made: the record is written failed with no code
/// and its end instant, after the state version, as an Approve's outcome is. A record that is not there or holds an outcome
/// already (an Approve that ran first, a refusal) is left as it is, and so a record is never overwritten. The product was not
/// called and nothing changed, so the record gets no log entry and the press is not counted toward the restore instant. A warning
/// goes to the event log.
Method EndUnmadeCall(request As OcuDocket.Flow.CompleteCall) [ Private ]
{
    Try {
        Set record = ##class(OcuDocket.Store.Press).%OpenId(request.Target)
        If '$IsObject(record) || (record.Outcome '= "") Quit
        Set sc = ##class(OcuDocket.Store.Press).Version(request.Target, ##class(OcuDocket.Core.StateVersion).Current())
        If $$$ISERR(sc) $$$LOGERROR($System.Status.GetErrorText(sc))
        Set sc = ##class(OcuDocket.Store.Press).End(request.Target, "failed", "", .pressedAt)
        If $$$ISERR(sc) $$$LOGERROR($System.Status.GetErrorText(sc))
        $$$LOGWARNING("The call that takes a decision for the press record " _ request.Target _ " was not made, so the record ends failed.")
    } Catch exception {
        $$$LOGERROR(exception.DisplayString())
    }
}

}
