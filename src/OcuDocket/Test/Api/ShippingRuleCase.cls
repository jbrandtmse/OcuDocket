/// The base of the tier 2 tests of the shipping rule decision (kind shipping-rule, step 2a), not a test: it prepares a stack for the
/// real plug-in over the supplied dataset the stack installed, as of the as-of date ListsCase sets (Friday, December 11, 2026). It
/// sets what the tests assert on and puts it back when the class ends: the minimum days (Minimum, 21), the steps that are on
/// (Steps, 0, 1 and 2a), the plug-in features, the demo setting and the as-of date; it needs the dataset to be the supplied one
/// (Dataset) and says so when it is not. Raise writes and lists the record of the decision (one recompute), SetMinimum writes the
/// setting through the data API and reads it back, and Clean removes the records of the two real step 2a decisions (RealUids: one
/// recompute at step 2a raises both) and the issues of their KPIs. A class that does not assert on the stop buying decision sets
/// QuietStopBuying to 1, so that each test keeps it quiet: one recompute at step 2a then raises the shipping rule decision only, and
/// no analysis of the stop buying issue is left running when Clean removes its record. The product's status check errors that
/// a wait kept (Keep) are logged after each test (LogKept), once its clean-up has run. The KPI the
/// product holds before the class runs is kept. After each test, OnAfterOneTest releases the product's minute task when a test
/// left it held (MinuteTask) and ends the analysis of every issue of the candidate kinds (EndRunning) before the clean-up.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, changes the minimum days and writes the record of the
/// decision.
Class OcuDocket.Test.Api.ShippingRuleCase Extends OcuDocket.Test.Api.ListsCase
{

Parameter Kind = "shipping-rule";

Parameter KindUid = "shipping-rule__all";

/// The most characters an agree label may have (Epic 10 retro A-4, measured).
Parameter MostAgree = 34;

/// The minimum days the class asserts on, as the setting holds it (text).
Parameter Minimum = 21;

/// A minimum days that is already relaxed.
Parameter Relaxed = 14;

/// The steps that are on while a test runs.
Parameter Steps = "0 1 2a";

/// Whether each test keeps the real stop buying decision quiet (a withdrawn record of it, written before the test, so that a
/// recompute raises no issue for it). A class that asserts on the decision as raised (StopBuyingListTest) leaves it 0.
Parameter QuietStopBuying As BOOLEAN = 0;

/// The dataset the class's assertions are written for.
Parameter Dataset = "supplied";

/// Notes whether the product holds the kind's issue KPI, then ListsCase's own preparation, then the steps and the minimum days the
/// class asserts on. What was there is kept for Restore: the minimum days the setting held (whatever the write answers) and the
/// steps the fixtures switched on (IssueKpiFixture.UnloadHeads puts the install's own record back).
Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketShippingSteps, ^||OcuDocketShippingMinimum, ^||OcuDocketShippingKpi
    If ##class(OcuDocket.Core.Config).InstallEnded() '= "" {
        Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.ShippingRuleKpi).KpiNameOf())
        If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||OcuDocketShippingKpi = 1
    }
    Set sc = ##super()
    If $$$ISERR(sc) || ('..Ready) Quit sc
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketShippingSteps = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = ..#Steps
    Set sc = ..SetMinimum(..#Minimum, .was)
    If was '= "" Set ^||OcuDocketShippingMinimum = was
    If $$$ISERR(sc) {
        Do ..Restore()
        Set ..Ready = 0
    }
    Quit sc
}

/// The steps and the minimum days the class asserts on, before each test (a test may change them and put them back), and the quiet
/// record of the stop buying decision when QuietStopBuying is 1 (Clean removes it after the test).
Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready {
        Set ^OcuDocket.Config("steps") = ..#Steps
        Set sc = ..SetMinimum(..#Minimum)
        If $$$ISERR(sc) Quit sc
        If ..#QuietStopBuying {
            Set sc = ##class(OcuDocket.Test.Product.CandidateKpiFixture).QuietKinds()
            If $$$ISERR(sc) Quit sc
        }
    }
    Quit ##super(testname)
}

