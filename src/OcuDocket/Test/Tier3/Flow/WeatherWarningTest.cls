/// Pins the live storm warning end to end on an installed instance of a stack: feed commands of the weather source with built
/// rows (OcuDocket.Flow.Feed through the gate, so the recompute reads the stored live readings) give a humid period its own
/// storm warning record of the source weather-source with the fetch time, which the reconcile raises, analyzes and lists as an
/// issue of the product; a period is withdrawn, and its issue closed, only after two good fetches in a row no longer hold it
/// (U-110, DW-389): one dropping fetch, and a failed attempt, change nothing, and the next fetch that holds the period is the
/// same record, updated; a fetch made after the period has ended withdraws it at once; the same start does not return after the
/// withdrawal; another start is a new listed warning. A fetch that moves a period's start (U-120) leaves the old and the new
/// warning open for that one fetch: the tile and task check 3 show only the newest fetch's figures, the new warning's issue
/// text names the start of the one it replaces, and the old warning is withdrawn one good fetch later. A new warning's issue text
/// names no start when the older record of the source does not overlap its hours or is already withdrawn when the analysis runs,
/// and OcuDocket.Ops.StormWarningKpi.Replaced, called with the stored records, names none whose dataTime is not older (its three
/// filters). A dropping fetch leaves the kept record unwritten (its lastUpdatedTime stays). A period already under way
/// is withdrawn by the second dropping fetch though the first fetch's past hours stay stored (QA). The issue KPI is the loaded storm
/// warning declaration when one exists and the fixture's otherwise (OcuDocket.Test.Product.StormKpiFixture). STACK ONLY, NEVER A
/// DEVELOPMENT SLOT: it switches step 1 on, creates and deletes product issues, analyses, readings and feed events. It runs only
/// where an install has ended and stops at once on any other instance, before any change. The fixture holds the reconciler's
/// pause, and the install's record ^OcuDocket.Config is put back and the fixture's classes are removed when the class ends. The
/// recorded sample's warning (source recorded-sample) and its issue stay listed throughout: the fixture removes only the records,
/// issues and analyses of the weather source, and the class counts only the issues of those records.
Class OcuDocket.Test.Tier3.Flow.WeatherWarningTest Extends %UnitTest.TestCase
{

/// The fixture of the issue KPI and the helpers of the weather tests.
Parameter Fixture = "OcuDocket.Test.Product.StormKpiFixture";

Parameter Helpers = "OcuDocket.Test.Flow.WeatherTest";

/// The seconds between two polls of an analysis, and the most seconds waited for it to end.
Parameter PollEvery = 2;

Parameter PollUntil = 150;

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// The marks of the feed events and the readings before the class ran.
Property EventMark As %Integer;

Property ReadingMark As %Integer;

/// The recorded storm warning as the class found it (IssueKpiFixture.RecordedLine).
Property RecordedBefore As %String;

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = $ClassMethod(..#Fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Set ..EventMark = ##class(OcuDocket.Test.Product.ReadingsFixture).Mark("OcuFeedEvent")
    Set ..ReadingMark = ##class(OcuDocket.Test.Product.ReadingsFixture).Mark("OcuHumidityReading")
    Set ..RecordedBefore = ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedLine()
    Set ..Ready = 1
    Quit $$$OK
}

/// Cleans up and unloads the fixture, then checks that the recorded storm warning reads as the class found it: the same uid,
/// issueUid and listedAt, and its issue and analyses still there. The manager reports an error status against the class.
Method OnAfterAllTests() As %Status
{
    If ..Ready Do ..Clean()
    Do $ClassMethod(..#Fixture, "Unload")
    If '..Ready Quit $$$OK
    Set recorded = ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedLine()
    If recorded '= ..RecordedBefore Quit $$$ERROR($$$GeneralError, "After the clean-up the recorded storm warning reads " _ recorded _ ", not " _ ..RecordedBefore _ " (uid|issueUid|listedAt|issues|open|analyses).")
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do ..Clean()
        Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Reset"), "the KPI and the records start clean")
    }
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do $ClassMethod(..#Fixture, "Reset")
        Do ..Clean()
    }
    Quit $$$OK
}

/// Removes the feed events and the weather-source readings written since the class began.
Method Clean()
{
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Do $ClassMethod(fixture, "DeleteSince", "OcuFeedEvent", ..EventMark)
    Do $ClassMethod(fixture, "DeleteSince", "OcuHumidityReading", ..ReadingMark, "source = 'weather-source'")
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Sends a feed command of the instant, with rows of hourly readings of the humidity from the first hour, and asserts it applied.
Method Feed(attemptedAt As %String, first As %String, count As %Integer, humidity As %Numeric)
{
    Do ..FeedRows(attemptedAt, $ClassMethod(..#Helpers, "Humid", first, count, humidity, attemptedAt))
}

/// Sends a feed command of the instant and the outcome (good by default) with the rows, and asserts it applied.
Method FeedRows(attemptedAt As %String, rows As %DynamicArray, outcome As %String = "good")
{
    Set command = $ClassMethod(..#Helpers, "Feed", attemptedAt, outcome, rows)
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .reply, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do $$$AssertEquals(reply.Outcome, "applied", "the " _ outcome _ " feed of " _ attemptedAt _ " is applied")
}

/// The rows of one fetch of the instant: a current reading of the humidity observed at the instant given, then count hourly
/// forecast hours from the first hour, of the humidity, the first dry of them at 50 percent.
ClassMethod Rows(attemptedAt As %String, observed As %String, current As %Numeric, first As %String, count As %Integer, humidity As %Numeric, dry As %Integer = 0) As %DynamicArray
{
    Set rows = [({"uid": ("weather-source-current-" _ $ClassMethod(..#Helpers, "Compact", observed)), "source": "weather-source", "readingHour": (observed), "humidity": (current _ ".00"), "readingType": "current", "dataTime": (attemptedAt)})]
    Set humid = $ClassMethod(..#Helpers, "Humid", first, count, humidity, attemptedAt)
    For i = 0:1:count - 1 {
        If i < dry Do humid.%Get(i).%Set("humidity", "50.00")
        Do rows.%Push(humid.%Get(i))
    }
    Quit rows
}

/// The text of the latest analysis of the issue.
ClassMethod Analysis(issueUid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 rootCauseAnalysis FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE uid = ?) ORDER BY runSequence DESC", issueUid)
    Quit $Select(result.%Next(): result.%Get("rootCauseAnalysis"), 1: "")
}

/// Lists the record of the period that a feed has just stored: reconcile to raise its issue, wait for its analysis, reconcile to
/// list it. issueUid is the record's issue.
Method ListRecord(uid As %String, Output issueUid As %String)
{
    Do ..Reconcile()
    Set issueUid = ..Row(uid).issueUid
    Do $$$AssertNotEquals(issueUid, "", "the record " _ uid _ " holds its issue")
    If issueUid = "" Quit
    Do $$$AssertEquals(..WaitEnded(issueUid), "completed", "the issue's analysis completes")
    Do ..Reconcile()
    Do $$$AssertTrue($ClassMethod("OcuDocket.Test.Tier3.Flow.ReconcileTest", "IsInstant", ..Row(uid).listedAt), "the record " _ uid _ " is listed")
}

/// A reconcile sent through the gate, and the gate's answer asserted.
Method Reconcile() As OcuDocket.Flow.Outcome
{
    Set outcome = $ClassMethod("OcuDocket.Test.Tier3.Flow.ReconcileTest", "ReconcileOutcome", .sc)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do $$$AssertEquals(outcome.Outcome, "applied", "the reconcile is applied")
    Quit outcome
}

/// The uid of the storm warning record of the period that starts at the hour.
ClassMethod Uid(start As %String) As %String
{
    Quit "storm-warning__weather-source_" _ $ClassMethod(..#Helpers, "Compact", start)
}

/// The row of the record: an object that holds found, issueUid, listedAt, state, source, dataTime, lastUpdatedTime.
ClassMethod Row(uid As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidPeriod", "issueUid, listedAt, state, source, dataTime, lastUpdatedTime", uid)
}

/// The number of issues the KPI holds for a record of the weather source (the recorded sample's issue is not counted).
ClassMethod Issues() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = ? AND impactedObjectId %STARTSWITH 'storm-warning__weather-source_'", $ClassMethod(..#Fixture, "Name"))
    Do result.%Next()
    Quit +result.n
}

/// The status and the resolution type of the issue with the uid.
ClassMethod Issue(issueUid As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issueUid)
}

/// Waits until the latest analysis of the issue has ended (completed, failed or terminated), at most PollUntil seconds, and answers
/// its status.
ClassMethod WaitEnded(issueUid As %String) As %String
{
    Set status = "none"
    For waited = 0:..#PollEvery:..#PollUntil {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 status FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE uid = ?) ORDER BY runSequence DESC", issueUid)
        Set status = $Select(result.%Next(): result.%Get("status"), 1: "none")
        If (status = "completed") || (status = "failed") || (status = "terminated") Quit
        Hang ..#PollEvery
    }
    Quit status
}

/// Feeds a humid period that starts at the first hour, 13 hours of 95 percent, at the instant, and lists its warning: one
/// reconcile raises the issue, the wait lets its analysis end, and a second reconcile lists the record. issueUid is the record's
/// issue, empty when it has none.
Method ListPeriod(attemptedAt As %String, first As %String, Output issueUid As %String)
{
    Set issueUid = ""
    Do ..Feed(attemptedAt, first, 13, 95)
    Set uid = ..Uid(first)
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.found, 1, "the period has its record")
    Do $$$AssertEquals(row.state _ "|" _ row.source _ "|" _ row.dataTime, "open|weather-source|" _ attemptedAt, "open, of the source weather-source, with the fetch time")
    Do ..ListRecord(uid, .issueUid)
}

Method TestALivePeriodHasItsOwnOpenWarningItsIssueAndIsListed()
{
    If '..Guard() Quit
    Set zero = $ClassMethod(..#Helpers, "HourAt", $ClassMethod(..#Helpers, "Now"), 0)
    Set first = $ClassMethod(..#Helpers, "Shift", zero, 2 * 3600), fetched = $ClassMethod(..#Helpers, "Shift", zero, 600)
    Do ..ListPeriod(fetched, first, .issueUid)
    Do $$$AssertEquals(..Issues(), 1, "the KPI holds the period's one issue")
    Do $$$AssertEquals(..Issue(issueUid).status, "open", "which is open")
}

Method TestAFeedThatDropsThePeriodTwiceInARowWithdrawsItClosesItsIssueAndTheSameStartDoesNotReturn()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set first = $ClassMethod(helpers, "Shift", zero, 2 * 3600)
    Set fetched = $ClassMethod(helpers, "Shift", zero, 600)
    Do ..ListPeriod(fetched, first, .issueUid)
    If issueUid = "" Quit
    Set uid = ..Uid(first)

    // A later fetch whose hours cover the period are all dry: one drop keeps the period.
    Do ..Feed($ClassMethod(helpers, "Shift", zero, 3600), $ClassMethod(helpers, "Shift", zero, 3600), 40, 50)
    Do ..Reconcile()
    Set kept = ..Row(uid)
    Do $$$AssertEquals(kept.state _ "|" _ kept.dataTime, "open|" _ fetched, "one drop: the record is open and unchanged")
    Do $$$AssertEquals(..Issue(issueUid).status, "open", "one drop: its issue is open")

    // A second dry fetch in a row withdraws it.
    Do ..Feed($ClassMethod(helpers, "Shift", zero, 7200), $ClassMethod(helpers, "Shift", zero, 7200), 40, 50)
    Do $$$AssertEquals(..Row(uid).state, "withdrawn", "dropped twice: the record is withdrawn")
    Do ..Reconcile()
    Set issue = ..Issue(issueUid)
    Do $$$AssertEquals(issue.status, "closed", "dropped twice: its issue is closed")
    Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "dropped twice: by the reconcile's close, not by the product's own: " _ issue.resolutionType)
    Set stamp = ..Row(uid).lastUpdatedTime
    Set issues = ..Issues()

    // The same start comes back in a later fetch: nothing returns.
    Do ..Feed($ClassMethod(helpers, "Shift", zero, 3 * 3600), first, 13, 95)
    Do ..Reconcile()
    Set again = ..Row(uid)
    Do $$$AssertEquals(again.state, "withdrawn", "again: the record is still withdrawn")
    Do $$$AssertEquals(again.lastUpdatedTime, stamp, "again: and was not written")
    Do $$$AssertEquals(..Issues(), issues, "again: the KPI holds no new issue")
    Do $$$AssertEquals(..Issue(issueUid).status, "closed", "again: and the issue is still closed")
}

/// DW-389 and U-110: a fetch with one hour at 89 percent inside the period holds no 12-hour run, and the record, its issue and its
/// listing stay as they were; the next fetch that holds the period is the same record, updated to its time, with the same issue.
Method TestOneDroppingFetchKeepsTheWarningAndTheNextThatHoldsItIsTheSameRecord()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set first = $ClassMethod(helpers, "Shift", zero, 2 * 3600)
    Set fetched = $ClassMethod(helpers, "Shift", zero, 600)
    Do ..ListPeriod(fetched, first, .issueUid)
    If issueUid = "" Quit
    Set uid = ..Uid(first)
    Set before = ..Row(uid)
    Set listedAt = before.listedAt
    Set second = $ClassMethod(helpers, "Shift", zero, 3600)
    Set rows = $ClassMethod(helpers, "Humid", first, 13, 95, second)
    Do rows.%Get(6).%Set("humidity", "89.00")
    Do ..FeedRows(second, rows)
    Do ..Reconcile()
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.dataTime _ "|" _ row.issueUid _ "|" _ row.listedAt, "open|" _ fetched _ "|" _ issueUid _ "|" _ listedAt, "after the dip: open, with the first fetch's time, the same issue, still listed")
    Do $$$AssertEquals(row.lastUpdatedTime, before.lastUpdatedTime, "after the dip: and the record was not written")
    Do $$$AssertEquals(..Issue(issueUid).status, "open", "after the dip: the issue is open")
    Do $$$AssertEquals(..Issues(), 1, "after the dip: and the KPI holds no other")
    Set third = $ClassMethod(helpers, "Shift", zero, 7200)
    Do ..Feed(third, first, 13, 95)
    Do ..Reconcile()
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.dataTime _ "|" _ row.issueUid _ "|" _ row.listedAt, "open|" _ third _ "|" _ issueUid _ "|" _ listedAt, "after the next fetch that holds it: the same record, updated to its time, the same issue, listed at the same time")
    Do $$$AssertEquals(..Issue(issueUid).status, "open", "and the issue is still open")
    Do $$$AssertEquals(..Issues(), 1, "and the KPI holds its one issue")
}

/// A failed attempt (no rows, a feed event) is no fetch: it neither drops nor keeps a warning, so the first good fetch that drops
/// the period keeps it and the second withdraws it, however many failed attempts lie between.
Method TestAFailedAttemptNeitherDropsNorKeepsAWarning()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set first = $ClassMethod(helpers, "Shift", zero, 2 * 3600)
    Set fetched = $ClassMethod(helpers, "Shift", zero, 600)
    Do ..ListPeriod(fetched, first, .issueUid)
    If issueUid = "" Quit
    Set uid = ..Uid(first)
    Do ..FeedRows($ClassMethod(helpers, "Shift", zero, 1800), [], "no-answer")
    Do $$$AssertEquals(..Row(uid).state _ "|" _ ..Row(uid).dataTime, "open|" _ fetched, "a failed attempt: the record is as it was")
    Do ..Feed($ClassMethod(helpers, "Shift", zero, 3600), $ClassMethod(helpers, "Shift", zero, 3600), 40, 50)
    Do $$$AssertEquals(..Row(uid).state, "open", "the first good fetch that drops it keeps it")
    Do ..FeedRows($ClassMethod(helpers, "Shift", zero, 5400), [], "refused-connection")
    Do $$$AssertEquals(..Row(uid).state, "open", "a second failed attempt: still open")
    Do ..Feed($ClassMethod(helpers, "Shift", zero, 7200), $ClassMethod(helpers, "Shift", zero, 7200), 40, 50)
    Do $$$AssertEquals(..Row(uid).state, "withdrawn", "the second good fetch that drops it withdraws it")
    Do ..Reconcile()
    Do $$$AssertEquals(..Issue(issueUid).status, "closed", "and its issue is closed")
}

/// U-120, FR-22: a fetch that moves a period's start (S2 is S1's hours without the first two, and two more) leaves S1 (the first
/// fetch's time) and S2 (the second's) open and listed for that one fetch. The tile and task check 3 show only the second
/// fetch's reading, peak and time; two issues are open and S2's analysis text ends with the sentence that names S1's start,
/// where S1's has none; the next fetch, which holds S2, withdraws S1.
Method TestAFetchThatMovesThePeriodsStartShowsTheNewestOnTheTileAndTheCheckAndLabelsTheIssue()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set one = $ClassMethod(helpers, "Shift", zero, 2 * 3600), two = $ClassMethod(helpers, "Shift", zero, 4 * 3600)
    Set a = $ClassMethod(helpers, "Shift", zero, 600), b = $ClassMethod(helpers, "Shift", zero, 3600), c = $ClassMethod(helpers, "Shift", zero, 7200)
    Set uidOne = ..Uid(one), uidTwo = ..Uid(two)

    // A holds S1 at 99 percent, with a current reading.
    Do ..FeedRows(a, ..Rows(a, $ClassMethod(helpers, "Shift", zero, 300), 88, one, 13, 99))
    Do $$$AssertEquals(..Row(uidOne).found _ "|" _ ..Row(uidOne).state, "1|open", "A: S1 has its open record")
    Do ..ListRecord(uidOne, .issueOne)
    If issueOne = "" Quit

    // B holds S2, S1's hours less the first two and two more, at 95 percent, with a current reading.
    Do ..FeedRows(b, ..Rows(b, $ClassMethod(helpers, "Shift", zero, 3300), 76, one, 15, 95, 2))
    Set rowOne = ..Row(uidOne), rowTwo = ..Row(uidTwo)
    Do $$$AssertEquals(rowOne.state _ "|" _ rowOne.dataTime, "open|" _ a, "B: S1 is open, with A's time")
    Do $$$AssertEquals(rowTwo.state _ "|" _ rowTwo.dataTime, "open|" _ b, "B: S2 is open, with B's time")
    Do ..ListRecord(uidTwo, .issueTwo)
    If issueTwo = "" Quit
    Do $$$AssertEquals(..Issues(), 2, "B: two open weather-source issues")
    Do $$$AssertEquals(..Issue(issueOne).status _ "|" _ ..Issue(issueTwo).status, "open|open", "B: both open")
    Do $$$AssertTrue($ClassMethod("OcuDocket.Test.Tier3.Flow.ReconcileTest", "IsInstant", ..Row(uidOne).listedAt), "B: S1 is listed")

    // The home tile and task check 3 hold B's reading, peak and time and name no older warning.
    Set data = ##class(OcuDocket.Test.Api.HumidityTest).Envelope(.status).data
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "the humidity call answers 200: " _ status)
    Do $$$AssertEquals(data.live.humidity.text _ "|" _ data.live.dataTime, "76%|" _ b, "the live reading is B's")
    Do $$$AssertEquals(data.peak.humidity.text _ "|" _ data.peak.dataTime, "95%|" _ b, "the peak is B's 95%, not A's 99%")
    Set tile = ##class(OcuDocket.Test.Api.HumidityTest).Tile(, .tileStatus)
    Do $$$AssertEquals(tile.figure.text, "76%", "the tile shows B's live reading")
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/humidity/task-check", "GET", .checkStatus, .contentType)
    Do $$$AssertEquals($Extract(checkStatus, 1, 3), "200", "task check 3 answers 200: " _ checkStatus)
    Set check = {}.%FromJSON(body).data
    Do $$$AssertEquals(check.live.humidity.text _ "|" _ check.live.dataTime, "76%|" _ b, "task check 3 holds B's live reading")
    Do $$$AssertEquals(check.check.rows.%Size(), 3, "task check 3 has three rows")
    Set unmarked = 0
    Set iterator = check.check.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If row.mark '= "matches" Set unmarked = unmarked + 1
    }
    Do $$$AssertEquals(unmarked, 0, "and each matches the README")

    // The new warning's issue says which warning it replaces, and the old one's says nothing of it.
    Set sentence = ##class(OcuDocket.Text.Renderer).RenderForRecord("storm-warning.issue.replaces", {"replaced": (one)}, 512)
    Set textTwo = ..Analysis(issueTwo), textOne = ..Analysis(issueOne)
    Do $$$AssertTrue(textTwo [ sentence, "S2's analysis text holds the replaces sentence")
    Do $$$AssertEquals($Extract(textTwo, $Length(textTwo) - $Length(sentence) + 1, *), sentence, "and ends with it")
    Do $$$AssertTrue(sentence [ "UTC", "which names S1's start in the record form")
    Do $$$AssertTrue(textOne '[ "replaces", "S1's analysis text has no such sentence")

    // C holds S2 again: S1 is withdrawn, S2 is the same record updated.
    Do ..FeedRows(c, ..Rows(c, $ClassMethod(helpers, "Shift", zero, 6900), 74, two, 13, 95))
    Do $$$AssertEquals(..Row(uidOne).state, "withdrawn", "C: S1 is withdrawn")
    Set rowTwo = ..Row(uidTwo)
    Do $$$AssertEquals(rowTwo.state _ "|" _ rowTwo.dataTime _ "|" _ rowTwo.issueUid, "open|" _ c _ "|" _ issueTwo, "C: S2 is the same record, updated to C's time")
    Do ..Reconcile()
    Do $$$AssertEquals(..Issue(issueOne).status _ "|" _ ..Issue(issueTwo).status, "closed|open", "C: S1's issue is closed and S2's is open")
}

/// The lead of the sentence storm-warning.issue.replaces (all of it before the start it names), from the catalog.
ClassMethod ReplacesLead() As %String
{
    Set sentence = ##class(OcuDocket.Text.Renderer).RenderForRecord("storm-warning.issue.replaces", {"replaced": "2026-12-11T00:00:00Z"}, 512)
    Quit $Piece(sentence, " from ", 1)
}

/// The filters of StormWarningKpi.Replaced, case 1 (the hours): S1 is open and older, S3 starts after S1 has ended and is
/// raised and analyzed while S1 is still open (one dropping fetch keeps it), and S3's analysis text names no start.
Method TestANewWarningThatOverlapsNoOlderOneNamesNone()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set one = $ClassMethod(helpers, "Shift", zero, 2 * 3600), three = $ClassMethod(helpers, "Shift", zero, 30 * 3600)
    Set a = $ClassMethod(helpers, "Shift", zero, 600), b = $ClassMethod(helpers, "Shift", zero, 3600)
    Do ..ListPeriod(a, one, .issueOne)
    If issueOne = "" Quit
    Do ..Feed(b, three, 13, 95)
    Set rowOne = ..Row(..Uid(one)), rowThree = ..Row(..Uid(three))
    Do $$$AssertEquals(rowOne.state _ "|" _ rowOne.dataTime, "open|" _ a, "S1 is open, with A's time")
    Do $$$AssertEquals(rowThree.state _ "|" _ rowThree.dataTime, "open|" _ b, "S3 is open, with B's time, and starts after S1 ends")
    Do ..ListRecord(..Uid(three), .issueThree)
    If issueThree = "" Quit
    Set text = ..Analysis(issueThree)
    Do $$$AssertNotEquals(text, "", "S3's issue has its analysis text")
    Do $$$AssertTrue(text '[ ..ReplacesLead(), "S3's analysis text does not say that it replaces a warning: " _ text)
}

/// Case 2 (the state): S1 is withdrawn (two dropping fetches) before S2, which starts inside S1's hours, is raised and analyzed,
/// and S2's analysis text names no start.
Method TestANewWarningNamesNoOlderOneThatIsAlreadyWithdrawn()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set one = $ClassMethod(helpers, "Shift", zero, 2 * 3600), two = $ClassMethod(helpers, "Shift", zero, 4 * 3600)
    Set a = $ClassMethod(helpers, "Shift", zero, 600), b = $ClassMethod(helpers, "Shift", zero, 3600)
    Set c = $ClassMethod(helpers, "Shift", zero, 7200), d = $ClassMethod(helpers, "Shift", zero, 3 * 3600)
    Do ..ListPeriod(a, one, .issueOne)
    If issueOne = "" Quit
    Do ..Feed(b, b, 40, 50)
    Do ..Feed(c, c, 40, 50)
    Do $$$AssertEquals(..Row(..Uid(one)).state, "withdrawn", "S1 is withdrawn after two dropping fetches")
    Do ..Feed(d, two, 13, 95)
    Set rowTwo = ..Row(..Uid(two))
    Do $$$AssertEquals(rowTwo.state _ "|" _ rowTwo.dataTime, "open|" _ d, "S2 is open, with D's time, and starts inside S1's hours")
    Do ..ListRecord(..Uid(two), .issueTwo)
    If issueTwo = "" Quit
    Do $$$AssertEquals(..Row(..Uid(one)).state, "withdrawn", "S1 is still withdrawn when S2's analysis ran")
    Set text = ..Analysis(issueTwo)
    Do $$$AssertNotEquals(text, "", "S2's issue has its analysis text")
    Do $$$AssertTrue(text '[ ..ReplacesLead(), "S2's analysis text does not say that it replaces a warning: " _ text)
}

/// Case 3 (the order): S2 (older fetch B) and S1 (newer fetch C, which holds S1 again) overlap, and both are open. S1's dataTime
/// is after S2's, so S2 replaces nothing: Replaced, given S2's attributes, answers empty, and given the same attributes with a
/// dataTime after S1's it answers S1's start. Replaced is called here with the stored records (the analysis of a record reads the
/// records at the time it runs, which a test cannot fix to the moment after the feed).
Method TestANewWarningNamesNoOlderOneWhoseDataTimeIsNotOlder()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set one = $ClassMethod(helpers, "Shift", zero, 2 * 3600), two = $ClassMethod(helpers, "Shift", zero, 4 * 3600)
    Set a = $ClassMethod(helpers, "Shift", zero, 600), b = $ClassMethod(helpers, "Shift", zero, 3600), c = $ClassMethod(helpers, "Shift", zero, 7200)
    Do ..Feed(a, one, 13, 95)
    Do ..Feed(b, two, 13, 95)
    Do ..Feed(c, one, 13, 95)
    Set rowOne = ..Row(..Uid(one)), rowTwo = ..Row(..Uid(two))
    Do $$$AssertEquals(rowOne.state _ "|" _ rowOne.dataTime, "open|" _ c, "S1 is open, updated to C's time")
    Do $$$AssertEquals(rowTwo.state _ "|" _ rowTwo.dataTime, "open|" _ b, "S2 is open, with B's time, which is older than S1's")
    Set kpi = "OcuDocket.Ops.StormWarningKpi"
    Set params = {"kind": "storm-warning", "source": "weather-source", "start": (two), "hours": "13", "dataTime": (b)}
    Do $$$AssertEquals($ClassMethod(kpi, "Replaced", params), "", "S2 replaces nothing: S1's dataTime is after S2's")
    Do params.%Set("dataTime", $ClassMethod(helpers, "Shift", c, 3600))
    Do $$$AssertEquals($ClassMethod(kpi, "Replaced", params), one, "a record of the same hours with a dataTime after S1's replaces S1")
}

Method TestAnotherStartIsANewListedWarning()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set first = $ClassMethod(helpers, "Shift", zero, 2 * 3600)
    Do ..ListPeriod($ClassMethod(helpers, "Shift", zero, 600), first, .issueUid)
    If issueUid = "" Quit
    Do ..Feed($ClassMethod(helpers, "Shift", zero, 3600), $ClassMethod(helpers, "Shift", zero, 3600), 40, 50)
    Do ..Feed($ClassMethod(helpers, "Shift", zero, 7200), $ClassMethod(helpers, "Shift", zero, 7200), 40, 50)
    Do ..Reconcile()
    Do $$$AssertEquals(..Row(..Uid(first)).state, "withdrawn", "the first period is withdrawn after two drops")
    Set other = $ClassMethod(helpers, "Shift", zero, 30 * 3600)
    Do ..ListPeriod($ClassMethod(helpers, "Shift", zero, 3 * 3600), other, .otherIssue)
    If otherIssue = "" Quit
    Do $$$AssertNotEquals(otherIssue, issueUid, "the new start has an issue of its own")
    Do $$$AssertEquals(..Issues(), 2, "the KPI holds two issues")
    Do $$$AssertEquals(..Issue(issueUid).status, "closed", "and the first stays closed")
    Do $$$AssertEquals(..Issue(otherIssue).status, "open", "while the new one is open")
}

Method TestAFeedAfterThePeriodHasEndedWithdrawsItAndClosesItsIssue()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set first = $ClassMethod(helpers, "Shift", zero, 2 * 3600)
    Do ..ListPeriod($ClassMethod(helpers, "Shift", zero, 600), first, .issueUid)
    If issueUid = "" Quit
    Set later = $ClassMethod(helpers, "Shift", zero, 20 * 3600)
    Do ..Feed(later, $ClassMethod(helpers, "Shift", zero, 19 * 3600), 40, 50)
    Do $$$AssertEquals(..Row(..Uid(first)).state, "withdrawn", "ended: the record is withdrawn though no later fetch holds its hours")
    Do ..Reconcile()
    Do $$$AssertEquals(..Issue(issueUid).status, "closed", "ended: its issue is closed")
}

