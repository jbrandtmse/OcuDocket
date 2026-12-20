/// Pins OcuDocket.Store.DecisionLog, its writer and its rows, on an installed instance of a stack: the copy of a settled decision
/// (no rows, the extras, the id of the entry; equal to what Shape serves for the settled record), the refusals (an option the
/// decision does not have, a decision that does not exist, each invalid field, text over its length, a record that is no object),
/// each failed form (no copy, no decision), the issueUid each entry serves from its stored copy (null with no copy or no id), the
/// record kept as the JSON text it came in, the order of entries written in the same
/// second, an empty log and a gap left by a deleted entry, the instant read from the clock when none is given, and a write while changes are stopped. The decisions come from
/// the test kind (OcuDocket.Test.Product.CandidateKpiFixture) through the helpers of Test.Flow.ShapeTest. Sample() writes one entry
/// of each kind for the tier 2 script ci/tier2/log.test.sh and for Test.Api.LogAreaTest.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes entries of the log, switches steps 1 and 2a on and writes records of the test kind
/// (the reconciler is paused while they exist). It deletes the entries it wrote, by id, and the records, after each test. It runs only
/// where an install has ended and stops at once on any other instance, before any change.
Class OcuDocket.Test.Store.DecisionLogTest Extends %UnitTest.TestCase
{

/// The fixture of the test decision, and the helpers of the item tests.
Parameter Candidates = "OcuDocket.Test.Product.CandidateKpiFixture";

Parameter Shapes = "OcuDocket.Test.Flow.ShapeTest";

Parameter Class = "OcuDocket.Store.DecisionLog";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// The ids of the entries a test wrote, as a $ListBuild list.
Property Written As %String(MAXLEN = "");

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).Load()
    If $$$ISOK(sc) Set sc = $ClassMethod(..#Candidates, "Attach")
    If $$$ISERR(sc) {
        Do $ClassMethod(..#Candidates, "Detach")
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
        Quit sc
    }
    Do ..Clean()
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do $ClassMethod(..#Candidates, "Detach")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    Quit $$$OK
}

/// Deletes the entries the test wrote and the records of the test kind.
Method OnAfterOneTest(testname As %String) As %Status
{
    For index = 1:1:$ListLength(..Written) {
        Do ..Remove($List(..Written, index))
    }
    Set ..Written = ""
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Removes the issues and the records of the test kind.
ClassMethod Clean()
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).PurgeIssues()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).PurgeRecords()
    Do $ClassMethod(..#Candidates, "PurgeRecords")
}

/// Deletes the entry with the id (log- and its number), when it exists.
ClassMethod Remove(id As %String)
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Number = ?", +$Piece(id, "-", 2))
    While result.%Next() {
        Do $ClassMethod(..#Class, "%DeleteId", result.%GetData(1))
    }
}

/// Writes the entry with the context of the item tests; the id of a written entry is kept to be deleted.
Method Put(entry As %DynamicObject, Output id As %String, Output cause As %String) As %Status
{
    Set sc = $ClassMethod(..#Class, "Write", entry, $ClassMethod(..#Shapes, "Context"), .id, .cause)
    If $$$ISOK(sc) Set ..Written = ..Written _ $ListBuild(id)
    Quit sc
}

/// A valid entry of the screen channel for a result (done unless another is given), with one figure.
ClassMethod Base(result As %String = "done") As %DynamicObject
{
    Quit {"at": "2026-12-11T14:05:00Z", "who": "Demo visitor", "channel": "screen", "result": (result), "title": "Test title", "choice": "Test choice", "effect": "Test effect.", "figures": [{"name": "Test figure", "before": {"text": "1 unit", "value": "1"}, "after": {"text": "2 units", "value": "2"}}]}
}

/// The number of entries in the log.
ClassMethod Count() As %Integer
{
    Quit ##class(OcuDocket.Store.DecisionLog).Entries().%Size()
}

/// The entry of the id as Entries serves it, or an empty string.
ClassMethod EntryOf(id As %String) As %DynamicObject
{
    Set found = ""
    Set iterator = ##class(OcuDocket.Store.DecisionLog).Entries().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If entry.id = id {
            Set found = entry
            Quit
        }
    }
    Quit found
}

