Include Ensemble

/// The reconcile: the command a recompute queues after it wrote or withdrew a candidate, and the second command the installer
/// sends (InstallOrder 2). It has no press, and it is the only caller of the product's issue calls Raise, Analyze, Close, EndLeft
/// and Reraise, and the only code that writes an issue's status through the data API (OcuDocket.Product.Issues, AD-7). In this
/// order it
///
/// 1. closes, in parallel and before any other product call, the open issue of each record of a loaded issue KPI declaration's
///    kind that is withdrawn, or failed with the cause product, and whose issue the product holds and has not closed (Closing).
///    The product refuses to close an issue while its analysis is running, so such an issue is left for a later reconcile, which
///    the reconciler's timer queues once the issue is open with an analysis that has ended, or waits on its workflow task
///    (CloseDue). A close the product refuses for any other reason goes to the event log as a warning and is left for a later
///    reconcile too, so one issue never stops the rest of the run;
/// 2. builds every loaded cube declaration whose OverCandidates is 1 (Recompute.BuildCubes, the builder the recompute uses);
/// 3. for each loaded issue KPI declaration, has the product raise the issues of the KPI (Issues.Raise);
/// 4. for each waiting record of the declaration's kind that has no issueUid (WaitingCondition), finds the record's issue and,
///    when the issue has no analysis yet and is not spent, starts one (Issues.Analyze; a start the product refuses because it
///    started the analysis itself in between is no error), then records the issue's uid on the record;
/// 4b. for each open record of the kind whose issue the product itself closed as no longer valid (Issues.ClosedByProduct) with no
///    press holding the recovery back (Pressed: a pending press record that a call of the issue names, Analysis.NamedPress, and
///    that is less than PressHold seconds old), ends the analysis the close left waiting (Issues.EndLeft: the status
///    workflow is written back through the data API, then the issue is closed) and, while the tries made (TriesOf: the re-raise
///    warnings of the issue in the event log, and never fewer than its analyses less one) are fewer than Reraises, raises the same
///    issue again (Issues.Reraise: the status open is written through the data API, then the analysis is started and read back),
///    with one warning in the event log for each occurrence (Recover). The record keeps its issueUid and its listedAt, and nothing
///    is written to the head. After Reraises tries the close fails the record in step 6, as any other close of the issue of an
///    open record. While the issue's latest analysis still runs (Issues.Settled is 0) nothing is ended or raised and the record is
///    left for a later run, for ReadyWithin seconds from the analysis's creation at most. A call of the recovery that fails, reads
///    back wrong or raises, an analysis still running ReadyWithin seconds or more after its creation, and a call that the run's
///    budget did not leave time to start (each call starts only while the budget has seconds left, and the wait that reads back the
///    start of the new analysis ends when the budget does), is a warning, and the record fails in step 6 of the same run. A recovery stopped between its calls is
///    never resumed: no progress is stored, and the issue is closed by step 7 as any other failed record's. A record that Recover
///    left for the budget, for a press, for a running analysis or for a try it made is not failed in that run;
/// 5. for each waiting record of the kind that has an issueUid, sets listedAt to the clock's instant once the issue's analysis is
///    ready (Issues.AnalysisReady: it has ended, or, for a decision, it waits on its workflow task), except for an open record
///    whose issue is spent;
/// 6. fails each open record of the kind (IsFailing) that step 4b did not leave for this run, and each record whose recovery failed
///    in step 4b: its issue is held and spent (Issues.Spent: closed, failed workflow action, or an analysis that failed or was
///    terminated), except an issue the product closed as no longer valid that step 4b still raises again (Reraisable); or its
///    issue is held, it is waiting and its analysis is not ready ReadyWithin
///    seconds after the analysis was created (after the record was created, when the issue has no analysis); or it is a listed
///    record whose issue the reconcile raised again (Raised above 0), the new analysis is not ready ReadyWithin seconds after it was created
///    and no press younger than PressHold names the issue (Pressed); or it has no issue
///    the product holds and ReadyWithin seconds have passed since the record was created. All by the clock's instant (Clock.Now).
///    The record becomes failed with the cause product;
/// 7. closes the issues of the records step 6 failed, as step 1 does, whether or not a kind failed. A close the product refuses
///    goes to the event log as a warning, as in step 1, and the next reconcile's step 1 tries it again.
///
/// A record is waiting when its state is open or confirmed and it has no listedAt: the one definition is the Parameter WaitingSql,
/// which WaitingCondition (SQL) answers and Records writes into its statements, and IsWaiting (a row) is its rule for a row already
/// read. The reconciler's timer, steps 4 and 5 and the install's wait (AfterInstall.WaitListed) share it.
/// A record failed with the cause product keeps the issue the product holds until the product can close it: an issue whose
/// analysis has not ended stays open until it has (CloseDue). An analysis that never ends leaves the issue open, and nothing
/// queues a reconcile for it; the product itself closes an issue it no longer counts when a later reconcile raises (step 3).
///
/// The head is written only through OcuDocket.Flow.CandidateWriter. changed is 1 when an issueUid or a listedAt was written or a
/// record was failed, so the state version moves for each; closing an issue does not move it. A kind's error never stops another
/// kind or step 7: the read of a kind's records in step 1 (Closing) and a kind's steps 3 to 6, returned or thrown, are that kind's
/// error, and the other kinds' issues are still closed and the other kinds still reconciled; a kind whose step 1 failed is not
/// reconciled in this run. A step 2 error (the cube build) stops the run, because every kind's raise needs the cubes. A kind's error
/// goes to the event log as a warning that names the kind, and the run answers the first kind's error, as a general error that names
/// the kind (KindError); it is the error of the command. An exception outside a kind is answered as the run's status too (Run). The
/// writes before an error stay, and the state version moves for them (KeepsWrites). A record failed with the cause action is not
/// touched: its issue is not closed here.
///
/// A run has a time budget (Budget seconds, counted in whole seconds from the clock's instant at the start, so steps 1 and 2 count
/// toward it). Once it is spent (Spent), the run starts no further kind's steps 3 to 6 and no further Issues.Analyze, and answers
/// without error and without a warning: the records still waiting keep the reconciler's timer queuing the next reconcile, which
/// starts with the first kind this run left and then takes the kinds before it (Order), so a kind that alone takes the budget
/// starves no other. The one exception is a kind whose analyses the budget cut: it is the next run's first kind, and stays first
/// while each run cuts it again, so the kinds after it wait until its waiting records' analyses are started (by this reconcile or
/// by the product's own task, which starts the analysis of each new issue within a minute). A kind whose analyses the budget cut
/// fails none of its records that hold no issueUid in that run (FailRecords):
/// the product may hold their issues, whose analyses were not started. A kind whose recovery (step 4b) the budget cut is the next
/// run's first kind in the same way. The budget bounds only what a run starts: steps 1, 2 and 7 always run, a product call already
/// started runs to its end. A recovery of step 4b starts its first call (a status write) only after the per-record check of Spent,
/// and each of its further calls (the close, the status write that opens the issue, the start of the analysis) only while the
/// run's budget has seconds left (Left: Issues.EndLeft and Issues.Reraise start no call once those seconds have passed, and the
/// read-back of the start of the new analysis ends then; the close and the wait for the left analysis to end are not counted, and
/// are bounded by their own limits, OcuDocket.Product.Client.Timeout and Issues.EndedWithin). So a recovery ends within one call's timeout and one read-back after the budget
/// runs out, not counting the close and its wait, and a run within about Budget plus one product call
/// (OcuDocket.Product.Client.Timeout) plus that close and wait plus step 7's close.
///
/// A kind's warning, and the run's answer for that kind's error, happen when the kind fails for the first time, and then at most
/// once every WarnEvery seconds while it keeps failing (Warns); a run in which the kind's steps succeed forgets it (Forget). A
/// suppressed repeat answers OK. The rate applies only once the instance is ready (Ready), so an install's reconcile answers every
/// kind's error. A kind whose analyses the budget cut (cut, from ReconcileKind) is the next run's first kind, as is the first kind
/// the budget left unstarted. The memory is the change item job's private global ^||OcuDocketReconcile: the instants of the
/// kinds' last warnings under "warned", and the kind the next run starts with under "from". It is emptied when the change item
/// starts (OcuDocket.Flow.Changes.OnInit).
Class OcuDocket.Flow.Reconcile Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Parameter InstallOrder As INTEGER = 2;

