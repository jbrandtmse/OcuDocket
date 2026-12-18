/// Pins the reads of OcuDocket.Product.Issues on an installed instance of a stack: an issue table or an
/// analysis table that cannot be read raises its error (StatusOf, Held, Spent, Settled, AnalysisReady, AnalysisStarted, WaitsOnWorkflow), whether
/// the statement cannot run or its row cannot be fetched, and Settled never answers 1 for it, while a uid that no row holds is
/// answered empty with no error. The unreadable tables are those of probe subclasses, made at run time and removed again, whose
/// table parameters name tables that do not exist, or a query over the real table whose rows fail when they are fetched (a
/// division by zero). IssueOf answers whether the issue has an analysis (none is 0, one is 1), and its error when the analyses
/// cannot be fetched. It also pins the call that takes a decision: Body cuts a comment to 512 characters, Taken says which statuses
/// read as a choice taken, and Complete builds its body with Body (a probe subclass records the ask) and answers OK for an error answer only when the re-read status reads taken (a re-read that raises keeps the call's error). The only product
/// calls are those of Complete: on issues made by SQL, which have no analysis, so the product refuses each at once (coded internal),
/// and on a uid no row holds (coded not-found). The issues the tests make are made by SQL under a trigger no KPI has and are removed
/// after each test. ClosedByProduct says whether the product closed an issue itself (status closed and resolution type
/// noLongerValid, not manual or bpl, not an open issue with that type), and Analyses counts an issue's analyses (0 for an
/// unknown uid); both raise the error of a table they cannot read. Reraise reads the analysis it started back (probes of Analyze).
/// STACK ONLY, NEVER A DEVELOPMENT SLOT.
Class OcuDocket.Test.Product.IssuesTest Extends %UnitTest.TestCase
{

/// The probe subclass whose tables do not exist.
Parameter Probe = "OcuDocket.Test.Product.ZzIssuesProbe";

/// The probe subclasses whose rows fail when they are fetched: of the issue table, and of the analysis table.
Parameter FetchProbe = "OcuDocket.Test.Product.ZzIssuesFetchProbe";

Parameter FetchAnalysisProbe = "OcuDocket.Test.Product.ZzIssuesFetchAnalysisProbe";

/// The probe subclass that records what Complete asks Body for, then answers as Body does.
Parameter BodyProbe = "OcuDocket.Test.Product.ZzIssuesBodyProbe";

/// The probe subclasses of the writes: one whose status reads back wrong after the data API wrote it, and one whose close answers
/// OK and changes nothing.
Parameter ReadBackProbe = "OcuDocket.Test.Product.ZzIssuesReadBackProbe";

Parameter CloseProbe = "OcuDocket.Test.Product.ZzIssuesCloseProbe";

/// The probe subclasses of the start Reraise reads back: one whose start answers OK and starts nothing, and one whose start is
/// refused while an analysis appears anyway (the product's own minute task started it).
Parameter AnalyzeNothingProbe = "OcuDocket.Test.Product.ZzIssuesAnalyzeNothingProbe";

Parameter AnalyzeItselfProbe = "OcuDocket.Test.Product.ZzIssuesAnalyzeItselfProbe";

/// The trigger of the issue the tests make: no KPI has this name.
Parameter Trigger = "OcuZzIssuesTrigger";

XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    Parameter IssueTable = "SC_Data.ZzNoSuchIssueTable";
    Parameter AnalysisTable = "SC_Core_Data_Internal.ZzNoSuchAnalysisTable";
    }
}

XData FetchProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    Parameter IssueTable = "(SELECT uid, status FROM SC_Data.Issue WHERE 1 / (%ID - %ID) = 1)";
    }
}

XData ReadBackProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    ClassMethod StatusOf(issueUid As %String) As %String
    {
        Quit "zz-wrong"
    }
    }
}

XData CloseProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    ClassMethod CloseOne(issueUid As %String) As %Status
    {
        Quit 1
    }
    }
}

XData AnalyzeNothingProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    ClassMethod Analyze(issueUid As %String) As %Status
    {
        Quit 1
    }
    }
}

