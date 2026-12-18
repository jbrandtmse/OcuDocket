/// Pins the Confirm of a job through the whole chain on an installed instance of a stack (AD-10, AD-11, AD-19): the strip area
/// (OcuDocket.Api.Strip, reached in this process through the router, OcuDocket.Test.Api.Capture.Dispatch) writes the press record
/// and sends the Confirm command to the change item, which checks again, plans through the planted plug-in of the test job
/// zz-test-job (OcuDocket.Test.Product.CandidateKpiFixture), applies the plan through the executor, writes the entry, confirms
/// the candidate, recomputes and fills the press record, and the area answers from the record. No product call is made and no task
/// is made. The tests are the confirmed job (the lines of its plan deleted and the left-out line untouched, the entry on the channel
/// screen with no decision, the job still on the strip, confirmed and with no Confirm after the reconcile, its issue still open, a
/// second Confirm refused with nothing logged), a job whose condition stops holding when its lines are gone (the recompute
/// withdraws it, the reconcile closes its issue, nothing is left waiting, the strip no longer lists it) and a plan whose second row
/// the executor refuses before its call (zz-break: no line changed, the entry failed, the job failed with the cause action, listed as failed with no
/// rows, a second Confirm refused). STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, creates the permanent
/// custom object OcuCandidate, creates and deletes product issues, analyses and rows of the data API, plants a plug-in in the
/// instance's Python package and restarts the change item (the files exist only while a test runs, and the change item is restarted
/// when they change). It runs only where an install has ended and stops at once on any other instance, before any change. The
/// helpers are those of DecisionFlowTest and ReconcileTest. The class prints confirm_ready_seconds= (the seconds the polls counted
/// until a job's analysis ended). Stage, Facts and Unstage are for ci/tier3/confirm.test.sh, which presses Confirm over HTTP on a
/// stack that Stage prepared with a listed job, and with a decision and a job whose amounts follow the lines the Confirm deletes
/// (zz-follow1).
Class OcuDocket.Test.Tier3.Flow.ConfirmFlowTest Extends %UnitTest.TestCase
{

Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

Parameter Flow = "OcuDocket.Test.Tier3.Flow.DecisionFlowTest";

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The seconds a poll waits at most for an analysis to end, as DecisionFlowTest does.
Parameter ReadyUntil = 240;

/// The seconds an issue may take to read its final status after the reconcile that closes it was queued.
Parameter ClosedWithin = 30;

/// The seconds a test polls for an issue that must stay open, as long as ClosedWithin (the time a close may take to show): the
/// status is read every half second for that long.
Parameter StaysOpenFor = 30;

/// The seconds Stage polls, 5 apart, for the job to be listed.
Parameter StagePolls = 90;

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
    Kill ^||ConfirmFlowState
    Merge ^||ConfirmFlowState = ^OcuDocket.State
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
        Do $ClassMethod(..#Fixture, "DropJobRows")
        Do $ClassMethod(..#Fixture, "Unload")
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||ConfirmFlowState
    }
    Kill ^||ConfirmFlowState
    Quit sc
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready {
        Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
        Do ..ForgetEntries()
        Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = 'OcuDocket.Flow.Confirm' AND RestsOn %STARTSWITH ?", "{""uid"":""zz-test-")
        Set ..PressMark = ..LastPressId()
        Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Reset"), "the KPIs and the records start clean")
    }
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do $ClassMethod(..#Fixture, "Reset")
        Do $ClassMethod(..#Fixture, "DropJobRows")
        Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH 'zz-test-' OR Uid %STARTSWITH 'zz-break' OR Uid %STARTSWITH 'zz-gone'")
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

/// Plants the plug-in of the test job, with the extra subjects (a comma separated text), and restarts the change item so that its
/// job loads the package with it. Nothing is done when that plant is the one in place.
Method Plant(subjects As %String = "")
{
    If ..Planted = subjects Quit
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Unplant"), "the plug-ins planted before are removed and the web jobs recycled")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "PlantJob", subjects), "the test job's plug-in is planted")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName")), "the change item loads the package with it")
    Set ..Planted = subjects
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-test-job"])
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
Parameter Node = "^IRIS.Temp.OcuDocketConfirmFlow";

/// The job of Write: writes the open test job of the uid and leaves its status in the node. This process loaded the Python packages
/// when it started, before the plug-in files were planted, so the bridge refuses it once they exist: a new process makes the call
/// (as ApproveFlowTest does).
ClassMethod WriteJob(uid As %String, node As %String)
{
    Try {
        Set sc = $ClassMethod(..#Fixture, "RecordItem", uid, $Parameter(..#Fixture, "JobKind"), "open", $ClassMethod(..#Fixture, "JobItem"), "jobs")
        Set @node@("status") = $Select($$$ISOK(sc): "ok", 1: $System.Status.GetErrorText(sc))
    } Catch exception {
        Set @node@("status") = exception.DisplayString()
    }
    Set @node@("done") = 1
}

/// Writes the open test job of the uid through a job of its own (see WriteJob) and asserts that it is stored.
Method Write(uid As %String)
{
    Set node = ..#Node
    Kill @node
    Job ##class(OcuDocket.Test.Tier3.Flow.ConfirmFlowTest).WriteJob(uid, node)
    Set finished = ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "done", 90)
    Do $$$AssertTrue(finished, "the job answered")
    Do $$$AssertEquals($Get(@node@("status")), "ok", "the open test job is stored")
    Kill @node
}

/// Writes the open test job of the subject, has the product raise its issue and run its analysis until it ends, and lists it (the
/// reconcile after the wait). The uid of the job and of its issue are answered; the issue is empty when something failed, and the
/// failure is asserted.
Method Raise(subject As %String, Output uid As %String, Output issueUid As %String)
{
    Set fixture = ..#Fixture, uid = $Parameter(fixture, "JobKind") _ "__" _ subject, issueUid = ""
    Do ..Write(uid)
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertEquals(outcome.Outcome, "applied", "raise: the reconcile is applied")
    Set issues = $ClassMethod(..#Flow, "Issues", $Parameter(fixture, "JobKpiName"))
    Do $$$AssertEquals(issues.%Size(), 1, "raise: the KPI holds one issue")
    If issues.%Size() '= 1 Quit
    Set issueUid = issues.%Get(0).uid
    Set status = $ClassMethod(..#Flow, "WaitAnalysis", issueUid, "completed,failed,terminated", ..#ReadyUntil, .waited)
    Do $$$LogMessage("confirm_ready_seconds=" _ waited)
    Do $$$AssertEquals(status, "completed", "the job's analysis ends: " _ status)
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertEquals(outcome.Outcome, "applied", "listing: the reconcile is applied")
    Set row = $ClassMethod(..#Helpers, "Row", uid, fixture)
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", row.listedAt), "the job is listed: " _ row.listedAt)
    If status '= "completed" Set issueUid = ""
}

/// The answer of the POST of the amount to the Confirm of the uid through the router, as an object, with its HTTP status code in
/// status. The channel is screen.
ClassMethod Post(uid As %String, amount As %String, Output status As %String) As %DynamicObject
{
    Set body = {}
    Do body.%Set("amountShown", amount, $Select(amount = "": "null", 1: "string"))
    Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/strip/" _ uid _ "/confirm", "POST", .httpStatus, .contentType, body.%ToJSON(), "screen")
    Set status = $Extract(httpStatus, 1, 3)
    Quit {}.%FromJSON(text)
}

/// The amount of the test job.
ClassMethod Amount() As %String
{
    Quit $ClassMethod(..#Fixture, "JobItem").amount
}

/// The text that says what the lines of the plan of the subject hold: the two lines it deletes and the one it leaves out.
ClassMethod Lines(subject As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.ConfirmTest).Lines(subject)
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

/// The job with the uid on the strip as the area serves it, or an empty string.
ClassMethod OnStrip(uid As %String) As %DynamicObject
{
    Set strip = ##class(OcuDocket.Test.Api.DecisionsAreaTest).Get("/v1/strip", .status).data
    Set found = ""
    Set iterator = strip.jobs.%GetIterator()
    While iterator.%GetNext(.index, .job) {
        If job.uid = uid Set found = job
    }
    Quit found
}

/// Deletes the entries of the log that name a job of the test kind: their choice is the one the test job's catalog gives (a job's
/// entry has no decision).
ClassMethod ForgetEntries()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Choice = ? OR Decision %STARTSWITH ?", "Confirmed: 7 lots", $Parameter(..#Fixture, "JobKind") _ "__")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// The subject of the follower decision and job of a stage with followers, and the number of lines they follow that the stage holds
/// (the lines zz-test-pol-1, zz-test-lot-1 and zz-test-lot-2).
Parameter FollowSubject = "zz-follow1";

Parameter FollowedLines = 3;

/// The uid of the job of a stage: the subject all.
ClassMethod StageUid() As %String
{
    Quit $Parameter(..#Fixture, "JobKind") _ "__all"
}

/// For ci/tier3/confirm.test.sh: brings a stack to the state in which the test job waits listed. It saves the install's record and
/// state and whether the reconciler ran in ^OcuDocketTierConfirm, loads the fixture (which pauses the reconciler), makes the lines
/// of the plan, writes the job (before the plant, because this process loaded the Python packages already), plants the test job's
/// plug-in, restarts the change item, and sends a reconcile every 5 seconds until the job is listed (or StagePolls polls have
/// passed). With followers 1 the stage holds a decision (the decision all and the follower zz-follow1, whose rows are those of the
/// decision's plan) and the follower job zz-follow1 as well, planted through both plug-ins, and waits for them to be listed too:
/// the amounts of the followers follow the lines zz-test-pol-1, zz-test-lot-1 and zz-test-lot-2, and the Confirm of the job all
/// deletes the last two. Once everything is listed it settles the candidates (ReconcileTest.SettleCandidates), so that the Confirm's
/// recompute raises no record of its own. The answer is an error that says what failed. Unstage puts everything back.
ClassMethod Stage(followers As %Boolean = 0) As %Status
{
    Do ..ForgetEntries()
    Kill ^OcuDocketTierConfirm
    Merge ^OcuDocketTierConfirm("config") = ^OcuDocket.Config
    Merge ^OcuDocketTierConfirm("state") = ^OcuDocket.State
    Set item = $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
    Set ^OcuDocketTierConfirm("reconciler") = ##class(OcuDocket.Product.Production).IsItemRunning(item)
    Set fixture = ..#Fixture
    Set sc = $ClassMethod(fixture, "Load")
    If $$$ISOK(sc) && followers Set sc = $ClassMethod(fixture, "MakeRows")
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "MakeJobRows", $Select(followers: ..#FollowSubject, 1: ""))
    Set total = 1, listedUid(1) = ..StageUid()
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", ..StageUid(), $Parameter(fixture, "JobKind"), "open", $ClassMethod(fixture, "JobItem"), "jobs")
    If followers {
        Set kind = $Parameter(fixture, "Kind"), jobKind = $Parameter(fixture, "JobKind")
        Set total = total + 1, listedUid(total) = kind _ "__all"
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Record", listedUid(total))
        Set total = total + 1, listedUid(total) = kind _ "__" _ ..#FollowSubject
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", listedUid(total), kind, "open", $ClassMethod(fixture, "FollowItem", $ClassMethod(fixture, "DecisionItem"), ..#FollowedLines))
        Set total = total + 1, listedUid(total) = jobKind _ "__" _ ..#FollowSubject
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", listedUid(total), jobKind, "open", $ClassMethod(fixture, "FollowItem", $ClassMethod(fixture, "JobItem"), ..#FollowedLines), "jobs")
    }
    If $$$ISOK(sc) Set sc = $Select(followers: $ClassMethod(fixture, "Plant", ..#FollowSubject, ..#FollowSubject), 1: $ClassMethod(fixture, "PlantJob"))
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $$$ISERR(sc) Quit sc
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures($Select(followers: ["zz-test-decision", "zz-test-job"], 1: ["zz-test-job"]))
    For poll = 1:1:..#StagePolls {
        Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sent)
        If $$$ISERR(sent) Quit
        Set listed = 0
        For n = 1:1:total {
            If $ClassMethod(..#Helpers, "Row", listedUid(n), fixture).listedAt '= "" Set listed = listed + 1
        }
        If listed = total Quit
        Hang 5
    }
    If $$$ISERR(sent) Quit sent
    If listed < total Quit $$$ERROR($$$GeneralError, "Only " _ listed _ " of " _ total _ " items were listed after " _ (..#StagePolls * 5) _ " seconds.")
    Quit $ClassMethod(..#Helpers, "SettleCandidates")
}

/// For ci/tier3/confirm.test.sh: writes one line RES <uid> <state> <issue status> <entries of the job> <channel/result of the newest
/// one> for the job of the stage (the entries are those that hold the job's choice and name no decision).
ClassMethod Facts()
{
    Set uid = ..StageUid()
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Set count = 0, channel = "-"
    Set iterator = ##class(OcuDocket.Store.DecisionLog).Entries().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If (entry.choice = "Confirmed: 7 lots") && (entry.%GetTypeOf("decision") = "null") {
            If count = 0 Set channel = entry.channel _ "/" _ entry.result
            Set count = count + 1
        }
    }
    Write !, "RES ", uid, " ", row.state, " ", $Select(row.issueUid = "": "-", 1: $Translate(##class(OcuDocket.Product.Issues).StatusOf(row.issueUid), " ", "_")), " ", count, " ", channel
}

/// For ci/tier3/confirm.test.sh: puts back what Stage changed: the plug-in file and the change item, the lines, the press records of
/// the test job's Confirms, the fixture's KPI, issues, records and classes, the install's record and state, the minimum days the
/// fixture held (ReleaseMinimum, from any session), and the reconciler when it ran. Everything is put back all the same; the status
/// is the fixture's Unplant (the plug-in file and the web jobs' recycle).
ClassMethod Unstage() As %Status
{
    Set fixture = ..#Fixture
    Set sc = $ClassMethod(fixture, "Unplant")
    Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    Do $ClassMethod(fixture, "DropJobRows")
    Do $ClassMethod(fixture, "DropRows")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH 'zz-test-'")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = 'OcuDocket.Flow.Confirm' AND RestsOn %STARTSWITH ?", "{""uid"":""zz-test-")
    Do $ClassMethod(fixture, "Detach")
    Do ..ForgetEntries()
    If $Data(^OcuDocketTierConfirm("config")) {
        Kill ^OcuDocket.Config
        Merge ^OcuDocket.Config = ^OcuDocketTierConfirm("config")
    }
    If $Data(^OcuDocketTierConfirm("state")) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^OcuDocketTierConfirm("state")
    }
    Do $ClassMethod(fixture, "ReleaseMinimum")
    If $Get(^OcuDocketTierConfirm("reconciler")) Do ##class(OcuDocket.Product.Production).StartItem($Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName"))
    Kill ^OcuDocketTierConfirm
    Quit sc
}

Method TestAConfirmedJobIsAppliedLoggedAndStaysOnTheStripConfirmedWithItsIssueOpen()
{
    If '..Guard() Quit
    Do ..Plant()
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "MakeJobRows"), "the lines of the plan are made")
    Do ..Raise("all", .uid, .issueUid)
    If issueUid = "" Quit
    Set tasks = $ClassMethod(..#Flow, "IncompleteTasks")
    Set mark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "HeaderMark")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Do $$$AssertEquals(..Lines("all"), "open|open|open", "the lines are as the test made them")
    Set answer = ..Post(uid, ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.outcome, "200|applied", "the Confirm is answered applied: " _ $Extract(answer.%ToJSON(), 1, 300))
    Do $$$AssertEquals(answer.data.sentence, "You confirmed ""Remove expired stock"".", "with the sentence the contract shows")
    Do $$$AssertEquals(answer.data.effect.%Size() _ "|" _ answer.data.effect.%Get(0).name _ "|" _ answer.data.effect.%Get(0).before.text _ "|" _ answer.data.effect.%Get(0).after.text, "1|Expired stock|8 lots|1 lot", "and the effect as the job stated it")
    Do $$$AssertEquals(answer.data.remaining, "", "with nothing remaining")
    Do $$$AssertTrue(##class(OcuDocket.Test.Api.StripAreaTest).LockIsFree(uid), "the lock of the job is free after the applied answer: another process takes it")
    Do $$$AssertTrue($Match(answer.data.logEntry, "log-[0-9]{4,}"), "the entry is named: " _ answer.data.logEntry)
    Do $$$AssertEquals(+$Piece(answer.data.stateVersion, "-", 2), number + 1, "the version is the one the Confirm moved to: " _ answer.data.stateVersion)
    Do $$$AssertEquals(answer.data.moved.%ToJSON(), ..LastPress().Moved, "the figures that moved are the ones the change item wrote on the record")
    Do $$$AssertEquals(..Lines("all"), "absent|absent|open", "the plan was applied to the whole list, and the left-out line is untouched")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
    Do $$$AssertEquals(entry.id _ "|" _ entry.channel _ "|" _ entry.result _ "|" _ entry.choice _ "|" _ entry.%GetTypeOf("decision"), answer.data.logEntry _ "|screen|done|Confirmed: 7 lots|null", "the entry is on the channel screen, done, with the choice and no decision")
    Do $$$AssertEquals(entry.effect, ##class(OcuDocket.Test.Flow.ConfirmTest).EffectText(), "and the stated effect in words")
    Set press = ..LastPress()
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Channel _ "|" _ press.LogEntry _ "|" _ press.StateVersion, "applied|screen|" _ entry.id _ "|" _ answer.data.stateVersion, "the press record is applied and holds the entry and the version")
    Do $$$AssertTrue($ClassMethod("OcuDocket.Test.Flow.ChangesTest", "SentSince", mark, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued")
    Do $$$AssertEquals($ClassMethod("OcuDocket.Test.Flow.ChangesTest", "SentSince", mark, "OcuDocket.Flow.CompleteCall"), 0, "and no call that takes a decision was made")
    // The reconcile that follows is run before this one answers: the change item takes one command at a time.
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the reconcile after the Confirm is applied")
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Do $$$AssertEquals(row.state, "confirmed", "the job is confirmed, and the recompute that still returns it keeps it so")
    Set job = ..OnStrip(uid)
    Do $$$AssertTrue($IsObject(job), "the job is still on the strip")
    If $IsObject(job) Do $$$AssertEquals(job.state _ "|" _ job.confirm, "confirmed|0", "confirmed, with no Confirm")
    Set statusNow = $ClassMethod(..#Flow, "WaitIssue", issueUid, "closed", ..#StaysOpenFor, .polls)
    Do $$$AssertNotEquals(statusNow, "closed", "its issue is still not closed after " _ ..#StaysOpenFor _ " seconds of polling: " _ statusNow)
    Do $$$AssertEquals($ClassMethod(..#Flow, "IncompleteTasks"), tasks, "no task was made for it")
    // A second Confirm of the confirmed job is refused and nothing is logged.
    Set entries = ..Entries(), number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set answer = ..Post(uid, ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "a second Confirm is refused with not-open")
    Do $$$AssertEquals(..Entries(), entries, "and nothing is logged")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "nor does the version move")
}

Method TestAJobWhoseConditionNoLongerHoldsIsWithdrawnAndItsIssueIsClosedWithNothingWaiting()
{
    If '..Guard() Quit
    Do ..Plant("zz-gone1")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "MakeJobRows", "zz-gone1"), "the lines of the plan are made")
    Do ..Raise("zz-gone1", .uid, .issueUid)
    If issueUid = "" Quit
    Set tasks = $ClassMethod(..#Flow, "IncompleteTasks")
    Set answer = ..Post(uid, ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.outcome, "200|applied", "the Confirm is answered applied: " _ $Extract(answer.%ToJSON(), 1, 300))
    Do $$$AssertEquals(..Lines("zz-gone1"), "absent|absent|open", "its lines are deleted, and the left-out line is untouched")
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the reconcile after the Confirm is applied")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid, ..#Fixture).state, "withdrawn", "the recompute no longer returns the job, so it is withdrawn")
    Do $$$AssertEquals($ClassMethod(..#Flow, "WaitIssue", issueUid, "closed", ..#ClosedWithin, .polls), "closed", "and the reconcile closes its issue")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issueUid)
    Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "by closeissue and not by the product's own close of an issue it no longer counts: " _ issue.resolutionType)
    Set analyses = $ClassMethod(..#Flow, "Analyses", issueUid)
    Do $$$AssertEquals(analyses.%Size() _ "|" _ analyses.%Get(0).status _ "|" _ analyses.%Get(0).workflowId, "1|completed|", "its one analysis ended and holds no workflow")
    Do $$$AssertEquals($ClassMethod(..#Flow, "IncompleteTasks"), tasks, "no task waits")
    Do $$$AssertEquals(..OnStrip(uid), "", "the strip no longer lists the job")
    Set answer = ..Post(uid, ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "and a Confirm of it is not-found")
}

Method TestAPlanTheDataApiRefusesLeavesNoLineFailsTheJobAndKeepsItOnTheStripAsFailed()
{
    If '..Guard() Quit
    Do ..Plant("zz-break1")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "MakeJobRows", "zz-break1"), "the lines of the plan are made")
    Do ..Raise("zz-break1", .uid, .issueUid)
    If issueUid = "" Quit
    Set entries = ..Entries()
    Set answer = ..Post(uid, ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.outcome, "200|failed", "the Confirm is answered failed: " _ $Extract(answer.%ToJSON(), 1, 300))
    Do $$$AssertEquals(answer.data.sentence, ##class(OcuDocket.Text.Renderer).Render("items.failed.job-action"), "with the failure sentence")
    Do $$$AssertEquals(answer.data.effect.%ToJSON() _ "|" _ answer.data.moved.%ToJSON(), "[]|[]", "no effect and no figure")
    Do $$$AssertTrue(##class(OcuDocket.Test.Api.StripAreaTest).LockIsFree(uid), "the lock of the job is free after the failed answer: another process takes it")
    Do $$$AssertEquals(..Lines("zz-break1"), "open|open|open", "no line changed: the line written was put back")
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the job is failed with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "failed|The action failed. Nothing was changed.", "it is failed, and says nothing was changed")
    Do $$$AssertEquals(answer.data.logEntry, entry.id, "and the press names it")
    Set job = ..OnStrip(uid)
    Do $$$AssertTrue($IsObject(job), "the job is still on the strip")
    If $IsObject(job) Do $$$AssertEquals(job.state _ "|" _ job.cause _ "|" _ job.confirm _ "|" _ job.%GetTypeOf("rows"), "failed|action|0|null", "failed, with its cause, no Confirm and no rows link")
    Set rows = ##class(OcuDocket.Test.Api.DecisionsAreaTest).Get("/v1/strip/" _ uid _ "/rows", .got)
    Do $$$AssertEquals(got _ "|" _ rows.code, "404|not-found", "its rows call is not-found")
    Set entries = ..Entries()
    Set answer = ..Post(uid, ..Amount(), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "a second Confirm is refused with not-open")
    Do $$$AssertEquals(..Entries(), entries, "and nothing is logged")
}

}