/// The writes made before an error stay, so the state version moves for them (AD-14).
Parameter KeepsWrites As BOOLEAN = 1;

/// The SQL condition of a record that is waiting to be listed (WaitingCondition answers it; Records writes it into its statements).
/// A literal with no type, so that a statement may be written with it and stay constant text.
Parameter WaitingSql = "state IN ('open', 'confirmed') AND (listedAt IS NULL OR listedAt = '')";

/// The table of the product's issues that Records reads in its closing statements, a literal here because a statement is constant
/// only with the Parameters of its own class: it equals Issues.IssueTable, which a test pins.
Parameter IssueTable = "SC_Data.Issue";

/// The seconds a record may wait for its issue's analysis to end, counted from the analysis's creation, or from the record's own
/// creation when the product holds no issue for it or its issue has no analysis: a record still waiting by then fails (IsFailing).
/// The same bound applies to a listed record whose issue was raised again and whose new analysis is not ready, and to the latest
/// analysis of a product-closed issue that still runs (Recover): ReadyWithin seconds or more after its creation, the record fails.
Parameter ReadyWithin = 120;

/// The seconds a pending press record that a call of the issue names holds the recovery back (Pressed). It is longer than the press
/// deadline (OcuDocket.Flow.Press.Deadline) and than the screen's lock (65 seconds), so a press record this old belongs to a press
/// that has ended.
Parameter PressHold = 90;

/// The most times the reconcile raises the same issue again after the product closed it as no longer valid (Recover): the close
/// after that many tries fails the record with the cause product.
Parameter Reraises = 3;

/// The seconds a run may take before it starts no further kind and no further analysis (Spent). With one product call's timeout
/// (OcuDocket.Product.Client.Timeout), the decision call's 5 seconds (E-40) and OcuDocket.Flow.Action.OutsideWait, it keeps a
/// press queued behind a reconcile inside the press deadline (OcuDocket.Flow.Press.Deadline) without a cut of the Approve's wait
/// (Action.AwaitAction) while steps 1, 2 and 7 are quick; a step 7 close that also waits a whole call's timeout is outside the
/// budget. A recovery of step 4b that is already started starts no call once the budget is spent (Recover), so, apart from its
/// close and the wait for the left analysis to end (not counted: Left), it adds at most one call's timeout and one read-back to the
/// budget, as a step 4 analysis already started does. The close and that wait are outside this sum, so a press queued behind a
/// run with a recovery can reach its deadline and answer no-outcome (the press may still be applied later). ReconcileRulesTest
/// pins the sum; the measurement is addendum row E-146.
Parameter Budget = 5;