XData AnalyzeItselfProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    ClassMethod Analyze(issueUid As %String) As %Status
    {
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).AddAnalysis(issueUid, ..Analyses(issueUid) + 1, "created")
        Quit $System.Status.Error(5001, "zz refused: the analysis is started already")
    }
    }
}

XData BodyProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    ClassMethod Body(optionNumber As %String, comment As %String = "") As %DynamicObject
    {
        Set ^||ZzIssuesBodyAsked = optionNumber _ "|" _ $Length(comment)
        Quit ##super(optionNumber, comment)
    }
    }
}

XData FetchAnalysisProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    Parameter AnalysisTable = "(SELECT issueId, status, recordCreatedTime, runSequence FROM SC_Core_Data_Internal.IssueAnalysis WHERE 1 / (%ID - %ID) = 1)";
    }
}

Method OnBeforeAllTests() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    For probe = $ListBuild(..#Probe, "ProbeSource"), $ListBuild(..#FetchProbe, "FetchProbeSource"), $ListBuild(..#FetchAnalysisProbe, "FetchAnalysisProbeSource"), $ListBuild(..#BodyProbe, "BodyProbeSource"), $ListBuild(..#ReadBackProbe, "ReadBackProbeSource"), $ListBuild(..#CloseProbe, "CloseProbeSource"), $ListBuild(..#AnalyzeNothingProbe, "AnalyzeNothingProbeSource"), $ListBuild(..#AnalyzeItselfProbe, "AnalyzeItselfProbeSource") {
        Set text = $ClassMethod(fixture, "Source", $ClassName(), $List(probe, 2), $List(probe, 1), "", "0")
        Do $$$AssertStatusOK($ClassMethod(fixture, "Create", $List(probe, 1), text), "the probe class " _ $List(probe, 1) _ " compiles")
    }
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    For probe = ..#Probe, ..#FetchProbe, ..#FetchAnalysisProbe, ..#BodyProbe, ..#ReadBackProbe, ..#CloseProbe, ..#AnalyzeNothingProbe, ..#AnalyzeItselfProbe {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(probe)
    }
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RemoveIssues(..#Trigger)
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RemoveIssues(..#Trigger)
    Quit $$$OK
}

/// What a read of the class for the uid answers, and the error text it raised, as an object {answered, answer, text}.
ClassMethod Attempt(class As %String, method As %String, uid As %String = "zz-issues-none") As %DynamicObject
{
    Set outcome = {"answered":0, "answer":"", "text":""}
    Try {
        Set outcome.answer = $ClassMethod(class, method, uid)
        Set outcome.answered = 1
    } Catch exception {
        Set outcome.text = $System.Status.GetErrorText(exception.AsStatus())
    }
    Quit outcome
}

Method TestAnUnreadableIssueTableRaisesItsErrorFromEveryReadOfIt()
{
    For method = "StatusOf", "Held", "Spent", "WaitsOnWorkflow" {
        Set outcome = ..Attempt(..#Probe, method)
        Do $$$AssertEquals(outcome.answered, 0, method _ " raises and answers nothing: " _ outcome.answer)
        Do $$$AssertTrue((outcome.text [ "SC_Data.ZzNoSuchIssueTable") && (outcome.text [ "SQLCODE"), method _ " names the table and the SQLCODE: " _ outcome.text)
    }
}

Method TestAnUnreadableAnalysisTableRaisesItsErrorFromEveryReadOfIt()
{
    For method = "Settled", "AnalysisReady", "AnalysisStarted" {
        Set outcome = ..Attempt(..#Probe, method)
        Do $$$AssertEquals(outcome.answered, 0, method _ " raises and answers nothing: " _ outcome.answer)
        Do $$$AssertTrue((outcome.text [ "SC_Core_Data_Internal.ZzNoSuchAnalysisTable") && (outcome.text [ "SQLCODE"), method _ " names the table and the SQLCODE: " _ outcome.text)
    }
    Do $$$AssertNotEquals(..Attempt(..#Probe, "Settled").answer, 1, "Settled never answers 1 for a table it cannot read")
}

/// The statement runs, and its row fails when it is fetched: each read raises the error, and none answers "none".
Method TestAReadWhoseRowCannotBeFetchedRaisesItsError()
{
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-fetch"
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", "open"), "an issue is made, so the issue table has a row to fetch")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, 1, "running custom bp"), "and the analysis table too")
    For read = $ListBuild(..#FetchProbe, "StatusOf"), $ListBuild(..#FetchProbe, "Held"), $ListBuild(..#FetchProbe, "Spent"), $ListBuild(..#FetchProbe, "WaitsOnWorkflow"), $ListBuild(..#FetchAnalysisProbe, "Settled"), $ListBuild(..#FetchAnalysisProbe, "AnalysisReady"), $ListBuild(..#FetchAnalysisProbe, "AnalysisStarted") {
        Set outcome = ..Attempt($List(read, 1), $List(read, 2), uid)
        Do $$$AssertEquals(outcome.answered, 0, $List(read, 2) _ " raises when a row cannot be fetched, and answers nothing: " _ outcome.answer)
        Do $$$AssertTrue(outcome.text [ "SQLCODE -", $List(read, 2) _ " names the SQLCODE: " _ outcome.text)
    }
}

Method TestAUidNoRowHoldsIsAnsweredEmptyWithNoError()
{
    Set class = "OcuDocket.Product.Issues"
    Do $$$AssertEquals(..Attempt(class, "StatusOf").text, "", "StatusOf raises nothing")
    Do $$$AssertEquals($ClassMethod(class, "StatusOf", "zz-issues-none"), "", "and answers empty")
    Do $$$AssertEquals($ClassMethod(class, "Held", "zz-issues-none"), 0, "Held answers 0")
    Do $$$AssertEquals($ClassMethod(class, "Spent", "zz-issues-none"), 0, "Spent answers 0")
    Do $$$AssertEquals($ClassMethod(class, "WaitsOnWorkflow", "zz-issues-none"), 0, "WaitsOnWorkflow answers 0")
    Do $$$AssertEquals($ClassMethod(class, "Settled", "zz-issues-none"), 1, "Settled answers 1 for an issue with no analysis, as it did")
    Do $$$AssertEquals($ClassMethod(class, "AnalysisReady", "zz-issues-none"), 0, "AnalysisReady answers 0")
    Do $$$AssertEquals($ClassMethod(class, "AnalysisStarted", "zz-issues-none"), "", "AnalysisStarted answers empty")
    Do $$$AssertEquals($ClassMethod(class, "Held", ""), 0, "Held answers 0 for an empty uid")
}

Method TestHeldIsOneForAnIssueTheProductHoldsAndZeroOnceItIsGone()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-held"
    Do $$$AssertEquals($ClassMethod(class, "Held", uid), 0, "no such issue: 0")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", "open"), "the issue is made")
    Do $$$AssertEquals($ClassMethod(class, "Held", uid), 1, "made: 1")
    Do $$$AssertEquals($ClassMethod(class, "StatusOf", uid), "open", "and its status reads")
    Do $ClassMethod(fixture, "RemoveIssues", ..#Trigger)
    Do $$$AssertEquals($ClassMethod(class, "Held", uid), 0, "removed: 0")
}

Method TestBodyCutsTheCommentToTheFirst512Characters()
{
    Set class = "OcuDocket.Product.Issues"
    Set long = $Translate($Justify("", 600), " ", "x") _ "tail"
    Set body = $ClassMethod(class, "Body", 1, long)
    Do $$$AssertEquals(body.comment, $Extract(long, 1, 512), "a comment of 604 characters is cut to its first 512")
    Do $$$AssertEquals($Length(body.comment), 512, "and is 512 characters long")
    Do $$$AssertEquals(body.selectedOption, "1", "the selected option is the number as text")
    Set whole = $Translate($Justify("", 512), " ", "y")
    Do $$$AssertEquals($ClassMethod(class, "Body", 1, whole).comment, whole, "a comment of 512 characters is kept whole")
    Set empty = $ClassMethod(class, "Body", 2, "")
    Do $$$AssertEquals(empty.comment, "", "an empty comment stays empty")
    Do $$$AssertEquals(empty.selectedOption, "2", "with its own option")
}

Method TestOnlyTheStatusesOfATakenChoiceReadAsTaken()
{
    Set class = "OcuDocket.Product.Issues"
    For status = "workflow action triggered", "workflow action error" {
        Do $$$AssertEquals($ClassMethod(class, "Taken", status), 1, status _ " reads as taken")
    }
    For status = "", "open", "workflow", "closed", "workflow action success" {
        Do $$$AssertEquals($ClassMethod(class, "Taken", status), 0, "'" _ status _ "' does not read as taken")
    }
}

/// The product refuses the call (the issue is in no workflow) and answers an error; the status is read again.
Method TestCompleteAnswersOKForAnErrorAnswerWhenTheChoiceReadsTaken()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set long = $Translate($Justify("", 600), " ", "x")
    For status = "workflow action triggered", "workflow action error" {
        Set uid = "zz-issues-taken"
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", status), "an issue in the status '" _ status _ "' is made")
        Do $$$AssertStatusOK($ClassMethod(class, "Complete", uid, 1, long), "Complete answers OK for it, with a comment of 600 characters")
        Do $$$AssertStatusOK($ClassMethod(class, "Complete", uid, 1), "and a second call answers OK too")
        Do $ClassMethod(fixture, "RemoveIssues", ..#Trigger)
    }
}

Method TestCompleteKeepsTheErrorWhenTheChoiceDoesNotReadTaken()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    For status = "closed", "workflow", "open" {
        Set uid = "zz-issues-not-taken"
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", status), "an issue in the status '" _ status _ "' is made")
        Set sc = $ClassMethod(class, "Complete", uid, 1, "a comment")
        Do $$$AssertStatusNotOK(sc, "Complete answers the call's error for it")
        Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "the error of '" _ status _ "' is coded internal")
        Do $ClassMethod(fixture, "RemoveIssues", ..#Trigger)
    }
    Set sc = $ClassMethod(class, "Complete", "zz-issues-none", 1, "a comment")
    Do $$$AssertStatusNotOK(sc, "Complete answers the call's error for a uid no row holds")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "and that error is coded not-found")
}

/// The issue's status reads taken, but the read of it raises: the call's own error stays.
Method TestCompleteKeepsTheErrorWhenTheReReadRaises()
{
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-reread"
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", "workflow action triggered"), "an issue whose status reads taken is made")
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Product.Issues", "Complete", uid, 1, "a comment"), "Complete answers OK for it when the status can be read")
    Do $$$AssertStatusNotOK($ClassMethod(..#FetchProbe, "Complete", uid, 1, "a comment"), "and answers the call's error when the read of the status raises")
}

/// Complete sends the body that Body builds: it asks Body for the option and the whole comment (the probe records the ask), and
/// the product's own refusal of the issue (it is in no workflow) leaves the call's error.
Method TestCompleteBuildsItsBodyWithBody()
{
    Kill ^||ZzIssuesBodyAsked
    Set long = $Translate($Justify("", 600), " ", "x")
    Do $$$AssertStatusNotOK($ClassMethod(..#BodyProbe, "Complete", "zz-issues-none", 3, long), "the call for a uid no row holds answers its error")
    Do $$$AssertEquals($Get(^||ZzIssuesBodyAsked), "3|600", "Complete asked Body for option 3 and the comment of 600 characters")
}

/// IssueOf says whether the issue has an analysis by counting the analyses of its ID: none is 0, one is 1, and an analysis table
/// whose rows cannot be fetched is the error that names the issue.
Method TestIssueOfAnswersWhetherTheIssueHasAnAnalysisAndItsErrorWhenTheyCannotBeRead()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-count", record = "zz-issues-record"
    Set object = $Parameter(fixture, "Object")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, record, "open"), "an issue is made")
    Do $$$AssertStatusOK($ClassMethod(class, "IssueOf", ..#Trigger, object, record, .found, .analyzed), "IssueOf finds it")
    Do $$$AssertEquals(found, uid, "its uid")
    Do $$$AssertEquals(analyzed, 0, "it has no analysis: analyzed is 0")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, 1, "completed"), "an analysis is made")
    Do $$$AssertStatusOK($ClassMethod(class, "IssueOf", ..#Trigger, object, record, .found, .analyzed), "IssueOf finds the issue again")
    Do $$$AssertEquals(analyzed, 1, "it has one analysis: analyzed is 1")
    Set sc = $ClassMethod(..#FetchAnalysisProbe, "IssueOf", ..#Trigger, object, record, .found, .analyzed)
    Do $$$AssertStatusNotOK(sc, "an analysis table whose rows cannot be fetched is an error")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ ("The analyses of the issue " _ uid _ " cannot be read."), "that names the issue: " _ $System.Status.GetErrorText(sc))
}

/// An issue the product closed itself reads closed with the resolution noLongerValid; the resolution manual (closeissue), bpl (a
/// decision's report), an open issue with the resolution left on it, an unknown uid and an empty uid do not.
Method TestClosedByProductIsTrueOnlyForAClosedIssueWithTheResolutionNoLongerValid()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-product"
    For case = $ListBuild("closed", "noLongerValid", 1), $ListBuild("closed", "manual", 0), $ListBuild("closed", "bpl", 0), $ListBuild("open", "noLongerValid", 0), $ListBuild("workflow", "noLongerValid", 0) {
        Do $ClassMethod(fixture, "RemoveIssues", ..#Trigger)
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", $List(case, 1)), "an issue in the status '" _ $List(case, 1) _ "' is made")
        Do $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", uid, $List(case, 2)), "its resolution is " _ $List(case, 2))
        Do $$$AssertEquals($ClassMethod(class, "ClosedByProduct", uid), $List(case, 3), $List(case, 1) _ " with " _ $List(case, 2) _ ": " _ $List(case, 3))
    }
    Do $$$AssertEquals($ClassMethod(class, "ClosedByProduct", "zz-issues-none"), 0, "an unknown uid: 0")
    Do $$$AssertEquals($ClassMethod(class, "ClosedByProduct", ""), 0, "an empty uid: 0")
}

/// The number of an issue's analyses, from the issue's ID: none is 0, and each analysis counts, of any status.
Method TestAnalysesCountsTheAnalysesOfTheIssue()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-analyses"
    Do $$$AssertEquals($ClassMethod(class, "Analyses", uid), 0, "an unknown uid: 0")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", "open"), "an issue is made")
    Do $$$AssertEquals($ClassMethod(class, "Analyses", uid), 0, "no analysis: 0")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, 1, "terminated"), "a first analysis is made")
    Do $$$AssertEquals($ClassMethod(class, "Analyses", uid), 1, "one analysis: 1")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, 2, "workflow"), "a second analysis is made")
    Do $$$AssertEquals($ClassMethod(class, "Analyses", uid), 2, "two analyses: 2")
}

/// EndLeft ends nothing for an issue whose latest analysis does not wait (none, or one that completed): the answer is OK, with 0
/// ended, and the issue is left as it was.
Method TestEndLeftOnAnIssueWithNothingWaitingAnswersOKWithZero()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-nothing"
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", "closed"), "an issue with no analysis is made")
    Set ended = -1
    Do $$$AssertStatusOK($ClassMethod(class, "EndLeft", uid, .ended), "EndLeft answers OK for it")
    Do $$$AssertEquals(ended, 0, "with 0 ended")
    Do $$$AssertEquals($ClassMethod(class, "StatusOf", uid), "closed", "and the issue is as it was")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, 1, "completed"), "an analysis that completed is made")
    Set ended = -1
    Do $$$AssertStatusOK($ClassMethod(class, "EndLeft", uid, .ended), "EndLeft answers OK for it")
    Do $$$AssertEquals(ended, 0, "with 0 ended")
    Do $$$AssertEquals($ClassMethod(class, "StatusOf", uid), "closed", "and the issue is as it was")
}

/// SetStatus, Reraise and EndLeft answer an error and change no more when a call is refused or reads back wrong. An issue the
/// product does not hold is answered with the data API's coded error (not-found). An issue made by SQL, closed as no longer
/// valid with an analysis that waits and no task behind it: the data API writes its status, closeissue is refused (internal) and
/// EndLeft ends nothing. A status that reads back other than written is an error that names the issue and both statuses (probe
/// ReadBackProbe), and so is a close that leaves the latest analysis waiting (probe CloseProbe). Reraise starts no analysis when
/// its status write fails.
Method TestAWriteTheProductRefusesOrThatReadsBackWrongAnswersAnErrorAndRaisesNoAnalysis()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-write", none = "zz-issues-none"
    Set sc = $ClassMethod(class, "SetStatus", none, "workflow")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "SetStatus of an issue the product does not hold is coded not-found")
    Set sc = $ClassMethod(class, "Reraise", none)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "Reraise of it is coded not-found")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", "closed"), "an issue is made")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", uid, "noLongerValid"), "closed by the product")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, 1, "workflow"), "with one analysis that waits")
    Set ended = -1
    Set sc = $ClassMethod(class, "EndLeft", uid, .ended)
    Do $$$AssertStatusNotOK(sc, "EndLeft answers an error when closeissue is refused")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "coded internal")
    Do $$$AssertEquals(ended, 0, "and it ended nothing")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetAnalysisStatus", uid, "workflow"), "the analysis waits again")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetIssueStatus", uid, "closed"), "and the issue reads closed again")
    For method = "SetStatus", "Reraise", "EndLeft" {
        If method = "SetStatus" Set sc = $ClassMethod(..#ReadBackProbe, "SetStatus", uid, "open")
        If method = "Reraise" Set sc = $ClassMethod(..#ReadBackProbe, "Reraise", uid)
        If method = "EndLeft" Set sc = $ClassMethod(..#ReadBackProbe, "EndLeft", uid, .ended)
        Set text = $System.Status.GetErrorText(sc)
        Do $$$AssertStatusNotOK(sc, method _ " answers an error when the status reads back wrong")
        Do $$$AssertTrue((text [ uid) && (text [ "zz-wrong"), method _ " names the issue and the status read: " _ text)
    }
    Do $$$AssertEquals($ClassMethod(class, "Analyses", uid), 1, "no analysis was started by the failed Reraise")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetAnalysisStatus", uid, "workflow"), "the analysis waits")
    Set sc = $ClassMethod(..#CloseProbe, "EndLeft", uid, .ended)
    Do $$$AssertStatusNotOK(sc, "EndLeft answers an error when the close leaves the analysis waiting")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ ("The latest analysis of the issue " _ uid _ " still waits after its close."), "that names the issue: " _ $System.Status.GetErrorText(sc))
}

/// Reraise reads its start back (DW-672): a start answered OK that leaves the issue with no new analysis is, after RaisedWithin
/// seconds, an error that names the issue (probe AnalyzeNothingProbe), and a start the product refused while the issue holds one
/// analysis more anyway, which its own minute task started (probe AnalyzeItselfProbe), is no error. The issue is made by SQL,
/// closed as no longer valid with one terminated analysis; the data API writes its status.
Method TestReraiseReadsTheAnalysisItStartedBack()
{
    Set class = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-issues-reraise"
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-issues-record", "closed"), "an issue is made")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", uid, "noLongerValid"), "closed by the product")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, 1, "terminated"), "with one analysis that ended")
    Set sc = $ClassMethod(..#AnalyzeNothingProbe, "Reraise", uid)
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertStatusNotOK(sc, "a start answered OK with no new analysis is an error")
    Do $$$AssertTrue((text [ uid) && (text [ "holds no new analysis"), "that names the issue: " _ text)
    Do $$$AssertEquals($ClassMethod(class, "Analyses", uid), 1, "and the issue still has one analysis")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetIssueStatus", uid, "closed"), "the issue reads closed again")
    Set sc = $ClassMethod(..#AnalyzeItselfProbe, "Reraise", uid)
    Do $$$AssertStatusOK(sc, "a refused start while the issue holds a new analysis anyway is no error: " _ $System.Status.GetErrorText(sc))
    Do $$$AssertEquals($ClassMethod(class, "Analyses", uid), 2, "the issue has its second analysis")
    Do $$$AssertEquals($ClassMethod(class, "StatusOf", uid), "open", "and reads open")
}

/// ClosedByProduct and Analyses raise the error of a table they cannot read, and name it.
Method TestClosedByProductAndAnalysesRaiseTheErrorOfATableTheyCannotRead()
{
    For method = "ClosedByProduct", "Analyses" {
        Set outcome = ..Attempt(..#Probe, method)
        Do $$$AssertEquals(outcome.answered, 0, method _ " raises and answers nothing: " _ outcome.answer)
        Do $$$AssertTrue((outcome.text [ "SC_Data.ZzNoSuchIssueTable") && (outcome.text [ "SQLCODE"), method _ " names the table and the SQLCODE: " _ outcome.text)
    }
}

}
