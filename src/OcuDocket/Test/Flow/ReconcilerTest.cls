/// Pins the reconciler (OcuDocket.Flow.Reconciler) and its item OcuDocket Reconciler (OcuDocket.Ops.ReconcilerItem) on an installed
/// instance of a stack: the item has a 5-second timer, the timer queues one Reconcile to the change item on each tick while a
/// head object holds an open record that is waiting (no listedAt: Reconcile.WaitingCondition), on the hold of its schedule while
/// it holds a confirmed one that is waiting, and none otherwise (with no issue KPI loaded, so no close and no failure is due:
/// FailTest pins the timer's due close and due failure).
/// The SQL form of the waiting rule and its row form agree on every state and listedAt. STACK ONLY, NEVER A DEVELOPMENT SLOT: it
/// switches step 1 on (head objects only, no issue KPI), writes and deletes records of the head object OcuHumidPeriod of the kind
/// zz-test-timer, and leaves the item running. It runs only where an install has ended and stops at once on any other instance,
/// before any change. The install's record ^OcuDocket.Config is put back when the class ends.
Class OcuDocket.Test.Flow.ReconcilerTest Extends %UnitTest.TestCase
{

/// The fixture that writes the records, and the timer's kind.
Parameter Fixture = "OcuDocket.Test.Product.IssueKpiFixture";

Parameter Kind = "zz-test-timer";

/// The listing instant of a record the test lists.
Parameter Listed = "2026-12-11T10:00:00Z";

/// The window of the tick count, in milliseconds from the first header's creation instant, and the bounds of the gap between two
/// ticks. The interval is 5000 ms plus the work of one tick (measured 5001 to 5024 ms, 7 headers at 0 to 30056 ms). The window
/// holds 6 ticks, 4 to 7 allow a slow runner and a late first read, and the gap bounds hold a timer of 10 or 2.5 seconds out.
Parameter Window = 30000;

Parameter MinGap = 4500;

Parameter MaxGap = 9000;

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// Whether the reconciler item ran when the class started, before the class started it: the install starts it, and every class
/// that pauses it starts it again when it ends.
Property RanAtStart As %Boolean [ InitialExpression = 0 ];

/// On an instance whose install has ended: notes whether the reconciler item runs, loads the head objects (step 1 on, no issue KPI)
/// and starts the item. On any other instance it touches nothing. A failure puts the install's record back before it answers.
Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set ..RanAtStart = ##class(OcuDocket.Product.Production).IsItemRunning(..Item())
    Set sc = $ClassMethod(..#Fixture, "LoadHeads")
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.AfterInstall).StartReconciler(.report)
    If $$$ISERR(sc) {
        Do $ClassMethod(..#Fixture, "UnloadHeads")
        Quit sc
    }
    Set ..Ready = 1
    Quit $$$OK
}

/// Deletes the test records, puts the install's record back, and leaves the item running.
Method OnAfterAllTests() As %Status
{
    If ..Ready {
        Do $ClassMethod(..#Fixture, "PurgeRecords")
        Do $ClassMethod(..#Fixture, "UnloadHeads")
        Do ##class(OcuDocket.Ops.AfterInstall).StartReconciler(.report)
    }
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do $ClassMethod(..#Fixture, "PurgeRecords"), ..Settle()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do $ClassMethod(..#Fixture, "PurgeRecords")
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The name of the reconciler item, which is also the source of its message headers.
ClassMethod Item() As %String
{
    Quit $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
}

/// The path of the head object's records in the data API.
ClassMethod Path() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf($Parameter(..#Fixture, "Object"))
}

/// The highest message header id.
ClassMethod HeaderMark() As %Integer
{
    Quit ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
}

/// How many Reconcile headers of the timer have an id above the mark.
ClassMethod Timers(mark As %Integer) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE SourceConfigName = ? AND MessageBodyClassName = 'OcuDocket.Flow.Reconcile' AND ID > ?", ..Item(), mark)
    Do result.%Next()
    Quit result.n
}

/// How many Reconcile headers of the timer after the mark have reached completed (status 9).
ClassMethod Completed(mark As %Integer) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE SourceConfigName = ? AND MessageBodyClassName = 'OcuDocket.Flow.Reconcile' AND ID > ? AND Status = 9", ..Item(), mark)
    Do result.%Next()
    Quit result.n
}

/// How many headers of the timer are created, queued or delivered (statuses 1, 2 and 3).
ClassMethod InFlight() As %Integer
{
    Quit $ClassMethod(..#Fixture, "TimerInFlight")
}

/// Waits up to 30 seconds until no header of the timer is in flight. A tick that read its record just before the test took
/// it away can still queue a header, so the wait starts with one second.
ClassMethod Settle()
{
    Hang 1
    For tries = 1:1:30 {
        If ..InFlight() = 0 Quit
        Hang 1
    }
}

/// The id of the first Reconcile header of the timer after the mark, or empty.
ClassMethod FirstHeader(mark As %Integer) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MIN(ID) AS firstId FROM Ens.MessageHeader WHERE SourceConfigName = ? AND MessageBodyClassName = 'OcuDocket.Flow.Reconcile' AND ID > ?", ..Item(), mark)
    Do result.%Next()
    Quit result.firstId
}

/// The longest time, in milliseconds, from creation to the end of processing of a Reconcile header of the timer after the mark.
ClassMethod LongestMilliseconds(mark As %Integer) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(DATEDIFF('ms', TimeCreated, TimeProcessed)) AS millis FROM Ens.MessageHeader WHERE SourceConfigName = ? AND MessageBodyClassName = 'OcuDocket.Flow.Reconcile' AND ID > ? AND Status = 9", ..Item(), mark)
    Do result.%Next()
    Quit +result.millis
}

/// The creation instants of the Reconcile headers of the timer from the header with the id first on, in order, as a list of
/// milliseconds after the first one's instant.
ClassMethod Offsets(first As %Integer) As %List
{
    Set list = ""
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT DATEDIFF('ms', (SELECT TimeCreated FROM Ens.MessageHeader WHERE ID = ?), TimeCreated) AS ms FROM Ens.MessageHeader WHERE SourceConfigName = ? AND MessageBodyClassName = 'OcuDocket.Flow.Reconcile' AND ID >= ? ORDER BY ID", first, ..Item(), first)
    While result.%Next() {
        Set list = list _ $ListBuild(+result.ms)
    }
    Quit list
}

/// How many error, assert, warning and alert entries of the item the event log holds after the mark.
ClassMethod Problems(mark As %Integer) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND ConfigName = ? AND Type IN (1, 2, 3, 6)", mark, ..Item())
    Do result.%Next()
    Quit result.n
}

/// Writes a record of the kind in the state, with no listedAt.
Method Store(name As %String, state As %String = "open") As %String
{
    Set uid = ..#Kind _ "__zz-" _ name
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Record", uid, ..#Kind, state), "the record " _ uid _ " is stored in the state " _ state)
    Quit uid
}

Method TestTheReconcilerItemHasAFiveSecondTimer()
{
    If '..Guard() Quit
    Set item = ##class(OcuDocket.Test.Flow.IssueKpiTest).Item(..Item())
    Do $$$AssertTrue($IsObject(item), "the production holds the reconciler item")
    If '$IsObject(item) Quit
    Do $$$AssertEquals(item.ClassName, "OcuDocket.Flow.Reconciler", "it is of the reconciler class")
    Do $$$AssertEquals($Parameter("OcuDocket.Flow.Reconciler", "ADAPTER"), "Ens.InboundAdapter", "whose adapter is the inbound adapter, which calls it on a timer")
    Do $$$AssertEquals(item.PoolSize, 1, "with a pool of one")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.IssueKpiTest).SettingOf(item, "Adapter", "CallInterval"), 5, "the configuration holds the interval 5")
    Do $$$AssertTrue(..RanAtStart, "the item ran when the class started, before the class started it: the install started it, and every class before this one that paused it started it again")
    Do $$$AssertEquals(item.Enabled, 1, "the item is enabled")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(..Item()), "and it runs")
    Do $$$AssertEquals(##class(Ens.Director).GetAdapterSettingValue(..Item(), "CallInterval"), 5, "the director reads the interval 5")
}