/// The seconds between two warnings that name the same kind while it keeps failing (Warns).
Parameter WarnEvery = 600;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Kill memory
    Merge memory = ^||OcuDocketReconcile("warned")
    Set from = $Get(^||OcuDocketReconcile("from")), next = from, cut = 0
    Try {
        Set started = ##class(OcuDocket.Core.Clock).Now()
        Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration")
        Set sc = ..CloseIssues(declarations, .closingFailed)
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
        If $$$ISOK(sc) {
            Set toClose = [], first = $$$OK, kinds = "", next = ""
            Set iterator = declarations.%GetIterator()
            While iterator.%GetNext(.index, .declaration) {
                Set kinds = kinds _ $ListBuild($Parameter(declaration, "KindId"))
            }
            Set order = ..Order(kinds, from)
            For position = 1:1:$ListLength(order) {
                Set index = $List(order, position), declaration = declarations.%Get(index), kind = $List(kinds, index + 1)
                If $Data(closingFailed(index)) {
                    Set kindSC = closingFailed(index)
                } Else {
                    If ..Spent(started, ##class(OcuDocket.Core.Clock).Now()) {
                        If next = "" Set next = kind
                        Continue
                    }
                    Set cut = 0
                    Try {
                        Set kindSC = ..ReconcileKind(declaration, .changed, toClose, started, .cut)
                    } Catch exception {
                        Set kindSC = exception.AsStatus()
                    }
                    If cut && (next = "") Set next = kind
                }
                If $$$ISOK(kindSC) {
                    Do ..Forget(kind, .memory)
                } ElseIf ..Warns(kind, ##class(OcuDocket.Core.Clock).Now(), .memory, ..Ready()) {
                    Set kindSC = ..KindError(declaration, kindSC)
                    If $$$ISOK(first) Set first = kindSC
                }
            }
            Set closed = ..CloseFailed(toClose)
            Set sc = $Select($$$ISERR(first): first, 1: closed)
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Kill ^||OcuDocketReconcile
    Merge ^||OcuDocketReconcile("warned") = memory
    If next '= "" Set ^||OcuDocketReconcile("from") = next
    Quit sc
}

/// Whether the budget of a run that started at the first instant is spent by the second (each in the form of Clock.Now()): Budget
/// whole seconds or more have passed. It reads no clock.
ClassMethod Spent(started As %String, now As %String) As %Boolean
{
    Quit ..Elapsed(started, now) >= ..#Budget
}

/// The places of the kinds in declarations (from 0), in the order a run takes them: from the kind from on, then the kinds before
/// it, so that a run starts with the first kind the budget of the run before it left; in the declarations' own order when from is
/// empty or not among the kinds. kinds is the list of the kinds' ids in the declarations' order. It reads nothing.
ClassMethod Order(kinds As %List, from As %String) As %List
{
    Set count = $ListLength(kinds), start = 0, order = ""
    If from '= "" Set start = $ListFind(kinds, from)
    If start = 0 Set start = 1
    For offset = 0:1:count - 1 {
        Set order = order _ $ListBuild((start - 1 + offset) # count)
    }
    Quit order
}

/// Whether the instance is ready (SavedCopy.IsReady). A test subclass overrides it.
ClassMethod Ready() As %Boolean
{
    Quit ##class(OcuDocket.Core.SavedCopy).IsReady()
}

/// Whether the kind's warning is written now, and so is its error the run's answer: the instance is not ready (ready 0: an
/// install's reconcile answers every kind's error), or the kind has no memory, or its last warning was WarnEvery seconds or more
/// before now (in the form of Clock.Now()). It records now as the kind's last warning when it answers 1. memory is the array of
/// the instants of the kinds' last warnings, by kind id. It reads no clock.
ClassMethod Warns(kind As %String, now As %String, ByRef memory, ready As %Boolean = 1) As %Boolean
{
    If ready && $Data(memory(kind)) && (..Elapsed(memory(kind), now) < ..#WarnEvery) Quit 0
    Set memory(kind) = now
    Quit 1
}

/// Forgets the kind's last warning: the kind's steps succeeded, so its next failure warns at once.
ClassMethod Forget(kind As %String, ByRef memory)
{
    Kill memory(kind)
}

/// The error of one kind's reconcile, as a general error that names the kind and holds the kind's error text. It goes to the event
/// log as a warning too. The text drops the colon after "OcuDocket coded error", so that the run's own error carries no code of
/// the product client (OcuDocket.Api.CodedError.CodeOf would turn a not-found of one kind into a refusal of the whole run).
ClassMethod KindError(declaration As %String, status As %Status) As %Status
{
    Set text = $Replace(..ErrorText(status), "OcuDocket coded error: ", "OcuDocket coded error ")
    Set message = "The reconcile of the kind " _ $Parameter(declaration, "KindId") _ " failed: " _ text
    $$$LOGWARNING(message)
    Quit $$$ERROR($$$GeneralError, message)
}

/// Step 1: the issues Closing finds, closed in one call. A kind whose records cannot be read is not the error of the run: its
/// status is in failed, by the kind's place in declarations, and the issues of the other kinds are closed. A close that fails is
/// no error either: it goes to the event log as a warning, and the issue is left for a later reconcile.
ClassMethod CloseIssues(declarations As %DynamicArray, Output failed) As %Status [ Private ]
{
    Set sc = ..Closing(declarations, 0, .toClose, .failed)
    If $$$ISERR(sc) Quit sc
    Quit ..CloseAll(toClose)
}

/// Closes the issues of the list in one call. A close that fails goes to the event log as a warning and is left for a later
/// reconcile, so it is no error: the answer is always OK.
ClassMethod CloseAll(toClose As %DynamicArray) As %Status [ Private ]
{
    Set closed = ##class(OcuDocket.Product.Issues).Close(toClose)
    If $$$ISERR(closed) $$$LOGWARNING("An issue was not closed; a later reconcile tries again: " _ $System.Status.GetErrorText(closed))
    Quit $$$OK
}

/// Whether a reconcile has an issue to close that the product closes now: an open issue, with no analysis or whose analysis has
/// ended, or an issue in the status workflow whose analysis waits on its workflow task (Issues.WaitsOnWorkflow), of a withdrawn
/// record or of a record failed with the cause product, of a loaded issue KPI declaration's kind. No other issue that is not open
/// is due: the product refuses its close, so the timer would queue it without end. The reconciler's timer reads it
/// (OcuDocket.Flow.Reconciler.Queues, on the hold of its schedule), so an issue left while its analysis ran is closed once the
/// analysis has ended. uids is the array of those issues' uids. It writes nothing and makes no product call; a kind whose read
/// fails counts as none.
ClassMethod CloseDue(Output uids As %DynamicArray) As %Boolean
{
    Set uids = []
    Try {
        Set sc = ..Closing(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration"), 1, .toClose, .failed)
        If $$$ISOK(sc) Set uids = toClose
    } Catch {
        Set uids = []
    }
    Quit uids.%Size() > 0
}

/// Whether a reconcile has a record to fail that no analysis time decides, or that only the age of a raised-again analysis
/// decides: an open, listed record of a loaded issue KPI declaration's kind whose issue the product holds and has spent, or does
/// not hold, or whose issue the reconcile raised again (Raised above 0, a re-raise warning in the event log), whose latest
/// analysis is not ready and that no press holds back (Pressed, as IsFailing; IsFailing fails it once ReadyWithin seconds have
/// passed). The reconciler's timer reads it (OcuDocket.Flow.Reconciler.Immediate), so a listed warning
/// whose issue the product ended is failed without another command, and a raised-again analysis that never becomes ready is met
/// by a reconcile every time the timer asks. It reads the clock's instant once (Clock.Now), for the age of a press, writes nothing
/// (a press read that fails is a warning, Analysis.NamedPress) and makes no product call; a read that fails counts as none. The
/// records are those of the condition open of Records.
ClassMethod FailDue() As %Boolean
{
    Set due = 0
    Try {
        Set now = ##class(OcuDocket.Core.Clock).Now()
        Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration")
        Set iterator = declarations.%GetIterator()
        While 'due && iterator.%GetNext(.index, .declaration) {
            Set sc = ..Records($Parameter($Parameter(declaration, "HeadObject"), "ObjectName"), $Parameter(declaration, "KindId"), "open", .records)
            Set recordIterator = records.%GetIterator()
            While $$$ISOK(sc) && 'due && recordIterator.%GetNext(.recordIndex, .record) {
                If ..IsWaiting(record.state, record.listed) Continue
                Set due = '##class(OcuDocket.Product.Issues).Held(record.issue) || ##class(OcuDocket.Product.Issues).Spent(record.issue)
                If 'due && '##class(OcuDocket.Product.Issues).AnalysisReady(record.issue) Set due = (..Raised(record.issue) > 0) && '..Pressed(record.issue, record.uid, now)
            }
        }
    } Catch {
        Set due = 0
    }
    Quit due
}

/// The SQL condition of a record that is waiting to be listed: its state is open or confirmed and it has no listedAt (NULL or
/// empty). IsWaiting is the same rule for a row already read.
ClassMethod WaitingCondition() As %String
{
    Quit ..#WaitingSql
}

/// Whether a record with the state and the listedAt is waiting to be listed: the rule of WaitingCondition, for a row already read.
ClassMethod IsWaiting(state As %String, listedAt As %String) As %Boolean
{
    Quit ((state = "open") || (state = "confirmed")) && ((listedAt = "") || (listedAt = $Char(0)))
}

/// The issues step 1 closes: the issue of each withdrawn record, and of each record failed with the cause product, of each
/// declaration's kind, that the product can close now (Closable). The issue is the record's issueUid, or when it is empty the
/// issue IssueOf finds. With open 1, only the issues whose status is open and the issues that wait on their workflow task. A kind
/// whose records cannot be read, or whose issue cannot be found or read, adds none of its issues; its error (returned or thrown) is
/// failed(n), n being the kind's place in declarations, and the other kinds are still collected. The answer is OK.
ClassMethod Closing(declarations As %DynamicArray, open As %Boolean, Output toClose As %DynamicArray, Output failed) As %Status [ Private ]
{
    Set toClose = []
    Kill failed
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .declaration) {
        Set own = [], sc = $$$OK
        Try {
            Set sc = ..ClosingKind(declaration, open, own)
        } Catch exception {
            Set sc = exception.AsStatus()
        }
        If $$$ISERR(sc) {
            Set failed(index) = sc
            Continue
        }
        Set ownIterator = own.%GetIterator()
        While ownIterator.%GetNext(.ownIndex, .issueUid) {
            Do toClose.%Push(issueUid)
        }
    }
    Quit $$$OK
}

/// The issues of one declaration's kind that Closing collects, added to own.
ClassMethod ClosingKind(declaration As %String, open As %Boolean, own As %DynamicArray) As %Status [ Private ]
{
    Set kpiName = $ClassMethod(declaration, "KpiNameOf")
    Set objectName = $Parameter($Parameter(declaration, "HeadObject"), "ObjectName")
    Set sc = ..ClosingRecords(declaration, .records)
    Set recordIterator = records.%GetIterator()
    While $$$ISOK(sc) && recordIterator.%GetNext(.recordIndex, .record) {
        Set issueUid = record.issue
        If issueUid = "" Set sc = ##class(OcuDocket.Product.Issues).IssueOf(kpiName, objectName, record.uid, .issueUid)
        If $$$ISERR(sc) || '..Closable(issueUid, .status) Continue
        If 'open || (status = ##class(OcuDocket.Product.Issues).#Open) || ##class(OcuDocket.Product.Issues).WaitsOnWorkflow(issueUid) Do own.%Push(issueUid)
    }
    Quit sc
}

/// The rows of the declaration's head object that step 1 looks at, in one query: the withdrawn records of the declaration's kind,
/// and those failed with the cause product, whose issue the product holds and has not closed (Records, the condition closing, with
/// the declaration's KPI name). A record whose issue is closed is not read, and the product is asked nothing about it.
ClassMethod ClosingRecords(declaration As %String, Output records As %DynamicArray) As %Status
{
    Set kpiName = $ClassMethod(declaration, "KpiNameOf")
    Set objectName = $Parameter($Parameter(declaration, "HeadObject"), "ObjectName")
    Quit ..Records(objectName, $Parameter(declaration, "KindId"), "closing", .records, kpiName)
}

/// Step 7: closes the issues in the list that are not closed yet. A close the product refuses goes to the event log as a warning
/// and is left for the next reconcile's step 1, so it is no error.
ClassMethod CloseFailed(issueUids As %DynamicArray) As %Status [ Private ]
{
    Set toClose = []
    Set iterator = issueUids.%GetIterator()
    While iterator.%GetNext(.index, .issueUid) {
        If ..Closable(issueUid) Do toClose.%Push(issueUid)
    }
    Quit ..CloseAll(toClose)
}

/// Whether the issue is to be closed now: the product holds it, it is not closed, and the product can close it (Issues.Settled).
/// An issue whose analysis is still running stays as it is and is closed by a later reconcile, when the analysis has ended.
/// status is the issue's status.
ClassMethod Closable(issueUid As %String, Output status As %String) As %Boolean [ Private ]
{
    Set status = ""
    If issueUid = "" Quit 0
    Set status = ##class(OcuDocket.Product.Issues).StatusOf(issueUid)
    If (status = "") || (status = ##class(OcuDocket.Product.Issues).#Closed) Quit 0
    Quit ##class(OcuDocket.Product.Issues).Settled(issueUid)
}

/// Steps 3 to 6 (with 4b) for one issue KPI declaration. changed is set to 1 when an issueUid or a listedAt was written or a record was
/// failed, and never back to 0. The issue of each record failed is added to failedIssues. started is the instant the run started
/// (StartAnalyses starts no analysis once the budget is spent, and FailRecords then fails no record that holds no issueUid). cut
/// is 1 when the budget left analyses of this kind unstarted (StartAnalyses) or records unrecovered (Recover): Run then makes the
/// kind the next run's first.
ClassMethod ReconcileKind(declaration As %String, ByRef changed As %Boolean, failedIssues As %DynamicArray, started As %String, Output cut As %Boolean) As %Status [ Private ]
{
    Set kpiName = $ClassMethod(declaration, "KpiNameOf")
    Set kind = $Parameter(declaration, "KindId")
    Set objectName = $Parameter($Parameter(declaration, "HeadObject"), "ObjectName")
    Set cut = 0
    Kill force, skip
    Set sc = ##class(OcuDocket.Product.Issues).Raise(kpiName)
    If $$$ISOK(sc) Set sc = ..StartAnalyses(kpiName, kind, objectName, .changed, started, .cut)
    If $$$ISOK(sc) Set sc = ..Recover(kind, objectName, started, .recoverCut, .force, .skip)
    If $$$ISOK(sc) && recoverCut Set cut = 1
    If $$$ISOK(sc) Set sc = ..ListRecords(kind, objectName, .changed)
    If $$$ISOK(sc) Set sc = ..FailRecords(kind, objectName, .changed, failedIssues, cut, .force, .skip)
    Quit sc
}

/// Step 4: each waiting record of the kind with no issueUid gets its analysis, when its issue has none and is not spent, and its
/// issueUid; changed is 1 for each issueUid recorded. Once the run's budget is spent (Spent, from started), no further analysis is
/// started: the records that would need one are left for the next reconcile, with no error, and cut is 1. A record whose issue
/// needs no analysis still gets its issueUid. The records are those of the condition unlisted of Records.
ClassMethod StartAnalyses(kpiName As %String, kind As %String, objectName As %String, ByRef changed As %Boolean, started As %String, Output cut As %Boolean) As %Status [ Private ]
{
    Set cut = 0
    Set sc = ..Records(objectName, kind, "unlisted", .records)
    Set iterator = records.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .record) {
        Set sc = ##class(OcuDocket.Product.Issues).IssueOf(kpiName, objectName, record.uid, .issueUid, .analyzed)
        If $$$ISERR(sc) || (issueUid = "") Continue
        If 'analyzed && '##class(OcuDocket.Product.Issues).Spent(issueUid) {
            If ..Spent(started, ##class(OcuDocket.Core.Clock).Now()) {
                Set cut = 1
                Continue
            }
            Set sc = ##class(OcuDocket.Product.Issues).Analyze(issueUid)
        }
        If $$$ISERR(sc) && 'analyzed && ..AnalyzedNow(kpiName, objectName, record.uid, issueUid) Set sc = $$$OK
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.CandidateWriter).RecordIssue(objectName, record.uid, issueUid)
        If $$$ISOK(sc) Set changed = 1
    }
    Quit sc
}

