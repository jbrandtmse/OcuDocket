/// The reconciler: the timer that queues the reconcile command. Every CallInterval (5 seconds, set on the item
/// OcuDocket Reconciler, OcuDocket.Ops.ReconcilerItem) it queues one OcuDocket.Flow.Reconcile to the change item at once while a
/// loaded head object holds an open record that is waiting to be listed (Reconcile.WaitingCondition), or while a listed open
/// record's issue is spent or gone (Reconcile.FailDue): the reconcile lists or fails each such record within ReadyWithin seconds.
/// For an issue the reconcile has to close and the product closes now (Reconcile.CloseDue), and for the confirmed records that are
/// waiting to be listed (no rule fails a confirmed record), it queues on a schedule (Queues, Next): what is due for the first time
/// is tried on that tick, and then again after a hold of 2 ticks, 4, 8 and so on, at most HoldMost ticks (10 minutes), so what the
/// reconcile cannot settle is not tried every tick. The schedule counts the timer's own ticks, in the private memory of the
/// timer's job: what is no longer due is forgotten, and a restarted item tries at once. It queues nothing otherwise. It reads no
/// clock, writes no head field, calls no product class or REST path and builds no cube: its only effect is the queued command.
Class OcuDocket.Flow.Reconciler Extends Ens.BusinessService
{

Parameter ADAPTER = "Ens.InboundAdapter";

/// The longest hold between two tries of one issue's close, in ticks.
Parameter HoldMost = 120;

/// The key in the schedule (Next) of the confirmed records that are waiting to be listed. No issue uid holds a space.
Parameter Confirmed = "confirmed records";

/// 1 when any loaded head object has an open record that is waiting to be listed (Reconcile.WaitingCondition), whatever its kind
/// and whenever it was written, or when a listed open record's issue is spent or gone (Reconcile.FailDue). A table that cannot be
/// read counts as none. 0 when no head object is loaded.
ClassMethod Immediate() As %Boolean
{
    If ..Waits("open") Quit 1
    Quit (##class(OcuDocket.Ops.AfterInstall).HeadObjects().%Size() > 0) && ##class(OcuDocket.Flow.Reconcile).FailDue()
}

/// 1 when any loaded head object has a record in the state that is waiting to be listed (Reconcile.WaitingCondition). A table
/// that cannot be read counts as none.
ClassMethod Waits(state As %String) As %Boolean [ Private ]
{
    Set found = 0
    Set objects = ##class(OcuDocket.Ops.AfterInstall).HeadObjects()
    Set iterator = objects.%GetIterator()
    While 'found && iterator.%GetNext(.index, .object) {
        If ##class(OcuDocket.Ops.AfterInstall).CountRows(object, "state = '" _ state _ "' AND " _ ##class(OcuDocket.Flow.Reconcile).WaitingCondition()) > 0 Set found = 1
    }
    Quit found
}

/// 1 when a reconcile is due for a reason the timer knows, whatever the hold of its schedule: Immediate() is 1, a confirmed record
/// is waiting to be listed, or a reconcile has an issue to close that the product closes now: the open issue, with no analysis or
/// whose analysis has ended, or the issue in the status workflow whose analysis waits on its workflow task, of a withdrawn record
/// or of a record failed with the cause product (Reconcile.CloseDue). The timer itself asks Queues, which applies the hold. 0 when
/// no head object is loaded.
ClassMethod Pending() As %Boolean
{
    If ..Immediate() || ..Waits("confirmed") Quit 1
    Quit (##class(OcuDocket.Ops.AfterInstall).HeadObjects().%Size() > 0) && ##class(OcuDocket.Flow.Reconcile).CloseDue()
}

/// Whether the timer queues a reconcile at the tick: at once when Immediate() is 1, and on the schedule of Next for each issue to
/// close (Reconcile.CloseDue) and for the confirmed records that are waiting to be listed, under the one key Confirmed. memory is
/// the schedule's memory (Next), by reference. It reads no clock and writes nothing.
ClassMethod Queues(ByRef memory, tick As %Integer) As %Boolean
{
    Set queue = ..Immediate()
    Set due = []
    If (##class(OcuDocket.Ops.AfterInstall).HeadObjects().%Size() > 0) Do ##class(OcuDocket.Flow.Reconcile).CloseDue(.due)
    If ..Waits("confirmed") Do due.%Push(..#Confirmed)
    If ..Next(.memory, due, tick) Set queue = 1
    Quit queue
}

/// The ticks to hold an issue's close after it has been tried the given number of times: 2 after the first, doubling, at most
/// HoldMost.
ClassMethod Hold(attempts As %Integer) As %Integer
{
    If attempts >= 8 Quit ..#HoldMost
    Quit $Select((2 ** attempts) > ..#HoldMost: ..#HoldMost, 1: 2 ** attempts)
}

/// The schedule of the closes the timer queues for, a pure function of its arguments. uids is the array of the issues that are
/// due at the tick (a %DynamicArray of uids), tick the timer's own tick number. memory (a local array, by reference) holds for
/// each issue it has seen the number of tries and the first tick it is tried again; an issue that is not in uids is taken out of
/// it. Answers 1 when an issue is tried at this tick: one that is seen for the first time, or whose hold has run out.
ClassMethod Next(ByRef memory, uids As %DynamicArray, tick As %Integer) As %Boolean
{
    Kill current
    Set iterator = uids.%GetIterator()
    While iterator.%GetNext(.index, .uid) {
        Set current(uid) = ""
    }
    Set uid = ""
    For {
        Set uid = $Order(memory(uid))
        If uid = "" Quit
        If '$Data(current(uid)) Kill memory(uid)
    }
    Set queue = 0, uid = ""
    For {
        Set uid = $Order(current(uid))
        If uid = "" Quit
        Set attempts = $Select($Data(memory(uid)): $ListGet(memory(uid), 1), 1: 0)
        If $Data(memory(uid)) && (tick < $ListGet(memory(uid), 2)) Continue
        Set attempts = attempts + 1
        Set memory(uid) = $ListBuild(attempts, tick + ..Hold(attempts))
        Set queue = 1
    }
    Quit queue
}

/// Starts a job's memory of the schedule empty: a restarted item tries at once.
Method OnInit() As %Status
{
    Kill ^||OcuDocketReconciler
    Quit $$$OK
}

/// On each tick: queues one Reconcile to the change item when Queues answers 1, and returns the status of the send. Otherwise
/// sends nothing and returns OK. The schedule's memory is kept in the job's private global between ticks.
Method OnProcessInput(pInput As %RegisteredObject, Output pOutput As %RegisteredObject, ByRef pHint As %String) As %Status
{
    Set pOutput = ""
    Set tick = $Increment(^||OcuDocketReconciler) - 1
    Kill memory
    Merge memory = ^||OcuDocketReconciler("hold")
    Set queue = ..Queues(.memory, tick)
    Kill ^||OcuDocketReconciler("hold")
    Merge ^||OcuDocketReconciler("hold") = memory
    If 'queue Quit $$$OK
    Quit ..SendRequestAsync($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"), ##class(OcuDocket.Flow.Reconcile).%New())
}

}