/// A test record of a plan: strings, integers, booleans, null and arrays, nested.
ClassMethod Record() As %DynamicObject
{
    Quit {"lots": [{"lot": "L-1", "units": 12, "fragile": true, "note": null}, {"lot": "L-2", "units": 0, "fragile": false, "note": "second"}], "total": 12, "tags": ["a", "b", []], "nested": {"z": 1, "a": {"deep": ["x", 2, false, null]}}, "text": ("caf" _ $Char(233) _ " ""quoted""")}
}

Method TestADoneDecisionKeepsItsSettledCopyAndServesItThroughSettled()
{
    If '..Guard() Quit
    Set uid = $ClassMethod(..#Shapes, "WriteDecision", "logcopy")
    Set entry = ..Base()
    Do entry.%Set("decision", uid)
    Do entry.%Set("chosenOption", "cancel")
    Set sc = ..Put(entry, .id, .cause)
    Do $$$AssertStatusOK(sc, "a done entry with a decision is written: " _ $Get(cause))
    Do $$$AssertTrue($Match(id, "log-\d{4,}"), "its id is log- and its number: " _ id)
    Do $$$AssertEquals(cause, "", "no cause")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record, .found), "Settled finds the copy")
    Do $$$AssertEquals(found, id, "of the entry just written")
    Do $$$AssertEquals(record, "", "an entry with no record has none")
    Do $$$AssertNotTrue(copy.%IsDefined("rows"), "the copy has no rows")
    Do $$$AssertEquals(copy.state, "settled", "its state is settled")
    Do $$$AssertEquals(copy.chosenOption _ "|" _ copy.approvedBy _ "|" _ copy.channel _ "|" _ copy.approvedAt _ "|" _ copy.logEntry, "cancel|Demo visitor|screen|2026-12-11T14:05:00Z|" _ id, "the chosen option, who, the channel, the instant of the entry and the id of the entry")
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", copy), "uid,kind,subject,state,issueUid,listedAt,title,deadline,deadlineText,dueToday,moneyAtRisk,facts,options,weeks,chosenOption,approvedBy,channel,approvedAt,logEntry", "the keys of a SettledDecision")
    Set settledUid = $ClassMethod(..#Shapes, "WriteDecision", "logcopyshape", "settled")
    Set extras = {"chosenOption": "cancel", "approvedBy": "Demo visitor", "channel": "screen", "approvedAt": "2026-12-11T14:05:00Z", "logEntry": "log-9999"}
    Set copyEntry = ..Base()
    Do copyEntry.%Set("decision", settledUid)
    Do copyEntry.%Set("chosenOption", "cancel")
    Do $$$AssertStatusOK(..Put(copyEntry, .copyId), "a settled record's decision is written too")
    Do extras.%Set("logEntry", copyId)
    Do $ClassMethod(..#Class, "Settled", settledUid, .second)
    Set served = $ClassMethod(..#Shapes, "Serve", settledUid, $ClassMethod(..#Shapes, "Context"), extras)
    Do $$$AssertEquals(second.%ToJSON(), served.%ToJSON(), "the copy is what Shape serves for the settled record")
    Set entryOf = ..EntryOf(id)
    Do $$$AssertEquals(entryOf.decision _ "|" _ entryOf.result _ "|" _ entryOf.who _ "|" _ entryOf.asOf, uid _ "|done|Demo visitor|2026-12-11", "the entry holds the decision, the result, who and the as-of date")
    Do $$$AssertEquals(entryOf.figures.%ToJSON(), ..Base().figures.%ToJSON(), "and the figures as they were written")
    Set written = copy.%ToJSON()
    Do $ClassMethod(..#Candidates, "PurgeRecords")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .kept), "with the decision's record gone, Settled still finds its copy")
    Do $$$AssertEquals($Select($IsObject(kept): kept.%ToJSON(), 1: ""), written, "the copy is served as it was written and never worked out again (AD-9)")
}

Method TestSettledReturnsTheNewestCopyAndSkipsLaterEntriesWithNone()
{
    If '..Guard() Quit
    Set uid = $ClassMethod(..#Shapes, "WriteDecision", "logorder")
    Set first = ..Base()
    Do first.%Set("decision", uid)
    Do first.%Set("chosenOption", "cancel")
    Do $$$AssertStatusOK(..Put(first, .firstId, .cause), "a done entry is written: " _ $Get(cause))
    Set failed = ..Base("failed")
    Do failed.%Set("decision", uid)
    Do failed.%Set("chosenOption", "cancel")
    Do $$$AssertStatusOK(..Put(failed, .failedId, .cause), "a failed entry for the same decision is written")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record, .found), "Settled finds a copy")
    Do $$$AssertEquals(found, firstId, "it is the done entry's, not the later failed entry's")
    Set second = ..Base()
    Do second.%Set("decision", uid)
    Do second.%Set("chosenOption", "cancel")
    Do $$$AssertStatusOK(..Put(second, .secondId, .cause), "a second done entry is written: " _ $Get(cause))
    Do ##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record, .found)
    Do $$$AssertEquals(found _ "|" _ copy.logEntry, secondId _ "|" _ secondId, "the newest copy wins, and it carries its own entry's id")
}

Method TestAnUnknownOptionOrAMissingDecisionWritesNothing()
{
    If '..Guard() Quit
    Set uid = $ClassMethod(..#Shapes, "WriteDecision", "lognoopt")
    Set before = ..Count()
    Set entry = ..Base()
    Do entry.%Set("decision", uid)
    Do entry.%Set("chosenOption", "nothing-like-it")
    Do $$$AssertStatusNotOK(..Put(entry, .id, .cause), "an option the decision does not have is refused")
    Do $$$AssertTrue(cause [ "nothing-like-it", "the cause names the option: " _ cause)
    Do $$$AssertEquals(id, "", "no id")
    Set entry = ..Base()
    Do entry.%Set("decision", $ClassMethod(..#Shapes, "DecisionUid", "nowhere"))
    Do entry.%Set("chosenOption", "cancel")
    Do $$$AssertStatusNotOK(..Put(entry, .id, .cause), "a decision with no record is refused")
    Do $$$AssertTrue(cause [ "nowhere", "the cause names the decision: " _ cause)
    Set entry = ..Base()
    Do entry.%Set("decision", uid)
    Do $$$AssertStatusNotOK(..Put(entry, .id, .cause), "a done decision with no chosen option is refused")
    Do $$$AssertEquals(..Count(), before, "no entry was written")
}

Method TestEachFailedFormKeepsNoCopyAndNoDecisionIsServedForIt()
{
    If '..Guard() Quit
    Set uid = $ClassMethod(..#Shapes, "WriteDecision", "logfailed")
    For result = "failed", "not-put-back" {
        Set entry = ..Base(result)
        Do entry.%Set("decision", uid)
        Do entry.%Set("chosenOption", "cancel")
        Do $$$AssertStatusOK(..Put(entry, .id, .cause), "a " _ result _ " entry is written: " _ $Get(cause))
        Set found = ..EntryOf(id)
        Do $$$AssertEquals(found.result, result, "its result is kept as " _ result)
    }
    Do $$$AssertNotTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record, .id), "no copy is kept for a result that is not done")
    Set entry = ..Base("failed")
    Do $$$AssertStatusOK(..Put(entry, .id, .cause), "a failed entry that names no decision is written")
    Do $$$AssertEquals(..EntryOf(id).%GetTypeOf("decision"), "null", "its decision is null")
}

Method TestEntriesServeTheIssueUidOfTheStoredCopy()
{
    If '..Guard() Quit
    Set object = $Parameter(..#Shapes, "CandidateObject")
    Set uid = $ClassMethod(..#Shapes, "WriteDecision", "logissue")
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(object, uid, "ZZ-TEST-ISSUE-0001"))
    Set entry = ..Base()
    Do entry.%Set("decision", uid)
    Do entry.%Set("chosenOption", "cancel")
    Do $$$AssertStatusOK(..Put(entry, .id, .cause), "a done entry with a decision is written: " _ $Get(cause))
    Set served = ..EntryOf(id)
    Do $$$AssertEquals(served.%GetTypeOf("issueUid") _ "|" _ served.issueUid, "string|ZZ-TEST-ISSUE-0001", "Entries serves the issueUid its stored copy holds")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record, .found), "Settled finds the copy")
    Do $$$AssertEquals(served.issueUid, copy.issueUid, "the same id as the copy's")
    Set bare = $ClassMethod(..#Shapes, "WriteDecision", "logissuebare")
    Set second = ..Base()
    Do second.%Set("decision", bare)
    Do second.%Set("chosenOption", "cancel")
    Do $$$AssertStatusOK(..Put(second, .secondId), "a decision whose record holds no issue is written")
    Do $$$AssertEquals(..EntryOf(secondId).%GetTypeOf("issueUid"), "null", "its issueUid is null")
    Set job = ..Base()
    Do $$$AssertStatusOK(..Put(job, .jobId), "an entry that names no decision is written")
    Do $$$AssertEquals(..EntryOf(jobId).%GetTypeOf("issueUid"), "null", "its issueUid is null")
    Set failed = ..Base("failed")
    Do failed.%Set("decision", uid)
    Do failed.%Set("chosenOption", "cancel")
    Do $$$AssertStatusOK(..Put(failed, .failedId), "a failed entry that names a decision is written")
    Do $$$AssertEquals(..EntryOf(failedId).%GetTypeOf("issueUid"), "null", "it keeps no copy, so its issueUid is null")
}

Method TestARecordIsKeptAsTheJsonTextItCameIn()
{
    If '..Guard() Quit
    Set uid = $ClassMethod(..#Shapes, "WriteDecision", "logrecord")
    Set entry = ..Base()
    Do entry.%Set("decision", uid)
    Do entry.%Set("chosenOption", "cancel")
    Set record = ..Record()
    Do entry.%Set("record", record)
    Do $$$AssertStatusOK(..Put(entry, .id, .cause), "an entry with a record is written: " _ $Get(cause))
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .served, .found), "Settled finds it")
    Do $$$AssertEquals(served.%ToJSON(), ..Record().%ToJSON(), "Settled returns the record with the JSON text of the record given, built again here")
    Do $$$AssertEquals(..EntryOf(id).record.%ToJSON(), ..Record().%ToJSON(), "so does Entries")
    Set plain = ..Base()
    Do $$$AssertStatusOK(..Put(plain, .plainId), "an entry with no record is written")
    Do $$$AssertNotTrue(..EntryOf(plainId).%IsDefined("record"), "it has no record key")
    For bad = "[1,2]", """text""", "7", "null" {
        Set holder = {}.%FromJSON("{""r"":" _ bad _ "}")
        Set type = holder.%GetTypeOf("r")
        Set refused = ..Base()
        If $Case(type, "array": 1, "object": 1, : 0) {
            Do refused.%Set("record", holder.%Get("r"))
        } Else {
            Do refused.%Set("record", holder.%Get("r"), type)
        }
        Do $$$AssertStatusNotOK(..Put(refused, .none, .cause), "a record of " _ bad _ " is refused")
    }
}

Method TestEachInvalidFieldIsRefusedWithItsCauseAndNothingIsWritten()
{
    If '..Guard() Quit
    Set before = ..Count()
    Set long = $Justify("", 1025)
    Set cases = $ListBuild("who|", "who|" _ $Justify("", 129), "who|Room 12:30", "title|", "title|" _ long, "choice|", "choice|" _ long, "effect|", "effect|" _ $Justify("", 4097), "channel|web", "channel|", "result|undone", "result|refused", "at|2026-12-11 14:05:00", "at|2026-13-45T14:05:00Z", "at|2026-12-11T25:05:00Z")
    For index = 1:1:$ListLength(cases) {
        Set key = $Piece($List(cases, index), "|", 1), value = $Piece($List(cases, index), "|", 2, *)
        Set entry = ..Base()
        Do entry.%Set(key, value, "string")
        Do $$$AssertStatusNotOK(..Put(entry, .id, .cause), "the field " _ key _ " of " _ $Length(value) _ " characters is refused")
        Do $$$AssertTrue(cause [ ("The field " _ key _ " "), "the cause names the field " _ key _ ": " _ $Extract(cause, 1, 80))
    }
    Set entry = ..Base()
    Do entry.%Remove("who")
    Do $$$AssertStatusNotOK(..Put(entry, .id, .cause), "a missing who is refused")
    Set figures = $ListBuild("{}", "[1]", "[{""name"":""n""}]", "[{""name"":""n"",""before"":{""text"":""1""},""after"":{""text"":""2"",""value"":""2""}}]", "[{""name"":"""",""before"":{""text"":""1"",""value"":""1""},""after"":{""text"":""2"",""value"":""2""}}]", "[{""name"":""n"",""before"":{""text"":1,""value"":""1""},""after"":{""text"":""2"",""value"":""2""}}]", "[{""name"":""n"",""before"":{""text"":""1"",""value"":""1""},""after"":{""text"":""2"",""value"":""2""},""extra"":0}]", "[{""name"":""n"",""before"":{""text"":""1"",""value"":""1"",""raw"":1},""after"":{""text"":""2"",""value"":""2""}}]")
    For index = 1:1:$ListLength(figures) {
        Set entry = ..Base()
        Do entry.%Set("figures", {}.%FromJSON("{""f"":" _ $List(figures, index) _ "}").f)
        Do $$$AssertStatusNotOK(..Put(entry, .id, .cause), "the figures " _ $List(figures, index) _ " are refused")
        Do $$$AssertTrue(cause [ "figures", "the cause names the figures")
    }
    Set context = $ClassMethod(..#Shapes, "Context")
    Set context.AsOf = ""
    Set sc = $ClassMethod(..#Class, "Write", ..Base(), context, .id, .cause)
    Do $$$AssertStatusNotOK(sc, "a context with no as-of date is refused")
    Do $$$AssertStatusNotOK($ClassMethod(..#Class, "Write", "", $ClassMethod(..#Shapes, "Context"), .id, .cause), "an entry that is no object is refused")
    Do $$$AssertEquals(..Count(), before, "nothing was written")
    Set entry = ..Base()
    Do entry.%Set("figures", [])
    Do $$$AssertStatusOK(..Put(entry, .id, .cause), "an empty array of figures is valid: " _ $Get(cause))
    Set max = ..Base()
    Do max.%Set("title", $Justify("", 1024))
    Do max.%Set("effect", $Justify("", 4096))
    Do $$$AssertStatusOK(..Put(max, .id, .cause), "text of exactly its length is kept whole: " _ $Get(cause))
    Do $$$AssertEquals($Length(..EntryOf(id).effect), 4096, "and not cut")
}

/// DW-347: Check gives the verdict Write would give, with the same cause, and writes nothing: no entry and no number taken.
Method TestCheckRefusesExactlyWhatWriteRefusesAndWritesNothing()
{
    If '..Guard() Quit
    Set uid = $ClassMethod(..#Shapes, "WriteDecision", "logcheck")
    Set context = $ClassMethod(..#Shapes, "Context")
    Set long = $Justify("", 1025)
    Set cases = $ListBuild("who|", "who|Room 12:30", "title|", "title|" _ long, "choice|", "effect|" _ $Justify("", 4097), "channel|web", "result|undone", "at|2026-12-11 14:05:00", "chosenOption|nothing-like-it", "chosenOption|", "decision|" _ $ClassMethod(..#Shapes, "DecisionUid", "nowhere"), "figures|bad")
    Set before = ..Count(), number = +$Get(^OcuDocket.Store.DecisionLogNumber)
    For index = 1:1:$ListLength(cases) {
        Set key = $Piece($List(cases, index), "|", 1), value = $Piece($List(cases, index), "|", 2, *)
        Set entry = ..Base()
        Do entry.%Set("decision", uid)
        Do entry.%Set("chosenOption", "cancel")
        If key = "figures" {
            Do entry.%Set("figures", "x", "string")
        } Else {
            Do entry.%Set(key, value, "string")
        }
        Set checked = $ClassMethod(..#Class, "Check", entry, context, .checkCause)
        Set sc = $ClassMethod(..#Class, "Write", entry, context, .id, .writeCause)
        Do $$$AssertEquals(checked, 0, "Check refuses " _ key _ " of " _ $Length(value) _ " characters")
        Do $$$AssertStatusNotOK(sc, "and so does Write")
        Do $$$AssertEquals(checkCause, writeCause, "with the same cause: " _ $Extract(checkCause, 1, 60))
    }
    Do $$$AssertEquals(..Count(), before, "nothing was written")
    Set entry = ..Base()
    Do entry.%Set("decision", uid)
    Do entry.%Set("chosenOption", "cancel")
    Set number = +$Get(^OcuDocket.Store.DecisionLogNumber)
    Do $$$AssertEquals($ClassMethod(..#Class, "Check", entry, context, .cause), 1, "a valid done entry of a decision passes: " _ $Get(cause))
    Do $$$AssertEquals(cause, "", "with no cause")
    Do $$$AssertEquals(+$Get(^OcuDocket.Store.DecisionLogNumber), number, "Check took no number")
    Do $$$AssertEquals(..Count(), before, "and wrote no entry")
    Set failed = ..Base("failed")
    Do $$$AssertEquals($ClassMethod(..#Class, "Check", failed, context, .cause), 1, "a failed entry with no decision passes")
    Do $$$AssertEquals($ClassMethod(..#Class, "Check", "", context, .cause), 0, "an entry that is no object is refused")
}

Method TestEntriesWrittenInTheSameSecondAreServedNewestFirstByNumber()
{
    If '..Guard() Quit
    Set ids = ""
    For index = 1:1:3 {
        Set entry = ..Base()
        Do entry.%Set("title", "Same second " _ index)
        Do $$$AssertStatusOK(..Put(entry, .id, .cause), "entry " _ index _ " is written")
        Set ids = ids _ $ListBuild(id)
    }
    Set all = ##class(OcuDocket.Store.DecisionLog).Entries()
    Set seen = ""
    Set iterator = all.%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If $ListFind(ids, entry.id) Set seen = seen _ $ListBuild(entry.id)
    }
    Do $$$AssertEquals(seen, $ListBuild($List(ids, 3), $List(ids, 2), $List(ids, 1)), "the three are served newest first, though their instants are the same")
}

Method TestTheInstantIsReadFromTheClockWhenNoneIsGiven()
{
    If '..Guard() Quit
    Set entry = ..Base()
    Do entry.%Remove("at")
    Set first = ##class(OcuDocket.Core.Clock).Now()
    Do $$$AssertStatusOK(..Put(entry, .id, .cause), "an entry with no at is written: " _ $Get(cause))
    Set last = ##class(OcuDocket.Core.Clock).Now()
    Set at = ..EntryOf(id).at
    Do $$$AssertTrue($Match(at, "\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z"), "its instant is an instant: " _ at)
    Do $$$AssertTrue((first '] at) && (at '] last), "it lies between two clock reads: " _ first _ " " _ at _ " " _ last)
    Set empty = ..Base()
    Do empty.%Set("at", "")
    Do $$$AssertStatusOK(..Put(empty, .emptyId, .cause), "an empty at is the same as none")
    Do $$$AssertNotEquals(..EntryOf(emptyId).at, "", "and the clock's instant is written")
}

Method TestAnEmptyLogServesNoEntriesAndFindsNoCopy()
{
    If '..Guard() Quit
    Kill ^||OcuDocketLogStash
    Merge ^||OcuDocketLogStash("D") = ^OcuDocket.Store.DecisionLogD
    Merge ^||OcuDocketLogStash("I") = ^OcuDocket.Store.DecisionLogI
    Merge ^||OcuDocketLogStash("S") = ^OcuDocket.Store.DecisionLogS
    Merge ^||OcuDocketLogStash("N") = ^OcuDocket.Store.DecisionLogNumber
    Set entries = "", found = "", copy = "x", record = "x", id = "x", asked = "", error = ""
    Try {
        Kill ^OcuDocket.Store.DecisionLogD, ^OcuDocket.Store.DecisionLogI, ^OcuDocket.Store.DecisionLogS, ^OcuDocket.Store.DecisionLogNumber
        Set entries = ##class(OcuDocket.Store.DecisionLog).Entries()
        Set found = ##class(OcuDocket.Store.DecisionLog).Settled("any-uid", .copy, .record, .id)
        Set asked = ##class(OcuDocket.Store.DecisionLog).Settled("", .copy, .record, .id)
    } Catch exception {
        Set error = exception.DisplayString()
    }
    Kill ^OcuDocket.Store.DecisionLogD, ^OcuDocket.Store.DecisionLogI, ^OcuDocket.Store.DecisionLogS, ^OcuDocket.Store.DecisionLogNumber
    Merge ^OcuDocket.Store.DecisionLogD = ^||OcuDocketLogStash("D")
    Merge ^OcuDocket.Store.DecisionLogI = ^||OcuDocketLogStash("I")
    Merge ^OcuDocket.Store.DecisionLogS = ^||OcuDocketLogStash("S")
    Merge ^OcuDocket.Store.DecisionLogNumber = ^||OcuDocketLogStash("N")
    Kill ^||OcuDocketLogStash
    Do $$$AssertEquals(error, "", "an empty log, with no counter, raises no error")
    Do $$$AssertTrue($IsObject(entries), "Entries answers an array")
    If $IsObject(entries) Do $$$AssertEquals(entries.%Size(), 0, "an empty log has no entry")
    Do $$$AssertEquals(found, 0, "no copy is found in an empty log")
    Do $$$AssertEquals(copy _ "|" _ record _ "|" _ id, "||", "and the outputs are empty")
    Do $$$AssertEquals(asked, 0, "an empty uid finds nothing")
}

Method TestADeletedEntryLeavesAGapThatEntriesAndSettledStepOver()
{
    If '..Guard() Quit
    Set uidA = $ClassMethod(..#Shapes, "WriteDecision", "loggapa")
    Set uidB = $ClassMethod(..#Shapes, "WriteDecision", "loggapb")
    Set ids = ""
    For uid = uidA, uidB, uidA, uidB {
        Set entry = ..Base()
        Do entry.%Set("decision", uid)
        Do entry.%Set("chosenOption", "cancel")
        Do $$$AssertStatusOK(..Put(entry, .id, .cause), "a done entry is written: " _ $Get(cause))
        Set ids = ids _ $ListBuild(id)
    }
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uidA, .copy, .record, .found), "Settled finds a copy of the first decision")
    Do $$$AssertEquals(found, $List(ids, 3), "the newest of its two, not the other decision's newer entry")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uidB, .copy, .record, .found), "and of the second decision")
    Do $$$AssertEquals(found _ "|" _ copy.uid, $List(ids, 4) _ "|" _ uidB, "its own newest entry, with its own copy")
    Do ..Remove($List(ids, 3))
    Do ..Remove($List(ids, 2))
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uidA, .copy, .record, .found), "with the newest copy of a decision deleted, the older one is found")
    Do $$$AssertEquals(found, $List(ids, 1), "it is the first entry's")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uidB, .copy, .record, .found), "a gap before the newest entry does not hide it")
    Do $$$AssertEquals(found, $List(ids, 4), "it is the fourth entry's")
    Set seen = ""
    Set iterator = ##class(OcuDocket.Store.DecisionLog).Entries().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If $ListFind(ids, entry.id) Set seen = seen _ $ListBuild(entry.id)
    }
    Do $$$AssertEquals(seen, $ListBuild($List(ids, 4), $List(ids, 1)), "Entries skips the gap and keeps the two that remain, newest first")
    Do ..Remove($List(ids, 4))
    Do ..Remove($List(ids, 1))
    Do $$$AssertNotTrue(##class(OcuDocket.Store.DecisionLog).Settled(uidA, .copy, .record, .found), "with every entry of a decision deleted, nothing is found")
    Do $$$AssertEquals(copy _ "|" _ record _ "|" _ found, "||", "and the outputs are empty")
}

Method TestAnEntryIsWrittenWhileChangesAreStopped()
{
    If '..Guard() Quit
    Kill ^||OcuDocketLogState
    Merge ^||OcuDocketLogState = ^OcuDocket.State
    Set written = 0
    Try {
        Do ##class(OcuDocket.Store.State).StopChanges()
        Set stopped = ##class(OcuDocket.Store.State).ChangesStopped()
        Set entry = ..Base("not-put-back")
        Set sc = ..Put(entry, .id, .cause)
        Set written = $$$ISOK(sc)
    } Catch exception {
        Set stopped = "error " _ exception.DisplayString()
    }
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||OcuDocketLogState
    Kill ^||OcuDocketLogState
    Do $$$AssertEquals(stopped, 1, "changes were stopped")
    Do $$$AssertTrue(written, "the writer does not refuse while changes are stopped: " _ $Get(cause))
}

/// Not a test: writes one entry of each kind and answers {ids, copy, record} for the tier 2 script and for Test.Api.LogAreaTest:
/// the ids in the order written, the copy as Settled serves it, and the record it attached, built again (not read back). The
/// entries, in the order they are written: a decision with its copy and its record (screen), a change of the minimum days from the
/// log.setting catalog texts (API), a job confirmed (mcp), a failed action (screen) and one that was not put back (screen). It
/// loads the fixtures, and removes its test records and unloads the fixtures on every path; the entries stay, for the caller to
/// delete. A failure is the text in error.
ClassMethod Sample() As %DynamicObject
{
    Set sample = {}
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" {
        Do sample.%Set("error", "No install has ended on this instance: the sample is written only on a stack.")
        Quit sample
    }
    Set ids = []
    Do sample.%Set("ids", ids)
    Try {
        $$$ThrowOnError(##class(OcuDocket.Test.Product.IssueKpiFixture).Load())
        $$$ThrowOnError($ClassMethod(..#Candidates, "Attach"))
        Do ..Clean()
        Set context = $ClassMethod(..#Shapes, "Context")
        Set uid = $ClassMethod(..#Shapes, "WriteDecision", "logsample")
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue($Parameter(..#Shapes, "CandidateObject"), uid, "ZZ-LOG-SAMPLE-ISSUE-0001"))
        Set entry = ..Base()
        Do entry.%Set("title", "Stop buying parts that are already covered")
        Do entry.%Set("choice", "Cancel the lines that can still be stopped")
        Do entry.%Set("effect", "Value on order for covered parts: $321,098.50 " _ $Char(8594) _ " $72,437.00.")
        Do entry.%Set("decision", uid)
        Do entry.%Set("chosenOption", "cancel")
        Do entry.%Set("record", ..Record())
        Do ..Add(ids, entry, context)
        Set formatter = "OcuDocket.Text.Formatter", renderer = "OcuDocket.Text.Renderer"
        Set days = $ClassMethod(formatter, "Change", "21", "14")
        Set stock = $ClassMethod(formatter, "Change", $ClassMethod(formatter, "Count", 41210, "unit", "units"), $ClassMethod(formatter, "Count", 52430, "unit", "units"))
        Set setting = ..Base()
        Do setting.%Set("channel", "API")
        Do setting.%Set("title", $ClassMethod(renderer, "Render", "log.setting.title"))
        Do setting.%Set("choice", $ClassMethod(renderer, "Render", "log.setting.choice", {"days": "14"}))
        Do setting.%Set("effect", $ClassMethod(renderer, "Render", "log.setting.effect", {"days": (days), "stock": (stock)}))
        Do setting.%Set("figures", [{"name": "Minimum days", "before": {"text": "21 days", "value": "21"}, "after": {"text": "14 days", "value": "14"}}, {"name": "Shippable stock", "before": {"text": "41,210 units", "value": "41210"}, "after": {"text": "52,430 units", "value": "52430"}}])
        Do ..Add(ids, setting, context)
        Set job = ..Base()
        Do job.%Set("channel", "mcp")
        Do job.%Set("title", "Remove expired stock")
        Do job.%Set("choice", "Confirmed: 7 lots")
        Do job.%Set("effect", "Expired stock: 8 lots " _ $Char(8594) _ " 1 lot.")
        Do ..Add(ids, job, context)
        Set failed = ..Base("failed")
        Do failed.%Set("title", "Stop buying parts that are already covered")
        Do failed.%Set("choice", "Cancel the lines that can still be stopped")
        Do failed.%Set("effect", "Not shown: the log states the failure.")
        Do failed.%Set("decision", uid)
        Do failed.%Set("chosenOption", "cancel")
        Do ..Add(ids, failed, context)
        Set stopped = ..Base("not-put-back")
        Do stopped.%Set("title", "Keep or relax the 3-week shipping rule")
        Do stopped.%Set("choice", "Keep the 3-week rule")
        Do stopped.%Set("effect", "Not shown: the log states the failure.")
        Do ..Add(ids, stopped, context)
        Do $ClassMethod(..#Class, "Settled", uid, .copy)
        Do sample.%Set("copy", copy)
        Do sample.%Set("record", ..Record())
    } Catch exception {
        Do sample.%Set("error", $System.Status.GetErrorText(exception.AsStatus()))
    }
    Try {
        Do ..Clean()
    } Catch exception {
        If 'sample.%IsDefined("error") Do sample.%Set("error", $System.Status.GetErrorText(exception.AsStatus()))
    }
    Do $ClassMethod(..#Candidates, "Detach")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    Quit sample
}

/// Writes the entry, adds its id to the array, and throws the cause of a refusal.
ClassMethod Add(ids As %DynamicArray, entry As %DynamicObject, context As OcuDocket.Core.Context) [ Private ]
{
    Set sc = $ClassMethod(..#Class, "Write", entry, context, .id, .cause)
    If $$$ISERR(sc) Throw ##class(%Exception.General).%New("OcuDocket.Test.Store.DecisionLogTest", 5001, , "The sample entry " _ entry.title _ " was refused: " _ cause)
    Do ids.%Push(id)
}

}