/// Whether the record's issue is still the issue with the uid and has an analysis now. The product's own minute task starts the
/// analysis of each new issue too, and refuses a start for an issue it has started already: a refused start of an issue that had
/// no analysis when it was read and has one now is no error.
ClassMethod AnalyzedNow(kpiName As %String, objectName As %String, recordUid As %String, issueUid As %String) As %Boolean [ Private ]
{
    Set sc = ##class(OcuDocket.Product.Issues).IssueOf(kpiName, objectName, recordUid, .found, .analyzed)
    Quit $$$ISOK(sc) && (found = issueUid) && analyzed
}

/// Step 4b: each open record of the kind whose issue the product closed itself as no longer valid (Issues.ClosedByProduct), with
/// no press that holds it back (Pressed: a pending press record named by the issue's calls, Analysis.NamedPress, pressed less than
/// PressHold seconds ago), gets its issue raised again. The analysis the close
/// left waiting is ended first (Issues.EndLeft); then, when the tries made (TriesOf) are fewer than Reraises, the same issue is
/// raised (Issues.Reraise) and its record is left for this run (skip). At the bound nothing is raised: step 6 fails the record.
/// While the issue's latest analysis still runs (Issues.Settled is 0), the close cannot end it and a raise would start a second
/// analysis beside it, so the record is left for this run (skip) until ReadyWithin seconds have passed since that analysis was
/// created (Issues.AnalysisStarted, Overdue), and then fails in this run (force). A record whose issue no press holds back is the
/// only one touched; a settled, withdrawn, failed or confirmed record is never read here. One warning is written for each
/// occurrence (none for a record left for a press, the budget or a running analysis). A call that fails, reads back wrong or raises
/// is a warning with its error, and the record is failed in step 6 of this run whatever IsFailing says (force). Once the run's
/// budget is spent (Spent, from started) before the first call, no further record is recovered or failed (skip), and cut is 1, so
/// that the kind is the next run's first and the reconciler's timer queues it. The first call (a status write) starts after that
/// check alone; the close, the status write that opens the issue and the start of the analysis each start only while the budget has
/// seconds left (Left, passed to Issues.EndLeft and Issues.Reraise; the seconds that the close and the wait for the analysis to
/// end took are not counted: the product answers the close of a waiting analysis after about 5 seconds (E-46), and both have their
/// own limits, OcuDocket.Product.Client.Timeout and Issues.EndedWithin): a recovery whose budget runs out between its calls stops, with
/// a warning that names the call not started, and fails the record in this run (force), and nothing resumes it (no progress is
/// stored). A record held back by a press is left for this run (skip) and recovered once the press record has its outcome or is
/// PressHold seconds old. It writes nothing to the head, so the state version does not move.
ClassMethod Recover(kind As %String, objectName As %String, started As %String, Output cut As %Boolean, ByRef force, ByRef skip) As %Status [ Private ]
{
    Set cut = 0
    Set sc = ..Records(objectName, kind, "open", .records)
    Set iterator = records.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .record) {
        Set issue = record.issue, uid = record.uid
        If (issue = "") || '##class(OcuDocket.Product.Issues).ClosedByProduct(issue) Continue
        Set now = ##class(OcuDocket.Core.Clock).Now()
        If ..Pressed(issue, uid, now) {
            Set skip(uid) = 1
            Continue
        }
        If ..Spent(started, now) {
            Set cut = 1, skip(uid) = 1
            Continue
        }
        Set tries = 0, ended = 0, held = 0
        Try {
            If '##class(OcuDocket.Product.Issues).Settled(issue) {
                Set held = '..Overdue(##class(OcuDocket.Product.Issues).AnalysisStarted(issue), now)
                Set done = $$$ERROR($$$GeneralError, "The latest analysis of the issue " _ issue _ " still runs " _ ..#ReadyWithin _ " seconds or more after it was created")
            } Else {
                Set tries = ..TriesOf(issue)
                Set done = ##class(OcuDocket.Product.Issues).EndLeft(issue, .ended, ..Left(started), .waited)
                If $$$ISOK(done) && (tries < ..#Reraises) Set done = ##class(OcuDocket.Product.Issues).Reraise(issue, ..Left(started) + waited)
            }
        } Catch exception {
            Set done = exception.AsStatus(), held = 0
        }
        If held {
            Set skip(uid) = 1
        } ElseIf $$$ISERR(done) {
            Set force(uid) = 1
            $$$LOGWARNING("The product closed the issue " _ issue _ " of the open record " _ uid _ " as no longer valid, with no press, and the reconcile could not raise it again: " _ ..Plain(done) _ ". The record fails with the cause product. Analyses left waiting and ended: " _ ended _ ".")
        } ElseIf tries < ..#Reraises {
            Set skip(uid) = 1
            Do ..WarnRaised(issue, uid, tries + 1, ended)
        } Else {
            $$$LOGWARNING("The product closed the issue " _ issue _ " of the open record " _ uid _ " as no longer valid, with no press, after " _ ..#Reraises _ " tries. The record fails with the cause product. Analyses left waiting and ended: " _ ended _ ".")
        }
    }
    Quit sc
}

