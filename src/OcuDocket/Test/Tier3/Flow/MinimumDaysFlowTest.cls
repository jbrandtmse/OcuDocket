/// Pins that every figure follows a change of the minimum days through the whole chain on an installed instance of a stack (AD-10,
/// U-126): an open decision and an open job of the test kinds zz-test-decision and zz-test-job (OcuDocket.Test.Product.
/// CandidateKpiFixture) with the subject zz-days1, planted through their plug-ins, whose money figures rise by 100.00 for each day the
/// minimum days are under 21. The test presses a change from 21 to 14 through the press helper (OcuDocket.Flow.Press.Run) and the
/// command OcuDocket.Flow.MinimumDays, asserts that the stored figures of the two records are 700.00 higher and that the answer's
/// state version is the one a read serves, then presses the way back and asserts that they are as they were, and that Unstage put
/// the minimum days back. STACK ONLY, NEVER A DEVELOPMENT SLOT: Stage switches steps 0, 1 and 2a on through the fixture
/// (CandidateKpiFixture.Load), creates the permanent custom object OcuCandidate, creates and deletes product issues and analyses,
/// plants a plug-in in the instance's Python package, restarts the change item and changes the minimum days. It runs only where an
/// install has ended and stops at once on any other instance, before any change.
/// Stage, Followers and Unstage are for ci/tier3/minimum-days.test.sh, which presses the change over HTTP on a stack that Stage
/// prepared. Stage saves the install's record, state and minimum days; Unstage puts them back. The helpers are those of
/// ApproveFlowTest, ReconcileTest and MinimumDaysTest. The class prints minimum_days_stage_seconds= (the seconds Stage took).
Class OcuDocket.Test.Tier3.Flow.MinimumDaysFlowTest Extends %UnitTest.TestCase
{

Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

Parameter Approve = "OcuDocket.Test.Tier3.Flow.ApproveFlowTest";

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The subject of the follower decision and job.
Parameter FollowSubject = "zz-days1";

/// The number of polls Stage makes, 5 seconds apart, for every record to be listed.
Parameter StagePolls = 90;

/// The command that the press helper sends.
Parameter Command = "OcuDocket.Flow.MinimumDays";

Parameter Setting = "minimum-days";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set ..Ready = 1
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance")
}

