/// Pins the decisions area (OcuDocket.Api.Decisions, contract/decisions.json) through the router (Capture.Dispatch), over records
/// of the test decision kind zz-test-decision (OcuDocket.Test.Product.CandidateKpiFixture): the decision list with its count, its
/// groups, their order and the line of an empty Today; one decision open, failed and settled (the log's copy as stored, whatever
/// happens to the record afterwards); the answers not-found for every uid that is not served; a uid with a space and a
/// character above ASCII as one segment, its rows path UTF-8 encoded (DW-242); a hostile uid, which never reaches a statement (U-109); and that no call changes
/// the state version, a head object's records, the log or the press records. The features the install recorded are replaced by the
/// test kinds for the class and put back, so the assertions name every item the list holds. STACK ONLY, NEVER A DEVELOPMENT SLOT:
/// it switches steps 1 and 2a on and writes test records.
Class OcuDocket.Test.Api.DecisionsAreaTest Extends OcuDocket.Test.Api.ListsCase
{

/// The hostile uid of the U-109 check, as the web server hands it over after it decoded the path: a quote, a semicolon, a percent
/// sign and a slash. A slash splits the path, so the router is given the part before it, and the reads are given the whole uid.
Parameter Hostile = "zz-test-decision__a'b;c%d/e";

/// Deletes the Approve press records of the test decisions (their RestsOn names a zz-test- uid), so that no record a test wrote is
/// left for a later Approve to find, then cleans as ListsCase does.
Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = 'OcuDocket.Flow.Approve' AND RestsOn %STARTSWITH ?", "{""uid"":""zz-test-")
    Quit ##super(testname)
}

/// The decision list called with a request that has the query value uid (not a route of the area; the call under it).
ClassMethod ListWithQuery()
{
    Set %request.Data("uid", 1) = ..#Hostile
    Do ##class(OcuDocket.Api.Decisions).List()
}

/// The uids of the decisions of every group, in the order served, as a comma-joined text.
ClassMethod Served(list As %DynamicObject) As %String
{
    Set served = ""
    Set iterator = list.groups.%GetIterator()
    While iterator.%GetNext(.index, .group) {
        Set inner = group.decisions.%GetIterator()
        While inner.%GetNext(.place, .row) {
            Set served = served _ $Select(served = "": "", 1: ",") _ row.uid
        }
    }
    Quit served
}

/// A text that changes with anything a read could change: the change number, the records of the head objects, the log entries
/// and the press records.
ClassMethod Fingerprint() As %String
{
    Set text = ##class(OcuDocket.Store.State).ChangeNumber() _ "|"
    Set heads = ##class(OcuDocket.Ops.AfterInstall).HeadObjects()
    Set iterator = heads.%GetIterator()
    While iterator.%GetNext(.index, .object) {
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).Records(object, ##class(OcuDocket.Rules.Bridge).Features(), .rows))
        Set text = text _ object _ "=" _ rows.%ToJSON() _ "|"
    }
    Set text = text _ ##class(OcuDocket.Store.DecisionLog).Entries().%Size() _ "|"
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit text _ result.%Get("n")
}

Method TestTheListHoldsTheOpenAndFailedDecisionsGroupedAndOrderedAndCountsTheOpenOnes()
{
    If '..Guard() Quit
    Set small = ..Put("small", "open", "2026-12-11", "100.00")
    Set big = ..Put("big", "open", "2026-12-11", "500.00")
    Set week = ..Put("week", "open", "2026-12-13")
    Set failed = ..Put("failed", "failed", "2026-12-25", "50.00")
    Set unlisted = ..Put("unlisted", "open", "2026-12-11", "900.00", 0)
    Set settled = ..Put("settled", "settled", "2026-12-11", "900.00")
    Set withdrawn = ..Put("withdrawn", "withdrawn", "2026-12-11", "900.00")
    Set job = ..PutJob("job")
    Set warning = ..PutWarning("warning")
    Set answer = ..Get("/v1/decisions", .status)
    Do $$$AssertEquals(status, "200", "the list is served")
    Set list = answer.data
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", list), "count,noneLeft,groups", "the keys of the contract, in order")
    Do $$$AssertEquals(list.count.text _ "|" _ list.count.value, "3 decisions|3", "the count is the open decisions, the failed one not counted")
    Do $$$AssertEquals(list.%GetTypeOf("noneLeft"), "null", "noneLeft is null while a decision is open")
    Set ids = ""
    Set iterator = list.groups.%GetIterator()
    While iterator.%GetNext(.index, .group) {
        Set ids = ids _ $Select(ids = "": "", 1: ",") _ group.id
        Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", group), "id,name,decisions", "a group with decisions has id, name and decisions only: " _ group.id)
    }
    Do $$$AssertEquals(ids, "today,this-week,later", "the groups in the order of the deadlines")
    Do $$$AssertEquals(..Served(list), big _ "," _ small _ "," _ week _ "," _ failed, "the largest money first inside Today, then this week, then later, the failed one with them")
    For gone = unlisted, settled, withdrawn, job, warning {
        Do $$$AssertTrue(list.%ToJSON() '[ gone, gone _ " is not served")
    }
    Set row = list.groups.%Get(0).decisions.%Get(0)
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", row), "uid,state,title,deadline,deadlineText,dueToday,moneyAtRisk,recommended", "a row has the keys of the contract")
    Do $$$AssertEquals(row.state _ "|" _ row.dueToday _ "|" _ row.moneyAtRisk.text, "open|1|$500.00", "an open row due today")
    Do $$$AssertEquals(list.groups.%Get(2).decisions.%Get(0).state, "failed", "the failed decision carries state failed")
    Do $$$AssertEquals(list.groups.%Get(0).name _ "|" _ list.groups.%Get(1).name _ "|" _ list.groups.%Get(2).name, "Today|This week|Later", "the names of the groups are the catalog's")
}

Method TestAnEmptyTodayIsStillFirstAndSaysWhatIsDueThisWeek()
{
    If '..Guard() Quit
    Do ..Put("later", "open", "2026-12-25")
    Set today = ..Get("/v1/decisions", .status).data.groups.%Get(0)
    Do $$$AssertEquals(status _ "|" _ today.id _ "|" _ today.decisions.%Size(), "200|today|0", "Today comes first, with no decision")
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", today), "id,name,decisions,empty", "and an empty line after its decisions")
    Do $$$AssertEquals(today.empty, "Nothing is due today.", "which says nothing is due when nothing is due this week")
    Do ..Put("week1", "open", "2026-12-14")
    Set today = ..Get("/v1/decisions", .status).data.groups.%Get(0)
    Do $$$AssertEquals(today.empty, "Nothing is due today. 1 decision is due this week.", "and the singular for one")
    Do ..Put("week2", "open", "2026-12-15")
    Do ..Put("weekfailed", "failed", "2026-12-16")
    Set today = ..Get("/v1/decisions", .status).data.groups.%Get(0)
    Do $$$AssertEquals(today.empty, "Nothing is due today. 2 decisions are due this week.", "and the plural for two, a failed one not counted")
}

Method TestWithNoOpenDecisionTheCountSaysSoAndTheNoneLeftSentenceFollowsTheDemoSetting()
{
    If '..Guard() Quit
    Do ..Put("onlyfailed", "failed", "2026-12-11")
    Set ^OcuDocket.Config("demo") = 0
    Set list = ..Get("/v1/decisions", .status).data
    Do $$$AssertEquals(list.count.text _ "|" _ list.count.value, "No decisions|0", "no decision is open")
    Do $$$AssertEquals(list.noneLeft, ##class(OcuDocket.Text.Renderer).Render("decision-list.none-left.local"), "the local sentence while the demo is off")
    Do $$$AssertEquals(list.groups.%Get(0).decisions.%Size(), 1, "the failed decision is still listed")
    Set ^OcuDocket.Config("demo") = 1
    Set list = ..Get("/v1/decisions", .status).data
    Do $$$AssertEquals(list.noneLeft, ##class(OcuDocket.Text.Renderer).Render("decision-list.none-left.demo"), "the demo sentence when the demo is on")
    Do ..Clean()
    Set list = ..Get("/v1/decisions", .status).data
    Do $$$AssertEquals(list.count.text _ "|" _ list.groups.%Size() _ "|" _ list.groups.%Get(0).decisions.%Size(), "No decisions|1|0", "with no decision at all Today is the one group and is empty")
}

Method TestAKindWhoseFeatureIsAbsentIsNotServedAndItsDecisionIsNotFound()
{
    If '..Guard() Quit
    Set uid = ..Put("absent")
    Do ..Features(0)
    Set list = ..Get("/v1/decisions", .status)
    Do $$$AssertTrue(list.%ToJSON() '[ uid, "the list does not hold the decision of an absent kind")
    Do $$$AssertEquals(list.data.count.value, "0", "and does not count it")
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "the decision is not found")
    Set answer = ..Get("/v1/decisions/" _ uid _ "/rows", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "nor are its rows")
}

Method TestAnOpenDecisionIsServedFromItsRecordWithItsRowsLinkAndItsWeeks()
{
    If '..Guard() Quit
    Set uid = ..Put("open")
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set item = answer.data
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", item), "uid,kind,subject,state,issueUid,listedAt,title,deadline,deadlineText,dueToday,moneyAtRisk,facts,options,weeks,rows", "the keys of an open decision")
    Do $$$AssertEquals(item.uid _ "|" _ item.state _ "|" _ item.listedAt, uid _ "|open|" _ ..#ListedAt, "its head as stored")
    Do $$$AssertEquals(item.options.%Size() _ "|" _ item.facts.%Size(), "3|2", "its options and facts")
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", item.rows), "label,hideLabel,path", "the rows link has its label, then its hideLabel, then its path")
    Do $$$AssertEquals(item.rows.label _ "|" _ item.rows.hideLabel, "See the lines|Hide the lines", "the words of the link closed and open")
    Do $$$AssertEquals(item.rows.path, "/ocudocket/api/v1/decisions/" _ ..Encoded(uid) _ "/rows", "the path of the rows call")
    Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", item.weeks), "label,hideLabel,columns,weeks", "the week table has its label, then its hideLabel")
    Do $$$AssertEquals(item.weeks.hideLabel, "Hide the weeks", "its words while open")
    Set direct = ##class(OcuDocket.Flow.Lists).Decision(uid, $ClassMethod(..#Shapes, "Context"), .shaped)
    Do $$$AssertStatusOK(direct, "the read the area makes")
    Do $$$AssertEquals(item.%ToJSON(), ..Captured(shaped.%ToJSON()), "the area serves what the read gives")
}

Method TestAFailedDecisionIsServedAsItStoodWithItsCauseSentenceAndNoRowsLink()
{
    If '..Guard() Quit
    Set uid = ..Put("failed", "failed")
    Set item = ..Get("/v1/decisions/" _ uid, .status).data
    Do $$$AssertEquals(status, "200", "the failed decision is served")
    Do $$$AssertEquals(item.state _ "|" _ item.cause, "failed|action", "with its state and its cause")
    Do $$$AssertEquals(item.failure, ##class(OcuDocket.Text.Renderer).Render("items.failed.decision-action"), "and the sentence of its cause")
    Do $$$AssertNotTrue(item.%IsDefined("rows"), "it has no rows link")
    Set answer = ..Get("/v1/decisions/" _ uid _ "/rows", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "and its rows are not found")
}

Method TestASettledDecisionIsTheLogsCopyAsStoredWhateverBecomesOfTheRecord()
{
    If '..Guard() Quit
    Set uid = ..Put("settle")
    Set entry = ##class(OcuDocket.Test.Store.DecisionLogTest).Base()
    Do entry.%Set("title", "Stop buying")
    Do entry.%Set("choice", "Cancel the lines")
    Do entry.%Set("effect", "Done.")
    Do entry.%Set("decision", uid)
    Do entry.%Set("chosenOption", "cancel")
    $$$ThrowOnError(##class(OcuDocket.Store.DecisionLog).Write(entry, $ClassMethod(..#Shapes, "Context"), .id, .cause))
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordSettled(..#Object, uid, .written))
    Do ##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy)
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status, "200", "the settled decision is served")
    Do $$$AssertEquals(answer.data.%ToJSON(), ..Captured(copy.%ToJSON()), "it is the log's copy")
    Do $$$AssertEquals(answer.data.state _ "|" _ answer.data.chosenOption _ "|" _ answer.data.logEntry, "settled|cancel|" _ id, "settled, with its choice and its log entry")
    Do $$$AssertNotTrue(answer.data.%IsDefined("record") || answer.data.%IsDefined("rows"), "with no record and no rows")
    Set before = answer.data.%ToJSON()
    Set changed = ..Item("2026-12-13")
    Do changed.params.lines.%Set("count", 5)
    $$$ThrowOnError($ClassMethod(..#Candidates, "DetailOf", $Parameter(..#Candidates, "Kind"), "kinds", changed, 1, .detail))
    $$$ThrowOnError(##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf(..#Object), uid, {"detail": (detail)}))
    Do $$$AssertNotEquals(..Get("/v1/decisions/" _ uid, .status).data.title, "", "it is still served")
    Do $$$AssertEquals(..Get("/v1/decisions/" _ uid, .status).data.%ToJSON(), before, "unchanged after the record's detail is rewritten")
    Set answer = ..Get("/v1/decisions/" _ uid _ "/rows", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "a settled decision has no rows call")
    Do ##class(OcuDocket.Test.Store.DecisionLogTest).Remove(id)
}

Method TestASettledDecisionWithNoCopyInTheLogIsInternal()
{
    If '..Guard() Quit
    Set uid = ..Put("nocopy", "settled")
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "500|internal", "a settled decision whose copy is missing is internal")
}

Method TestWhatIsNotServedIsNotFound()
{
    If '..Guard() Quit
    Set unlisted = ..Put("unlisted", "open", "2026-12-11", "100.00", 0)
    Set withdrawn = ..Put("withdrawn", "withdrawn")
    Set confirmed = ..Put("confirmed", "confirmed")
    Set job = ..PutJob("job")
    For uid = unlisted, withdrawn, confirmed, job, ..Uid("nobody") {
        Set answer = ..Get("/v1/decisions/" _ uid, .status)
        Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", uid _ " is not found")
        Set answer = ..Get("/v1/decisions/" _ uid _ "/rows", .status)
        Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "nor are its rows")
    }
    Set answer = ..Get("/v1/strip/" _ ..Put("rowsofadecision") _ "/rows", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "a decision uid on the strip's rows route is not found")
}

Method TestAnUidWithASpaceAndACharacterAboveAsciiIsOneSegmentAndItsRowsPathIsUtf8Encoded()
{
    If '..Guard() Quit
    Set uid = ..OddUid()
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, $Parameter(..#Candidates, "Kind"), "open", ..Item("2026-12-13"), "kinds", 1, ..#ListedAt))
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.uid, "200|" _ uid, "the decision is reached by its uid as the web server hands it over")
    Do $$$AssertEquals(answer.data.rows.path, "/ocudocket/api/v1/decisions/zz-test-decision__zz-te%20st%20%C3%A9/rows", "its rows path is UTF-8 percent-encoded")
    Set listed = ..Get("/v1/decisions", .status).data
    Do $$$AssertEquals(..Served(listed), uid, "and the list holds it")
    Do $$$AssertEquals(listed.count.text _ "|" _ listed.count.value, "1 decision|1", "one open decision is counted in the singular")
}

Method TestAHostileUidIsNotFoundOnEveryUidRouteAndAQueryValueChangesNothing()
{
    If '..Guard() Quit
    Set quiet = ..Put("quiet")
    Set head = $Piece(..#Hostile, "/", 1)
    For url = "/v1/decisions/" _ head, "/v1/decisions/" _ head _ "/rows", "/v1/strip/" _ head _ "/rows" {
        Set answer = ..Get(url, .status)
        Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", url _ " answers not-found, not internal")
    }
    Set context = $ClassMethod(..#Shapes, "Context")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Flow.Lists).Decision(..#Hostile, context, .item)), "not-found", "the whole hostile uid is not found as a decision")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Flow.Lists).Rows(..#Hostile, "kinds", context, .rows)), "not-found", "and as the rows of a decision")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Flow.Lists).Rows(..#Hostile, "jobs", context, .rows)), "not-found", "and as the rows of a job")
    Set plain = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/decisions", "GET")
    Set withQuery = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Test.Api.DecisionsAreaTest", "ListWithQuery")
    Do $$$AssertTrue(plain [ quiet, "the list read without a query value holds the test decision")
    Do $$$AssertEquals(withQuery, plain, "the list read with the hostile text as a query value is the list read without it")
}

Method TestNoReadChangesTheStateTheRecordsTheLogOrThePressRecords()
{
    If '..Guard() Quit
    Set uid = ..Put("quiet")
    Set job = ..PutJob("quiet")
    Set warning = ..PutWarning("quiet")
    Set before = ..Fingerprint()
    Do ..Get("/v1/decisions", .status)
    Do ..Get("/v1/decisions/" _ uid, .status)
    Do ..Get("/v1/strip", .status)
    Do ..Get("/v1/strip/" _ job _ "/rows", .status)
    Do ..Get("/v1/decisions/" _ uid _ "/rows", .status)
    Do $$$AssertEquals(..Fingerprint(), before, "the change number, the records of every head object, the log entries and the press records are as they were")
}

/// The node the worker job of the lock test answers through.
Parameter LockNode = "^IRIS.Temp.OcuDocketApproveLock";

/// The job of the lock test: takes the lock of an Approve of the uid, says so in the node, and holds it until the node says to let
/// go (or for one minute).
ClassMethod HoldLock(uid As %String, node As %String)
{
    Lock +^OcuDocket.Press("approve", uid):10
    Set @node@("held") = $Test
    For wait = 1:1:600 {
        If $Get(@node@("release")) Quit
        Hang 0.1
    }
    Lock -^OcuDocket.Press("approve", uid)
}

/// The amount of the option cancel of the test decision.
ClassMethod Amount() As %String
{
    Quit $ClassMethod(..#Candidates, "Amount", "cancel")
}

/// The body of an Approve of the option cancel with the amount shown.
ClassMethod Cancel(amount As %String) As %String
{
    Quit {"optionId": "cancel", "amountShown": (amount)}.%ToJSON()
}

/// The answer of the POST of the body to the Approve of the uid, as an object, and its HTTP status code in status.
ClassMethod Post(uid As %String, body As %String, Output status As %String, channel As %String = "") As %DynamicObject
{
    Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/decisions/" _ uid _ "/approve", "POST", .httpStatus, .contentType, body, channel)
    Set status = $Extract(httpStatus, 1, 3)
    Quit {}.%FromJSON(text)
}

/// The number of messages of the class sent after the header base.
ClassMethod Sent(base As %Integer, class As %String) As %Integer
{
    Quit ##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, class)
}

/// Posts the body and asserts that the answer is the status and code, that no press record, entry or record changed, and that no
/// command was sent to the change item (not an Approve, a call, a refusal or a full-name lookup).
Method AssertRefused(label As %String, uid As %String, body As %String, status As %String, code As %String)
{
    Set before = ..Fingerprint(), base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set answer = ..Post(uid, body, .got)
    Do $$$AssertEquals(got _ "|" _ answer.code, status _ "|" _ code, label _ ": " _ status _ " " _ code)
    Do $$$AssertEquals(..Fingerprint(), before, label _ ": no press record, entry or record changed and the version did not move")
    For class = "OcuDocket.Flow.Approve", "OcuDocket.Flow.CompleteCall", "OcuDocket.Flow.Refusal", "OcuDocket.Flow.FullNameLookup" {
        Do $$$AssertEquals(..Sent(base, class), 0, label _ ": no " _ class _ " was sent")
    }
}

Method TestApproveRefusesAStoppedInstanceBeforeAnyPressRecord()
{
    If '..Guard() Quit
    Set uid = ..Put("approvestop")
    Kill ^||DecisionsStateSaved
    Merge ^||DecisionsStateSaved = ^OcuDocket.State
    Try {
        Do ##class(OcuDocket.Store.State).StopChanges()
        Do ..AssertRefused("stopped", uid, ..Cancel(..Amount()), "409", "changes-stopped")
        Do ..AssertRefused("stopped, bad body", uid, "nonsense", "409", "changes-stopped")
    } Catch exception {
        Do $$$AssertTrue(0, "the stopped refusal raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||DecisionsStateSaved
    Kill ^||DecisionsStateSaved
}

Method TestApproveRefusesABodyThatIsNotExactlyAnOptionAndAnAmountShown()
{
    If '..Guard() Quit
    Set uid = ..Put("approvebody")
    For body = "", "nonsense", "[]", "{}", "{""optionId"":""cancel""}", "{""amountShown"":""12.50""}", "{""optionId"":""cancel"",""amountShown"":""12.50"",""extra"":1}", "{""optionId"":1,""amountShown"":""12.50""}", "{""optionId"":"""",""amountShown"":""12.50""}", "{""optionId"":""cancel"",""amountShown"":12.5}", "{""optionId"":""cancel"",""amountShown"":""12.5""}", "{""optionId"":""cancel"",""amountShown"":""12,50""}", "{""optionId"":""cancel"",""amountShown"":""""}", "{""optionId"":""cancel"",""amountShown"":""-1.00""}", "{""optionId"":""cancel"",""amountShown"":""12.50 ""}" {
        Do ..AssertRefused("body " _ body, uid, body, "400", "invalid-request")
    }
    Do ..AssertRefused("an option the decision does not have", uid, "{""optionId"":""no-such-option"",""amountShown"":null}", "400", "invalid-request")
}

Method TestApproveAnswersNotFoundForWhatIsNotAnOpenListedDecision()
{
    If '..Guard() Quit
    Set body = ..Cancel(..Amount())
    Set unlisted = ..Put("approveunlisted", "open", "2026-12-11", "100.00", 0)
    Set withdrawn = ..Put("approvewithdrawn", "withdrawn")
    Set confirmed = ..Put("approveconfirmed", "confirmed")
    Set job = ..PutJob("approvejob")
    // Uids longer than the 50 characters of a candidate uid (Api.Decisions MostUid): one past it, and one so long that a lock on it
    // would fail with a subscript error, which only the MostUid check keeps from the lock.
    For uid = unlisted, withdrawn, confirmed, job, ..Uid("approvenobody"), $Piece(..#Hostile, "/", 1), $Translate($Justify("", 51), " ", "x"), $Translate($Justify("", 600), " ", "x") {
        Do ..AssertRefused("uid " _ $Extract(uid, 1, 40), uid, body, "404", "not-found")
    }
}

Method TestApproveAnswersNotOpenForAnOpenListedDecisionWithNoIssueAndWritesNoRecord()
{
    If '..Guard() Quit
    Set uid = ..Put("approvenoissue")
    Do ..AssertRefused("no issue uid", uid, ..Cancel(..Amount()), "409", "not-open")
}

Method TestApproveOfALeaveAsIsChecksNoAmountSoANonNullAmountShownGoesToTheProduct()
{
    If '..Guard() Quit
    Set uid = ..Put("approvekeep")
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, uid, "zz-no-such-issue"))
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set count = ..PressCount()
    Set answer = ..Post(uid, "{""optionId"":""keep"",""amountShown"":""5.00""}", .status, "screen")
    // The area's own checks pass (an option that is not a leave-as-is would be refused with no record: another amount). The test
    // issue is not the product's, so the product refuses the call and the record ends refused; that a press record was written and a
    // call made is what the exemption lets through.
    Do $$$AssertEquals(..PressCount(), count + 1, "the area wrote a press record: it checked no amount")
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.CompleteCall"), 1, "and had the product's call made")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(..LastPress())
    Do $$$AssertTrue(press.RestsOn [ "5.00", "the record rests on the amount shown: " _ press.RestsOn)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "the answer is the code of the record the product's refusal ended")
}

Method TestTheJobOfTheCallSendsNoRefusalWhenThePressHasNoTimeLeft()
{
    If '..Guard() Quit
    Do ##class(OcuDocket.Test.Flow.ChangesTest).Pending(.id)
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    // Run is the job's body: it returns once the product has refused the call, so there is nothing to wait for.
    Do ##class(OcuDocket.Api.DecisionsComplete).Run(id, "zz-no-such-issue-left0", 1, 0)
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.Refusal"), 0, "a refusal with no time left is not sent")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Outcome, "", "and the record still has no outcome")
    Do ##class(OcuDocket.Store.Press).%DeleteId(id)
}

Method TestApproveAnswersNotOpenForADecisionThatIsNotOpenOrWhoseAmountDoesNotHold()
{
    If '..Guard() Quit
    Set failed = ..Put("approvefailed", "failed", "2026-12-25", "50.00")
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, failed, "zz-no-such-issue"))
    Do ..AssertRefused("failed", failed, ..Cancel(..Amount()), "409", "not-open")
    Set settled = ..Put("approvesettled", "settled")
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, settled, "zz-no-such-issue"))
    Set entry = ##class(OcuDocket.Test.Store.DecisionLogTest).Base()
    Do entry.%Set("title", "Stop buying")
    Do entry.%Set("choice", "Cancel the lines")
    Do entry.%Set("effect", "Done.")
    Do entry.%Set("decision", settled)
    Do entry.%Set("chosenOption", "cancel")
    $$$ThrowOnError(##class(OcuDocket.Store.DecisionLog).Write(entry, $ClassMethod(..#Shapes, "Context"), .id, .cause))
    Do ..AssertRefused("settled", settled, ..Cancel(..Amount()), "409", "not-open")
    Do ##class(OcuDocket.Test.Store.DecisionLogTest).Remove(id)
    Set uid = ..Put("approveamount")
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, uid, "zz-no-such-issue"))
    Do ..AssertRefused("another amount", uid, ..Cancel($FNumber(..Amount() + 0.01, "", 2)), "409", "not-open")
    Do ..AssertRefused("no amount against an amount", uid, "{""optionId"":""cancel"",""amountShown"":null}", "409", "not-open")
}

Method TestApproveAnswersNotOpenWithNoRecordWhileAnotherPressHoldsTheLock()
{
    If '..Guard() Quit
    Set uid = ..Put("approvelock")
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, uid, "zz-no-such-issue"))
    Set node = ..#LockNode
    Kill @node
    Job ##class(OcuDocket.Test.Api.DecisionsAreaTest).HoldLock(uid, node)
    Set held = ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "held", 30)
    Do $$$AssertTrue(held && $Get(@node@("held")), "a job holds the lock of the decision")
    If held {
        Do ..AssertRefused("lock held", uid, ..Cancel(..Amount()), "409", "not-open")
    }
    Set @node@("release") = 1
    For wait = 1:1:50 {
        Lock +^OcuDocket.Press("approve", uid):0
        If $Test Quit
        Hang 0.2
    }
    Do $$$AssertTrue($Test, "the lock is free once the job lets go")
    Lock -^OcuDocket.Press("approve", uid)
    Kill @node
}

Method TestApproveWhenTheProductRefusesTheCallSendsARefusalAndTheChangeItemEndsTheRecord()
{
    If '..Guard() Quit
    Set uid = ..Put("approverefused")
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, uid, "zz-no-such-issue"))
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set count = ..PressCount()
    Set first = ##class(OcuDocket.Store.State).FirstPressAt(), latest = ##class(OcuDocket.Store.State).LatestPressAt()
    Set answer = ..Post(uid, ..Cancel(..Amount()), .status, "screen")
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "the press is answered not-open, the code of the record")
    Do $$$AssertEquals(..PressCount(), count + 1, "one press record was written")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(..LastPress())
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "refused|not-open", "and the change item ended it refused with not-open")
    Do $$$AssertTrue(press.EndedAt '= "", "with the instant it ended")
    Do $$$AssertEquals(press.Command _ "|" _ press.Channel, "OcuDocket.Flow.Approve|screen", "it names the command and the channel")
    Do $$$AssertTrue(press.RestsOn [ ..Amount(), "and what it rests on: " _ press.RestsOn)
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.CompleteCall"), 1, "one command had the call made, which the API's process cannot make itself")
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.Refusal"), 1, "exactly one refusal command was sent, by the job that made the call")
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.Approve"), 0, "and no Approve command")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the state version did not move")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt() _ "|" _ ##class(OcuDocket.Store.State).LatestPressAt(), first _ "|" _ latest, "and the press is not counted")
    Set rests = {"uid": (uid), "optionId": "cancel"}
    Do rests.%Set("amountShown", ..Amount(), "string")
    Do $$$AssertEquals(press.RestsOn, rests.%ToJSON(), "the record rests on the uid, the option and the amount shown")
    $$$ThrowOnError(##class(OcuDocket.Flow.Lists).Decision(uid, ##class(OcuDocket.Api.Area).Context(), .served))
    Set stated = ""
    Set iterator = served.options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        If option.id = "cancel" Set stated = option.effect.%ToJSON()
    }
    Do $$$AssertEquals(press.StatedEffect, stated, "it states the option's effect as the area served it")
    Do $$$AssertTrue(press.Who '= "", "and names who pressed: " _ press.Who)
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT r.Target, r.IssueUid FROM Ens.MessageHeader h JOIN OcuDocket_Flow.Refusal r ON r.%ID = h.MessageBodyId WHERE h.ID > ? AND h.MessageBodyClassName = 'OcuDocket.Flow.Refusal'", base)
    Set found = rs.%Next()
    Do $$$AssertEquals($Select(found: rs.%GetData(1) _ "|" _ rs.%GetData(2), 1: ""), press.%Id() _ "|zz-no-such-issue", "the refusal names the record and the decision's issue")
    // The lock is free for another process: a worker job takes it at once. (This process ran the area, and could take its own
    // lock again even if the area had kept it.)
    Set node = ..#LockNode
    Kill @node
    Job ##class(OcuDocket.Test.Api.DecisionsAreaTest).HoldLock(uid, node)
    Set taken = ##class(OcuDocket.Test.Rules.BridgeTest).WaitFor(node, "held", 30)
    Do $$$AssertTrue(taken && $Get(@node@("held")), "the lock is free afterwards: another process takes it")
    Set @node@("release") = 1
    For wait = 1:1:50 {
        Lock +^OcuDocket.Press("approve", uid):0
        If $Test Quit
        Hang 0.2
    }
    Lock -^OcuDocket.Press("approve", uid)
    Kill @node
}

/// While the instance is not ready (its ready marker is held away, as ChangesTest does), an Approve is refused not-ready at once
/// (DW-751): 409 with the catalog's not-ready message, before any press record, with no command sent and the decision open. The
/// refusal is the area's, so it does not wait for the change item or the deadline.
Method TestApproveWhileTheInstanceIsNotReadyIsRefusedNotReadyAtOnceBeforeAnyRecord()
{
    If '..Guard() Quit
    Set uid = ..Put("approvenotready")
    Set issue = "zz-unmade-call-issue"
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, uid, issue))
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set count = ..PressCount()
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
            Set answer = ..Post(uid, ..Cancel(..Amount()), .status, "screen")
            Set seconds = ##class(OcuDocket.Flow.Press).Since(start)
        } Catch exception {
            Do $$$AssertEquals(exception.DisplayString(), "", "the Approve answers without an error")
        }
        Do ##class(%File).Rename(held, ready)
    }
    Do $$$AssertTrue(moved && ##class(%File).Exists(ready), "the ready marker was held away and is back")
    Do $$$AssertEquals(status _ "|" _ $Select($IsObject(answer): answer.code, 1: ""), "409|not-ready", "the press is refused not-ready")
    Do $$$AssertEquals($Select($IsObject(answer): answer.message, 1: ""), ##class(OcuDocket.Text.Renderer).Render("common.error.not-ready"), "with the catalog's not-ready message")
    Do $$$AssertTrue((seconds '= "") && (seconds < 10), "at once: " _ $Select(seconds = "": "no time measured", 1: $FNumber(seconds, "", 3) _ " s"))
    Do $$$AssertEquals(..PressCount(), count, "no press record was written")
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.CompleteCall") + ..Sent(base, "OcuDocket.Flow.Refusal") + ..Sent(base, "OcuDocket.Flow.Approve"), 0, "and no command was sent")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "open", "the decision is still open")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?", issue)
}

/// A press that passes the area's readiness check and meets a change item that does not run the call command (the instance stops
/// being ready between the two: the ready marker is held away after the check, so Pressed is called as Approve calls it) makes no
/// product call, and the change item ends the press record failed (Changes.EndUnmadeCall). The area answers from the record at
/// once, 200 with the outcome failed (the contract's PressAnswer: an empty sentence, no figures, no log entry), instead of waiting
/// out the deadline. The decision stays open, so a later press names its own pending record: with a second pending record and its
/// call planted, the product's count of the records the calls of the issue name (Analysis.NamedPress) is one and names the second.
Method TestAPressTheChangeItemDoesNotRunTheCallCommandForIsAnsweredFailedAtOnce()
{
    If '..Guard() Quit
    Set uid = ..Put("approveunmade")
    Set issue = "zz-unmade-call-issue-race"
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, uid, issue))
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set count = ..PressCount()
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    Set ready = folder _ "ready", held = folder _ "ready-held-by-test"
    If '##class(%File).Exists(ready) {
        Do $$$AssertTrue(0, "the stack's ready marker is there")
        Quit
    }
    Set decisions = "OcuDocket.Api.Decisions"
    Set moved = ##class(%File).Rename(ready, held)
    Set answer = "", status = "", seconds = ""
    If moved {
        Try {
            Set context = $ClassMethod(decisions, "Context")
            Set start = ##class(OcuDocket.Core.Clock).Ticks()
            Set text = ##class(OcuDocket.Test.Api.Capture).Call(decisions, "Pressed", .httpStatus, .contentType, uid, "cancel", ..Amount(), context)
            Set seconds = ##class(OcuDocket.Flow.Press).Since(start)
            Set status = $Extract(httpStatus, 1, 3)
            Set answer = {}.%FromJSON(text)
        } Catch exception {
            Do $$$AssertEquals(exception.DisplayString(), "", "the press answers without an error")
        }
        Do ##class(%File).Rename(held, ready)
    }
    Do $$$AssertTrue(moved && ##class(%File).Exists(ready), "the ready marker was held away and is back")
    Do $$$AssertEquals(status _ "|" _ $Select($IsObject(answer): answer.data.outcome, 1: ""), "200|failed", "the press is answered failed from its record")
    If $IsObject(answer) && $IsObject(answer.%Get("data")) {
        Set data = answer.data
        Do $$$AssertEquals($ClassMethod(..#Shapes, "Keys", data), "outcome,sentence,effect,moved,remaining,logEntry,stateVersion", "with the keys of the contract's PressAnswer")
        Do $$$AssertEquals(data.sentence _ "|" _ data.effect.%Size() _ "|" _ data.moved.%Size() _ "|" _ data.%GetTypeOf("logEntry"), "|0|0|null", "an empty sentence, no figures and no log entry")
        Do $$$AssertEquals(data.%GetTypeOf("remaining") _ "|" _ data.%GetTypeOf("stateVersion"), "string|string", "and the remaining sentence and the version are text")
    }
    Do $$$AssertTrue((seconds '= "") && (seconds < 10), "at once, not after the 50-second deadline: " _ $Select(seconds = "": "no time measured", 1: $FNumber(seconds, "", 3) _ " s"))
    Do $$$AssertEquals(..PressCount(), count + 1, "one press record was written")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(..LastPress())
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code _ "|" _ press.LogEntry, "failed||", "and it ended failed, with no code and no log entry")
    Do $$$AssertNotEquals(press.EndedAt, "", "at an instant")
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.CompleteCall"), 1, "the call command was sent")
    Do $$$AssertEquals(..Sent(base, "OcuDocket.Flow.Refusal") + ..Sent(base, "OcuDocket.Flow.Approve"), 0, "and no product call was made: no refusal and no Approve")
    Set analysis = "OcuDocket.Product.Analysis"
    Set named = $ClassMethod(analysis, "NamedPress", issue, uid, .none)
    Do $$$AssertEquals(named, 0, "the first record is named by no pending call")
    Set second = ##class(OcuDocket.Test.Product.AnalysisTest).Planted("OcuDocket.Flow.Approve", uid)
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.AnalysisTest).Called(second, issue), "a second pending record and its call are planted")
    Set named = $ClassMethod(analysis, "NamedPress", issue, uid, .id)
    Do $$$AssertEquals(named _ "|" _ id, "1|" _ second, "a later press finds one pending record, the second")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?", issue)
}

/// (QA, Story 10.5) The remaining sentence of an Approve's answer (Lists.Remaining) in each of its three forms: none, one and many,
/// counting only the listed open decisions of the kinds (a failed, an unlisted, a settled decision and a job are not counted).
Method TestTheRemainingSentenceNamesNoneOneOrTheCountOfTheListedOpenDecisionsOnly()
{
    If '..Guard() Quit
    Set context = $ClassMethod(..#Shapes, "Context")
    Do ..Put("remainfailed", "failed", "2026-12-25", "50.00")
    Do ..Put("remainunlisted", "open", "2026-12-11", "100.00", 0)
    Do ..Put("remainsettled", "settled")
    Do ..PutJob("remain")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Lists).Remaining(context), "No decision is left.", "only a failed, an unlisted, a settled decision and a job: none is left")
    Do ..Put("remainone", "open", "2026-12-13")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Lists).Remaining(context), "1 decision left.", "one open listed decision: the singular")
    Do ..Put("remaintwo", "open", "2026-12-14")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Lists).Remaining(context), "2 decisions left.", "two: the plural with the count")
    Do ..Put("remainthree", "open", "2026-12-15")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Lists).Remaining(context), "3 decisions left.", "three: the count follows the open decisions")
}

/// The number of press records.
ClassMethod PressCount() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit +result.n
}

/// The id of the newest press record.
ClassMethod LastPress() As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(%ID) AS id FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit result.id
}

}