Method TestPendingSeesOnlyAWaitingRecord()
{
    If '..Guard() Quit
    Set periods = ..Path()
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "no record: nothing is pending")
    Set uid = ..Store("pending")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "an open record with no listedAt is pending")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(periods, uid, {"listedAt": (..#Listed)}), "the record is listed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "an open record that is listed is not pending")
    Do $ClassMethod(..#Fixture, "PurgeRecords")
    Set uid = ..Store("state-confirmed", "confirmed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "a confirmed record with no listedAt is pending (AD-6 counts open and confirmed records)")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(periods, uid, {"listedAt": (..#Listed)}), "the confirmed record is listed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "a confirmed record that is listed is not pending")
    Do $ClassMethod(..#Fixture, "PurgeRecords")
    For state = "withdrawn", "failed", "settled" {
        Set uid = ..Store("state-" _ state, state)
        Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "a record in the state " _ state _ " with no listedAt is not pending")
        Do $ClassMethod(..#Fixture, "PurgeRecords")
    }
    // Nothing loaded: with step 0 alone no head object is loaded, so an open record with no listedAt is not seen.
    Set uid = ..Store("loaded")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "the open record is pending while step 1 is on")
    Set steps = ^OcuDocket.Config("steps")
    Try {
        Set ^OcuDocket.Config("steps") = "0"
        Do $$$AssertEquals(##class(OcuDocket.Ops.AfterInstall).HeadObjects().%Size(), 0, "with step 0 alone no head object is loaded")
        Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "and nothing is pending")
    } Catch exception {
        Do $$$AssertFailure("the check with step 0 raised " _ exception.DisplayString())
    }
    Set ^OcuDocket.Config("steps") = steps
}

Method TestTheTimerQueuesAReconcileEveryFiveSecondsUntilTheRecordIsListed()
{
    If '..Guard() Quit
    Set mark = ..HeaderMark()
    Set uid = ..Store("ticks")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "the open record with no listedAt is pending")
    Set first = ""
    For tries = 1:1:100 {
        Set first = ..FirstHeader(mark)
        If first '= "" Quit
        Hang 0.2
    }
    Do $$$AssertNotEquals(first, "", "the timer queued its first reconcile within 20 seconds")
    If first = "" Quit
    // The window is counted on the creation instants of the headers themselves (milliseconds after the first header), never on
    // the moment the test looks: a slow or fast runner moves when this test reads, and cannot move a header's own instant. The
    // hold of 31 seconds starts after the first header was seen, so the whole 30 seconds of the window have passed.
    Hang 31
    Set offsets = ..Offsets(first)
    Set count = 0, previous = "", shortest = "", longest = 0, position = 0
    While $ListNext(offsets, position, offset) {
        If offset > ..#Window Quit
        Set count = count + 1
        If previous '= "" {
            Set gap = offset - previous
            If (shortest = "") || (gap < shortest) Set shortest = gap
            If gap > longest Set longest = gap
        }
        Set previous = offset
    }
    Do $$$LogMessage("the timer queued " _ count _ " reconciles in the 30 seconds from its first header, the gaps between them " _ shortest _ " to " _ longest _ " ms")
    Do $$$AssertTrue((count >= 4) && (count <= 7), "30 seconds from the first header's own instant hold 4 to 7 reconciles of the timer: " _ count)
    Do $$$AssertTrue((shortest '= "") && (shortest >= ..#MinGap), "no two reconciles of the timer are less than " _ ..#MinGap _ " ms apart (the shortest: " _ shortest _ ")")
    Do $$$AssertTrue((longest > 0) && (longest <= ..#MaxGap), "and no two are more than " _ ..#MaxGap _ " ms apart (the longest: " _ longest _ ")")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(..Path(), uid, {"listedAt": (..#Listed)}), "the record is listed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "nothing is pending any more")
    Hang 1
    Set total = ..Timers(first - 1)
    For tries = 1:1:20 {
        If ..Completed(first - 1) = total Quit
        Hang 1
    }
    Do $$$AssertEquals(..Completed(first - 1), total, "each of the " _ total _ " reconciles of the timer reached completed within 20 seconds")
    Set slowest = ..LongestMilliseconds(first - 1)
    Do $$$LogMessage("the longest timer reconcile took " _ slowest _ " ms from creation to the end of processing")
    Do $$$AssertTrue(slowest <= 20000, "each reconcile of the timer reached completed within 20 seconds of its creation (the longest: " _ slowest _ " ms)")
    Do ..Settle()
    Do $$$AssertEquals(..InFlight(), 0, "no reconcile of the timer is in flight")
    Set after = ..HeaderMark()
    Hang 15
    Do $$$AssertEquals(..Timers(after), 0, "15 seconds after the record is listed, the timer queued no reconcile")
}

Method TestNoReconcileIsQueuedForARecordThatIsNotWaiting()
{
    If '..Guard() Quit
    Set mark = ..HeaderMark()
    For state = "withdrawn", "failed", "settled" {
        Do ..Store("not-waiting-" _ state, state)
    }
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "no record is open or confirmed, so nothing is pending")
    Hang 15
    Do $$$AssertEquals(..Timers(mark), 0, "15 seconds hold no reconcile of the timer for records that are not waiting")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(..Item()), "while the timer ran")
}

/// The waiting rule of the SQL form (Reconcile.WaitingCondition, which the timer and the install's wait use) and of the row form
/// (Reconcile.IsWaiting) agree for a record stored in each state with each listedAt: none, empty and an instant. A confirmed
/// record with no listedAt makes the timer's Pending 1.
Method TestTheSqlFormOfTheWaitingRuleAgreesWithTheRowFormOnEveryStoredRecord()
{
    If '..Guard() Quit
    Set object = $Parameter(..#Fixture, "Object")
    Set rule = "OcuDocket.Flow.Reconcile"
    For state = "open", "confirmed", "settled", "withdrawn", "failed" {
        For listed = "none", "empty", "instant" {
            Set uid = ..Store(state _ "-" _ listed, state)
            If listed = "empty" {
                Do $$$AssertStatusOK($ClassMethod(..#Fixture, "EmptyListed", uid), uid _ ": listedAt is set to the empty string")
            } ElseIf listed = "instant" {
                Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(..Path(), uid, {"listedAt": (..#Listed)}), uid _ ": the record is listed")
            }
            Do $ClassMethod(..#Fixture, "StoredRule", uid, .stored, .listedAt)
            If listed = "empty" Do $$$AssertEquals(listedAt, $Char(0), uid _ ": listedAt reads as the SQL empty string, not as NULL")
            Set byRow = $ClassMethod(rule, "IsWaiting", stored, listedAt)
            Set bySql = ##class(OcuDocket.Ops.AfterInstall).CountRows(object, $ClassMethod(rule, "WaitingCondition") _ " AND uid = '" _ uid _ "'")
            Set expected = (((state = "open") || (state = "confirmed")) && (listed '= "instant"))
            Do $$$AssertEquals(byRow, expected, uid _ ": the row form")
            Do $$$AssertEquals(bySql, expected, uid _ ": and the SQL form agree with the rule")
            Do $ClassMethod(..#Fixture, "PurgeRecords")
        }
    }
}

/// No rule fails a confirmed record (AD-27), so the timer queues for a confirmed record that waits to be listed on the hold of its
/// schedule (Reconciler.Queues at ticks 0, 2, 6, 14 and 30 of 40), not on every tick, and Pending is 1 for it; an open record
/// that waits is queued on every tick. The ticks are counted with a memory of the test's own, so the item's own ticks do not count.
Method TestAConfirmedRecordThatWaitsIsQueuedOnTheHoldAndAnOpenOneOnEveryTick()
{
    If '..Guard() Quit
    Do ..Store("hold-confirmed", "confirmed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "a confirmed record that waits is pending")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Immediate(), 0, "but not queued at once")
    Do $$$AssertEquals(..QueuedTicks(40), "0,2,6,14,30", "the timer queues for it on the hold of its schedule, over 40 ticks")
    Do ..Store("hold-open", "open")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Immediate(), 1, "an open record that waits is queued at once")
    Do $$$AssertEquals(..QueuedTicks(5), "0,1,2,3,4,5", "and on every tick")
}

/// The ticks from 0 to last at which Reconciler.Queues answers 1, from an empty memory, comma-separated.
ClassMethod QueuedTicks(last As %Integer) As %String
{
    Kill memory
    Set queued = ""
    For tick = 0:1:last {
        If ##class(OcuDocket.Flow.Reconciler).Queues(.memory, tick) Set queued = queued _ $Select(queued = "": "", 1: ",") _ tick
    }
    Quit queued
}

Method TestNothingLoadedQueuesNothingAndLogsNoError()
{
    If '..Guard() Quit
    Set mark = ..HeaderMark(), logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set steps = ^OcuDocket.Config("steps")
    Try {
        // Step 0 alone is set before the record is written: no record is open until then, so no tick can have seen it with step 1 on.
        Set ^OcuDocket.Config("steps") = "0"
        Do ..Store("nothing-loaded")
        Do $$$AssertEquals(##class(OcuDocket.Ops.AfterInstall).HeadObjects().%Size(), 0, "with step 0 alone no head object is loaded")
        Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "and an open record with no listedAt is not pending")
        // Two ticks and more pass (the interval is 5 seconds).
        Hang 12
        Do $$$AssertEquals(..Timers(mark), 0, "12 seconds hold no reconcile of the timer when no head object is loaded")
        Do $$$AssertEquals(..Problems(logMark), 0, "and the item wrote no error, warning or alert to the event log")
    } Catch exception {
        Do $$$AssertFailure("the check with step 0 raised " _ exception.DisplayString())
    }
    Set ^OcuDocket.Config("steps") = steps
    // The control: the same record, with step 1 on again, is what the timer queues a reconcile for, so the quiet above was the
    // missing head object and not a timer that was not running.
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "with step 1 on again the record is pending")
    Set queued = 0
    For tries = 1:1:100 {
        Set queued = ..Timers(mark)
        If queued Quit
        Hang 0.2
    }
    Do $$$AssertTrue(queued >= 1, "and the timer queues a reconcile for it within 20 seconds")
}

Method TestThePauseNestsAndTheLastResumeStartsTheTimerAgain()
{
    If '..Guard() Quit
    Set item = ..Item()
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "PauseReconciler"), "the first pause stops the timer")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "PauseReconciler"), "the second pause passes")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "the timer is stopped")
    Do $$$AssertEquals(..InFlight(), 0, "no header of the timer is in flight")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "ResumeReconciler"), "the first resume passes")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "the timer stays stopped while one pause is open")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "ResumeReconciler"), "the last resume passes")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "the last resume starts the timer again")
    Do ##class(OcuDocket.Ops.AfterInstall).StartReconciler()
}

}
