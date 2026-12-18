/// The base of the plan tests of a decision (MoveSuppliersPlanTest, OrderShortPartsPlanTest, ShippingRulePlanTest,
/// ShortTodayPlanTest, StopBuyingPlanTest), not a test: the helpers they share, so that a fix lands once. PlanOf asks the instance
/// for the plan of an option (ocudocket_io.recompute:plan), Press writes the decision's record and the press record the decisions
/// area would write, Approve sends the command through the gate naming that press record, and Row, Record and Calls read the
/// candidate row, the press record and the executor fixture's calls. The subclass gives Kind and KindUid (ShippingRuleCase's) and
/// Command, the test-only Approve class it builds, and Who, the person it presses as. It holds no test method.
///
/// One gone helper serves every kind's leave-as-is. The subclass's test-only Approve passes the record it rechecks through GoneOf, which
/// names a subject the record's kind never returns while the switch ^OcuDocket.Test("gone") is set, so that the plug-in no longer
/// returns the decision; ApproveGone presses the option, sets the switch around the Approve and asserts the one failure shape that any
/// option has (the outcome, no executor call, the candidate, the log entry and the press), so that a kind's test adds only what it
/// keeps unchanged. Entries counts the log entries of the person the subclass presses as; Newest reads the newest entry of the whole log.
///
/// No press leaves an analysis that never ends. ListNow lists the record only once the analysis of its issue is ready
/// (Issues.AnalysisReady, the condition the reconciler lists on), as the reconciler does, and Press ends that analysis before the
/// Approve (EndAnalysis), so that the Approve's reconcile never closes an issue under a running analysis. The waits share one loop
/// (AwaitUntil), one check a second for at most Checks seconds, which runs the product's own status check between checks (CheckStatus).
/// A wait that reaches its cap is a failed assertion.
///
/// After every test and before the clean-up, OnAfterOneTest ends the analysis of the decision the test raised (EndRaised), whether
/// the test pressed it or not, and only that one: the analysis of the issue that the record KindUid holds. The test's own Approve
/// is not the product's: no one made the product's call that takes a decision, so the analysis still waits on its task when the
/// Approve has decided the record. The KPI counts open and confirmed records only, so the reconcile that follows makes the product
/// close the issue (kpiissues), and the product then leaves the analysis, its task and its process waiting; closeissue does not
/// end them on a closed issue. The teardown alone ends such an analysis through Issues.EndLeft, the call the reconcile makes to end
/// the analysis a product close left waiting (it writes the status workflow back first, and then closes the issue). An
/// issue that the product closed under the waiting analysis of a record that no Approve decided is the product's fault, not the
/// test's: the teardown ends that analysis too, and fails the test with an error that says so. Press and ListNow never write a
/// status back, so a press of such a decision fails. STACK ONLY, NEVER A DEVELOPMENT SLOT, as its subclasses are.
Class OcuDocket.Test.Flow.DecisionPlanCase Extends OcuDocket.Test.Api.ShippingRuleCase
{

/// The test-only Approve command class the subclass builds.
Parameter Command;

/// The person the subclass presses as.
Parameter Who;

/// The most checks of a wait, one a second, and the most seconds after which it starts another check.
Parameter Checks = 150;

/// The uids that QuietStepThree quieted for the test that runs, joined by a space.
Property Quieted As %String;

/// ShippingRuleCase's preparation of the test, then, when the class runs with step 3 on, a withdrawn record of every step 3
/// decision and job but the kind's own (QuietFixture.QuietStepThree), so that one recompute raises this decision only and starts
/// no analysis that the clean-up would leave waiting. A class with step 3 off quiets nothing.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ..Quieted = ""
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).QuietStepThree(..#Steps, ..#Kind, .quieted)
    Set ..Quieted = $Get(quieted)
    Quit sc
}