/// QA, Story 20.5 (U-110, AC2, DW-389): the second dropping fetch withdraws a period that is already under way, whose first fetch's
/// past hours survive the prune. A holds a period of 13 hours that began 10 hours before its time; B (an hour later) and C (half an
/// hour past the next hour, so that the hour just before it is still a past hour of A) hold no period. After C the prune keeps
/// A's rows of the hours before C's time, which would hold the period alone, so a previous view built from the oldest fetch
/// instead of the second newest keeps the warning open. The test pins that the warning is kept after B and withdrawn after C, with
/// A's rows really stored.
Method TestAPeriodUnderWayIsWithdrawnByTheSecondDropThoughTheFirstFetchsPastHoursStay()
{
    If '..Guard() Quit
    Set helpers = ..#Helpers
    Set zero = $ClassMethod(helpers, "HourAt", $ClassMethod(helpers, "Now"), 0)
    Set first = $ClassMethod(helpers, "Shift", zero, -10 * 3600)
    Set fetched = $ClassMethod(helpers, "Shift", zero, 600)
    Set b = $ClassMethod(helpers, "Shift", zero, 3600), c = $ClassMethod(helpers, "Shift", zero, 9000)
    Do ..ListPeriod(fetched, first, .issueUid)
    If issueUid = "" Quit
    Set uid = ..Uid(first)

    // B holds hours 1 to 40 at 50 percent: A's hours before B's time are 11 hours, one short. The period is kept, as A left it.
    Do ..Feed(b, $ClassMethod(helpers, "Shift", zero, 3600), 40, 50)
    Do ..Reconcile()
    Set kept = ..Row(uid)
    Do $$$AssertEquals(kept.state _ "|" _ kept.dataTime, "open|" _ fetched, "one drop: the record is open and unchanged")

    // C: the second drop. A's rows of the hours before C's time (13 of them, enough for a period alone) are still stored.
    Do ..Feed(c, $ClassMethod(helpers, "Shift", zero, 7200), 40, 50)
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND readingType = 'forecast' AND dataTime = ?", fetched)
    Do rows.%Next()
    Do $$$AssertEquals(+rows.n, 13, "the first fetch's 13 rows of hours before C's time are stored after the prune")
    Do $$$AssertEquals(..Row(uid).state, "withdrawn", "dropped twice: the record is withdrawn")
    Do ..Reconcile()
    Do $$$AssertEquals(..Issue(issueUid).status, "closed", "dropped twice: its issue is closed")
}

}