/// Whether a press holds the recovery of the record's issue back at the instant now (in the form of Clock.Now()): a pending Approve
/// press record of the record that a call of the issue names (Analysis.NamedPress), and the latest of them was pressed less than
/// PressHold seconds before now. When none of the records counted holds an instant (latest is empty), the press counts as held, as
/// its age cannot be judged. It reads no clock.
ClassMethod Pressed(issueUid As %String, recordUid As %String, now As %String) As %Boolean
{
    If ##class(OcuDocket.Product.Analysis).NamedPress(issueUid, recordUid, .id, .latest) < 1 Quit 0
    Quit (latest = "") || (..Elapsed(latest, now) < ..#PressHold)
}

/// The seconds of the run's budget that are left now, for a run that started at the instant started (in the form of Clock.Now()):
/// Budget less the whole seconds that have passed. Negative when the budget is spent. The product calls of the recovery take it as
/// their limit (Issues.EndLeft, Issues.Reraise).
ClassMethod Left(started As %String) As %Integer [ Private ]
{
    Quit ..#Budget - ..Elapsed(started, ##class(OcuDocket.Core.Clock).Now())
}

/// Writes the warning of a re-raise of the issue of the open record: the try (counted from 1) of Reraises and the number of
/// analyses EndLeft ended. Recover writes one for each try it made, and TriesOf counts them (Raised), so the words up to the try
/// number are those Raised looks for.
ClassMethod WarnRaised(issueUid As %String, recordUid As %String, try As %Integer, ended As %Integer)
{
    $$$LOGWARNING("The product closed the issue " _ issueUid _ " of the open record " _ recordUid _ " as no longer valid, with no press. The reconcile raised it again (try " _ try _ " of " _ ..#Reraises _ "). Analyses left waiting and ended: " _ ended _ ".")
}

/// The number of re-raise warnings of the issue in the event log (WarnRaised's words, a warning whose text starts with the issue's
/// uid). A log that cannot be read raises its error.
ClassMethod Raised(issueUid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE Type = ? AND Text %STARTSWITH ? AND Text LIKE ?", 3, "The product closed the issue " _ issueUid _ " of the open record ", "%as no longer valid, with no press. The reconcile raised it again (try %")
    If result.%SQLCODE < 0 $$$ThrowStatus($$$ERROR($$$GeneralError, "The event log cannot be read: SQLCODE " _ result.%SQLCODE))
    If 'result.%Next() {
        If result.%SQLCODE < 0 $$$ThrowStatus($$$ERROR($$$GeneralError, "The event log cannot be read: SQLCODE " _ result.%SQLCODE))
        Quit 0
    }
    Quit +result.%Get("n")
}

/// The text of the status without the translated prefix of its first error (ERROR #5001: and the like).
ClassMethod ErrorText(status As %Status) As %String [ Private ]
{
    Set text = $System.Status.GetErrorText(status)
    Set tag = " #" _ $Piece($System.Status.GetErrorCodes(status), ",") _ ": "
    If $Piece(text, tag) '[ " " Set text = $Piece(text, tag, 2, *)
    Quit text
}

/// ErrorText with no full stop at its end, for a warning that puts its own after it.
ClassMethod Plain(status As %Status) As %String [ Private ]
{
    Set text = ..ErrorText(status)
    If $Extract(text, *) = "." Set text = $Extract(text, 1, *-1)
    Quit text
}

/// Step 5: each waiting record of the kind with an issueUid is listed once its issue's analysis is ready (Issues.AnalysisReady).
/// An open record whose issue is spent is not listed: step 6 fails it. The records are those of the condition listed of Records.
ClassMethod ListRecords(kind As %String, objectName As %String, ByRef changed As %Boolean) As %Status [ Private ]
{
    Set sc = ..Records(objectName, kind, "listed", .records)
    Set iterator = records.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .record) {
        If '##class(OcuDocket.Product.Issues).AnalysisReady(record.issue) Continue
        If (record.state = "open") && ##class(OcuDocket.Product.Issues).Spent(record.issue) Continue
        Set sc = ##class(OcuDocket.Flow.CandidateWriter).RecordListed(objectName, record.uid, ##class(OcuDocket.Core.Clock).Now(), .written)
        If $$$ISOK(sc) && written Set changed = 1
    }
    Quit sc
}

/// Step 6: each open record of the kind that IsFailing is failed, with the cause product, through the writer. The issue of each
/// record failed is added to failedIssues, and changed is 1. With cut 1 (the run's budget left analyses of the kind unstarted,
/// StartAnalyses), a record that holds no issueUid is not failed in this run: the product may hold its issue, unanalyzed. force
/// and skip are the arrays of record uids that Recover filled: a record in force is failed whatever IsFailing says, and a record in
/// skip is not failed in this run. The records are those of the condition open of Records.
ClassMethod FailRecords(kind As %String, objectName As %String, ByRef changed As %Boolean, failedIssues As %DynamicArray, cut As %Boolean = 0, ByRef force, ByRef skip) As %Status
{
    Set sc = ..Records(objectName, kind, "open", .records)
    Set now = ##class(OcuDocket.Core.Clock).Now()
    Set iterator = records.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .record) {
        If cut && (record.issue = "") Continue
        If $Data(skip(record.uid)) Continue
        If '$Data(force(record.uid)) && '..IsFailing(record, now) Continue
        Set sc = ##class(OcuDocket.Flow.CandidateWriter).RecordFailed(objectName, record.uid, "product", .written)
        If $$$ISOK(sc) && written {
            Set changed = 1
            Do failedIssues.%Push(record.issue)
        }
    }
    Quit sc
}