/// The plan of the option, asked of the instance as the Approve asks it (ocudocket_io.recompute:plan): the answer, with found,
/// amount and plan.
ClassMethod PlanOf(option As %String, Output answer As %DynamicObject) As %Status
{
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit sc
    Set args = ##class(OcuDocket.Flow.Recompute).Arguments(context)
    Do args.%Push(..#Kind)
    Do args.%Push("all")
    Do args.%Push(option)
    Quit ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan", args, .answer)
}

/// Writes the record of the decision (Raise: it is listed once its issue's analysis is ready), the press record that the decisions
/// area would write for the option with the amount it served, ends the analysis of the issue and returns the press id. amount is
/// empty for keep, which has none.
///
/// A test shortcut, not the workflow: EndAnalysis closes the issue itself, as the reconciler does for a withdrawn decision, so that
/// nothing is left running. The real press (the product's completeissueworkflow call and the process it resumes) is tested
/// elsewhere (tier 3), so the plan tests do not cover the workflow.
Method Press(optionId As %String, Output amount As %String) As %String
{
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record, and it is listed")
    Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
    Do $$$AssertTrue(##class(OcuDocket.Product.Issues).AnalysisReady(issue), "the analysis of the decision's issue is ready when the record is pressed: " _ issue)
    Set answer = ..Get("/v1/decisions/" _ ..#KindUid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set option = ..OptionOf(answer.data, optionId)
    Set amount = $Select(option.%GetTypeOf("amount") = "null": "", 1: option.amount.value)
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "the context is loaded")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Lists).Decision(..#KindUid, context, .item), "the area serves the decision")
    Set stated = ..OptionOf(item, optionId).effect.%ToJSON()
    Set rests = {"uid": (..#KindUid), "optionId": (optionId)}
    Do rests.%Set("amountShown", amount, $Select(amount = "": "null", 1: "string"))
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Begin(..#Who, "screen", ..#Command, rests.%ToJSON(), stated, .id), "the press record is written")
    Do $$$AssertStatusOK(..EndAnalysis(issue), "no analysis of the decision's issue is left before the Approve")
    Quit id
}

/// After every test and before the clean-up (ListsCase's OnAfterOneTest, which a subclass's own reaches through ##super): ends the
/// analysis of the decision the test raised (EndRaised), then the rest of the chain, then takes away the quiet records of the other
/// step 3 decisions and jobs that OnBeforeOneTest wrote, read back (QuietFixture.UnquietAll). The status is EndRaised's error, else
/// UnquietAll's, else the chain's.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = ..EndRaised(testname)
    Set rest = ##super(testname)
    Set gone = ##class(OcuDocket.Test.Flow.QuietFixture).UnquietAll(..Quieted)
    Set ..Quieted = ""
    Quit $Select($$$ISERR(sc): sc, $$$ISERR(gone): gone, 1: rest)
}

/// Ends the analysis of the issue that the record KindUid holds, when the product holds that issue (EndAnalysis, which may end it
/// through Issues.EndLeft), and logs the class, the test, the number of uncompleted analyses of the issue, the issue and the
/// record's state, when there was an uncompleted one. No record, a record with no issue, or an issue the product no longer holds
/// leaves nothing to end. The status is an error when the record, the issue or the analyses cannot be read, when EndAnalysis
/// fails or reaches its cap, and when the product had closed the issue under its waiting analysis although no Approve had decided
/// the record (its state is neither settled nor failed with the cause action).
Method EndRaised(testname As %String) As %Status
{
    If '..Ready Quit $$$OK
    Set sc = $$$OK
    Try {
        Set issue = "", state = "", cause = ""
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT issueUid, state, cause FROM SC_Data.OcuCandidate WHERE uid = ?", ..#KindUid)
        If result.%Next() Set issue = $Translate(result.%GetData(1), $Char(0)), state = result.%GetData(2), cause = $Translate(result.%GetData(3), $Char(0))
        If result.%SQLCODE < 0 Set sc = $$$ERROR($$$GeneralError, "The record " _ ..#KindUid _ " cannot be read: SQLCODE " _ result.%SQLCODE)
        If (issue '= "") && ##class(OcuDocket.Product.Issues).Held(issue) {
            Set sc = ..EndAnalysis(issue, 1, .open, .reopened)
            Set text = " uncompleted analysis(es) of the issue " _ issue _ " (the record is " _ state _ $Select(cause = "": "", 1: ", cause " _ cause) _ ")"
            If open > 0 Do $$$LogMessage($ClassName() _ " " _ testname _ ": " _ $Select($$$ISOK(sc): "ended ", 1: "could not end ") _ open _ text)
            If $$$ISOK(sc) && (open < 0) Set sc = $$$ERROR($$$GeneralError, "The analyses of the issue " _ issue _ " cannot be counted.")
            If reopened && (state '= "settled") && ((state '= "failed") || (cause '= "action")) {
                Set sc = $$$ADDSC($$$ERROR($$$GeneralError, "The product closed the issue " _ issue _ " of the decision " _ ..#KindUid _ " under its waiting analysis, and no Approve had decided the record: its state is " _ state _ ", its cause " _ $Select(cause = "": "none", 1: cause) _ "."), sc)
            }
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Lists the record with the uid once the analysis of its issue is ready, as the reconciler does (Reconcile.ListRecords): reconciles
/// are sent until the record holds an issueUid, then the wait is for Issues.AnalysisReady, and ListsCase lists it. A record that is
/// listed already returns at once. The status is an error when the issue or its ready analysis is missing after the last check.
ClassMethod ListNow(uid As %String) As %Status
{
    If ..Listed(uid) Quit $$$OK
    Try {
        Set reached = ..AwaitUntil("ready", uid)
        Set sc = $Select(reached: $$$OK, 1: $$$ERROR($$$GeneralError, "The record " _ uid _ " holds no issue with a ready analysis after " _ ..#Checks _ " checks."))
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    If $$$ISOK(sc) Set sc = ##super(uid)
    Quit sc
}

/// Ends the analysis of the issue, which is not the workflow: it waits until the product can close the issue (Issues.Settled),
/// closes it (Issues.CloseOne: for an issue that waits on its workflow task the product then ends the analysis, its task and its
/// process), and waits until no row of OcuDocket_Product.Analysis for the issue is uncompleted. An empty issue has nothing to end.
/// The product's close ends nothing on an issue that reads closed already while its analysis waits (ClosedUnderAnalysis): with
/// reopen 1, for the teardown only, Issues.EndLeft ends it, as the reconcile does for a decision the product closed (the status
/// workflow is written back through the data API, then closeissue) and reopened is 1; otherwise that is an error.
/// open is the number of uncompleted analyses of the issue when the close was due (Uncompleted). The status is an error when a
/// wait reaches its cap, or the status cannot be written back or the close is refused.
ClassMethod EndAnalysis(issue As %String, reopen As %Boolean = 0, Output open As %Integer, Output reopened As %Boolean) As %Status
{
    Set open = 0, reopened = 0
    If issue = "" Quit $$$OK
    Try {
        Set sc = $$$OK
        Set settled = ..AwaitUntil("settled", "", issue)
        Set open = ..Uncompleted(issue)
        If 'settled {
            Set sc = $$$ERROR($$$GeneralError, "The analysis of the issue " _ issue _ " is still running after " _ ..#Checks _ " checks, so the product cannot close it.")
        } ElseIf ..ClosedUnderAnalysis(issue) {
            If 'reopen Set sc = $$$ERROR($$$GeneralError, "The issue " _ issue _ " reads closed while its analysis waits on its task: the product closed it, and its close can no longer end the analysis.")
            If reopen Set reopened = 1, sc = ##class(OcuDocket.Product.Issues).EndLeft(issue)
        }
        If $$$ISOK(sc) && 'reopened Set sc = ##class(OcuDocket.Product.Issues).CloseOne(issue)
        If $$$ISOK(sc) && '..AwaitUntil("ended", "", issue) Set sc = $$$ERROR($$$GeneralError, "An analysis of the issue " _ issue _ " is left uncompleted after " _ ..#Checks _ " checks.")
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Whether the issue reads closed while its latest analysis still waits on its workflow task: the product closed it without ending
/// the analysis, the task and the process.
ClassMethod ClosedUnderAnalysis(issue As %String) As %Boolean
{
    If ##class(OcuDocket.Product.Issues).StatusOf(issue) '= ##class(OcuDocket.Product.Issues).#Closed Quit 0
    If ##class(OcuDocket.Test.Product.IssueKpiFixture).LatestAnalysis(issue).%Get("status") '= ##class(OcuDocket.Product.Issues).#Waiting Quit 0
    Quit ##class(OcuDocket.Test.Product.IssueKpiFixture).HoldsTask(issue)
}

/// The one capped wait of the class: Reached for the condition (ready, settled or ended), one check a second, at most Checks checks,
/// the product's status check (CheckStatus) between two checks. No check starts once Checks seconds have passed, so slow checks (a
/// reconcile that is not answered) do not stretch the wait. 1 when the condition was reached, 0 at the cap.
ClassMethod AwaitUntil(what As %String, uid As %String, issue As %String = "") As %Boolean
{
    Set reached = 0, began = ##class(OcuDocket.Core.Clock).Ticks()
    For check = 1:1:..#Checks {
        Set reached = ..Reached(what, uid, .issue)
        If reached || ((##class(OcuDocket.Core.Clock).Ticks() - began) >= ..#Checks) Quit
        If check < ..#Checks {
            Hang 1
            Do ..CheckStatus()
        }
    }
    Quit reached
}

/// One check of a wait. ready: the record with the uid holds an issueUid (a reconcile is sent when it holds none) and the
/// analysis of that issue is ready (Issues.AnalysisReady, the reconciler's own condition); issue is set to it. settled: the
/// product can close the issue (Issues.Settled), and when its analysis waits, the issue waits too and holds the task
/// (MoveSuppliersListTest.Waits), so that the close cleans the task and the process, or the issue reads closed already
/// (ClosedUnderAnalysis), which no wait changes. ended: no analysis of the issue is uncompleted.
ClassMethod Reached(what As %String, uid As %String, ByRef issue As %String) As %Boolean
{
    If what = "ready" {
        Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid)
        If issue = "" {
            Do ##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand(##class(OcuDocket.Flow.Reconcile).%New())
            Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid)
        }
        Quit (issue '= "") && ##class(OcuDocket.Product.Issues).AnalysisReady(issue)
    }
    If what = "settled" {
        If '##class(OcuDocket.Product.Issues).Settled(issue) Quit 0
        If ##class(OcuDocket.Test.Product.IssueKpiFixture).LatestAnalysis(issue).%Get("status") '= ##class(OcuDocket.Product.Issues).#Waiting Quit 1
        If ..ClosedUnderAnalysis(issue) Quit 1
        Quit ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Waits(issue)
    }
    Quit ..Uncompleted(issue) = 0
}

/// The number of uncompleted analyses of the issue: the rows of OcuDocket_Product.Analysis that tier 2 counts per class and that
/// name the issue (a process names it once it has saved its options, so an analysis that is ready always does). -1 when the table
/// cannot be read, so that no assertion on 0 holds over an unreadable table.
ClassMethod Uncompleted(issue As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE IssueUid = ? AND %IsCompleted = 0", issue)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.n
}

/// Runs the product's own step of its minute task that moves an analysis that waits to the status workflow
/// (Test.Product.ProductTasks.CheckAnalysis), so that a wait does not depend on the minute. A wait ends on the condition it
/// waits for, not on this status: the status is answered (ClearKpi counts the answers for its give-up message, TallyCheck), and
/// an error is kept (ShippingRuleCase.Keep) for the log of the test (ShippingRuleCase.LogKept).
ClassMethod CheckStatus() As %Status
{
    Quit ..Checked(##class(OcuDocket.Test.Product.ProductTasks).CheckAnalysis())
}

/// Answers the status of a product status check as it is, and keeps it when it is an error (ShippingRuleCase.Keep).
ClassMethod Checked(sc As %Status) As %Status
{
    Do ..Keep(sc)
    Quit sc
}

/// Whether the record with the uid is listed already.
ClassMethod Listed(uid As %String) As %Boolean
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT listedAt FROM SC_Data.OcuCandidate WHERE uid = ?", uid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit 0
    Set listedAt = result.%GetData(1)
    Quit (listedAt '= "") && (listedAt '= $Char(0))
}

/// The outcome of the Approve of the decision and the option, sent through the gate, naming the press record id that Press
/// returned as the analysis process does (an empty id names none: the command is then refused not-open). The gate's status is
/// asserted.
Method Approve(optionId As %String, id As %String) As OcuDocket.Flow.Outcome
{
    Set command = $ClassMethod(..#Command, "%New")
    Set command.CandidateUid = ..#KindUid, command.OptionId = optionId, command.PressId = id
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    If '$IsObject($Get(outcome)) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Quit outcome
}

/// The record the Approve rechecks, or, while the switch ^OcuDocket.Test("gone") is set, a copy of it whose subject is zz-gone, a
/// subject the record's kind never returns: the plug-in then no longer returns the decision.
ClassMethod GoneOf(record As %DynamicObject) As %DynamicObject
{
    If '$Data(^OcuDocket.Test("gone")) Quit record
    Set copy = {}.%FromJSON(record.%ToJSON())
    Do copy.%Set("subject", "zz-gone")
    Quit copy
}

/// The number of log entries of the tests' person.
ClassMethod Entries() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.DecisionLog WHERE Who = ?", ..#Who)
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The newest entry of the log, or an empty string (ApproveTest's).
ClassMethod Newest() As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
}

/// Presses the option, sends the Approve with the switch ^OcuDocket.Test("gone") set (killed right after it) and asserts the failure
/// that every option has when the plug-in no longer returns its decision: the outcome failed with changed 1, no executor call, the
/// candidate failed with the cause action, one new entry, a failed entry with no record, and the press failed with the failure
/// sentence. The switch is killed even when the Approve raises. The test asserts what its kind keeps unchanged.
Method ApproveGone(optionId As %String)
{
    Set id = ..Press(optionId)
    Set entries = ..Entries()
    Kill ^OcuDocket.Test("executor", "calls")
    Set ^OcuDocket.Test("gone") = 1
    Try {
        Set outcome = ..Approve(optionId, id)
    } Catch ex {
        Kill ^OcuDocket.Test("gone")
        Throw ex
    }
    Kill ^OcuDocket.Test("gone")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", optionId _ ": the Approve of the leave-as-is failed and changed 1")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", optionId _ ": the executor was not called")
    Set row = ..Row(..#KindUid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", optionId _ ": the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, optionId _ ": one entry was written")
    Set entry = ..Newest()
    If $$$AssertTrue($IsObject(entry), optionId _ ": the log holds an entry") {
        Do $$$AssertEquals(entry.result _ "|" _ entry.%IsDefined("record"), "failed|0", optionId _ ": it is a failed entry with no record")
    }
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence, "failed|" _ ##class(OcuDocket.Text.Renderer).Render("items.failed.decision-action"), optionId _ ": the press is failed with the failure sentence")
}

/// The row of the candidate: found, state (ApproveTest's).
ClassMethod Row(uid As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
}

/// The press record as it is now (ApproveTest's).
ClassMethod Record(id As %String) As OcuDocket.Store.Press
{
    Quit ##class(OcuDocket.Test.Flow.ApproveTest).Record(id)
}

/// The write calls the fixture recorded, as "op uid" joined by commas (ExecutorTest's).
ClassMethod Calls() As %String
{
    Quit ##class(OcuDocket.Test.Flow.ExecutorTest).Calls()
}

}