/// After every test and before ListsCase's clean-up: releases the product's minute task when a test left it held, then ends the
/// analysis of every issue that the product holds of the candidate kinds (EndRunning), so that the clean-up deletes no such issue
/// under a running analysis, which would leave that analysis waiting for good. The issues of the test kinds are not in it. The
/// status is the first error.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ..Ready {
        Try {
            If ##class(OcuDocket.Test.Product.MinuteTask).Held() Set sc = ##class(OcuDocket.Test.Product.MinuteTask).Release()
            Set ended = ..EndRunning(testname)
            If $$$ISOK(sc) Set sc = ended
        } Catch exception {
            Set sc = exception.AsStatus()
        }
    }
    Set rest = ##super(testname)
    Do ..LogKept(testname)
    Quit $Select($$$ISERR(sc): sc, 1: rest)
}

/// Ends the analysis of every issue that the product holds (Issues.Held: the issue is there, whatever its status) of the KPIs of the
/// candidate kinds (Declarations), with the teardown's own reopen (DecisionPlanCase.EndAnalysis: closing an issue whose analysis
/// waits ends the process, E-46; an issue that is still being analyzed is driven to that state by the product's status check first;
/// an issue whose analysis has ended costs one close). It logs the class, the test, the number of uncompleted analyses and the issue
/// when one was ended or could not be ended. The status is the first error: an end that reached its cap names the issue, and so
/// does an issue that the product closed under its waiting analysis while its record was undecided (UndecidedClose), whose analysis
/// is ended all the same.
Method EndRunning(testname As %String) As %Status
{
    Set sc = ..Declarations(.declarations)
    For place = 1:1:$ListLength(declarations) {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.Issue WHERE triggerObjectId = ?", $ClassMethod($List(declarations, place), "KpiNameOf"))
        If result.%SQLCODE < 0 {
            If $$$ISOK(sc) Set sc = $$$ERROR($$$GeneralError, "The issues of " _ $List(declarations, place) _ " cannot be read: SQLCODE " _ result.%SQLCODE _ ".")
            Continue
        }
        Set count = 0
        While result.%Next() {
            Set count = count + 1, uids(count) = result.%Get("uid")
        }
        For each = 1:1:count {
            Set issue = uids(each)
            If '##class(OcuDocket.Product.Issues).Held(issue) Continue
            Set one = ##class(OcuDocket.Test.Flow.DecisionPlanCase).EndAnalysis(issue, 1, .open, .reopened)
            If (open > 0) || reopened Do $$$LogMessage($ClassName() _ " " _ testname _ ": " _ $Select($$$ISOK(one): "ended ", 1: "could not end ") _ open _ " uncompleted analysis(es) of the issue " _ issue _ $Select(reopened: " (the product had closed it under its waiting analysis)", 1: ""))
            If reopened && $$$ISOK(one) Set one = ..UndecidedClose(issue)
            If $$$ISERR(one) && $$$ISOK(sc) Set sc = one
        }
        Kill uids
    }
    Quit sc
}

/// For an issue that the product closed under its waiting analysis (EndAnalysis reopened it to end the analysis): an error naming
/// the issue and its record when the record is undecided (open, confirmed, or failed with a cause other than action), which is the
/// signature of the product's own close (DW-632); OK when the record is settled, withdrawn (the reconciler's close of a waiting
/// issue takes about 5 s, E-46), failed with the cause action, or not there.
ClassMethod UndecidedClose(issue As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, state, cause FROM SC_Data.OcuCandidate WHERE issueUid = ?", issue)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The record of the issue " _ issue _ " cannot be read: SQLCODE " _ result.%SQLCODE _ ".")
    If 'result.%Next() Quit $$$OK
    Set uid = result.%GetData(1), state = result.%GetData(2), cause = $Translate(result.%GetData(3), $Char(0))
    If (state = "settled") || (state = "withdrawn") || ((state = "failed") && (cause = "action")) Quit $$$OK
    Quit $$$ERROR($$$GeneralError, "The product closed the issue " _ issue _ " of the record " _ uid _ " under its waiting analysis, and no Approve had decided the record: its state is " _ state _ ", its cause " _ $Select(cause = "": "none", 1: cause) _ ". The teardown ended the analysis.")
}