/// Whether the open record fails at the instant now (in the form of Clock.Now()). The record is a row of Records. It reads no
/// clock. When the product holds the record's issue, the record fails when the issue is spent (except an issue that the product closed
/// as no longer valid and that Reraisable says is raised again; FailRecords also fails a record whose recovery failed and keeps one
/// that Recover left for this run), and otherwise when its analysis is not ready (Issues.AnalysisReady) and ReadyWithin seconds have
/// passed since the analysis was created (since the record was created when the issue has no analysis), for a record that is
/// waiting, and for a listed record whose issue the reconcile raised again (Raised above 0) when no press holds the recovery back
/// (Pressed). A listed record whose issue the reconcile did not raise again is never failed by an analysis's age, whatever
/// analyses the issue holds. When the record has no issue, or the
/// product no longer holds it, the record fails when ReadyWithin seconds have passed since it was created, listed or not.
ClassMethod IsFailing(record As %DynamicObject, now As %String) As %Boolean
{
    If (record.issue '= "") && ##class(OcuDocket.Product.Issues).Held(record.issue) {
        If ##class(OcuDocket.Product.Issues).Spent(record.issue) Quit '..Reraisable(record.issue)
        If ##class(OcuDocket.Product.Issues).AnalysisReady(record.issue) Quit 0
        If '..IsWaiting(record.state, record.listed) && ((..Raised(record.issue) = 0) || ..Pressed(record.issue, record.uid, now)) Quit 0
        Set from = ##class(OcuDocket.Product.Issues).AnalysisStarted(record.issue)
        If from = "" Set from = record.created
    } Else {
        Set from = record.created
    }
    If from = "" Quit 0
    Quit ..Overdue(from, now)
}