/// The uid of the follower decision.
ClassMethod DecisionUid() As %String
{
    Quit $Parameter(..#Fixture, "Kind") _ "__" _ ..#FollowSubject
}

/// The uid of the job of the subject: all, or the follower's.
ClassMethod JobUid(subject As %String) As %String
{
    Quit $Parameter(..#Fixture, "JobKind") _ "__" _ subject
}

/// The minimum days as the product's data API holds them (MinimumDaysTest.Minimum: read back, #50), or "?".
ClassMethod Minimum() As %String
{
    Quit ##class(OcuDocket.Test.Flow.MinimumDaysTest).Minimum()
}

/// For ci/tier3/minimum-days.test.sh: brings a stack to the state in which an open decision and an open job of the subject zz-days1
/// wait on their tasks and are listed, beside the decision and the job of the subject all. It saves the install's record, state,
/// minimum days and whether the reconciler ran in ^OcuDocketTierDays, loads the fixture (which pauses the reconciler and holds the
/// minimum days at 14, which Stage puts back to the install's value at once: the press below starts from 21), writes the
/// four records (before the plant, because this process loaded the Python packages already), plants both plug-ins with the subject,
/// restarts the change item, and sends a reconcile every 5 seconds until every record is listed (or StagePolls polls have passed).
/// The answer is an error that says what failed. Unstage puts everything back.
ClassMethod Stage() As %Status
{
    Do ##class(OcuDocket.Test.Tier3.Flow.ApproveFlowTest).ForgetEntries()
    Kill ^OcuDocketTierDays
    Merge ^OcuDocketTierDays("config") = ^OcuDocket.Config
    Merge ^OcuDocketTierDays("state") = ^OcuDocket.State
    Set ^OcuDocketTierDays("minimum") = ..Minimum()
    Set ^OcuDocketTierDays("mark") = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set item = $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
    Set ^OcuDocketTierDays("reconciler") = ##class(OcuDocket.Product.Production).IsItemRunning(item)
    Set fixture = ..#Fixture
    Set sc = $ClassMethod(fixture, "Load")
    If $$$ISOK(sc) Do $ClassMethod(fixture, "ReleaseMinimum")
    Set total = 0
    Set total = total + 1, listedUid(total) = $Parameter(fixture, "Kind") _ "__all"
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Record", listedUid(total))
    Set total = total + 1, listedUid(total) = ..DecisionUid()
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", listedUid(total), $Parameter(fixture, "Kind"), "open", $ClassMethod(fixture, "DecisionItem"))
    Set total = total + 1, listedUid(total) = ..JobUid("all")
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", listedUid(total), $Parameter(fixture, "JobKind"), "open", $ClassMethod(fixture, "JobItem"), "jobs")
    Set total = total + 1, listedUid(total) = ..JobUid(..#FollowSubject)
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "RecordItem", listedUid(total), $Parameter(fixture, "JobKind"), "open", $ClassMethod(fixture, "JobItem"), "jobs")
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Plant", ..#FollowSubject, ..#FollowSubject)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $$$ISERR(sc) Quit sc
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-test-decision", "zz-test-job"])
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
    Quit $$$OK
}

/// For ci/tier3/minimum-days.test.sh: writes one line RES follow <minimum days> <stored money at risk of the follower decision>
/// <stored amount of the follower job> after a Stage, for the failure text of the script (the served figures are the ones the
/// script checks).
ClassMethod Followers()
{
    Write !, "RES follow ", ..Minimum(), " ", ..Stored(..DecisionUid(), "moneyAtRisk"), " ", ..Stored(..JobUid(..#FollowSubject), "amount")
}

/// The stored figure of the record of the uid (the key of its detail), or ? when it cannot be read.
ClassMethod Stored(uid As %String, key As %String) As %String
{
    Quit $ClassMethod(..#Approve, "StoredAmount", uid, key)
}

/// For ci/tier3/minimum-days.test.sh: puts back what Stage changed: the plug-in file and the change item, the minimum days (through
/// the executor, with a recompute), the fixture's KPI, issues, records and classes, the press records, entries and journal rows of the
/// change, the shipping rule decision that the way back raised (ShippingRuleCase.ClearDecision), the install's record and state, and the
/// reconciler when it ran. The status is an error when the fixture's Unplant failed (the plug-in file or the web jobs' recycle) or
/// when ClearDecision gave up (an issue was still being analyzed, the issues could not be read, or reconciles were still
/// unprocessed): everything else is put back all the same.
ClassMethod Unstage() As %Status
{
    Set fixture = ..#Fixture
    Set unplanted = $ClassMethod(fixture, "Unplant")
    Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $Data(^OcuDocketTierDays("minimum")) && (^OcuDocketTierDays("minimum") '= "?") && (..Minimum() '= ^OcuDocketTierDays("minimum")) Do ##class(OcuDocket.Test.Flow.MinimumDaysTest).Put(^OcuDocketTierDays("minimum"))
    Do $ClassMethod(fixture, "Detach")
    Set sc = ##class(OcuDocket.Test.Api.ShippingRuleCase).ClearDecision(+$Get(^OcuDocketTierDays("mark")))
    Do $ClassMethod(..#Approve, "ForgetEntries")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = ?", ..#Command)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Journal WHERE Uid = ?", ..#Setting)
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Title = ?", "Minimum days")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
    If $Data(^OcuDocketTierDays("config")) {
        Kill ^OcuDocket.Config
        Merge ^OcuDocket.Config = ^OcuDocketTierDays("config")
    }
    If $Data(^OcuDocketTierDays("state")) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^OcuDocketTierDays("state")
    }
    If $Get(^OcuDocketTierDays("reconciler")) Do ##class(OcuDocket.Product.Production).StartItem($Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName"))
    Kill ^OcuDocketTierDays
    Quit $$$ADDSC(unplanted, sc)
}

/// The state version the press helper's answer carries: the version of the press record after it was ended.
ClassMethod Pressed(old As %Integer, new As %Integer, Output press As OcuDocket.Store.Press) As %Status
{
    Set command = ##class(OcuDocket.Flow.MinimumDays).%New()
    Set command.OldValue = old, command.NewValue = new
    Quit ##class(OcuDocket.Flow.Press).Run(command, {"oldValue": (old)}, ##class(OcuDocket.Test.Flow.MinimumDaysTest).Stated(old, new), .press)
}

/// The assertions of the test on a staged instance: the change to 14 and the way back, with the stored figures of the follower
/// decision and job.
Method FollowThere()
{
    Do $$$AssertEquals(..Minimum(), "21", "the minimum days are 21")
    Set decision = ..Stored(..DecisionUid(), "moneyAtRisk"), job = ..Stored(..JobUid(..#FollowSubject), "amount")
    Do $$$AssertStatusOK(..Pressed(21, 14, .press), "the change to 14 is applied")
    Do $$$AssertEquals(..Minimum(), "14", "the setting reads 14")
    Do $$$AssertEquals(..Stored(..DecisionUid(), "moneyAtRisk"), $FNumber(decision + 700, "", 2), "the follower decision's money at risk is 700.00 higher")
    Do $$$AssertEquals(..Stored(..JobUid(..#FollowSubject), "amount"), $FNumber(job + 700, "", 2), "the follower job's amount is 700.00 higher")
    Do $$$AssertEquals($IsObject(press) && (press.StateVersion = ##class(OcuDocket.Core.StateVersion).Current()), 1, "the answer's state version is the current one")
    Do $$$AssertStatusOK(..Pressed(14, 21, .press), "the change back to 21 is applied")
    Do $$$AssertEquals(..Minimum(), "21", "the setting reads 21")
    Do $$$AssertEquals(..Stored(..DecisionUid(), "moneyAtRisk"), decision, "the follower decision is as it was")
    Do $$$AssertEquals(..Stored(..JobUid(..#FollowSubject), "amount"), job, "the follower job is as it was")
}

Method TestTheFiguresOfAnOpenDecisionAndJobFollowTheMinimumDaysThereAndBack()
{
    If '..Guard() Quit
    Set original = ..Minimum()
    Set begun = ##class(OcuDocket.Flow.Press).Seconds()
    Set failure = ""
    Try {
        Set staged = ..Stage()
        Do $$$LogMessage("minimum_days_stage_seconds=" _ (##class(OcuDocket.Flow.Press).Seconds() - begun))
        Do $$$AssertStatusOK(staged, "the decision and the job of the subject " _ ..#FollowSubject _ " wait on their tasks and are listed")
        If $$$ISOK(staged) Do ..FollowThere()
    } Catch exception {
        Set failure = exception
    }
    Set unstaged = ..Unstage()
    Do $$$AssertStatusOK(unstaged, "Unstage ended quietly: Unplant removed the plug-in and recycled the web jobs, and ClearDecision did not give up")
    If $IsObject(failure) Throw failure
    Do $$$AssertEquals(..Minimum(), original, "Unstage put the minimum days back")
}

}