/// Writes the setting minimum-days through the data API, when it is not the value, and reads it back; was is the value it held. The
/// shippable-stock cube works its shipping status from the minimum days at build time and a write through the data API builds no
/// cube, so a write that changed the days builds that cube again at once (BuildShippable), and the cube always stands at the days the
/// setting holds: the figure that the next recompute of any class reads first is the one it computes. CandidateKpiFixture's hold and
/// release of the minimum days write through here too.
ClassMethod SetMinimum(value As %String, Output was As %String) As %Status
{
    Set was = ""
    Set sc = ##class(OcuDocket.Core.Context).ReadSettings(.settings)
    If $$$ISERR(sc) Quit sc
    Set was = settings.%Get("minimum-days")
    If was = value Quit $$$OK
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(##class(OcuDocket.Ops.OcuSettingObject).#ObjectName)
    Set changes = {}
    Do changes.%Set("settingValue", value, "string")
    Set sc = ##class(OcuDocket.Product.DataApi).Update(path, "minimum-days", changes)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Core.Context).ReadSettings(.after)
    If $$$ISOK(sc) && (after.%Get("minimum-days") '= value) Set sc = $$$ERROR($$$GeneralError, "The setting minimum-days reads " _ after.%Get("minimum-days") _ " after it was set to " _ value _ ".")
    If $$$ISOK(sc) Set sc = ..BuildShippable()
    Quit sc
}

/// Builds the shippable-stock cube again, on the as-of date and the minimum days the instance holds now.
ClassMethod BuildShippable() As %Status
{
    Quit ##class(OcuDocket.BI.BuildCubes).Build(##class(OcuDocket.Ops.ShippableStockKpi).#CubeName)
}

/// The assertions are written for the supplied dataset.
Method Guard() As %Boolean
{
    Quit ##super() && $$$AssertEquals(##class(OcuDocket.Core.Config).Dataset(), ..#Dataset, "the dataset the install loaded is the one the assertions are written for")
}

/// Puts the minimum days and the steps back as OnBeforeAllTests found them, removes the kind's issue KPI only when the product did
/// not hold it before the class ran, then ListsCase's own restore. The shippable-stock cube stands at the minimum days put back
/// (SetMinimum builds it on every change), on the as-of date the class and the install share.
ClassMethod Restore()
{
    If $Data(^||OcuDocketShippingMinimum) {
        Do ..SetMinimum(^||OcuDocketShippingMinimum)
        Kill ^||OcuDocketShippingMinimum
    }
    If $Data(^||OcuDocketShippingSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketShippingSteps
        Kill ^||OcuDocketShippingSteps
    }
    If $Get(^||OcuDocketShippingKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.ShippingRuleKpi).KpiNameOf())
    Kill ^||OcuDocketShippingKpi
    Do ##super()
}

/// The recomputes of a class write the records of every kind of step 2a, which a reconcile lists as issues that the product
/// analyzes: takes them away (ClearRaised) before ListsCase puts the class back, so that no later class finds an analysis still
/// running (the analysis item then cannot be restarted). The status is an error when a clearing gave up. ListsCase's clean that
/// follows (Clean, this class's and the subclass's) deletes the issues of the KPIs it names whatever ClearRaised answered, so the
/// issues that a give-up left in place are not kept past the class for those KPIs.
Method OnAfterAllTests() As %Status
{
    Set sc = $$$OK
    If ..Ready Set sc = ..ClearRaised()
    Quit $$$ADDSC(sc, ##super())
}

/// The most checks ClearKpi makes, 3 seconds apart, and so the bound of each wait of the cleanups that share it (ClearDecision and
/// ClearKind wait once, ClearRaised once per kind, and with them the class clean-up of every subclass). Each check also settles the
/// reconciles (at most 20 s) and runs the product's status check, so a wait lasts at least 120 s. An analysis that has neither ended
/// nor reached its workflow task by the last check fails the cleanup (GiveUp). The ending of an analysis that the product closed
/// under it (EndClosedUnder) comes after the last check, and each of its two waits (settled, then ended) has its own cap
/// (DecisionPlanCase.Checks).
Parameter ClearPolls = 40;

/// For a class that ends with the minimum days at 21 after a press, or a test that needs no decision of the kind (a recompute at 21
/// with step 2a on writes the kind's record, which a reconcile lists as an issue that the product analyzes): takes away the record
/// and its issue (ClearKpi of the shipping rule KPI), with the analysis and the workflow task that wait on it, so that no later class
/// finds a process still waiting (the analysis item then cannot be restarted). The status is ClearKpi's. The record is deleted
/// whatever ClearKpi answered; when ClearKpi gave up, the issue is left in place.
ClassMethod ClearDecision(mark As %Integer = 0, polls As %Integer = {..#ClearPolls}) As %Status
{
    Set sc = ..ClearKpi(##class(OcuDocket.Ops.ShippingRuleKpi).KpiNameOf(), mark, polls)
    Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(..#Object), ..#KindUid)
    Quit sc
}

/// Takes away the issues of the KPI that a recompute with step 2a on raised, with their analyses and the workflow tasks that wait on
/// them (it deletes no record: the caller does, after it). ClearDecision, ClearKind and ClearRaised share it, so the wait is one.
/// The reconcile and the product's analysis run after the recompute, so it settles the reconciles after the message header mark
/// and waits until every analysis of the KPI has ended or has reached its workflow task (Analyzing, QuietState), at most polls
/// checks (ClearPolls by default). Each check that finds an analysis still running runs the product's own status check
/// (DecisionPlanCase.CheckStatus) before its pause, which moves an analysis to its task, so the wait does not depend on the minute
/// task (DW-508). An issue that the product closed under its waiting analysis counts as at its task: once the KPI is quiet, that
/// analysis is ended with the teardown's own reopen (DecisionPlanCase.EndAnalysis with reopen 1, EndClosedUnder) and then the issues
/// are cleared (IssueKpiFixture.ClearIssues). ClearKpi itself never deletes an issue under a running analysis: when the KPI is not
/// quiet after the last check, when the issues cannot be read, or when an analysis could not be ended, the status is an error and
/// the issues are left in place. A give-up (GiveUp) names each analysis that kept it waiting, with its decision, its state and
/// whether the state moved during the wait (still analyzing) or not (hangs), the state of the product's master task, and the errors
/// that the status check answered. Reconciles still unprocessed at the last settle are an error too.
ClassMethod ClearKpi(kpi As %String, mark As %Integer = 0, polls As %Integer = {..#ClearPolls}) As %Status
{
    Set sc = $$$OK, quiet = 0, lastCheck = 0, lastPoll = 0
    Kill book, checks
    For poll = 1:1:polls {
        Set settled = ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark)
        Set analyzing = ..Analyzing(kpi, .read, .states)
        If $$$ISERR(read) Quit
        If 'analyzing {
            Set quiet = 1
            Quit
        }
        Set lastCheck = ##class(OcuDocket.Core.Clock).Ticks(), lastPoll = poll
        Do ..Track(.states, poll, lastCheck, .book)
        Do ..TallyCheck(##class(OcuDocket.Test.Flow.DecisionPlanCase).CheckStatus(), .checks)
        Hang 3
    }
    If $$$ISERR($Get(settled, $$$OK)) Set sc = $$$ADDSC(sc, settled)
    If $$$ISERR($Get(read, $$$OK)) Set sc = $$$ADDSC(sc, read)
    If 'quiet && $$$ISOK($Get(read, $$$OK)) {
        Set clauses = ..GiveUpClauses(.book, lastPoll, lastCheck)
        Set sc = $$$ADDSC(sc, ..GiveUp(kpi, polls, clauses, ##class(OcuDocket.Test.Product.MinuteTask).State(), +$Get(checks("errors")), +$Get(checks), $Get(checks("first"))))
    }
    If quiet {
        Set ended = ..EndClosedUnder(kpi)
        Set sc = $$$ADDSC(sc, ended)
        If $$$ISOK(ended) Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(kpi)
    }
    Quit sc
}

/// Ends the analysis of each issue of the KPI that the product closed under its waiting analysis (DecisionPlanCase.ClosedUnderAnalysis),
/// one issue at a time (EndOneClosedUnder), so that the clearing that follows deletes no issue under a running analysis. The status
/// is every error of an end, or of the read of the issues, together.
ClassMethod EndClosedUnder(kpi As %String) As %Status
{
    Set sc = $$$OK, count = 0
    Try {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.Issue WHERE triggerObjectId = ?", kpi)
        If result.%SQLCODE < 0 {
            Set sc = $$$ERROR($$$GeneralError, "The issues of the KPI " _ kpi _ " cannot be read: SQLCODE " _ result.%SQLCODE _ ".")
        } Else {
            While result.%Next() {
                Set count = count + 1, uids(count) = result.%Get("uid")
            }
            For each = 1:1:count {
                If '##class(OcuDocket.Test.Flow.DecisionPlanCase).ClosedUnderAnalysis(uids(each)) Continue
                Set sc = $$$ADDSC(sc, ..EndOneClosedUnder(uids(each)))
            }
        }
    } Catch exception {
        Set sc = $$$ADDSC(sc, exception.AsStatus())
    }
    Quit sc
}

/// Ends the analysis of one issue that the product closed under its waiting analysis, with the teardown's own reopen
/// (DecisionPlanCase.EndAnalysis with reopen 1). The status is the end's.
ClassMethod EndOneClosedUnder(issue As %String) As %Status
{
    Quit ##class(OcuDocket.Test.Flow.DecisionPlanCase).EndAnalysis(issue, 1, .open, .reopened)
}

/// For a class whose recomputes ran with step 2a on: takes away what every candidate kind raises, with the analyses and workflow
/// tasks that wait on it, so that no later class finds an analysis still running or a state version that moves (a recompute writes
/// the records of every kind of step 2a, which a reconcile lists as issues that the product analyzes). The cubes over the candidate
/// records are built first (BuildCandidateCubes: a record an earlier clean deleted is counted no more), then each kind is cleared by
/// ClearKind (at most polls checks each), in class order. The kinds are the compiled issue KPI declarations of the candidate records
/// (subclasses of Ops.CandidateKpiDeclaration outside the test package), whatever steps are on, so that a kind a later story adds is
/// cleared too. The status is the builds' and the clearings' together: it names every KPI that was still being analyzed, and the
/// issues of such a KPI are left in place (ClearKpi); a subclass's class clean-up then deletes those of the KPIs its Clean names
/// (OnAfterAllTests).
ClassMethod ClearRaised(mark As %Integer = 0, polls As %Integer = {..#ClearPolls}) As %Status
{
    Set sc = ..BuildCandidateCubes()
    Set run = ..Declarations(.declarations)
    If $$$ISERR(run) Quit $$$ADDSC(sc, run)
    For place = 1:1:$ListLength(declarations) {
        Set sc = $$$ADDSC(sc, ..ClearKind($List(declarations, place), mark, polls))
    }
    Quit sc
}

/// The compiled issue KPI declarations of the candidate records, as a list of class names in class order: the subclasses of
/// Ops.CandidateKpiDeclaration outside the test package that name a kind (KindId), whatever steps are on, so that a kind a later
/// story adds is in the list too. ClearRaised clears them and OnAfterOneTest ends the analyses of their issues. The status is an
/// error when the subclasses cannot be listed.
ClassMethod Declarations(Output declarations As %List) As %Status
{
    Set declarations = ""
    Set kinds = ##class(%ResultSet).%New("%Dictionary.ClassDefinitionQuery:SubclassOf")
    Set run = kinds.Execute("OcuDocket.Ops.CandidateKpiDeclaration")
    If $$$ISERR(run) Quit run
    While kinds.Next() {
        Set class = kinds.Get("Name")
        If $Extract(class, 1, 15) = "OcuDocket.Test." Continue
        If '##class(%Dictionary.CompiledClass).%ExistsId(class) || ($Parameter(class, "KindId") = "") Continue
        Set declarations = declarations _ $ListBuild(class)
    }
    Quit $$$OK
}

/// Takes away what one candidate kind raised: the issues of its KPI (ClearKpi of the declaration's KpiNameOf), then every record of
/// the kind (the declaration's KindId) in the candidate object, then builds the cubes over the candidate records again
/// (BuildCandidateCubes). The status is ClearKpi's and the build's together. When ClearKpi gave up, the issues of the KPI are left in
/// place and the records are deleted all the same.
ClassMethod ClearKind(declaration As %String, mark As %Integer = 0, polls As %Integer = {..#ClearPolls}) As %Status
{
    Set sc = ..ClearKpi($ClassMethod(declaration, "KpiNameOf"), mark, polls)
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).DeleteWhere(..#Object, "kind = ?", $Parameter(declaration, "KindId"))
    Quit $$$ADDSC(sc, ..BuildCandidateCubes())
}

/// Builds the cubes over the candidate records again (Recompute.BuildCubes of the loaded declarations whose OverCandidates is 1).
/// Until they are built, a cube still counts a deleted record, and the product's own issue task, which runs each minute, raises an
/// issue for it and starts its analysis, which stops at once because the record cannot be read and then reads as still being
/// analyzed. The status is the build's.
ClassMethod BuildCandidateCubes() As %Status
{
    Try {
        Set sc = ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Whether an issue of the KPI is still being analyzed: its state (IssueStateOf) is not quiet (QuietState). An issue with no
/// analysis yet, or whose analysis cannot be read, counts as still being analyzed. The status is an error when the issues of the
/// KPI cannot be read (the answer is then 1: nothing is known to be quiet). states holds the state of each issue that counts as
/// still being analyzed, by the issue's uid.
ClassMethod Analyzing(kpi As %String, Output sc As %Status, Output states) As %Boolean
{
    Set sc = $$$OK, analyzing = 0
    Kill states
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.Issue WHERE triggerObjectId = ?", kpi)
    If result.%SQLCODE < 0 {
        Set sc = $$$ERROR($$$GeneralError, "The issues of the KPI " _ kpi _ " cannot be read: SQLCODE " _ result.%SQLCODE _ ".")
        Quit 1
    }
    While result.%Next() {
        Set uid = result.%Get("uid")
        Set state = ..IssueStateOf(uid)
        If '..QuietState(state) Set analyzing = 1, states(uid) = state
    }
    Quit analyzing
}

/// Whether the cleanup may go on for an issue in the state of the four pieces of IssueStateOf (issue status, run, analysis status,
/// task id). 1 when its analysis has ended (Issues.Ended, Issues.EndedBad), or waits on its workflow task (Issues.Waiting, with
/// the task's id written) while its issue reads workflow (Issues.InWorkflow) or closed (Issues.Closed: the product closed it under
/// the waiting analysis, which EndClosedUnder ends). Otherwise 0: an issue with no analysis yet, an analysis that still runs, a
/// task not written yet, or, while its analysis waits, an issue that cannot be read or whose workflow action is triggered.
ClassMethod QuietState(state As %String) As %Boolean
{
    Set status = $Piece(state, "|", 3), issue = $Piece(state, "|", 1)
    If (status = ##class(OcuDocket.Product.Issues).#Ended) || ((","_##class(OcuDocket.Product.Issues).#EndedBad_",") [ (","_status_",")) Quit 1
    If (status '= ##class(OcuDocket.Product.Issues).#Waiting) || ($Piece(state, "|", 4) = "none") Quit 0
    Quit (issue = ##class(OcuDocket.Product.Issues).#InWorkflow) || (issue = ##class(OcuDocket.Product.Issues).#Closed)
}

/// The candidate uid of the issue (its impactedObjectId, the record of the decision), none when it is empty or cannot be read. It is
/// read from the issue, so it is there after the caller deleted the record.
ClassMethod DecisionOf(uid As %String) As %String
{
    Set decision = ""
    Try {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT impactedObjectId FROM SC_Data.Issue WHERE uid = ?", uid)
        If (result.%SQLCODE >= 0) && result.%Next() Set decision = $Translate(result.%GetData(1), $Char(0))
    } Catch exception {
        Set decision = ""
    }
    Quit $Select(decision = "": "none", 1: decision)
}

/// What an issue and its latest analysis are doing, as one text of four pieces separated by a bar: the issue's status (unreadable
/// when the product's table cannot be read), the analysis's run sequence, its status and the id of its workflow task, each as none
/// when there is no analysis or no task. Its name is one that no class below uses (StepThreeCase.StateOf is a record's state).
ClassMethod IssueStateOf(uid As %String) As %String
{
    Try {
        Set issue = ##class(OcuDocket.Product.Issues).StatusOf(uid)
    } Catch exception {
        Set issue = "unreadable"
    }
    Set analysis = ##class(OcuDocket.Test.Product.IssueKpiFixture).LatestAnalysis(uid)
    If 'analysis.found Quit issue _ "|none|none|none"
    Set task = analysis.%Get("workflowId")
    Quit issue _ "|" _ analysis.sequence _ "|" _ $Select(analysis.status = "": "none", 1: analysis.status) _ "|" _ $Select(task = "": "none", 1: task)
}

/// Keeps what each poll of ClearKpi saw of each issue that counts as still being analyzed (states, by the issue's uid, at the
/// instant now): in book(uid) its state at the first poll that saw it, and under the subscripts "firstAt" that instant, "last" its
/// latest state, "changedAt" the instant its state last differed from the one before, "moved" 1 once it did, and "poll" the number
/// of the latest poll that saw it.
ClassMethod Track(ByRef states, poll As %Integer, now As %Double, ByRef book)
{
    Set uid = ""
    For {
        Set uid = $Order(states(uid))
        If uid = "" Quit
        If '$Data(book(uid)) {
            Set book(uid) = states(uid), book(uid, "firstAt") = now, book(uid, "changedAt") = now, book(uid, "moved") = 0
        } ElseIf states(uid) '= book(uid, "last") {
            Set book(uid, "changedAt") = now, book(uid, "moved") = 1
        }
        Set book(uid, "last") = states(uid), book(uid, "poll") = poll
    }
}

/// The verdict on an issue that kept ClearKpi waiting, from its state at the first check that saw it and at the last, and whether
/// its state changed in between (moved): hangs when it never changed (the issue's status, the analysis's run, its status and its
/// task), else still analyzing.
ClassMethod Verdict(first As %String, last As %String, moved As %Boolean = 0) As %String
{
    Quit $Select('moved && (first = last): "hangs", 1: "still analyzing")
}

/// The clauses of a give-up, one per issue (Clause, with its DecisionOf) that the last poll (lastPoll) saw, in uid order, from what
/// Track kept in book: how long the wait had seen each and how long ago its state last changed, in whole seconds before the last
/// check (lastCheck).
ClassMethod GiveUpClauses(ByRef book, lastPoll As %Integer, lastCheck As %Double) As %String
{
    Set clauses = "", uid = ""
    For {
        Set uid = $Order(book(uid))
        If uid = "" Quit
        If book(uid, "poll") '= lastPoll Continue
        Set clauses = clauses _ $Select(clauses = "": "", 1: " ") _ ..Clause(uid, ..DecisionOf(uid), book(uid), book(uid, "last"), (lastCheck - book(uid, "firstAt")) \ 1, (lastCheck - book(uid, "changedAt")) \ 1, book(uid, "moved"))
    }
    Quit clauses
}

/// Counts an answer of the product's status check for the give-up of ClearKpi: in checks the number of answers, under "errors"
/// how many were errors and under "first" the first error.
ClassMethod TallyCheck(answer As %Status, ByRef checks)
{
    Set checks = $Get(checks) + 1
    If $$$ISOK(answer) Quit
    Set checks("errors") = $Get(checks("errors")) + 1
    If checks("errors") = 1 Set checks("first") = answer
}

/// The clause of the give-up message for one issue: the issue's uid and its decision (the candidate uid, DecisionOf), its verdict
/// (Verdict), its state read from the four pieces of IssueStateOf, how long the wait had seen it and how long ago its state last
/// changed (whole seconds, before the last check).
ClassMethod Clause(uid As %String, decision As %String, first As %String, last As %String, seen As %Integer, changed As %Integer, moved As %Boolean = 0) As %String
{
    Set analysis = $Select($Piece(last, "|", 2) = "none": "none", 1: $Piece(last, "|", 2) _ " " _ $Piece(last, "|", 3))
    Quit uid _ " of the decision " _ decision _ ": " _ ..Verdict(first, last, moved) _ " (issue " _ $Piece(last, "|", 1) _ ", analysis " _ analysis _ ", task " _ $Piece(last, "|", 4) _ ", first seen " _ seen _ " s and last changed " _ changed _ " s before the last check)."
}

/// The give-up message of ClearKpi: the sentence that names the KPI and the checks and says the cleanup left the KPI's issues in
/// place, then the clauses (one per issue, Clause), then the state of the product's master task (MinuteTask.State), then, when the
/// product's status check answered errors (errors of calls), how many and the first one's text. The status is an error.
ClassMethod GiveUp(kpi As %String, polls As %Integer, clauses As %String, master As %String, errors As %Integer, calls As %Integer, first As %Status) As %Status
{
    Set text = "An analysis of the KPI " _ kpi _ " neither ended nor reached its workflow task within " _ polls _ " checks, so the cleanup left the KPI's issues in place."
    If clauses '= "" Set text = text _ " " _ clauses
    Set text = text _ " The product's master task: " _ master _ "."
    If errors > 0 Set text = text _ " The product's status check answered an error " _ errors _ " of " _ calls _ " times, the first: " _ $System.Status.GetOneStatusText(first) _ "."
    Quit $$$ERROR($$$GeneralError, text)
}

/// Keeps an error status that the product's status check answered (DecisionPlanCase.CheckStatus) in a record that belongs to the
/// process: how many, and the text of the first. An OK status keeps nothing.
ClassMethod Keep(sc As %Status)
{
    If $$$ISOK(sc) Quit
    Set count = $Get(^||OcuDocketCheckStatus) + 1
    Set ^||OcuDocketCheckStatus = count
    If count = 1 Set ^||OcuDocketCheckStatus("first") = $System.Status.GetOneStatusText(sc)
}

/// The text of the first error that Keep kept, without its error prefix, and how many were kept (count, 0 when none).
ClassMethod Kept(Output count As %Integer) As %String
{
    Set count = +$Get(^||OcuDocketCheckStatus)
    Quit $Get(^||OcuDocketCheckStatus("first"))
}

/// The line for the errors that Keep kept (how many and the first's text), empty when none was kept, and clears the record; where
/// names who logs it. ci/tier.sh prints a logged line that holds "status check answered an error" in the run log.
ClassMethod KeptLine(where As %String) As %String
{
    Set text = ..Kept(.count), line = ""
    If count > 0 Set line = where _ ": the product's status check answered an error " _ count _ " time(s); the first: " _ text
    Kill ^||OcuDocketCheckStatus
    Quit line
}

/// Logs the errors that Keep kept (KeptLine, named by the class and the hook) and clears the record. The line is the answer, empty
/// when none was kept.
Method LogKept(where As %String) As %String
{
    Set line = ..KeptLine($ClassName() _ " " _ where)
    If line '= "" Do $$$LogMessage(line)
    Quit line
}

/// Records the kind as the one plug-in feature the list may serve.
ClassMethod Features(decision As %Boolean)
{
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures([(..#Kind)])
}

/// The uids of the real step 2a decisions that one recompute at step 2a raises, whichever kind a test asserts on.
Parameter RealUids = "shipping-rule__all stop-buying__all";

/// ListsCase's clean, and the records of the real step 2a decisions (RealUids) with the issues of their KPIs.
ClassMethod Clean()
{
    Do ##super()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.ShippingRuleKpi).KpiNameOf())
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.StopBuyingKpi).KpiNameOf())
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#Object)
    For place = 1:1:$Length(..#RealUids, " ") {
        Do ##class(OcuDocket.Product.DataApi).Delete(path, $Piece(..#RealUids, " ", place))
    }
}

/// Sends one recompute so that the plug-in writes the decision's record, and lists the record (what the reconciler does when it
/// raises the issue). The answer is an error status when the recompute fails or the plug-in wrote no record.
ClassMethod Raise() As %Status
{
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.Recompute).Apply(context, .changed)
    If $$$ISOK(sc) {
        Set sc = ##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(..#Kind)], .rows)
        If $$$ISOK(sc) && (rows.%Size() '= 1) Set sc = $$$ERROR($$$GeneralError, "The recompute wrote " _ rows.%Size() _ " records of the kind " _ ..#Kind _ ", and it should write one.")
    }
    If $$$ISOK(sc) Set sc = ..ListNow(..#KindUid)
    Quit sc
}

/// The option of the id in the served decision.
ClassMethod OptionOf(decision As %DynamicObject, id As %String) As %DynamicObject
{
    Set found = ""
    Set iterator = decision.options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        If option.id = id Set found = option
    }
    Quit found
}

/// One recompute with a context loaded now, as a command's would be.
ClassMethod Recompute() As %Status
{
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.Recompute).Apply(context, .changed)
    Quit sc
}

}