/// Whether the issue is one that Recover raises again: the product closed it as no longer valid (Issues.ClosedByProduct) and the
/// tries made (TriesOf) are fewer than Reraises. Such an open record does not fail for its closed issue.
ClassMethod Reraisable(issueUid As %String) As %Boolean
{
    Quit ##class(OcuDocket.Product.Issues).ClosedByProduct(issueUid) && (..TriesOf(issueUid) < ..#Reraises)
}

/// The tries made to raise the issue again (TriesMade): from its analyses (Issues.Analyses) and from the re-raise warnings that
/// name it in the event log (Raised). A table or a log that cannot be read raises its error.
ClassMethod TriesOf(issueUid As %String) As %Integer
{
    Quit ..TriesMade(##class(OcuDocket.Product.Issues).Analyses(issueUid), ..Raised(issueUid))
}

/// The tries made to raise an issue again: the re-raises written to the event log (raised), and never fewer than the issue's
/// analyses less one (0 for an issue with none or one). Each try starts one analysis, so the analyses alone count the tries of an
/// issue the product closed with its first analysis; the warnings also count the try that started the first analysis of an issue
/// the product closed before it had any, so that such an issue is raised Reraises times too and its tries read 1, 2 and 3. It
/// reads nothing.
ClassMethod TriesMade(analyses As %Integer, raised As %Integer = 0) As %Integer
{
    Set fromAnalyses = $Select(analyses < 1: 0, 1: analyses - 1)
    Quit $Select(raised > fromAnalyses: raised, 1: fromAnalyses)
}

/// Whether an analysis created at the first instant has taken ReadyWithin seconds or more by the second. It reads no clock.
ClassMethod Overdue(from As %String, to As %String) As %Boolean
{
    Quit ..Elapsed(from, to) >= ..#ReadyWithin
}

/// The whole seconds from one instant to another, each in the form of Clock.Now(), YYYY-MM-DDTHH:MM:SSZ. Negative when to is
/// before from. It reads no clock.
ClassMethod Elapsed(from As %String, to As %String) As %Integer
{
    Set fromH = $ZDateTimeH($Translate($Extract(from, 1, 19), "T", " "), 3)
    Set toH = $ZDateTimeH($Translate($Extract(to, 1, 19), "T", " "), 3)
    Quit (($Piece(toH, ",", 1) - $Piece(fromH, ",", 1)) * 86400) + ($Piece(toH, ",", 2) - $Piece(fromH, ",", 2))
}

/// The rows of the head object's table (alias h) of the kind that meet the condition which names, as an array of {uid, issue,
/// state, listed, created} in uid order. created is the record's recordCreatedTime (product UTC) as an instant in the form of
/// Clock.Now(). which is one of open (state is open), unlisted (WaitingCondition and no issueUid), listed (WaitingCondition and an
/// issueUid) and closing (withdrawn, or failed with the cause product, and the record's issue is one the product holds and has not
/// closed: the record's issueUid, or when it is empty the issue of the KPI kpiName for the object and the record's uid). Each
/// condition of each head object is one constant statement; any other object or condition is an error naming the object, and
/// nothing is read.
ClassMethod Records(objectName As %String, kind As %String, which As %String, Output records As %DynamicArray, kpiName As %String = "") As %Status [ Private ]
{
    Set records = []
    Set result = ""
    Set closed = ##class(OcuDocket.Product.Issues).#Closed
    If objectName = "OcuCandidate" {
        If which = "open" {
            Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT h.uid, h.issueUid, h.state, h.listedAt, h.recordCreatedTime FROM SC_Data.OcuCandidate AS h WHERE h.kind = ? AND state = 'open' ORDER BY h.uid", kind)
        } ElseIf which = "unlisted" {
            Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT h.uid, h.issueUid, h.state, h.listedAt, h.recordCreatedTime FROM SC_Data.OcuCandidate AS h WHERE h.kind = ? AND " _ ..#WaitingSql _ " AND (issueUid IS NULL OR issueUid = '') ORDER BY h.uid", kind)
        } ElseIf which = "listed" {
            Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT h.uid, h.issueUid, h.state, h.listedAt, h.recordCreatedTime FROM SC_Data.OcuCandidate AS h WHERE h.kind = ? AND " _ ..#WaitingSql _ " AND issueUid IS NOT NULL AND issueUid <> '' ORDER BY h.uid", kind)
        } ElseIf which = "closing" {
            Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT h.uid, h.issueUid, h.state, h.listedAt, h.recordCreatedTime FROM SC_Data.OcuCandidate AS h WHERE h.kind = ? AND (state = 'withdrawn' OR (state = 'failed' AND cause = 'product')) AND ((h.issueUid IS NOT NULL AND h.issueUid <> '' AND EXISTS (SELECT 1 FROM " _ ..#IssueTable _ " WHERE uid = h.issueUid AND (status IS NOT NULL AND status <> ?))) OR (NOT (h.issueUid IS NOT NULL AND h.issueUid <> '') AND EXISTS (SELECT 1 FROM " _ ..#IssueTable _ " WHERE triggerObjectId = ? AND impactedObjectType = ? AND impactedObjectId = h.uid AND (status IS NOT NULL AND status <> ?)))) ORDER BY h.uid", kind, closed, kpiName, objectName, closed)
        }
    } ElseIf objectName = "OcuHumidPeriod" {
        If which = "open" {
            Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT h.uid, h.issueUid, h.state, h.listedAt, h.recordCreatedTime FROM SC_Data.OcuHumidPeriod AS h WHERE h.kind = ? AND state = 'open' ORDER BY h.uid", kind)
        } ElseIf which = "unlisted" {
            Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT h.uid, h.issueUid, h.state, h.listedAt, h.recordCreatedTime FROM SC_Data.OcuHumidPeriod AS h WHERE h.kind = ? AND " _ ..#WaitingSql _ " AND (issueUid IS NULL OR issueUid = '') ORDER BY h.uid", kind)
        } ElseIf which = "listed" {
            Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT h.uid, h.issueUid, h.state, h.listedAt, h.recordCreatedTime FROM SC_Data.OcuHumidPeriod AS h WHERE h.kind = ? AND " _ ..#WaitingSql _ " AND issueUid IS NOT NULL AND issueUid <> '' ORDER BY h.uid", kind)
        } ElseIf which = "closing" {
            Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT h.uid, h.issueUid, h.state, h.listedAt, h.recordCreatedTime FROM SC_Data.OcuHumidPeriod AS h WHERE h.kind = ? AND (state = 'withdrawn' OR (state = 'failed' AND cause = 'product')) AND ((h.issueUid IS NOT NULL AND h.issueUid <> '' AND EXISTS (SELECT 1 FROM " _ ..#IssueTable _ " WHERE uid = h.issueUid AND (status IS NOT NULL AND status <> ?))) OR (NOT (h.issueUid IS NOT NULL AND h.issueUid <> '') AND EXISTS (SELECT 1 FROM " _ ..#IssueTable _ " WHERE triggerObjectId = ? AND impactedObjectType = ? AND impactedObjectId = h.uid AND (status IS NOT NULL AND status <> ?)))) ORDER BY h.uid", kind, closed, kpiName, objectName, closed)
        }
    }
    If result = "" Quit $$$ERROR($$$GeneralError, "The rows of " _ objectName _ " cannot be read: no statement for " _ which _ ".")
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The rows of " _ objectName _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set created = result.%GetData(5)
        Do records.%Push({"uid":(result.%GetData(1)), "issue":(result.%GetData(2)), "state":(result.%GetData(3)), "listed":(result.%GetData(4)), "created":($Select(created = "": "", 1: $Translate($Extract(created, 1, 19), " ", "T") _ "Z"))})
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The rows of " _ objectName _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

}
