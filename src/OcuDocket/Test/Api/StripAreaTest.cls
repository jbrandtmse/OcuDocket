/// Pins the strip area (OcuDocket.Api.Strip, contract/strip.json) through the router, over records of the test job zz-test-job and of
/// the test warning kind zz-test-warning (OcuDocket.Test.Api.ListsCase): the jobs open, confirmed and failed and not the withdrawn,
/// the unlisted or a decision; Confirm only on an open job with a plan; a failed job with no rows link and its sentence; the
/// warnings open and failed, a live one before a recorded one, then by uid; the order of the jobs (Lists.JobOrder, given plain kinds
/// and uids because the fixed kinds have no catalog yet); the rows refusals that need no plug-in; and the Confirm route's refusals
/// (changes stopped, a bad body, a uid that is not a listed job, a job with no Confirm, another amount, a held lock), each of which
/// writes no press record and sends no command. It also pins what follows a Confirm the area lets through: the lock is released
/// after a refusal inside it, a command the change item refuses is answered with the record's code, a null amount shown against a
/// null amount is sent, and an instance that is not ready refuses the command at once; and the answer that an applied or failed
/// record gives (Area.PressAnswer). The assertions name only this test's items and their relative order. The press records of the
/// Confirms a test lets through are removed after it. STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes test records.
Class OcuDocket.Test.Api.StripAreaTest Extends OcuDocket.Test.Api.ListsCase
{

/// Removes the press records of the Confirms of test jobs that a test let through, then what ListsCase removes.
Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = 'OcuDocket.Flow.Confirm' AND RestsOn %STARTSWITH ?", "{""uid"":""zz-test-")
    Quit ##super(testname)
}

/// The uids of the items of the array (jobs or warnings), in the order served, comma-joined. The recorded features name only the
/// test kinds (ListsCase.Features), so a kind of the stack, such as Epic 7's storm warning, is not among them.
ClassMethod Uids(items As %DynamicArray) As %String
{
    Set uids = ""
    Set iterator = items.%GetIterator()
    While iterator.%GetNext(.index, .item) {
        Set uids = uids _ $Select(uids = "": "", 1: ",") _ item.uid
    }
    Quit uids
}

/// Writes a listed test job of the name in the state, with a plan unless acts is 0 (failed with the cause product).
ClassMethod Job(name As %String, state As %String = "open", acts As %Boolean = 1, listed As %Boolean = 1) As %String
{
    Set uid = $ClassMethod(..#Shapes, "JobUid", name)
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, $Parameter(..#Candidates, "JobKind"), state, $ClassMethod(..#Candidates, "JobItem"), "jobs", acts, $Select(listed: ..#ListedAt, 1: ""), $Select(state = "failed": "product", 1: "")))
    Quit uid
}

/// Writes a listed test warning of the name from the source, in the state (failed with the cause product).
ClassMethod Warning(name As %String, source As %String, state As %String = "open", listed As %Boolean = 1) As %String
{
    Set uid = $ClassMethod(..#Shapes, "UidOf", name)
    $$$ThrowOnError(##class(OcuDocket.Test.Product.IssueKpiFixture).Record(uid, , $Select(state = "failed": "open", 1: state), source))
    If listed {
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordListed("OcuHumidPeriod", uid, ..#ListedAt))
    }
    If state = "failed" {
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordFailed("OcuHumidPeriod", uid, "product"))
    }
    Quit uid
}

Method TestTheStripServesTheListedJobsAndWarningsOfTheTestKindsInOrder()
{
    If '..Guard() Quit
    Set openJob = ..Job("b-open")
    Set confirmed = ..Job("c-confirmed", "confirmed")
    Set failed = ..Job("a-failed", "failed")
    Set list = ..Job("d-list", "open", 0)
    Set withdrawn = ..Job("e-withdrawn", "withdrawn")
    Set unlisted = ..Job("f-unlisted", "open", 1, 0)
    Set decision = ..Put("decision")
    Set recorded = ..Warning("a-recorded", "recorded-sample")
    Set live = ..Warning("z-live", "weather-source")
    Set recordedFailed = ..Warning("b-recorded", "recorded-sample", "failed")
    Set gone = ..Warning("c-withdrawn", "weather-source", "withdrawn")
    Set unlistedWarning = ..Warning("d-unlisted", "weather-source", "open", 0)
    Set answer = ..Get("/v1/strip", .status)
    Do $$$AssertEquals(status, "200", "the strip is served")
    Set strip = answer.data
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", strip), "jobs,warnings", "its keys")
    Do $$$AssertEquals(..Uids(strip.jobs), failed _ "," _ openJob _ "," _ confirmed _ "," _ list, "the jobs of one kind come by uid, open, confirmed and failed ones with them")
    Do $$$AssertEquals(..Uids(strip.warnings), live _ "," _ recorded _ "," _ recordedFailed, "the live warning first, then the recorded ones by uid, open and failed")
    For absent = withdrawn, unlisted, decision, gone, unlistedWarning {
        Do $$$AssertTrue(strip.%ToJSON() '[ absent, absent _ " is not served")
    }
    Set jobs = strip.jobs
    Do $$$AssertEquals(jobs.%Get(1).confirm _ "|" _ jobs.%Get(1).list, "1|0", "an open job with a plan has Confirm")
    Do $$$AssertEquals(jobs.%Get(2).state _ "|" _ jobs.%Get(2).confirm, "confirmed|0", "a confirmed job has none")
    Do $$$AssertEquals(jobs.%Get(3).confirm _ "|" _ jobs.%Get(3).list, "0|1", "nor does an open job with no plan, which is a list")
    Do $$$AssertEquals(jobs.%Get(1).asksFirst _ "|" _ jobs.%Get(3).asksFirst, "1|0", "an open job with a plan asks first at its amount, one with no plan never does (DW-307)")
    Set job = jobs.%Get(0)
    Do $$$AssertEquals(job.state _ "|" _ job.cause _ "|" _ job.%GetTypeOf("rows") _ "|" _ job.confirm, "failed|product|null|0", "a failed job has its cause, no rows link and no Confirm")
    Do $$$AssertEquals(job.failure, ##class(OcuDocket.Text.Renderer).Render("items.failed.job-product"), "and the sentence of its cause")
    Set open = jobs.%Get(1)
    Do $$$AssertEquals(open.rows.label _ "|" _ open.rows.hideLabel, "See the lots|Hide the lots", "an open job's rows link has its words open and closed")
    Do $$$AssertEquals(open.rows.path, "/ocudocket/api/v1/strip/" _ ..Encoded(openJob) _ "/rows", "and the path of the strip's rows call")
    Do $$$AssertEquals(strip.warnings.%Get(0).source _ "|" _ strip.warnings.%Get(2).state, "weather-source|failed", "the warnings are shaped as the humidity contract has them")
}

Method TestTheJobOrderPutsTheFixedKindsFirstThenTheOthersByUid()
{
    Set jobs = [{"kind": "zz-b", "uid": "zz-b__2"}, {"kind": "chase-overdue-shipments", "uid": "chase-overdue-shipments__all"}, {"kind": "zz-a", "uid": "zz-a__9"}, {"kind": "pack-first-list", "uid": "pack-first-list__all"}, {"kind": "zz-b", "uid": "zz-b__1"}, {"kind": "remove-expired-stock", "uid": "remove-expired-stock__all"}]
    Set ordered = ##class(OcuDocket.Flow.Lists).JobOrder(jobs)
    Do $$$AssertEquals(..Uids(ordered), "remove-expired-stock__all,pack-first-list__all,chase-overdue-shipments__all,zz-a__9,zz-b__1,zz-b__2", "the fixed kinds in their order, then the others by uid")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Lists).JobOrder([]).%Size(), 0, "no job, no order")
}

Method TestTheRowsOfAFailedJobOfADecisionOrOfNothingAreNotFound()
{
    If '..Guard() Quit
    Set failed = ..Job("failed", "failed")
    Set withdrawn = ..Job("withdrawn", "withdrawn")
    Set decision = ..Put("decision")
    For uid = failed, withdrawn, decision, ..Uid("nobody") {
        Set answer = ..Get("/v1/strip/" _ uid _ "/rows", .status)
        Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", uid _ " has no rows on the strip")
    }
    Set job = ..Job("job")
    Set answer = ..Get("/v1/decisions/" _ job _ "/rows", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "a job uid has no rows on the decisions route")
}

Method TestAKindWhoseFeatureIsAbsentIsNotOnTheStrip()
{
    If '..Guard() Quit
    Set job = ..Job("job")
    Set warning = ..Warning("warning", "recorded-sample")
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures([])
    Set strip = ..Get("/v1/strip", .status).data
    Do $$$AssertEquals(strip.jobs.%Size() _ "|" _ strip.warnings.%Size(), "0|0", "with no feature present the strip is empty")
    Set answer = ..Get("/v1/strip/" _ job _ "/rows", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "and the job's rows are not found")
}

/// The node the worker job of the lock test answers through.
Parameter LockNode = "^IRIS.Temp.OcuDocketConfirmLock";

/// The job of the lock test: takes the lock of a Confirm of the uid, says so in the node, and holds it until the node says to let go
/// (or for one minute).
ClassMethod HoldLock(uid As %String, node As %String)
{
    Lock +^OcuDocket.Press("confirm", uid):10
    Set @node@("held") = $Test
    For wait = 1:1:600 {
        If $Get(@node@("release")) Quit
        Hang 0.1
    }
    Lock -^OcuDocket.Press("confirm", uid)
}

/// The amount of the test job, as a Confirm shows it.
ClassMethod Amount() As %String
{
    Quit $ClassMethod(..#Candidates, "JobItem").amount
}

/// The body of a Confirm with the amount shown.
ClassMethod Body(amount As %String) As %String
{
    Quit {"amountShown": (amount)}.%ToJSON()
}

/// The answer of the POST of the body to the Confirm of the uid, as an object, and its HTTP status code in status.
ClassMethod Post(uid As %String, body As %String, Output status As %String, channel As %String = "") As %DynamicObject
{
    Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/strip/" _ uid _ "/confirm", "POST", .httpStatus, .contentType, body, channel)
    Set status = $Extract(httpStatus, 1, 3)
    Quit {}.%FromJSON(text)
}

/// Posts the body and asserts that the answer is the status and code, that no press record, entry or record changed and the version
/// did not move, and that no command was sent to the change item.
Method AssertRefused(label As %String, uid As %String, body As %String, status As %String, code As %String)
{
    Set before = ##class(OcuDocket.Test.Api.DecisionsAreaTest).Fingerprint(), base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set count = ##class(OcuDocket.Test.Api.DecisionsAreaTest).PressCount()
    Set answer = ..Post(uid, body, .got)
    Do $$$AssertEquals(got _ "|" _ answer.code, status _ "|" _ code, label _ ": " _ status _ " " _ code)
    Do $$$AssertEquals(##class(OcuDocket.Test.Api.DecisionsAreaTest).Fingerprint(), before, label _ ": no press record, entry or record changed and the version did not move")
    Do $$$AssertEquals(##class(OcuDocket.Test.Api.DecisionsAreaTest).PressCount(), count, label _ ": the press count is unchanged")
    For class = "OcuDocket.Flow.Confirm", "OcuDocket.Flow.CompleteCall", "OcuDocket.Flow.Refusal", "OcuDocket.Flow.FullNameLookup" {
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, class), 0, label _ ": no " _ class _ " was sent")
    }
}

Method TestConfirmRefusesAStoppedInstanceBeforeAnyPressRecord()
{
    If '..Guard() Quit
    Set uid = ..Job("stopped")
    Kill ^||StripStateSaved
    Merge ^||StripStateSaved = ^OcuDocket.State
    Try {
        Do ##class(OcuDocket.Store.State).StopChanges()
        Do ..AssertRefused("stopped", uid, ..Body(..Amount()), "409", "changes-stopped")
        Do ..AssertRefused("stopped, bad body", uid, "nonsense", "409", "changes-stopped")
    } Catch exception {
        Do $$$AssertTrue(0, "the stopped refusal raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||StripStateSaved
    Kill ^||StripStateSaved
}

Method TestConfirmRefusesABodyThatIsNotExactlyAnAmountShown()
{
    If '..Guard() Quit
    Set uid = ..Job("body")
    For body = "", "nonsense", "[]", "{}", "{""optionId"":""cancel""}", "{""amountShown"":""19302.50"",""extra"":1}", "{""amountShown"":""19302.50"",""optionId"":""cancel""}", "{""amountShown"":19302.5}", "{""amountShown"":""19302.5""}", "{""amountShown"":""19302,50""}", "{""amountShown"":""""}", "{""amountShown"":""-1.00""}", "{""amountShown"":""19302.50 ""}" {
        Do ..AssertRefused("body " _ body, uid, body, "400", "invalid-request")
    }
}

Method TestConfirmAnswersNotFoundForWhatIsNotAListedJob()
{
    If '..Guard() Quit
    Set body = ..Body(..Amount())
    Set unlisted = ..Job("unlisted", "open", 1, 0)
    Set withdrawn = ..Job("withdrawn", "withdrawn")
    Set decision = ..Put("confirmdecision")
    // Uids longer than the 50 characters of a candidate uid (Area MostUid): one past it, one of 300, and one of 600 characters, which
    // is so long that a lock on it fails with a subscript error (measured on 2026.1: 300 characters lock, 600 do not): only the
    // MostUid check keeps such a uid from the lock.
    For uid = unlisted, withdrawn, decision, $ClassMethod(..#Shapes, "JobUid", "nobody"), "zz-test-job__a'b;c%d", $Translate($Justify("", 51), " ", "x"), $Translate($Justify("", 300), " ", "x"), $Translate($Justify("", 600), " ", "x") {
        Do ..AssertRefused("uid " _ $Extract(uid, 1, 40), uid, body, "404", "not-found")
    }
}

Method TestConfirmAnswersNotOpenForAJobThatHasNoConfirmOrWhoseAmountDoesNotHold()
{
    If '..Guard() Quit
    Set body = ..Body(..Amount())
    For state = "confirmed", "failed" {
        Do ..AssertRefused(state, ..Job(state, state), body, "409", "not-open")
    }
    // The job has an amount above the large amount and no plan: it is a list, so a Confirm is refused whatever the body says.
    Do ..AssertRefused("no plan", ..Job("noplan", "open", 0), body, "409", "not-open")
    Set uid = ..Job("amount")
    Do ..AssertRefused("another amount", uid, ..Body($FNumber(..Amount() + 0.01, "", 2)), "409", "not-open")
    Do ..AssertRefused("no amount against an amount", uid, "{""amountShown"":null}", "409", "not-open")
}

Method TestConfirmAnswersNotOpenWithNoRecordWhileAnotherPressHoldsTheLock()
{
    If '..Guard() Quit
    Set uid = ..Job("lock")
    Set node = ..#LockNode
    Kill @node
    Job ##class(OcuDocket.Test.Api.StripAreaTest).HoldLock(uid, node)
    Set held = ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "held", 30)
    Do $$$AssertTrue(held && $Get(@node@("held")), "a job holds the lock of the job")
    If held {
        Do ..AssertRefused("lock held", uid, ..Body(..Amount()), "409", "not-open")
    }
    Set @node@("release") = 1
    For wait = 1:1:50 {
        Lock +^OcuDocket.Press("confirm", uid):0
        If $Test Quit
        Hang 0.2
    }
    Do $$$AssertTrue($Test, "the lock is free once the job lets go")
    Lock -^OcuDocket.Press("confirm", uid)
    Kill @node
}

/// The node the worker job of the lock-free check answers through.
Parameter FreeNode = "^IRIS.Temp.OcuDocketConfirmLockFree";

/// The job of LockIsFree: takes the lock of a Confirm of the uid with no wait, says in the node whether it got it, and lets go.
ClassMethod TryLock(uid As %String, node As %String)
{
    Lock +^OcuDocket.Press("confirm", uid):0
    Set @node@("got") = $Test
    If $Test Lock -^OcuDocket.Press("confirm", uid)
    Set @node@("done") = 1
}

/// Whether another process takes the lock of a Confirm of the uid at once (one process can take its own lock again, so a job
/// makes the try): 1 when it got it.
ClassMethod LockIsFree(uid As %String) As %Boolean
{
    Set node = ..#FreeNode
    Kill @node
    Job ##class(OcuDocket.Test.Api.StripAreaTest).TryLock(uid, node)
    Set finished = ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "done", 30)
    Set free = finished && $Get(@node@("got"))
    Kill @node
    Quit free
}

/// The number of messages of the class sent after the header base.
ClassMethod Sent(base As %Integer, class As %String) As %Integer
{
    Quit ##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, class)
}

/// The lock of a Confirm is released on every path that holds it: a refusal inside the lock (a job with no Confirm, an amount that
/// does not hold, a uid that is not served) and the answer after a press (TestConfirmAnswersWithTheCodeOfTheRecord...). The
/// applied and failed answers are in ConfirmFlowTest.
Method TestConfirmReleasesItsLockAfterARefusalInsideIt()
{
    If '..Guard() Quit
    Set confirmed = ..Job("lockconfirmed", "confirmed")
    Set answer = ..Post(confirmed, ..Body(..Amount()), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "a confirmed job is refused with not-open")
    Do $$$AssertTrue(..LockIsFree(confirmed), "and the lock of the job is free: another process takes it")
    Set uid = ..Job("lockamount")
    Set answer = ..Post(uid, ..Body($FNumber(..Amount() + 0.01, "", 2)), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "an amount that differs is refused with not-open")
    Do $$$AssertTrue(..LockIsFree(uid), "and the lock of the job is free")
    Set unlisted = ..Job("lockunlisted", "open", 1, 0)
    Set answer = ..Post(unlisted, ..Body(..Amount()), .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "a job that is not listed is not-found")
    Do $$$AssertTrue(..LockIsFree(unlisted), "and the lock of the uid is free")
}

/// A Confirm that the area lets through but the change item refuses (the test's plug-in is not planted, so the plug-in does not
/// return the job when the command checks again) is answered with the code of the press record: the area sends the command, the
/// change item ends the record refused, nothing is applied or logged, and the lock is released.
Method TestConfirmAnswersWithTheCodeOfTheRecordWhenTheChangeItemRefusesTheCommand()
{
    If '..Guard() Quit
    Set uid = ..Job("refusedcommand")
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set count = ##class(OcuDocket.Test.Api.DecisionsAreaTest).PressCount(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set answer = ..Post(uid, ..Body(..Amount()), .status, "screen")
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "the press is answered with the code of the record the change item ended")
    Do $$$AssertTrue(..Sent(base, "OcuDocket.Flow.Confirm") >= 1, "the Confirm command was sent")
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.CompleteCall") + ..Sent(base, "OcuDocket.Flow.Refusal"), 0, "and no call that takes a decision was made")
    Do $$$AssertEquals(##class(OcuDocket.Test.Api.DecisionsAreaTest).PressCount(), count + 1, "one press record was written")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(##class(OcuDocket.Test.Api.DecisionsAreaTest).LastPress())
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "refused|not-open", "the record is ended refused with not-open")
    Do $$$AssertEquals(press.Command _ "|" _ press.Channel, "OcuDocket.Flow.Confirm|screen", "it names the command and the channel")
    Set rests = {"uid": (uid)}
    Do rests.%Set("amountShown", ..Amount(), "string")
    Do $$$AssertEquals(press.RestsOn, rests.%ToJSON(), "it rests on the uid and the amount shown")
    $$$ThrowOnError(##class(OcuDocket.Flow.Lists).Job(uid, ##class(OcuDocket.Api.Area).Context(), .item, .effect))
    Do $$$AssertEquals(press.StatedEffect, effect.%ToJSON(), "it states the job's effect as the area served it")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "open", "the job is untouched: still open")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries() _ "|" _ ##class(OcuDocket.Store.State).ChangeNumber(), entries _ "|" _ number, "nothing was logged and the version did not move")
    Do $$$AssertTrue(..LockIsFree(uid), "the lock of the job is free afterwards")
}

/// A job whose amount is null is confirmed with an amountShown of null (null against null): the area sends the command and
/// answers from the record, where the other tests of the route refuse before any press record.
Method TestConfirmOfAJobWithNoAmountAndANullAmountShownIsSentAndAnswered()
{
    If '..Guard() Quit
    Set uid = $ClassMethod(..#Shapes, "JobUid", "noamount")
    Set item = $ClassMethod(..#Candidates, "JobItem")
    Do item.%Set("amount", "", "null")
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, $Parameter(..#Candidates, "JobKind"), "open", item, "jobs", 1, ..#ListedAt))
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set count = ##class(OcuDocket.Test.Api.DecisionsAreaTest).PressCount()
    Set answer = ..Post(uid, "{""amountShown"":null}", .status, "screen")
    Do $$$AssertEquals(##class(OcuDocket.Test.Api.DecisionsAreaTest).PressCount(), count + 1, "a press record was written: the area let the null amount through")
    Do $$$AssertTrue(..Sent(base, "OcuDocket.Flow.Confirm") >= 1, "and the Confirm command was sent")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(##class(OcuDocket.Test.Api.DecisionsAreaTest).LastPress())
    Do $$$AssertEquals(press.RestsOn, "{""uid"":""" _ uid _ """,""amountShown"":null}", "the record rests on a null amount shown")
    Do $$$AssertEquals(status _ "|" _ answer.code _ "|" _ press.Outcome, "409|not-open|refused", "the answer is the code of the record the change item ended (no plug-in is planted)")
}

/// While the instance is not ready (its ready marker is held away, as ChangesTest does), a Confirm is refused not-ready at once
/// (DW-751): 409 with the catalog's not-ready message, before any press record, with no command sent, and the job and the log are
/// untouched.
Method TestConfirmWhileTheInstanceIsNotReadyIsRefusedNotReadyAtOnceBeforeAnyRecord()
{
    If '..Guard() Quit
    Set uid = ..Job("notready")
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set count = ##class(OcuDocket.Test.Api.DecisionsAreaTest).PressCount(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    Set ready = folder _ "ready", held = folder _ "ready-held-by-test"
    If '##class(%File).Exists(ready) {
        Do $$$AssertTrue(0, "the stack's ready marker is there")
        Quit
    }
    Set moved = ##class(%File).Rename(ready, held)
    Set answer = "", status = "", seconds = ""
    If moved {
        Try {
            Set start = ##class(OcuDocket.Core.Clock).Ticks()
            Set answer = ..Post(uid, ..Body(..Amount()), .status, "screen")
            Set seconds = ##class(OcuDocket.Flow.Press).Since(start)
        } Catch exception {
            Do $$$AssertEquals(exception.DisplayString(), "", "the Confirm answers without an error")
        }
        Do ##class(%File).Rename(held, ready)
    }
    Do $$$AssertTrue(moved && ##class(%File).Exists(ready), "the ready marker was held away and is back")
    Do $$$AssertEquals(status _ "|" _ $Select($IsObject(answer): answer.code, 1: ""), "409|not-ready", "the press is refused not-ready")
    Do $$$AssertEquals($Select($IsObject(answer): answer.message, 1: ""), ##class(OcuDocket.Text.Renderer).Render("common.error.not-ready"), "with the catalog's not-ready message")
    Do $$$AssertTrue((seconds '= "") && (seconds < 10), "at once, not after the 50-second deadline: " _ $Select(seconds = "": "no time measured", 1: $FNumber(seconds, "", 3) _ " s"))
    Do $$$AssertEquals(##class(OcuDocket.Test.Api.DecisionsAreaTest).PressCount(), count, "no press record was written")
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.Confirm") + ..Sent(base, "OcuDocket.Flow.CompleteCall") + ..Sent(base, "OcuDocket.Flow.Refusal"), 0, "and no command was sent")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "open", "the job is untouched")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries, "and nothing was logged")
}

/// The answer of an applied or failed press is made from its record alone (Area.PressAnswer, which the Confirm and the Approve
/// answers share): an applied record gives its sentence, its stated effect, the figures it moved, its entry and its version as
/// they are on the record, with the remaining sentence given; a failed record gives no effect, no figures and a null entry when it
/// names none. The record is built in memory and never saved.
Method TestThePressAnswerIsTheRecordsOutcomeSentenceEffectMovedFiguresEntryAndVersion()
{
    Set press = ##class(OcuDocket.Store.Press).%New()
    Set press.Outcome = "applied", press.Sentence = "Zz sentence.", press.LogEntry = "log-0042", press.StateVersion = "zz-7"
    Set press.StatedEffect = "[{""name"":""Zz stock"",""before"":{""text"":""8 lots"",""value"":""8""},""after"":{""text"":""1 lot"",""value"":""1""}}]"
    Set press.Moved = "[{""id"":""zz-k1"",""figure"":{""text"":""t2"",""value"":""v2""}}]"
    Set answer = ##class(OcuDocket.Api.Area).PressAnswer(press, "Zz left.")
    Do $$$AssertEquals(answer.%ToJSON(), "{""outcome"":""applied"",""sentence"":""Zz sentence."",""effect"":" _ press.StatedEffect _ ",""moved"":" _ press.Moved _ ",""remaining"":""Zz left."",""logEntry"":""log-0042"",""stateVersion"":""zz-7""}", "an applied answer is the record's outcome, sentence, effect, moved figures, entry and version")
    Set press.Outcome = "failed", press.LogEntry = ""
    Set answer = ##class(OcuDocket.Api.Area).PressAnswer(press, "")
    Do $$$AssertEquals(answer.outcome _ "|" _ answer.effect.%ToJSON() _ "|" _ answer.moved.%ToJSON() _ "|" _ answer.%GetTypeOf("logEntry"), "failed|[]|[]|null", "a failed answer has no effect, no figures and a null entry")
}

}
