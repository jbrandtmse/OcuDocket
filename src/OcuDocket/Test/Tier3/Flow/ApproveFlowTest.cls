/// Pins the Approve of a decision through the whole chain on an installed instance of a stack (AD-9, AD-10, AD-11): the decisions area
/// (OcuDocket.Api.Decisions, reached in this process through the router, OcuDocket.Test.Api.Capture.Dispatch) writes the press record
/// and calls completeissueworkflow, the product resumes the analysis process, which sends the Approve command to the change item,
/// which checks again, plans through the planted plug-in of the test decision zz-test-decision (OcuDocket.Test.Product.
/// CandidateKpiFixture), applies the plan through the executor, writes the entry with its copy, settles the candidate, recomputes
/// and fills the press record, and the area answers from the record. The tests are the applied decision (the rows changed, the issue
/// closed, the entry and the copy, the candidate settled, a reconcile queued, a second Approve refused with nothing logged, and a
/// press that a refusal command ended with the issue still in the workflow: never matched by the next Approve), a leave-as-is (no
/// data row changed, the sentence the kind gives) and a plan whose third row the executor refuses before its call (zz-break: no row changed, the
/// entry failed, the candidate failed with the cause action, listed as failed and not counted, the issue spent (workflow action
/// error, or closed by the reconcile that follows), the failure reported by the analysis process with no timeout of its wait, no
/// analysis of the issue left uncompleted, a second Approve refused), and a decision whose issue the product closed as no longer
/// valid and the reconcile raised again, then approved (applied, the issue closed by the decision's report, nothing left uncompleted;
/// Story 32.1). STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, creates the
/// permanent custom object OcuCandidate, creates and deletes product issues, analyses, options, tasks and rows of the data API, plants
/// a plug-in in the instance's Python package and restarts the change item (the files exist only while a test runs, and the change item
/// is restarted when they change). It runs only where an install has ended and stops at once on any other instance, before any change.
/// The helpers are those of DecisionFlowTest and ReconcileTest. The class prints approve_ready_seconds= (the seconds the polls
/// counted until a decision waited on its task). An Approve that makes the condition of two other open decisions false (the
/// subjects zz-shared1 and zz-shared2, returned while the line zz-test-pol-1 is there) withdraws both in its recompute, and the
/// reconcile it queues closes both issues through closeissue with nothing of either left in the product; the class prints
/// two_withdrawals_seconds= (from the press to both issues closed), raise_seconds= (the reconcile that raises the three issues and
/// starts their analyses) and reconcile_seconds= (a healthy reconcile that lists them, with the number of loaded kinds). Stage,
/// Facts, Followers, QueueSlowReconcile, MarkLog, Reports, PressOf, OutcomeOf, Watch, Timeline, WaitCut and Unstage are for
/// ci/tier3/approve.test.sh, which presses
/// Approve over HTTP on a stack that Stage prepared with many decisions that wait on their tasks, and with a decision and a job whose
/// amounts follow the rows an Approve changes (zz-follow1). One more Approve is pressed while a slow reconcile (the one of
/// ApproveTest, which holds the change item for the reconcile's budget plus a product call's timeout) is queued ahead of it: it
/// must answer applied within the press deadline with its wait for the issue's status not cut. A last Approve is pressed while two
/// slow reconciles are queued ahead of it: it answers no-outcome at the press deadline and is applied when they end, and its press
/// record then reads applied. MarkLog and Reports count the reports of the analysis item from check 3 on, by process: those that
/// waited their whole wait and those a status other than workflow ended. QueueSlowReconcile writes what the
/// change item's and the analysis item's queues hold, Watch (run in a second session while the press is made) writes when the
/// events of that press happened, and Timeline writes the message headers, the errors and warnings that the change item and the
/// analysis item wrote to the event log (Events) and the product's minute task runs around any press, so that a late answer can be
/// placed; one test pins which event log entries Events lists. Stage ends by settling the candidates
/// (ReconcileTest.SettleCandidates), and one test pins that settle: it wipes the real record of the pack-first list
/// (PackFirstListFlowTest.Wipe: the record, its product issue and analyses), settles, and asserts that a recompute and a reconcile
/// after the settle move nothing; it needs the supplied dataset, whose data asks for that record, and leaves the record there when
/// it found it there. WatchUid is the watcher of Watch for a decision that another script made (ci/tier3/stop-buying.test.sh).
Class OcuDocket.Test.Tier3.Flow.ApproveFlowTest Extends %UnitTest.TestCase
{

Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

Parameter Flow = "OcuDocket.Test.Tier3.Flow.DecisionFlowTest";

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The seconds a poll waits at most for an analysis to wait on its task, as DecisionFlowTest does.
Parameter ReadyUntil = 240;

/// The seconds an issue may take to read its final status after the call returned.
Parameter ClosedWithin = 30;

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// The id of the newest press record when the test began: the records after it are the test's own.
Property PressMark As %Integer [ InitialExpression = 0 ];

/// The subjects the plant holds now (a text), or "-" when none is planted.
Property Planted As %String [ InitialExpression = "-" ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Kill ^||ApproveFlowState
    Merge ^||ApproveFlowState = ^OcuDocket.State
    Set sc = $ClassMethod(..#Fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Set sc = $$$OK
    If ..Ready {
        Set sc = ..Unplant()
        Do $ClassMethod(..#Fixture, "DropRows")
        Do $ClassMethod(..#Fixture, "Unload")
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||ApproveFlowState
    }
    Kill ^||ApproveFlowState
    Quit sc
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready {
        Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
        Do ..ForgetEntries()
        // No Approve press record of a test decision is left from an earlier run for this test's Approve to find (Action.PressOf).
        Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = 'OcuDocket.Flow.Approve' AND RestsOn %STARTSWITH ?", "{""uid"":""zz-test-")
        Set ..PressMark = ..LastPressId()
        Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Reset"), "the KPIs and the records start clean")
        Do $$$AssertStatusOK($ClassMethod(..#Fixture, "MakeRows"), "the rows of the plans are made")
    }
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do $ClassMethod(..#Fixture, "Reset")
        Do $ClassMethod(..#Fixture, "DropRows")
        Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH 'zz-test-'")
        Do ..ForgetEntries()
        Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE %ID > ?", ..PressMark)
    }
    Quit $$$OK
}

/// The id of the newest press record, or 0 when there is none.
ClassMethod LastPressId() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(%ID) AS id FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit +result.id
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Plants the plug-in of the test decision, with the extra subjects (a comma separated text), and restarts the change item so that
/// its job loads the package with it. Nothing is done when that plant is the one in place.
Method Plant(subjects As %String = "")
{
    If ..Planted = subjects Quit
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Unplant"), "the plug-ins planted before are removed and the web jobs recycled")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "PlantDecision", subjects), "the test decision's plug-in is planted")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName")), "the change item loads the package with it")
    Set ..Planted = subjects
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-test-decision"])
}

/// Removes the plug-in files and restarts the change item, so that no process holds a package the files no longer match. The status
/// is the fixture's Unplant (the plug-in files and the web jobs' recycle).
Method Unplant() As %Status
{
    Set sc = $ClassMethod(..#Fixture, "Unplant")
    If ..Planted '= "-" Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    Set ..Planted = "-"
    Quit sc
}

/// The node the job of Write answers through.
Parameter Node = "^IRIS.Temp.OcuDocketApproveFlow";

/// The job of Write: writes the open test decision of the uid and leaves its status in the node. This process loaded the Python
/// packages when it started, before the plug-in files were planted, so the bridge refuses it once they exist: a new process makes
/// the call (as DecisionFlowTest does for the plans).
ClassMethod WriteJob(uid As %String, node As %String)
{
    Try {
        Set sc = $ClassMethod(..#Fixture, "Record", uid)
        Set @node@("status") = $Select($$$ISOK(sc): "ok", 1: $System.Status.GetErrorText(sc))
    } Catch exception {
        Set @node@("status") = exception.DisplayString()
    }
    Set @node@("done") = 1
}

/// Writes the open test decision of the uid through a job of its own (see WriteJob) and asserts that it is stored.
Method Write(uid As %String)
{
    Set node = ..#Node
    Kill @node
    Job ##class(OcuDocket.Test.Tier3.Flow.ApproveFlowTest).WriteJob(uid, node)
    Set finished = ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "done", 90)
    Do $$$AssertTrue(finished, "the job answered")
    Do $$$AssertEquals($Get(@node@("status")), "ok", "the open test decision is stored")
    Kill @node
}

/// Writes the open test decision of the subject, has the product raise its issue and run its analysis until it waits on its task,
/// and lists it (the reconcile after the wait). The uid of the decision and of its issue are answered; the issue is empty when
/// something failed, and the failure is asserted.
Method Raise(subject As %String, Output uid As %String, Output issueUid As %String)
{
    Set fixture = ..#Fixture, uid = $Parameter(fixture, "Kind") _ "__" _ subject, issueUid = ""
    Do ..Write(uid)
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertEquals(outcome.Outcome, "applied", "raise: the reconcile is applied")
    Set issues = $ClassMethod(..#Flow, "Issues", $Parameter(fixture, "KpiName"))
    Do $$$AssertEquals(issues.%Size(), 1, "raise: the KPI holds one issue")
    If issues.%Size() '= 1 Quit
    Set issueUid = issues.%Get(0).uid
    Set status = $ClassMethod(..#Flow, "WaitAnalysis", issueUid, "workflow,completed,failed,terminated", ..#ReadyUntil, .waited)
    Do $$$LogMessage("approve_ready_seconds=" _ waited)
    Do $$$AssertEquals(status, "workflow", "the analysis waits on its task: " _ status)
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertEquals(outcome.Outcome, "applied", "listing: the reconcile is applied")
    Set row = $ClassMethod(..#Helpers, "Row", uid, fixture)
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", row.listedAt), "the decision is listed: " _ row.listedAt)
    If status '= "workflow" Set issueUid = ""
}

/// The answer of the POST of the option and the amount to the Approve of the uid through the router, as an object, with its HTTP
/// status code in status. The channel is screen.
ClassMethod Post(uid As %String, optionId As %String, amount As %String, Output status As %String) As %DynamicObject
{
    Set body = {"optionId": (optionId)}
    Do body.%Set("amountShown", amount, $Select(amount = "": "null", 1: "string"))
    Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/decisions/" _ uid _ "/approve", "POST", .httpStatus, .contentType, body.%ToJSON(), "screen")
    Set status = $Extract(httpStatus, 1, 3)
    Quit {}.%FromJSON(text)
}

/// The amount of the option cancel of the test decision.
ClassMethod Amount() As %String
{
    Quit $ClassMethod(..#Fixture, "Amount", "cancel")
}

/// The text that says what the rows of the cancel plan hold: the order, the line it deletes and the line it creates.
ClassMethod Rows(uid As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.ApproveTest).Canon("PurchaseOrder", "zz-test-po-1") _ "|" _ ##class(OcuDocket.Test.Flow.ApproveTest).Canon("PurchaseOrderLine", "zz-test-pol-1") _ "|" _ ##class(OcuDocket.Test.Flow.ApproveTest).Canon("PurchaseOrderLine", uid _ "__2")
}

/// The number of entries in the log.
ClassMethod Entries() As %Integer
{
    Quit ##class(OcuDocket.Store.DecisionLog).Entries().%Size()
}

/// The newest press record.
ClassMethod LastPress() As OcuDocket.Store.Press
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(%ID) AS id FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit ##class(OcuDocket.Store.Press).%OpenId(result.id)
}

/// Asserts that the analysis process reported its result as result says (success or failure) and that it wrote no error to the
/// event log after the mark (no lost report: its wait for the status workflow action triggered neither ran out nor met an issue
/// closed before it read that status; Action.AwaitAction, on the done and the failed path, keeps the reconcile from closing the
/// issue before the process read it). The process ends a moment after the issue closes, so the entry is polled for.
Method AssertAnalysisReported(logMark As %Integer, result As %String = "success")
{
    Set item = "OcuDocket Analysis", flow = ..#Flow
    For tries = 1:1:20 {
        If $ClassMethod(flow, "Logged", logMark, 4, item, "its result is reported as " _ result) >= 1 Quit
        Hang 1
    }
    Do $$$AssertEquals($ClassMethod(flow, "Logged", logMark, 4, item, "its result is reported as " _ result), 1, "the process reported the result once, as a " _ result)
    Do $$$AssertEquals($ClassMethod(flow, "Logged", logMark, 2, item), 0, "and wrote no error to the event log")
    Do $$$AssertEquals($ClassMethod(flow, "Logged", logMark, 2, item, "did not read workflow action triggered"), 0, "in particular no lost report: its wait for workflow action triggered neither ran out nor ended on another status")
}

/// The log entry with the id, or an empty string.
ClassMethod EntryOf(id As %String) As %DynamicObject
{
    Set found = ""
    Set iterator = ##class(OcuDocket.Store.DecisionLog).Entries().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If entry.id = id Set found = entry
    }
    Quit found
}

/// The seconds Stage polls, 5 apart, for every decision to be listed: the product's analyses of many decisions take longer than one.
Parameter StagePolls = 90;

/// The uid of the decision number n (1 or more) of a stage: the subject all for the first, zz-t02 and so on for the others.
ClassMethod StageUid(n As %Integer) As %String
{
    Quit $Parameter(..#Fixture, "Kind") _ "__" _ $Select(n = 1: "all", 1: "zz-t" _ $Translate($Justify(n, 2), " ", "0"))
}

/// The subject of the follower decision and job of a stage, and the number of the lines they follow that a stage holds (the
/// line zz-test-pol-1 and the lines zz-test-lot-1 and zz-test-lot-2).
Parameter FollowSubject = "zz-follow1";

Parameter FollowedLines = 3;

/// The uids a stage with followers has besides its numbered decisions: the follower decision, and the jobs all and the follower.
ClassMethod FollowDecisionUid() As %String
{
    Quit $Parameter(..#Fixture, "Kind") _ "__" _ ..#FollowSubject
}

ClassMethod FollowJobUid(subject As %String) As %String
{
    Quit $Parameter(..#Fixture, "JobKind") _ "__" _ subject
}

/// For ci/tier3/approve.test.sh: brings a stack to the state in which count test decisions wait on their tasks and are listed. It
/// saves the install's record and state and whether the reconciler ran in ^OcuDocketTierApprove, loads the fixture (which pauses the
/// reconciler), makes the rows of the plans, writes the decisions (before the plant, because this process loaded the Python packages
/// already), plants the test decision's plug-in with the subjects of the decisions after the first, restarts the change item, and
/// sends a reconcile every 5 seconds until every decision is listed (or StagePolls polls have passed), and then settles the candidates
/// (ReconcileTest.SettleCandidates), so that the first Approve's recompute raises no record of its own. With followers 1 the stage
/// holds the follower decision zz-follow1 and the test job's records all and zz-follow1 as well (the job's lines made), planted
/// through both plug-ins, and waits for them to be listed too: their amounts follow the lines zz-test-pol-1, zz-test-lot-1 and
/// zz-test-lot-2, which the Approve of the first decision (zz-test-pol-1) changes. The answer is an error that says what failed.
/// Unstage puts everything back.
ClassMethod Stage(count As %Integer, followers As %Boolean = 0) As %Status
{
    Do ..ForgetEntries()
    Kill ^OcuDocketTierApprove
    Merge ^OcuDocketTierApprove("config") = ^OcuDocket.Config
    Merge ^OcuDocketTierApprove("state") = ^OcuDocket.State
    Set item = $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
    Set ^OcuDocketTierApprove("reconciler") = ##class(OcuDocket.Product.Production).IsItemRunning(item)
    Set fixture = ..#Fixture
    Set sc = $ClassMethod(fixture, "Load")
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "MakeRows")
    If $$$ISOK(sc) && followers Set sc = $ClassMethod(fixture, "MakeJobRows", ..#FollowSubject)
    Set subjects = "", total = 0
    For n = 1:1:count {
        If n > 1 Set subjects = subjects _ $Select(subjects = "": "", 1: ",") _ $Piece(..StageUid(n), "__", 2)
        Set total = total + 1, listedUid(total) = ..StageUid(n)
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Record", ..StageUid(n))
    }
    If followers {
        Set subjects = subjects _ $Select(subjects = "": "", 1: ",") _ ..#FollowSubject
        Set decisionItem = $ClassMethod(fixture, "FollowItem", $ClassMethod(fixture, "DecisionItem"), ..#FollowedLines)
        Set jobItem = $ClassMethod(fixture, "FollowItem", $ClassMethod(fixture, "JobItem"), ..#FollowedLines)
        Set total = total + 1, listedUid(total) = ..FollowDecisionUid()
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", listedUid(total), $Parameter(fixture, "Kind"), "open", decisionItem)
        Set total = total + 1, listedUid(total) = ..FollowJobUid("all")
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", listedUid(total), $Parameter(fixture, "JobKind"), "open", $ClassMethod(fixture, "JobItem"), "jobs")
        Set total = total + 1, listedUid(total) = ..FollowJobUid(..#FollowSubject)
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", listedUid(total), $Parameter(fixture, "JobKind"), "open", jobItem, "jobs")
    }
    If $$$ISOK(sc) Set sc = $Select(followers: $ClassMethod(fixture, "Plant", subjects, ..#FollowSubject), 1: $ClassMethod(fixture, "PlantDecision", subjects))
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $$$ISERR(sc) Quit sc
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures($Select(followers: ["zz-test-decision", "zz-test-job"], 1: ["zz-test-decision"]))
    For poll = 1:1:..#StagePolls {
        Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sent)
        If $$$ISERR(sent) Quit
        Set listed = 0
        For n = 1:1:total {
            Set row = $ClassMethod(..#Helpers, "Row", listedUid(n), fixture)
            If row.listedAt '= "" Set listed = listed + 1
        }
        If listed = total Quit
        Hang 5
    }
    If $$$ISERR(sent) Quit sent
    If listed < total Quit $$$ERROR($$$GeneralError, "Only " _ listed _ " of " _ total _ " items were listed after " _ (..#StagePolls * 5) _ " seconds.")
    Set sc = $ClassMethod(..#Helpers, "SettleCandidates")
    If $$$ISERR(sc) Quit sc
    Set ^OcuDocketTierApprove("headerMark") = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Quit $$$OK
}

/// Deletes the entries of the log that name a decision of the test kind.
ClassMethod ForgetEntries()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Decision %STARTSWITH ?", $Parameter(..#Fixture, "Kind") _ "__")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// For ci/tier3/approve.test.sh: compiles the slow reconcile (ApproveTest's fixture, which holds the change item for Budget plus
/// the product call's timeout) once and queues count instances of it (one for check 5, two for check 6), after saving the event
/// log's newest id for WaitCut, the newest message header id (queueMark) and the newest press record id (pressMark) for Watch. It
/// first waits for the reconciles the earlier Approves queued since Stage (RecomputeTest.Settle), so the slow reconciles are the
/// only commands ahead of the next press. Writes one line RES queue <item> <n> <class>:<status>,... for the change item and for the
/// analysis item (the messages that are created, queued or delivered, in id order, once the slow reconciles are queued), and RES
/// queued ok, or the error.
ClassMethod QueueSlowReconcile(count As %Integer = 1)
{
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(+$Get(^OcuDocketTierApprove("headerMark")))
    Set class = $Parameter("OcuDocket.Test.Flow.ApproveTest", "SlowCommand"), fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", class, $ClassMethod(fixture, "Source", "OcuDocket.Test.Flow.ApproveTest", "SlowSource", class, "", "0"))
    Set ^OcuDocketTierApprove("logMark") = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocketTierApprove("queueMark") = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set ^OcuDocketTierApprove("pressMark") = ..LastPressId()
    For queued = 1:1:count {
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.Gate).Queue($ClassMethod(class, "%New"))
    }
    Do ..WriteQueue($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    Do ..WriteQueue($Parameter("OcuDocket.Ops.AnalysisItem", "ItemName"))
    Write !, "RES queued ", $Select($$$ISOK(sc): "ok", 1: $System.Status.GetErrorText(sc))
}

/// For ci/tier3/approve.test.sh: saves the event log's newest id in ^OcuDocketTierApprove("threeMark"), the mark of Reports, before
/// check 3's wait for second 58.5 of a minute (up to 60 seconds) and its presses.
ClassMethod MarkLog()
{
    Set ^OcuDocketTierApprove("threeMark") = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
}

/// For ci/tier3/approve.test.sh: writes RES reports <full> <ended>, from the errors the analysis item wrote to the event log since
/// MarkLog, counted by process (a report writes its error once itself and once more when its process ends with it): <full> counts
/// the processes whose error says the issue did not read workflow action triggered within its seconds (a report that waited its
/// whole wait), <ended> those whose error says it did not read it because of the status it read (a report that ended at once,
/// Analysis.Report). A count that cannot be read is written as ?.
ClassMethod Reports()
{
    Set mark = +$Get(^OcuDocketTierApprove("threeMark")), item = $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName")
    Write !, "RES reports ", ..ReportsLike(mark, item, "did not read workflow action triggered within"), " ", ..ReportsLike(mark, item, "did not read workflow action triggered: it reads")
}

/// The number of processes of the item that wrote an error after the mark that contains the text, or ? when it cannot be read.
ClassMethod ReportsLike(mark As %Integer, item As %String, text As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(DISTINCT SessionId) AS n FROM Ens_Util.Log WHERE ID > ? AND Type = 2 AND ConfigName = ? AND Text [ ?", mark, item, text)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit "?"
    Quit +result.n
}

/// Writes RES queue <item> <n> <class>:<status>,...: the messages to the item that are created, queued or delivered (status 1, 2
/// or 3), in id order, each with the short name of its body's class. A read that fails is written as the error.
ClassMethod WriteQueue(item As %String)
{
    Set classes = "", total = 0
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MessageBodyClassName, Status FROM Ens.MessageHeader WHERE TargetConfigName = ? AND Status IN (1, 2, 3) ORDER BY ID", item)
    If result.%SQLCODE < 0 {
        Write !, "RES queue ", item, " ? SQLCODE ", result.%SQLCODE
        Quit
    }
    While result.%Next() {
        Set total = total + 1
        Set classes = classes _ $Select(classes = "": "", 1: ",") _ $Piece(result.%GetData(1), ".", *) _ ":" _ result.%GetData(2)
    }
    Write !, "RES queue ", item, " ", total, " ", $Select(classes = "": "-", 1: classes)
}

/// The id of the newest press record of the Approve of the decision with the uid whose id is after the mark, or an empty string.
ClassMethod PressOf(uid As %String, mark As %Integer = 0) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 ID FROM OcuDocket_Store.Press WHERE ID > ? AND Command = ? AND RestsOn %STARTSWITH ? ORDER BY ID DESC", mark, "OcuDocket.Flow.Approve", "{""uid"":""" _ uid _ """")
    If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
    If 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// The outcome of the press record with the id, or an empty string when it holds none.
ClassMethod OutcomeOf(id As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT Outcome FROM OcuDocket_Store.Press WHERE ID = ?", id)
    If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
    If 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// The seconds, with three decimals, that have passed since the ticks of Core.Clock.Ticks.
ClassMethod Offset(ticks As %Numeric) As %String
{
    Quit $Justify(##class(OcuDocket.Flow.Press).Since(ticks), 0, 3)
}

/// For ci/tier3/approve.test.sh, started in a session of its own just before the press of the decision number n: polls every 0.1
/// second, for at most the seconds, timed by Core.Clock.Ticks. Its zero is the first poll that sees the press record of the
/// decision (an id after the pressMark that QueueSlowReconcile saved). It writes RES watch press 0.000 <id> and then, for each
/// event, one line RES watch <event> <offset> [<detail>] at the first poll that sees it, the offset being the seconds after zero:
/// approve-start (a message of the Approve command to the change item, delivered or completed, after the queueMark), settled
/// (the candidate reads settled: the wait for the issue starts), left-workflow (the issue's status is no longer the workflow
/// one after it was; detail: the status, with _ for each space; left-workflow-unseen when the first read already was another
/// status), outcome (the press record holds one; detail: the outcome) and closed (the issue reads closed). It stops once outcome
/// and closed are seen, or when the seconds have passed, and writes RES watch end <offset> (- before zero). A read that fails
/// is written as RES watch error <text>, and the poll goes on.
ClassMethod Watch(n As %Integer, seconds As %Integer = 75)
{
    Do ..WatchUid(..StageUid(n), +$Get(^OcuDocketTierApprove("pressMark")), +$Get(^OcuDocketTierApprove("queueMark")), seconds)
}

/// The watcher of Watch for the decision with the uid: the pressMark is the id of the newest press record (LastPressId) and the
/// queueMark the newest message header (RecomputeTest.HeaderMark), both read before the press. It writes the same RES watch lines.
/// With announce, it sets ^OcuDocketTierApprove("watching") before its first poll, so that a script can start the press once the
/// watcher is polling (the zero of its offsets is the first poll that sees the press record).
ClassMethod WatchUid(uid As %String, pressMark As %Integer, queueMark As %Integer, seconds As %Integer = 75, announce As %Boolean = 0)
{
    If announce Set ^OcuDocketTierApprove("watching") = 1
    Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    Set inWorkflow = $Parameter("OcuDocket.Product.Issues", "InWorkflow"), closed = $Parameter("OcuDocket.Product.Issues", "Closed")
    Set begun = ##class(OcuDocket.Core.Clock).Ticks()
    Set zero = "", pressId = "", sawWorkflow = 0, lastError = ""
    While ##class(OcuDocket.Flow.Press).Since(begun) <= seconds {
        Try {
            If zero = "" {
                Set pressId = ..PressOf(uid, pressMark)
                If pressId '= "" {
                    Set zero = ##class(OcuDocket.Core.Clock).Ticks()
                    Write !, "RES watch press 0.000 ", pressId
                }
            }
            If zero '= "" {
                If '$Data(seen("approve-start")) {
                    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE ID > ? AND MessageBodyClassName = ? AND TargetConfigName = ? AND Status IN (3, 9)", queueMark, "OcuDocket.Flow.Approve", changes)
                    If result.%Next() && (+result.n > 0) {
                        Set seen("approve-start") = 1
                        Write !, "RES watch approve-start ", ..Offset(zero)
                    }
                }
                Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
                If '$Data(seen("settled")) && (row.state = "settled") {
                    Set seen("settled") = 1
                    Write !, "RES watch settled ", ..Offset(zero)
                }
                If row.issueUid '= "" {
                    Set status = ##class(OcuDocket.Product.Issues).StatusOf(row.issueUid)
                    If (status = inWorkflow) && '$Data(seen("left-workflow")) Set sawWorkflow = 1
                    If (status '= "") && (status '= inWorkflow) && '$Data(seen("left-workflow")) {
                        Set seen("left-workflow") = 1
                        Write !, "RES watch left-workflow", $Select(sawWorkflow: "", 1: "-unseen"), " ", ..Offset(zero), " ", $Translate(status, " ", "_")
                    }
                    If (status = closed) && '$Data(seen("closed")) {
                        Set seen("closed") = 1
                        Write !, "RES watch closed ", ..Offset(zero)
                    }
                }
                If '$Data(seen("outcome")) {
                    Set outcome = ..OutcomeOf(pressId)
                    If outcome '= "" {
                        Set seen("outcome") = 1
                        Write !, "RES watch outcome ", ..Offset(zero), " ", outcome
                    }
                }
            }
        } Catch exception {
            Set text = $Translate(exception.DisplayString(), $Char(13, 10), "  ")
            If text '= lastError Write !, "RES watch error ", text
            Set lastError = text
        }
        If $Data(seen("outcome")) && $Data(seen("closed")) Quit
        Hang 0.1
    }
    Write !, "RES watch end ", $Select(zero = "": "-", 1: ..Offset(zero))
}

/// For ci/tier3/approve.test.sh: writes RES cut <n>, the number of warnings that the issue of the decision number n still read
/// workflow when its wait was cut (Action.AwaitAction), written since QueueSlowReconcile. It writes RES cut ? when the count says
/// nothing: the decision's candidate has no issue, or its newest Approve press record holds no outcome (the Approve has not ended,
/// so it may not have run its wait yet).
ClassMethod WaitCut(n As %Integer)
{
    Set row = $ClassMethod(..#Helpers, "Row", ..StageUid(n), ..#Fixture)
    Set unknown = (row.issueUid = "")
    If 'unknown {
        Try {
            Set id = ..PressOf(..StageUid(n))
            Set unknown = (id = "") || (..OutcomeOf(id) = "")
        } Catch {
            Set unknown = 1
        }
    }
    Write !, "RES cut ", $Select(unknown: "?", 1: ##class(OcuDocket.Test.Flow.RecomputeTest).Logged(+$Get(^OcuDocketTierApprove("logMark")), "The issue " _ row.issueUid _ " still reads workflow when"))
}

/// The seconds since the start of the day zero of the Horolog clock, with fractions, of a time stamp of the message headers
/// ("2026-12-13 07:35:25.711", UTC), or an empty string for an empty stamp. A stored instant is converted here, never read from
/// the clock.
ClassMethod Seconds(stamp As %String) As %Numeric
{
    If stamp = "" Quit ""
    Set horolog = $ZDateTimeH(stamp, 3, 1)
    Quit $Piece(horolog, ",", 1) * 86400 + $Piece(horolog, ",", 2)
}

/// The time stamp, with three decimals, of the seconds that Seconds counts.
ClassMethod Stamp(seconds As %Numeric) As %String
{
    Set days = seconds \ 86400
    Quit $ZDateTime(days _ "," _ (seconds - (days * 86400)), 3, 1, 3)
}

/// The offset, with three decimals, of the seconds that Seconds counts from the zero, or - for an empty time.
ClassMethod Since(seconds As %Numeric, zero As %Numeric) As %String
{
    Quit $Select(seconds = "": "-", 1: $Justify(seconds - zero, 0, 3))
}

/// The runs of the product's minute task (SC.Tasks.MasterTask, in the task manager's history of %SYS) that started at or after
/// the seconds from, as runs(<start seconds>) = <finish seconds> ("" for a finish that reads 0 or empty), on the scale of Seconds
/// (UTC). The history holds a run once it has ended, so a run still going when it is read is not listed. The namespace is put
/// back, and a failed read is written as RES error task history <text>.
ClassMethod TaskRuns(from As %Numeric, Output runs)
{
    New $NAMESPACE
    Kill runs
    Set original = $NAMESPACE
    Try {
        Set task = ##class(OcuDocket.Test.Product.MinuteTask).Id()
        If task '= "" {
            Set $NAMESPACE = "%SYS"
            Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 200 LastStarted, LastFinished FROM %SYS_Task.History WHERE Task = ? ORDER BY ID DESC", task)
            While result.%Next() {
                Set started = $System.Util.LocalWithZTIMEZONEtoUTC(result.%GetData(1))
                Set startSeconds = $Piece(started, ",", 1) * 86400 + $Piece(started, ",", 2)
                If startSeconds < from Quit
                Set finished = result.%GetData(2), finishSeconds = ""
                If (finished '= "") && (finished '= 0) {
                    Set finished = $System.Util.LocalWithZTIMEZONEtoUTC(finished)
                    Set finishSeconds = $Piece(finished, ",", 1) * 86400 + $Piece(finished, ",", 2)
                }
                Set runs(startSeconds) = finishSeconds
            }
        }
    } Catch exception {
        Set $NAMESPACE = original
        Kill runs
        Write !, "RES error task history ", $Translate(exception.DisplayString(), $Char(13, 10), "  ")
    }
}

/// The errors and warnings that the change item and the analysis item wrote to the event log from the seconds start to the seconds
/// end (the scale of Seconds, UTC), oldest first, at most 100, as lines[1..n] with n in lines: event <offset> <Analysis|Changes>
/// <error|warning> <session> <text> for each, the offset in seconds after the zero (Since) and the session - when the entry has
/// none; the text has its line breaks changed to spaces, any NUL removed (a NUL makes a reader of the output take it for binary), and
/// is cut at 200 characters. Information entries, the entries of other items and the entries outside the window are not listed. A
/// failed read gives the one line error event log <text>.
ClassMethod Events(start As %Numeric, end As %Numeric, zero As %Numeric, Output lines)
{
    Set lines = 0
    Try {
        Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName"), analysis = $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName")
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 100 ID, TimeLogged, ConfigName, Type, SessionId, Text FROM Ens_Util.Log WHERE ConfigName IN (?, ?) AND Type IN (2, 3) AND TimeLogged >= ? AND TimeLogged <= ? ORDER BY TimeLogged, ID", changes, analysis, ..Stamp(start), ..Stamp(end))
        If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
        While result.%Next() {
            Set session = result.%GetData(5), text = $Translate(result.%GetData(6), $Char(13, 10, 0), "  ")
            Set lines = lines + 1
            Set lines(lines) = "event " _ ..Since(..Seconds(result.%GetData(2)), zero) _ " " _ $Select(result.%GetData(3) = analysis: "Analysis", 1: "Changes") _ " " _ $Select(result.%GetData(4) = 2: "error", 1: "warning") _ " " _ $Select(session = "": "-", 1: session) _ " " _ $Extract(text, 1, 200)
        }
    } Catch exception {
        Kill lines
        Set lines = 1
        Set lines(1) = "error event log " _ $Translate(exception.DisplayString(), $Char(13, 10), "  ")
    }
}

/// For ci/tier3/approve.test.sh: writes the timeline of the newest Approve press of the decision with the uid, from the message
/// headers. Its zero is the creation of the FullNameLookup message the press sent right after its record was written. It writes
/// one line RES line <created> <changed> <source>-><target> <class> s<status> for each message to or from the change item or the
/// analysis item that was created from 40 seconds before zero to the completion of the Approve of the press (its status 9; 60
/// seconds after zero when it has not completed), in id order, the times in seconds after zero. <changed> is the header's
/// TimeProcessed, which the product stamps at every status change: the completion for s9, the queueing or the delivery for a
/// message still waiting (s2, s3), and - when it has none. It writes one line RES task <start> <finish> for each run of the
/// product's minute task that started in the same window, in whole seconds of the task history. It writes one line RES event ...
/// for each error and warning of the two items in the same window (Events), before the task lines. An error is written as
/// RES error <text>.
ClassMethod Timeline(uid As %String)
{
    Try {
        Set pressId = ..PressOf(uid)
        If pressId = "" {
            Write !, "RES error no press record of ", uid
            Return
        }
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 h.TimeCreated FROM Ens.MessageHeader h JOIN OcuDocket_Flow.FullNameLookup b ON h.MessageBodyId = b.ID WHERE h.MessageBodyClassName = ? AND b.Target = ? ORDER BY h.ID", "OcuDocket.Flow.FullNameLookup", pressId)
        If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
        If 'result.%Next() {
            Write !, "RES error no FullNameLookup message of the press record ", pressId
            Return
        }
        Set zero = ..Seconds(result.%GetData(1)), end = zero + 60
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 h.TimeProcessed, h.Status FROM Ens.MessageHeader h JOIN OcuDocket_Flow.Approve b ON h.MessageBodyId = b.ID WHERE h.MessageBodyClassName = ? AND b.PressId = ? ORDER BY h.ID DESC", "OcuDocket.Flow.Approve", pressId)
        If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
        If result.%Next() && (result.%GetData(2) = 9) && (result.%GetData(1) '= "") Set end = ..Seconds(result.%GetData(1))
        Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName"), analysis = $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName")
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT h.TimeCreated, h.TimeProcessed, h.SourceConfigName, h.TargetConfigName, h.MessageBodyClassName, h.Status FROM Ens.MessageHeader h WHERE (h.TargetConfigName IN (?, ?) OR h.SourceConfigName IN (?, ?)) AND h.TimeCreated >= ? AND h.TimeCreated <= ? ORDER BY h.ID", changes, analysis, changes, analysis, ..Stamp(zero - 40), ..Stamp(end))
        If result.%SQLCODE < 0 Throw ##class(%Exception.SQL).CreateFromSQLCODE(result.%SQLCODE, result.%Message)
        While result.%Next() {
            Set source = result.%GetData(3), target = result.%GetData(4)
            Write !, "RES line ", ..Since(..Seconds(result.%GetData(1)), zero), " ", ..Since(..Seconds(result.%GetData(2)), zero), " ", $Select(source = "": "-", 1: source), "->", $Select(target = "": "-", 1: target), " ", $Piece(result.%GetData(5), ".", *), " s", result.%GetData(6)
        }
        Do ..Events(zero - 40, end, zero, .lines)
        For place = 1:1:lines {
            Write !, "RES ", lines(place)
        }
        Do ..TaskRuns(zero - 40, .runs)
        Set start = ""
        For {
            Set start = $Order(runs(start))
            If (start = "") || (start > end) Quit
            Write !, "RES task ", ..Since(start, zero), " ", ..Since(runs(start), zero)
        }
    } Catch exception {
        Write !, "RES error ", $Translate(exception.DisplayString(), $Char(13, 10), "  ")
    }
}

/// For ci/tier3/approve.test.sh: writes one line RES <uid> <state> <issue status> <entries of the decision> <channel of the newest
/// one> for each decision of the comma separated text.
ClassMethod Facts(uids As %String)
{
    For place = 1:1:$Length(uids, ",") {
        Set uid = $Piece(uids, ",", place)
        Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
        Set count = 0, channel = "-"
        Set entries = ##class(OcuDocket.Store.DecisionLog).Entries()
        Set iterator = entries.%GetIterator()
        While iterator.%GetNext(.index, .entry) {
            If entry.decision = uid {
                If count = 0 Set channel = entry.channel _ "/" _ entry.result
                Set count = count + 1
            }
        }
        Write !, "RES ", uid, " ", row.state, " ", $Select(row.issueUid = "": "-", 1: $Translate(##class(OcuDocket.Product.Issues).StatusOf(row.issueUid), " ", "_")), " ", count, " ", channel
    }
}

/// For ci/tier3/approve.test.sh: writes one line RES follow <lines of the followed ones in the data> <stored money at risk of the
/// follower decision> <stored amount of the follower job> after a Stage with followers, for the failure text of the script (the
/// served figures are the ones the script checks).
ClassMethod Followers()
{
    Set present = 0
    For uid = "zz-test-pol-1", "zz-test-lot-1", "zz-test-lot-2" {
        If $ClassMethod(..#Fixture, "Held", "PurchaseOrderLine", uid) '= "" Set present = present + 1
    }
    Write !, "RES follow ", present, " ", ..StoredAmount(..FollowDecisionUid(), "moneyAtRisk"), " ", ..StoredAmount(..FollowJobUid(..#FollowSubject), "amount")
}

/// The stored figure of the record of the uid (the key of its detail), or ? when it cannot be read.
ClassMethod StoredAmount(uid As %String, key As %String) As %String
{
    Set amount = "?"
    Try {
        Set detail = $ClassMethod("OcuDocket.Test.Ops.StepOneDeclarationsTest", "SqlRow", $Parameter(..#Fixture, "Object"), "detail", uid).detail
        Set amount = {}.%FromJSON(detail).%Get(key)
    } Catch {
        Set amount = "?"
    }
    Quit amount
}

/// For ci/tier3/approve.test.sh: puts back what Stage changed: the plug-in file and the change item, the rows, the fixture's KPI,
/// issues, records and classes, the install's record and state, the minimum days the fixture held (ReleaseMinimum, from any
/// session), and the reconciler when it ran. Everything is put back all the same; the status is the fixture's Unplant (the plug-in
/// file and the web jobs' recycle).
ClassMethod Unstage() As %Status
{
    Set fixture = ..#Fixture
    Set sc = $ClassMethod(fixture, "Unplant")
    Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove($Parameter("OcuDocket.Test.Flow.ApproveTest", "SlowCommand"))
    Do $ClassMethod(fixture, "DropJobRows")
    Do $ClassMethod(fixture, "DropRows")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH 'zz-test-'")
    Do $ClassMethod(fixture, "Detach")
    Do ..ForgetEntries()
    If $Data(^OcuDocketTierApprove("config")) {
        Kill ^OcuDocket.Config
        Merge ^OcuDocket.Config = ^OcuDocketTierApprove("config")
    }
    If $Data(^OcuDocketTierApprove("state")) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^OcuDocketTierApprove("state")
    }
    Do $ClassMethod(fixture, "ReleaseMinimum")
    If $Get(^OcuDocketTierApprove("reconciler")) Do ##class(OcuDocket.Product.Production).StartItem($Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName"))
    Kill ^OcuDocketTierApprove
    Quit sc
}

Method TestAnApprovedDecisionIsAppliedLoggedSettledAndItsIssueCloses()
{
    If '..Guard() Quit
    Do ..Plant()
    Do ..Raise("all", .uid, .issueUid)
    If issueUid = "" Quit
    // A press that a refusal command ended while the issue still waits in the workflow: refused internal, never matched later.
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Begin("Zz Flow", "screen", "OcuDocket.Flow.Approve", {"uid": (uid), "optionId": "cancel", "amountShown": (..Amount())}.%ToJSON(), "[]", .refusedId), "a press record is written")
    Set refusal = ##class(OcuDocket.Flow.Refusal).%New()
    Set refusal.Target = refusedId, refusal.IssueUid = issueUid
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Gate).Send(refusal, .refused, 60), "the refusal command is sent through the gate")
    Set stale = ##class(OcuDocket.Store.Press).%OpenId(refusedId)
    Do $$$AssertEquals(stale.Outcome _ "|" _ stale.Code, "refused|internal", "the record is ended refused with internal while the issue still reads workflow")
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Do $$$AssertEquals(row.state, "open", "the decision stays open")
    Do $$$AssertTrue(row.listedAt '= "", "and listed")
    // The Approve through the area.
    Set mark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "HeaderMark"), logMark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "LogMark")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Do $$$AssertEquals(..Rows(uid), "open|open|absent", "the rows are as the test made them")
    Set answer = ..Post(uid, "cancel", ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.outcome, "200|applied", "the Approve is answered applied: " _ $Extract(answer.%ToJSON(), 1, 300))
    Do $$$AssertEquals(answer.data.sentence, "You canceled 172 lines.", "with the sentence of the kind")
    Do $$$AssertEquals(answer.data.effect.%Size() _ "|" _ answer.data.effect.%Get(0).name, "1|Value on order for covered parts", "and the effect as stated")
    Do $$$AssertEquals(answer.data.remaining, "No decision is left.", "no decision is left")
    Do $$$AssertTrue($Match(answer.data.logEntry, "log-[0-9]{4,}"), "the entry is named: " _ answer.data.logEntry)
    Do $$$AssertEquals(+$Piece(answer.data.stateVersion, "-", 2), number + 1, "the version is the one the Approve moved to: " _ answer.data.stateVersion)
    Do $$$AssertEquals($Extract(answer.data.moved.%ToJSON(), 1, 1), "[", "the figures that moved are a list")
    // No KPI of the test kind moves under the cancel plan on this fixture (measured: moved is []), so only the shape is asserted.
    Do $$$AssertEquals(..Rows(uid), "canceled|absent|open", "the plan was applied")
    Do $$$AssertEquals($ClassMethod(..#Flow, "WaitIssue", issueUid, "closed", ..#ClosedWithin, .polls), "closed", "the issue ends closed")
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Do $$$AssertEquals(row.state, "settled", "the candidate is settled")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record, .logId), "it holds the copy")
    Do $$$AssertEquals(logId _ "|" _ copy.state _ "|" _ copy.chosenOption _ "|" _ copy.channel, answer.data.logEntry _ "|settled|cancel|screen", "settled, with the choice and the channel of the press")
    Set press = ..LastPress()
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Channel _ "|" _ press.LogEntry, "applied|screen|" _ logId, "the press record is applied and holds the entry")
    Do $$$AssertEquals(press.StateVersion, answer.data.stateVersion, "the press record holds the version of the answer")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(refusedId).LogEntry, "", "the refused record was not filled")
    Do $$$AssertTrue($ClassMethod("OcuDocket.Test.Flow.ChangesTest", "SentSince", mark, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued")
    Do ..AssertAnalysisReported(logMark)
    // A second Approve of the applied decision is refused and nothing is logged.
    Set entries = ..Entries(), number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set answer = ..Post(uid, "cancel", ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "a second Approve is refused with not-open")
    Do $$$AssertEquals(..Entries(), entries, "and nothing is logged")
    Do $$$AssertEquals(..Rows(uid), "canceled|absent|open", "nor is a row changed")
}

Method TestALeaveAsIsChangesNoRowAndIsSettledAndLogged()
{
    If '..Guard() Quit
    Do ..Plant()
    Do ..Raise("all", .uid, .issueUid)
    If issueUid = "" Quit
    Set entries = ..Entries()
    Set logMark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "LogMark")
    // No amount is checked for a leave-as-is: an amount shown is no reason to refuse it.
    Set answer = ..Post(uid, "keep", "5.00", .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.outcome, "200|applied", "the leave-as-is is answered applied: " _ $Extract(answer.%ToJSON(), 1, 300))
    Do $$$AssertEquals(answer.data.sentence, "You kept everything on order. Nothing was changed.", "with the sentence of the kind")
    Do $$$AssertEquals(answer.data.moved.%ToJSON(), "[]", "no figure moved")
    Do $$$AssertEquals(..Rows(uid), "open|open|absent", "no row of the data API changed")
    Do $$$AssertEquals($ClassMethod(..#Flow, "WaitIssue", issueUid, "closed", ..#ClosedWithin, .polls), "closed", "the issue ends closed")
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Do $$$AssertEquals(row.state, "settled", "the candidate is settled")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..EntryOf(answer.data.logEntry)
    Do $$$AssertTrue($IsObject(entry), "the entry the answer names is in the log")
    If $IsObject(entry) Do $$$AssertEquals(entry.result _ "|" _ entry.effect _ "|" _ entry.decision, "done|Nothing was changed.|" _ uid, "it is done, says nothing was changed and is this decision's")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record, .logId), "the decision's settled entry holds a copy")
    Do $$$AssertEquals(logId _ "|" _ copy.state, answer.data.logEntry _ "|settled", "and it is the entry this test wrote")
    Do ..AssertAnalysisReported(logMark)
}

/// (Story 32.1, AC 3) A decision whose issue the product closed as no longer valid, which the reconcile raised again (the same
/// issue, a second analysis that waits on its task), is approved through the whole chain: the leave-as-is is answered applied, the
/// analysis process reports its result, the issue ends closed with the resolution bpl, the candidate is settled and no analysis of
/// the issue is left uncompleted. The product's close is made as ReraiseTest.Force makes it.
Method TestADecisionTheReconcileRaisedAgainIsApprovedThroughTheWholeChain()
{
    If '..Guard() Quit
    Do ..Plant()
    Do ..Raise("all", .uid, .issueUid)
    If issueUid = "" Quit
    Set fixture = ..#Fixture
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetState", uid, "settled"), "the record is kept from the KPI")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube is built without it")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise($Parameter(fixture, "KpiName")), "the product works the KPI's issues")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetState", uid, "open"), "the record is open again, and still listed")
    If '$$$AssertTrue(##class(OcuDocket.Product.Issues).ClosedByProduct(issueUid), "the product closed the issue as no longer valid") Quit
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the reconcile that raises it again is applied")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issueUid), 2, "the same issue is analyzed again")
    Set status = $ClassMethod(..#Flow, "WaitAnalysis", issueUid, "workflow,completed,failed,terminated", ..#ReadyUntil, .waited)
    Do $$$AssertEquals(status, "workflow", "its new analysis waits on its task: " _ status)
    Set row = $ClassMethod(..#Helpers, "Row", uid, fixture)
    Do $$$AssertEquals(row.state _ "|" _ row.issueUid, "open|" _ issueUid, "the decision is open and holds the same issue")
    Do $$$AssertTrue(row.listedAt '= "", "and it is still listed")
    Set logMark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "LogMark")
    Set answer = ..Post(uid, "keep", "5.00", .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.outcome, "200|applied", "the leave-as-is is answered applied: " _ $Extract(answer.%ToJSON(), 1, 300))
    Do $$$AssertEquals($ClassMethod(..#Flow, "WaitIssue", issueUid, "closed", ..#ClosedWithin, .polls), "closed", "the issue ends closed")
    Set facts = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issueUid)
    Do $$$AssertEquals(facts.status _ "|" _ facts.resolutionType, "closed|bpl", "closed by the decision's report")
    Set row = $ClassMethod(..#Helpers, "Row", uid, fixture)
    Do $$$AssertEquals(row.state, "settled", "the candidate is settled")
    Set left = -1
    For poll = 1:1:..#ClosedWithin {
        Set left = ##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issueUid)
        If left = 0 Quit
        Hang 1
    }
    Do $$$AssertEquals(left, 0, "no analysis of the issue is left uncompleted")
    Do ..AssertAnalysisReported(logMark)
}

Method TestAPlanTheDataApiRefusesLeavesNoRowFailsTheDecisionAndSpendsItsIssue()
{
    If '..Guard() Quit
    Do ..Plant("zz-break")
    Do ..Raise("zz-break", .uid, .issueUid)
    If issueUid = "" Quit
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issueUid), 1, "one analysis of the decision's issue is uncompleted before the press")
    Set entries = ..Entries()
    Set logMark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "LogMark")
    Set answer = ..Post(uid, "cancel", ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.outcome, "200|failed", "the Approve is answered failed: " _ $Extract(answer.%ToJSON(), 1, 300))
    Do $$$AssertEquals(answer.data.sentence, ##class(OcuDocket.Text.Renderer).Render("items.failed.decision-action"), "with the failure sentence")
    Do $$$AssertEquals(answer.data.effect.%ToJSON() _ "|" _ answer.data.moved.%ToJSON(), "[]|[]", "no effect and no figure")
    Do $$$AssertEquals(..Rows(uid), "open|open|absent", "no row changed: the rows written were put back")
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ##class(OcuDocket.Store.DecisionLog).Entries().%Get(0)
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "failed|The action failed. Nothing was changed.", "it is failed, and says nothing was changed")
    Do $$$AssertEquals(answer.data.logEntry, entry.id, "and the press names it")
    // The failed path queues a reconcile, which may close the spent issue: the issue leaves workflow as workflow action error or closed.
    Set issueStatus = "", error = ##class(OcuDocket.Product.Issues).#ActionError, closed = ##class(OcuDocket.Product.Issues).#Closed
    For polls = 0:1:(..#ClosedWithin * 2) {
        Set issueStatus = ##class(OcuDocket.Product.Issues).StatusOf(issueUid)
        If (issueStatus = error) || (issueStatus = closed) Quit
        Hang 0.5
    }
    Do $$$AssertTrue((issueStatus = error) || (issueStatus = closed), "the product's issue reads workflow action error or closed, not workflow: " _ issueStatus)
    Do ..AssertAnalysisReported(logMark, "failure")
    // The product's call took the task, so the process ends by itself, whatever the Approve answered.
    For tries = 1:1:..#ClosedWithin {
        If ##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issueUid) = 0 Quit
        Hang 1
    }
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issueUid), 0, "a failed Approve leaves no analysis of the decision's issue uncompleted")
    Set item = ##class(OcuDocket.Test.Api.DecisionsAreaTest).Get("/v1/decisions/" _ uid, .got)
    Do $$$AssertEquals(got _ "|" _ item.data.state _ "|" _ item.data.cause, "200|failed|action", "the decision is served as failed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Lists).Remaining(##class(OcuDocket.Api.Area).Context()), "No decision is left.", "and it is not counted as a decision left")
    Set entries = ..Entries()
    Set answer = ..Post(uid, "cancel", ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "a second Approve is refused with not-open")
    Do $$$AssertEquals(..Entries(), entries, "and nothing is logged")
}

/// AC 2 (Story 10.7, addendum E-144): one Approve of the decision all deletes the line zz-test-pol-1, which makes the condition of
/// the two other listed decisions zz-shared1 and zz-shared2 false. The Approve's recompute withdraws both, and the reconcile it
/// queues closes both issues through closeissue, not by the product's own close of an issue it no longer counts, with no
/// analysis unended or in a workflow, no incomplete workflow task and no analysis process of the item waiting.
Method TestAnApproveThatEndsTwoDecisionsWithdrawsBothAndLeavesNothingInTheProduct()
{
    If '..Guard() Quit
    Do ..Plant("zz-shared1,zz-shared2")
    Set fixture = ..#Fixture, kind = $Parameter(fixture, "Kind")
    For n = 1:1:3 {
        Set uid(n) = kind _ "__" _ $Piece("all,zz-shared1,zz-shared2", ",", n)
        Do ..Write(uid(n))
    }
    Set begun = ##class(OcuDocket.Core.Clock).Now()
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$LogMessage("raise_seconds=" _ ##class(OcuDocket.Flow.Reconcile).Elapsed(begun, ##class(OcuDocket.Core.Clock).Now()) _ " analyses=3")
    Do $$$AssertEquals(outcome.Outcome, "applied", "raise: the reconcile is applied")
    Do $$$AssertEquals($ClassMethod(..#Flow, "Issues", $Parameter(fixture, "KpiName")).%Size(), 3, "raise: the KPI holds three issues")
    For n = 1:1:3 {
        Set issueUid(n) = $ClassMethod(..#Helpers, "Row", uid(n), fixture).issueUid
        Do $$$AssertNotEquals(issueUid(n), "", "raise: decision " _ n _ " holds its issue")
        If issueUid(n) = "" Quit
        Set status = $ClassMethod(..#Flow, "WaitAnalysis", issueUid(n), "workflow,completed,failed,terminated", ..#ReadyUntil, .waited)
        Do $$$LogMessage("approve_ready_seconds=" _ waited)
        Do $$$AssertEquals(status, "workflow", "decision " _ n _ " waits on its task: " _ status)
    }
    If ($Get(issueUid(1)) = "") || ($Get(issueUid(2)) = "") || ($Get(issueUid(3)) = "") Quit
    Set kinds = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration").%Size()
    Set begun = ##class(OcuDocket.Core.Clock).Now()
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Set reconcileSeconds = ##class(OcuDocket.Flow.Reconcile).Elapsed(begun, ##class(OcuDocket.Core.Clock).Now())
    Do $$$LogMessage("reconcile_seconds=" _ reconcileSeconds _ " kinds=" _ kinds)
    Do $$$AssertEquals(outcome.Outcome, "applied", "listing: the reconcile is applied")
    For n = 1:1:3 {
        Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", $ClassMethod(..#Helpers, "Row", uid(n), fixture).listedAt), "listing: decision " _ n _ " is listed")
    }
    Do $$$AssertEquals(..Rows(uid(1)), "open|open|absent", "the rows are as the test made them")
    // The Approve: one line fewer, and the two shared decisions' condition stops holding.
    Set pressed = ##class(OcuDocket.Core.Clock).Now()
    Set answer = ..Post(uid(1), "cancel", ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.outcome, "200|applied", "the Approve is answered applied: " _ $Extract(answer.%ToJSON(), 1, 300))
    Do $$$AssertEquals(..Rows(uid(1)), "canceled|absent|open", "the plan was applied")
    For n = 1:1:3 {
        Do $$$AssertEquals($ClassMethod(..#Flow, "WaitIssue", issueUid(n), "closed", ..#ClosedWithin, .polls), "closed", "the issue of decision " _ n _ " ends closed")
    }
    Set seconds = ##class(OcuDocket.Flow.Reconcile).Elapsed(pressed, ##class(OcuDocket.Core.Clock).Now())
    Do $$$LogMessage("two_withdrawals_seconds=" _ seconds)
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid(1), fixture).state, "settled", "the approved decision is settled")
    For n = 2:1:3 {
        Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid(n), fixture).state, "withdrawn", "decision " _ n _ " is withdrawn by the Approve's recompute")
        Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issueUid(n))
        Do $$$AssertEquals(issue.status, "closed", "decision " _ n _ ": its issue is closed")
        Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "decision " _ n _ ": by closeissue and not by the product's own close of an issue it no longer counts: " _ issue.resolutionType)
        Set analyses = $ClassMethod(..#Flow, "Analyses", issueUid(n))
        Set analysis = analyses.%Get(0)
        Do $$$LogMessage("withdrawn_analysis_status=" _ analysis.status)
        Do $$$AssertEquals(analyses.%Size(), 1, "decision " _ n _ ": it has its one analysis")
        Do $$$AssertTrue((analysis.status = "completed") || (analysis.status = "failed") || (analysis.status = "terminated"), "decision " _ n _ ": which has ended, and is not in its workflow: " _ analysis.status)
    }
    For tries = 1:1:..#ClosedWithin {
        If $ClassMethod(..#Helpers, "Waiting") = 0 Quit
        Hang 1
    }
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Waiting"), 0, "no analysis process of the analysis item and no workflow task waits (each decision's own analysis is asserted above)")
    Do $$$AssertEquals($ClassMethod(..#Flow, "IncompleteTasks"), 0, "and no workflow task is incomplete")
    Do $$$AssertEquals($ClassMethod(..#Flow, "Issues", $Parameter(fixture, "KpiName")).%Size(), 3, "the KPI still holds exactly the three issues")
}


/// The settle that Stage ends with (ReconcileTest.SettleCandidates) writes the record the data asks for and an earlier class wiped
/// (the pack list's), starts its analysis and lists it, so that the first press's recompute raises nothing: with the record wiped
/// before the settle, a recompute and a reconcile after it change nothing and the state version stays where it was. The test
/// starts with no plug-in planted (an earlier test's plant is removed), so the settle meets the pack list's record only, and it
/// leaves the record there (as the settle listed it) when it was there before the test, and wiped when it was not.
Method TestTheSettleOfTheCandidatesLeavesNothingForARecomputeToRaise()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Unplant(), "the plug-ins are removed and the web jobs recycled")
    Set pack = "OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest"
    Set had = $ClassMethod(pack, "Row").found
    Do $ClassMethod(pack, "Wipe")
    Do $$$AssertEquals($ClassMethod(pack, "Row").found, 0, "the pack list's record is wiped before the settle")
    Set sc = $ClassMethod(..#Helpers, "SettleCandidates")
    Do $$$AssertStatusOK(sc, "the candidates settle")
    Set row = $ClassMethod(pack, "Row")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", row.listedAt), "the pack list's record is written and listed: " _ row.listedAt)
    Set version = $ClassMethod(..#Helpers, "Version")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers the recompute")
    Do $$$AssertEquals($Select($IsObject($Get(outcome)): outcome.Outcome _ "|" _ outcome.Changed, 1: "none"), "applied|0", "a recompute after the settle writes nothing")
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertStatusOK(sc, "the gate answers the reconcile")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|0", "and the reconcile after it changes nothing")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version, "the state version did not move")
    If 'had Do $ClassMethod(pack, "Wipe")
    For stage = "OcuDocket.Test.Tier3.Flow.ApproveFlowTest", "OcuDocket.Test.Tier3.Flow.ConfirmFlowTest" {
        Set body = ##class(%Dictionary.MethodDefinition).%OpenId(stage _ "||Stage")
        Do $$$AssertTrue($IsObject(body) && (body.Implementation.Read(100000) [ "SettleCandidates"), stage _ ".Stage settles the candidates")
    }
}

/// Events (DW-690) lists the errors and warnings of the two items inside the window, oldest first, and nothing else: six entries
/// with one marker text are saved at fixed instants in the year 2001, not in time order (a Changes warning with no session, then an
/// Analysis error with a session one and a half seconds before it, an Analysis information entry, an error of another item, an
/// Analysis error after the window and one before it), and the lines that hold the marker are the first two, the error first. The
/// entries are deleted by their ids.
Method TestEventsAreTheErrorsAndWarningsOfTheTwoItemsInsideTheWindow()
{
    Set zero = ..Seconds("2001-01-01 10:00:00.000"), marker = "events-test-marker"
    Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName"), analysis = $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName")
    Set ids = ""
    Try {
        For row = $ListBuild(3, changes, 2.5, ""), $ListBuild(2, analysis, 1, 77), $ListBuild(4, analysis, 3, ""), $ListBuild(2, "OcuDocket Other Item", 4, ""), $ListBuild(2, analysis, 100, ""), $ListBuild(2, analysis, -41, "") {
            Set log = ##class(Ens.Util.Log).%New()
            Set log.Type = $List(row, 1), log.ConfigName = $List(row, 2), log.TimeLogged = ..Stamp(zero + $List(row, 3)), log.SessionId = $List(row, 4), log.Text = marker, log.SourceClass = "OcuDocket.Test.Tier3.Flow.ApproveFlowTest"
            Do $$$AssertStatusOK(log.%Save(), "an entry of type " _ $List(row, 1) _ " of " _ $List(row, 2) _ " is saved")
            Set ids = ids _ $ListBuild(log.%Id())
        }
        Do ..Events(zero - 40, zero + 60, zero, .lines)
        Set found = 0
        For place = 1:1:lines {
            If lines(place) [ marker Set found = found + 1, seen(found) = lines(place)
        }
        Do $$$AssertEquals(found, 2, "two of the six entries are listed")
        Do $$$AssertEquals($Get(seen(1)), "event 1.000 Analysis error 77 " _ marker, "the Analysis error with its session is first")
        Do $$$AssertEquals($Get(seen(2)), "event 2.500 Changes warning - " _ marker, "the Changes warning with no session is second")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran without an error")
    }
    For place = 1:1:$ListLength(ids) {
        Do ##class(Ens.Util.Log).%DeleteId($List(ids, place))
    }
}

}
