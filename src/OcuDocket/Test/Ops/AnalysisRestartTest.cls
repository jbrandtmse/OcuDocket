/// Pins the restart of OcuDocket Analysis while an analysis waits for its choice (AfterInstall.StartAnalysis, which calls
/// Production.RestartItem): the waiting analysis is an uncompleted business process instance that the item lists with an empty Job,
/// so it is no job of the item, and the restart ends with the item's new job within 30 seconds instead of failing after 60. The
/// decision of the shipping rule is raised and listed so that the product analyzes its issue and the analysis waits on its workflow
/// task; the test takes the decision, the issue and the analysis away again (ClearDecision), so that no analysis is left uncompleted.
/// Two tests run that scenario (Restart), the second with the product's minute task held (MinuteTask), which shows that the wait
/// needs no run of the task. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, changes the minimum days, writes
/// the record of the decision, restarts the analysis item and holds the product's minute task in one test while it runs.
Class OcuDocket.Test.Ops.AnalysisRestartTest Extends OcuDocket.Test.Api.ShippingRuleCase
{

Parameter QuietStopBuying As BOOLEAN = 1;

/// The most seconds the restart may take.
Parameter MostSeconds = 30;

/// Lists the record once the analysis of its issue is ready, as the reconciler does (DecisionPlanCase.ListNow), so that Raise
/// returns when the analysis waits for its choice and the test needs no run of the product's minute task.
ClassMethod ListNow(uid As %String) As %Status
{
    Quit ##class(OcuDocket.Test.Flow.DecisionPlanCase).ListNow(uid)
}

Method TestAnAnalysisThatWaitsForItsChoiceDoesNotKeepTheItemFromRestarting()
{
    If '..Guard() Quit
    Do ..Restart()
}

/// The same scenario with the product's minute task held (MinuteTask.Hold): the analysis starts and waits for its choice with no
/// run of the task, because the test drives the reconcile and the product's status check itself. The task is released in every path.
Method TestTheAnalysisWaitsForItsChoiceWithTheProductsMinuteTaskHeld()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Hold(), "the product's minute task is held")
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.MinuteTask).Held(), "and the task manager reads it as suspended")
    Try {
        Do ..Restart()
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the scenario ran without an error")
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Release(), "the product's minute task is released")
}

/// Releases the minute task when a test left it held, then the chain's own teardown.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ##class(OcuDocket.Test.Product.MinuteTask).Held() Set sc = ##class(OcuDocket.Test.Product.MinuteTask).Release()
    Set rest = ##super(testname)
    Quit $Select($$$ISERR(sc): sc, 1: rest)
}

/// The scenario both tests run: the decision is raised and listed once its analysis is ready, the analysis of the decision's own
/// issue waits for its choice (DecisionPlanCase.AwaitUntil, which runs the product's status check between checks; the seconds from
/// before the raise to the end of this wait, the wait for the ready analysis included, are logged as wait_seconds), the analysis
/// item is restarted within MostSeconds with a new job, and the decision, its issue
/// and its analysis are taken away. The wait is scoped to the decision's issue, so no other uncompleted analysis satisfies or
/// blocks it.
Method Restart()
{
    Set item = $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName")
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    If '$$$AssertStatusOK(..Raise(), "the decision is raised and listed") {
        Do ..ClearDecision(mark)
        Quit
    }
    Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
    Set reached = ##class(OcuDocket.Test.Flow.DecisionPlanCase).AwaitUntil("settled", "", issue)
    Do $$$LogMessage("wait_seconds=" _ (##class(OcuDocket.Core.Clock).Ticks() - began))
    Set status = $Select(issue = "": "", 1: ##class(OcuDocket.Test.Product.IssueKpiFixture).LatestAnalysis(issue).%Get("status"))
    Set waiting = (issue '= "") && reached && ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Waits(issue) && (status = ##class(OcuDocket.Product.Issues).#Waiting)
    Do $$$AssertTrue(waiting, "the analysis of the issue waits for its choice (issue " _ issue _ ", its analysis reads " _ status _ ")")
    Do $$$AssertTrue((issue '= "") && (##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue) > 0), "and the product holds an uncompleted analysis of it")
    If waiting {
        Set before = ##class(OcuDocket.Test.Ops.AfterInstallTest).Jobs(item)
        Set start = ##class(OcuDocket.Core.Clock).Ticks()
        Set sc = ##class(OcuDocket.Ops.AfterInstall).StartAnalysis(.report)
        Set seconds = ##class(OcuDocket.Core.Clock).Ticks() - start
        Do $$$AssertStatusOK(sc, "the analysis item is restarted: " _ $System.Status.GetErrorText(sc))
        Do $$$AssertEquals($Get(report(1)), "STEP analysis restarted", "and the report says that it was restarted")
        Do $$$AssertTrue(seconds < ..#MostSeconds, "within " _ ..#MostSeconds _ " seconds (" _ seconds _ ")")
        Set after = ##class(OcuDocket.Test.Ops.AfterInstallTest).Jobs(item)
        Do $$$AssertTrue((after '= "") && (after '= before), "and a new job runs in place of the one before (" _ before _ ", then " _ after _ ")")
    }
    Do $$$AssertStatusOK(..ClearDecision(mark), "the decision, its issue and its analysis are taken away")
}

}
