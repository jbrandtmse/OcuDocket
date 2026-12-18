/// Pins the parts of the analysis process (OcuDocket.Product.Analysis) that need no product issue: the check of the status the
/// product's report call returns, the choices that get no report, and the production's workflow item. The whole chain, with a real
/// decision, is the tier 3 classes OcuDocket.Test.Tier3.Flow.DecisionFlowTest and DecisionStopTest. It runs only where an install
/// has ended: it writes event log entries and starts nothing.
///
/// Checked (U-103 condition 2): an error status is returned as it is and written to the event log once, as an error that names the
/// issue and carries the error text without the ERROR # prefix of the status; an OK status is returned and writes nothing. An
/// option number the decision does not have sends no Approve and ends in an error. An issue that never reads workflow action
/// triggered gets no report: the process writes one error that names the issue and returns an error (the probe class
/// OcuDocket.Test.Product.AnalysisProbe waits one second, not thirty). An Approve that cannot be sent (the probe refuses every
/// send with an Ens error, whose ERROR prefix the warning leaves out), options the process cannot read and an answer that is no
/// outcome each end in a warning and an error. The probe counts the sends the process asks for and keeps the result each report
/// was asked to give: every choice that applies nothing is reported as a failure, and only an applied outcome as a success. The
/// production holds the item OcuDocket Workflow of the class the product's workflow runs on, enabled and running.
///
/// The wait of the report (DW-682): it goes on only while the issue reads workflow. Any other status ends it at the first read with
/// one error that names the status ("it reads closed", "it reads no status") and no report, because the product's minute task and
/// the reconcile can close the issue straight from the workflow, and then it never reads triggered; the probe's Statuses and
/// Reads make that read and count it, and an issue that reads workflow throughout waits its whole wait (ten reads for the probe's
/// one second). A close during the wait ends it at the read that finds it, and three reports of closed issues in a row read the
/// status once each, where one that waited out its wait reads ten times (the probe runs them one after another; it has no queue).
///
/// The poll of the report (DW-412, F-12): a read of the issue's status that throws (the probe's FailStatus) ends in one error of the
/// event log that names the issue, is returned, and makes no report call. The press an Approve carries (DW-412): NamedPress counts
/// the press records that the calls of the issue name and that the press store accepts as pending for the Approve command and the
/// decision (an ended record, a record of another command, of another uid or of another issue's call is none; two calls that name
/// one record are one; two records are two, and then no id is given). Decided puts the one record's id on the Approve (the probe
/// keeps the request in Request), whatever other pending records of the decision exist; with none named it sends none and writes
/// nothing, and with two it sends none and writes one warning. The records are planted with the press store's writer and CompleteCall rows, and removed before and after each test.
///
/// KindOf reads the record of a head object by name: its test reads a candidate record that CandidateKpiFixture writes, with the
/// fixtures loaded and attached as ShapeTest does (the reconciler paused and resumed as it was, the steps switched on, the test
/// kinds' KPI definitions applied), then purges the record and takes the fixtures away. STACK ONLY, NEVER A DEVELOPMENT SLOT.
Class OcuDocket.Test.Product.AnalysisTest Extends %UnitTest.TestCase
{

/// The issue the tests name.
Parameter Issue = "zz-analysis-issue";

/// The decision the probe holds.
Parameter Candidate = "zz-analysis-candidate";

/// Whether an install has ended on this instance.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = (##class(OcuDocket.Core.Config).InstallEnded() '= "")
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Removes the planted press records and calls.
ClassMethod Clean()
{
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?", ..#Issue)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?", ..#Issue _ "-other")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who = ?", "Zz Analysis")
}

/// Plants the press record of the command for the uid, written as the areas write it, and returns its id. An ended one holds the
/// outcome refused.
ClassMethod Planted(command As %String = "OcuDocket.Flow.Approve", uid As %String = {..#Candidate}, ended As %Boolean = 0) As %String
{
    Set rests = {"uid": (uid), "optionId": "cancel", "amountShown": "1.00"}
    Set sc = ##class(OcuDocket.Store.Press).Begin("Zz Analysis", "screen", command, rests.%ToJSON(), "[]", .id)
    If $$$ISOK(sc) && ended Set sc = ##class(OcuDocket.Store.Press).End(id, "refused", "not-open", .pressedAt)
    Quit $Select($$$ISOK(sc): id, 1: "")
}

/// Plants a call of the issue that names the press record.
ClassMethod Called(target As %String, issueUid As %String = {..#Issue}) As %Status
{
    Set call = ##class(OcuDocket.Flow.CompleteCall).%New()
    Set call.Target = target, call.IssueUid = issueUid
    Quit call.%Save()
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance")
}

/// The highest event log id: the mark of the entries written after it (RecomputeTest's).
ClassMethod LogMark() As %Integer
{
    Quit ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
}

/// The entries of the event log written after the mark that contain the text (no wildcard), as an array of {type, text}.
ClassMethod Entries(mark As %Integer, text As %String) As %DynamicArray
{
    Set found = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT Type, Text FROM Ens_Util.Log WHERE ID > ? AND Text [ ? ORDER BY ID", mark, text)
    While result.%Next() {
        Do found.%Push({"type":(result.%Get("Type")), "text":(result.%Get("Text"))})
    }
    Quit found
}

Method TestACheckedErrorIsReturnedAndWrittenToTheEventLogOnce()
{
    If '..Guard() Quit
    Set issue = ..#Issue
    Set mark = ..LogMark()
    Set error = $$$ERROR($$$GeneralError, "the report was refused")
    Set returned = ##class(OcuDocket.Product.Analysis).Checked(error, issue)
    Do $$$AssertStatusNotOK(returned, "the error is returned")
    Do $$$AssertEquals($System.Status.GetErrorText(returned), $System.Status.GetErrorText(error), "and it is the status it was given")
    Set entries = ..Entries(mark, issue)
    Do $$$AssertEquals(entries.%Size(), 1, "one entry names the issue in the event log")
    Set entry = entries.%Get(0)
    Do $$$AssertEquals(entry.type, 2, "it is an error")
    Do $$$AssertTrue(entry.text [ "was not recorded: the report was refused", "it carries the text of the status: " _ entry.text)
    Do $$$AssertNotTrue(entry.text [ "ERROR #", "without the ERROR # prefix of the status: " _ entry.text)
}

Method TestACheckedOkStatusIsReturnedAndWritesNothing()
{
    If '..Guard() Quit
    Set issue = ..#Issue
    Set mark = ..LogMark()
    Set returned = ##class(OcuDocket.Product.Analysis).Checked($$$OK, issue)
    Do $$$AssertStatusOK(returned, "the OK status is returned")
    Do $$$AssertEquals(..Entries(mark, issue).%Size(), 0, "and nothing is written to the event log")
}

/// A probe of the analysis process that holds the issue, the decision and one option (number 1, id cancel), as it does after the
/// wait for a choice begins. The product's issue of the name does not exist.
ClassMethod Probe() As OcuDocket.Test.Product.AnalysisProbe
{
    Set process = ##class(OcuDocket.Test.Product.AnalysisProbe).%New($Parameter("OcuDocket.Ops.AnalysisItem", "ItemName"))
    Set process.IssueUid = ..#Issue, process.CandidateUid = ..#Candidate, process.Options = {"1":"cancel"}.%ToJSON()
    Quit process
}

Method TestAnOptionNumberTheDecisionDoesNotHaveSendsNoApproveAndEndsInAnError()
{
    If '..Guard() Quit
    Set issue = ..#Issue, candidate = ..#Candidate
    Set mark = ..LogMark()
    Set process = ..Probe()
    Set returned = process.Decided("99")
    Do $$$AssertStatusNotOK(returned, "an option number the decision does not have ends in an error")
    Set warnings = ..Entries(mark, "The option number 99 is not one of the options of the decision " _ candidate)
    Do $$$AssertEquals(warnings.%Size(), 1, "one entry says so")
    Do $$$AssertEquals(warnings.%Get(0).type, 3, "it is a warning")
    Do $$$AssertEquals(process.Sends, 0, "no Approve was sent")
    Do $$$AssertEquals(process.Reported, "0", "the report was asked for a failure")
    Do $$$AssertEquals(..Entries(mark, "its result is reported as").%Size(), 0, "and the product was not told a result")
}

Method TestAnIssueThatNeverReadsTriggeredGetsNoReportAndAnErrorIsReturned()
{
    If '..Guard() Quit
    Set issue = ..#Issue
    Set mark = ..LogMark()
    Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
    Set outcome.Outcome = "applied"
    Set process = ..Probe()
    Set process.Statuses = "workflow"
    Set returned = process.Approved(outcome)
    Do $$$AssertEquals(process.Reported, "1", "an applied outcome asks the report for a success")
    Do $$$AssertEquals(process.Reads, 10, "the status was read once in each poll of a tenth of a second, for the whole wait")
    Do $$$AssertStatusNotOK(returned, "no report is made: an error is returned")
    Do $$$AssertTrue($System.Status.GetErrorText(returned) [ ("The issue " _ issue _ " did not read workflow action triggered within 1 seconds"), "it says the issue did not read triggered: " _ $System.Status.GetErrorText(returned))
    Set entries = ..Entries(mark, issue)
    Do $$$AssertEquals(entries.%Size(), 1, "one entry names the issue in the event log")
    Do $$$AssertEquals(entries.%Get(0).type, 2, "it is an error")
    Do $$$AssertTrue(entries.%Get(0).text [ "did not read workflow action triggered", "it is the refusal to report: " _ entries.%Get(0).text)
    Do $$$AssertEquals(..Entries(mark, "was not recorded").%Size(), 0, "the product's report call was not made")
}

/// DW-682: an issue that reads closed (the product's minute task or the reconcile closed it) will never read workflow action
/// triggered, so the wait ends at the first read, with an error that names the status and no report.
Method TestAnIssueThatReadsClosedEndsTheWaitAtOnceWithNoReport()
{
    If '..Guard() Quit
    Set issue = ..#Issue
    Set mark = ..LogMark()
    Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
    Set outcome.Outcome = "applied"
    Set process = ..Probe()
    Set process.Statuses = "closed"
    Set returned = process.Approved(outcome)
    Do $$$AssertEquals(process.Reported, "1", "an applied outcome asks the report for a success")
    Do $$$AssertEquals(process.Reads, 1, "the status was read once: the wait ended at the first read")
    Do $$$AssertStatusNotOK(returned, "no report is made: an error is returned")
    Set text = $System.Status.GetErrorText(returned)
    Do $$$AssertTrue(text [ ("The issue " _ issue _ " did not read workflow action triggered: it reads closed, so the result of its workflow action was not reported."), "it names the status the issue reads: " _ text)
    Do $$$AssertNotTrue(text [ "within", "and it does not say the wait ran out: " _ text)
    Set entries = ..Entries(mark, issue)
    Do $$$AssertEquals(entries.%Size(), 1, "one entry names the issue in the event log")
    Do $$$AssertEquals(entries.%Get(0).type, 2, "it is an error")
    Do $$$AssertEquals(..Entries(mark, "of the issue " _ issue _ " was not recorded").%Size(), 0, "the product's report call was not made")
    Do $$$AssertEquals(..Entries(mark, "The issue " _ issue _ " read workflow action triggered after").%Size(), 0, "and the product was not told a result")
}

/// DW-682: an issue the product does not hold reads no status, and the wait ends at the first read as well.
Method TestAnIssueTheProductDoesNotHoldEndsTheWaitAtOnce()
{
    If '..Guard() Quit
    Set issue = ..#Issue
    Set mark = ..LogMark()
    Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
    Set outcome.Outcome = "applied"
    Set process = ..Probe()
    Set returned = process.Approved(outcome)
    Do $$$AssertEquals(process.Reads, 1, "the real read was made once: the wait ended at the first read")
    Do $$$AssertStatusNotOK(returned, "no report is made: an error is returned")
    Do $$$AssertTrue($System.Status.GetErrorText(returned) [ ("The issue " _ issue _ " did not read workflow action triggered: it reads no status, so the result of its workflow action was not reported."), "it says the issue reads no status: " _ $System.Status.GetErrorText(returned))
    Set entries = ..Entries(mark, issue)
    Do $$$AssertEquals(entries.%Size(), 1, "one entry names the issue in the event log")
    Do $$$AssertEquals(entries.%Get(0).type, 2, "it is an error")
    Do $$$AssertEquals(..Entries(mark, "of the issue " _ issue _ " was not recorded").%Size(), 0, "the product's report call was not made")
}

/// DW-682: an issue that reads workflow and then triggered is waited for and reported, as before.
Method TestAnIssueThatReadsWorkflowAndThenTriggeredIsWaitedForAndReported()
{
    If '..Guard() Quit
    Set issue = ..#Issue
    Set mark = ..LogMark()
    Set process = ..Probe()
    Set process.Statuses = "workflow,workflow,workflow action triggered"
    Set returned = process.Approved("")
    Do $$$AssertEquals(process.Reads, 3, "the status was read until it read workflow action triggered")
    Do $$$AssertEquals(..Entries(mark, "The issue " _ issue _ " did not read workflow action triggered").%Size(), 0, "no refusal to report was written")
    Do $$$AssertEquals(..Entries(mark, "The issue " _ issue _ " read workflow action triggered after 2 polls").%Size(), 1, "the report was made after two polls of a tenth of a second")
    Do $$$AssertEquals(process.Reported, "0", "the report was asked for a failure (no outcome)")
}

/// DW-682: the race is a close that comes during the wait, so an issue that reads workflow and then closed ends the wait at the
/// read that finds it closed (not at the first read, and not after the whole wait), with the error that names the status.
Method TestAnIssueThatLeavesTheWorkflowForClosedDuringTheWaitEndsAtThatRead()
{
    If '..Guard() Quit
    Set issue = ..#Issue
    Set mark = ..LogMark()
    Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
    Set outcome.Outcome = "applied"
    Set process = ..Probe()
    Set process.Statuses = "workflow,workflow,closed"
    Set returned = process.Approved(outcome)
    Do $$$AssertEquals(process.Reads, 3, "the status was read until it read closed, and no further")
    Do $$$AssertStatusNotOK(returned, "no report is made: an error is returned")
    Set text = $System.Status.GetErrorText(returned)
    Do $$$AssertTrue(text [ ("The issue " _ issue _ " did not read workflow action triggered: it reads closed, so the result of its workflow action was not reported."), "it names the status the issue reads: " _ text)
    Do $$$AssertNotTrue(text [ "within", "and it does not say the wait ran out: " _ text)
    Set entries = ..Entries(mark, issue)
    Do $$$AssertEquals(entries.%Size(), 1, "one entry names the issue in the event log")
    Do $$$AssertEquals(..Entries(mark, "The issue " _ issue _ " read workflow action triggered after").%Size(), 0, "and the product was not told a result")
}

/// DW-682, the cascade: the analysis item has one job, so reports run one after another, and a lost report that waited its whole
/// wait held every report behind it. Three reports of issues that read closed run one after another and each ends at its first
/// read, so together they read three times, where one report that waited out its wait reads ten times (AD-3: the test counts reads and
/// reads no clock).
Method TestReportsQueuedBehindLostReportsAreNotHeldByThem()
{
    If '..Guard() Quit
    Set mark = ..LogMark()
    Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
    Set outcome.Outcome = "applied"
    Set reads = 0
    For count = 1:1:3 {
        Set process = ..Probe()
        Set process.Statuses = "closed"
        Set returned = process.Approved(outcome)
        Do $$$AssertStatusNotOK(returned, "report " _ count _ " is not made and returns an error")
        Set reads = reads + process.Reads
    }
    Do $$$AssertEquals(reads, 3, "each of the three reports read the status once, so none held the next (a lost report that waited out its wait would read ten times)")
    Do $$$AssertEquals(..Entries(mark, "The issue " _ ..#Issue _ " did not read workflow action triggered: it reads closed").%Size(), 3, "each wrote its one error")
}

Method TestAnApproveThatCannotBeSentIsWrittenAsAWarningAndEndsInAnError()
{
    If '..Guard() Quit
    Set issue = ..#Issue, candidate = ..#Candidate
    Set mark = ..LogMark()
    Set process = ..Probe()
    Set process.FailSend = 1
    Set returned = process.Decided("1")
    Do $$$AssertStatusNotOK(returned, "an Approve that cannot be sent ends in an error")
    Set warnings = ..Entries(mark, "The Approve of the decision " _ candidate _ " could not be sent: the send was refused by the test")
    Do $$$AssertEquals(warnings.%Size(), 1, "one entry says so, with the text of the send's error")
    Do $$$AssertEquals(warnings.%Get(0).type, 3, "it is a warning")
    Do $$$AssertNotTrue(warnings.%Get(0).text [ "ERROR ", "without the ERROR prefix of the Ens status: " _ warnings.%Get(0).text)
    Do $$$AssertEquals(process.Sends, 1, "the Approve was asked for once, and refused")
    Do $$$AssertEquals(process.Reported, "0", "the report was asked for a failure")
    Set entries = ..Entries(mark, "did not read workflow action triggered")
    Do $$$AssertEquals(entries.%Size(), 1, "the report was tried: the issue (it has none here) did not read triggered")
    Do $$$AssertTrue($System.Status.GetErrorText(returned) [ ("The issue " _ issue _ " did not read"), "and that error is the one returned: " _ $System.Status.GetErrorText(returned))
}

Method TestOptionsThatCannotBeReadAreTakenForAnUnknownNumber()
{
    If '..Guard() Quit
    Set candidate = ..#Candidate
    Set mark = ..LogMark()
    Set process = ..Probe()
    Set process.Options = ""
    Do $$$AssertStatusNotOK(process.Decided("1"), "an empty list of options ends in an error and does not throw")
    Set process.Options = "{not json"
    Do $$$AssertStatusNotOK(process.Decided("1"), "a list that is not JSON ends in an error and does not throw")
    Do $$$AssertEquals(..Entries(mark, "The option number 1 is not one of the options of the decision " _ candidate).%Size(), 2, "each choice is written as a warning")
    Do $$$AssertEquals(process.Sends, 0, "no Approve was sent")
    Do $$$AssertEquals(process.Reported, "0,0", "and each report was asked for a failure")
}

Method TestAnAnswerThatIsNotAnOutcomeIsNotAppliedAndEndsInAnError()
{
    If '..Guard() Quit
    Set candidate = ..#Candidate
    Set mark = ..LogMark()
    Set process = ..Probe()
    Set returned = process.Approved("")
    Do $$$AssertStatusNotOK(returned, "no outcome ends in an error")
    Do $$$AssertEquals(process.Reported, "0", "the report was asked for a failure")
    Set warnings = ..Entries(mark, "The Approve of the decision " _ candidate _ " was not applied: no outcome.")
    Do $$$AssertEquals(warnings.%Size(), 1, "one entry says there was no outcome")
    Do $$$AssertEquals(warnings.%Get(0).type, 3, "it is a warning")
    Set refused = ##class(OcuDocket.Flow.Outcome).%New()
    Set refused.Outcome = "refused", refused.Code = "not-open"
    Set process = ..Probe()
    Do $$$AssertStatusNotOK(process.Approved(refused), "a refused outcome ends in an error")
    Do $$$AssertEquals(process.Reported, "0", "the report was asked for a failure")
    Do $$$AssertEquals(..Entries(mark, "was not applied: refused (not-open).").%Size(), 1, "and its warning carries the outcome and its code")
}

Method TestAStatusPollThatThrowsIsReturnedAsAnErrorAndLoggedOnceAndMakesNoReport()
{
    If '..Guard() Quit
    Set issue = ..#Issue
    Set mark = ..LogMark()
    Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
    Set outcome.Outcome = "applied"
    Set process = ..Probe()
    Set process.FailStatus = 1
    Set returned = process.Approved(outcome)
    Do $$$AssertEquals(process.Reported, "1", "an applied outcome asks the report for a success")
    Do $$$AssertStatusNotOK(returned, "the throw is returned as an error, not raised")
    Do $$$AssertTrue($System.Status.GetErrorText(returned) [ ("The status of the issue " _ issue _ " could not be read"), "and the error names the issue: " _ $System.Status.GetErrorText(returned))
    Do $$$AssertTrue($System.Status.GetErrorText(returned) [ "the status read was refused by the test", "with the text of the throw: " _ $System.Status.GetErrorText(returned))
    Set entries = ..Entries(mark, issue)
    Do $$$AssertEquals(entries.%Size(), 1, "one entry names the issue in the event log")
    Do $$$AssertEquals(entries.%Get(0).type, 2, "it is an error")
    Do $$$AssertEquals(..Entries(mark, "was not recorded").%Size(), 0, "the product's report call was not made")
    Do $$$AssertEquals(..Entries(mark, "its result is reported as").%Size(), 0, "and the product was not told a result")
}

Method TestNamedPressCountsOnlyTheRecordsTheCallsOfTheIssueNameAndThatArePending()
{
    If '..Guard() Quit
    Set issue = ..#Issue, candidate = ..#Candidate, class = "OcuDocket.Product.Analysis"
    Set count = $ClassMethod(class, "NamedPress", issue, candidate, .id)
    Do $$$AssertEquals(count _ "|" _ id, "0|", "no call: none")
    Set ended = ..Planted("OcuDocket.Flow.Approve", candidate, 1)
    Set confirm = ..Planted("OcuDocket.Flow.Confirm")
    Set other = ..Planted("OcuDocket.Flow.Approve", "zz-analysis-other")
    Set pending = ..Planted()
    Do $$$AssertStatusOK(..Called(ended), "a call names an ended record")
    Do $$$AssertStatusOK(..Called(confirm), "a call names a record of another command")
    Do $$$AssertStatusOK(..Called(other), "a call names a record of another decision")
    Do $$$AssertStatusOK(..Called("999999999"), "a call names a record that is not there")
    Do $$$AssertStatusOK(..Called(pending, issue _ "-other"), "a call of another issue names a pending record")
    Set count = $ClassMethod(class, "NamedPress", issue, candidate, .id)
    Do $$$AssertEquals(count _ "|" _ id, "0|", "an ended record, one of another command, one of another decision, one that is not there and a call of another issue count none")
    Do $$$AssertStatusOK(..Called(pending), "a call of the issue names the pending record")
    Do $$$AssertStatusOK(..Called(pending), "a second call names it again")
    Set count = $ClassMethod(class, "NamedPress", issue, candidate, .id)
    Do $$$AssertEquals(count _ "|" _ id, "1|" _ pending, "two calls that name one record count it once, and its id is given")
    Set second = ..Planted()
    Do $$$AssertStatusOK(..Called(second), "a call names a second pending record")
    Set count = $ClassMethod(class, "NamedPress", issue, candidate, .id)
    Do $$$AssertEquals(count _ "|" _ id, "2|", "two pending records are two, and no id is given")
}

/// QA, DW-747 (R-4): NamedPress gives in latest the PressedAt of the latest of the pending records it counted (not the first,
/// the last or the earliest it meets), and none when it counted none. The records' instants are set by SQL, with the middle one
/// called first, the latest one second and the earliest one third (the calls are read in the order they were written), so the
/// latest is neither the first nor the last pending record read.
Method TestNamedPressGivesTheLatestPressedAtOfTheRecordsItCounted()
{
    If '..Guard() Quit
    Set issue = ..#Issue, candidate = ..#Candidate, class = "OcuDocket.Product.Analysis"
    Set latest = "stale"
    Set count = $ClassMethod(class, "NamedPress", issue, candidate, .id, .latest)
    Do $$$AssertEquals(count _ "|" _ latest, "0|", "no call: no latest instant")
    Set middle = ..Planted(), early = ..Planted(), late = ..Planted(), ended = ..Planted("OcuDocket.Flow.Approve", candidate, 1)
    For each = middle, late, early, ended {
        Do $$$AssertStatusOK(..Called(each), "a call of the issue names the record " _ each)
    }
    Set at("middle") = "2026-12-11T10:05:00Z", at("early") = "2026-12-11T10:00:00Z", at("late") = "2026-12-11T10:10:00Z", at("ended") = "2026-12-11T10:20:00Z"
    For which = "middle", "early", "late", "ended" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "UPDATE OcuDocket_Store.Press SET PressedAt = ? WHERE %ID = ?", at(which), $Select(which = "middle": middle, which = "early": early, which = "late": late, 1: ended))
        Do $$$AssertTrue(result.%SQLCODE >= 0, "the record " _ which _ " was pressed at " _ at(which))
    }
    Set latest = "stale"
    Set count = $ClassMethod(class, "NamedPress", issue, candidate, .id, .latest)
    Do $$$AssertEquals(count _ "|" _ id, "3|", "three pending records are counted, and no id is given")
    Do $$$AssertEquals(latest, at("late"), "latest is the instant of the latest pending record (the ended record, later still, is not counted)")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE Target IN (?, ?)", middle, late)
    Set latest = "stale"
    Set count = $ClassMethod(class, "NamedPress", issue, candidate, .id, .latest)
    Do $$$AssertEquals(count _ "|" _ id _ "|" _ latest, "1|" _ early _ "|" _ at("early"), "with one pending record left, latest is its instant and its id is given")
}

/// DW-412: the Approve carries the pending record that a call of its issue names, not any other pending record of the decision.
Method TestTheApproveCarriesTheRecordTheCallOfItsIssueNamesAndNeverAStaleOne()
{
    If '..Guard() Quit
    Set stale = ..Planted()
    Set live = ..Planted()
    Do $$$AssertStatusOK(..Called(live), "a call names the live record, which is the newer")
    Set process = ..Probe()
    Set process.FailSend = 1
    Set mark = ..LogMark()
    Do $$$AssertStatusNotOK(process.Decided("1"), "the send is refused by the probe")
    Do $$$AssertTrue($IsObject(process.Request), "the Approve was asked for")
    Do $$$AssertEquals(process.Request.PressId, live, "it carries the live record")
    Do $$$AssertEquals(process.Request.CandidateUid _ "|" _ process.Request.OptionId, ..#Candidate _ "|cancel", "for the decision and the option")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(stale).Outcome, "", "the stale record is untouched")
    Do $$$AssertEquals(..Entries(mark, "open press records").%Size(), 0, "and no warning of several records is written")
}

/// DW-412: a pending record of the decision that no call of the issue names is never carried: the Approve goes with no press id,
/// and Decided writes no warning of its own (the change item's refusal not-open is the warning).
Method TestAPendingRecordThatNoCallNamesIsNeverCarriedAndWritesNoWarning()
{
    If '..Guard() Quit
    Set stale = ..Planted()
    Do $$$AssertTrue(stale '= "", "a pending record of the decision is planted, and no call names it")
    Set process = ..Probe()
    Set process.FailSend = 1
    Set mark = ..LogMark()
    Do $$$AssertStatusNotOK(process.Decided("1"), "the send is refused by the probe")
    Do $$$AssertTrue($IsObject(process.Request), "the Approve was asked for")
    Do $$$AssertEquals($Select($IsObject(process.Request): process.Request.PressId, 1: "no request"), "", "it carries no press id")
    Do $$$AssertEquals(..Entries(mark, "open press records").%Size(), 0, "and no warning of several records is written")
}

/// Ruling condition 1: the calls of the issue name two pending records (a record whose call the change item never ran stays
/// pending, and a later press of the decision adds a second), so the Approve carries none and the change item refuses it
/// not-open; the one warning of Decided names the issue and the count.
Method TestTwoPendingRecordsNamedByTheCallsGiveAnApproveWithNoPressAndOneWarning()
{
    If '..Guard() Quit
    Set first = ..Planted(), second = ..Planted()
    Do $$$AssertStatusOK(..Called(first), "a call names the first record")
    Do $$$AssertStatusOK(..Called(second), "a call names the second record")
    Set process = ..Probe()
    Set process.FailSend = 1
    Set mark = ..LogMark()
    Do $$$AssertStatusNotOK(process.Decided("1"), "the send is refused by the probe")
    Do $$$AssertEquals(process.Request.PressId, "", "the Approve carries no press id")
    Set warnings = ..Entries(mark, "The calls of the issue " _ ..#Issue _ " name 2 open press records")
    Do $$$AssertEquals(warnings.%Size(), 1, "one entry says so")
    Do $$$AssertEquals(warnings.%Get(0).type, 3, "it is a warning")
    Do $$$AssertNotTrue(warnings.%Get(0).text [ "not-open", "and its text never holds the refusal code: " _ warnings.%Get(0).text)
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(first).Outcome _ "|" _ ##class(OcuDocket.Store.Press).%OpenId(second).Outcome, "|", "neither record was ended")
}

/// DW-412 ruling condition 1 (QA, AD-13): no code that picks a press record orders by a message id or a row id. NamedPress reads its
/// rows unordered with constant SQL, Pending opens the one record it is given, and PressOf looks nothing up.
Method TestNoCodeThatPicksAPressRecordOrdersByAnIdOrWalksTheRecords()
{
    For method = "OcuDocket.Product.Analysis||NamedPress", "OcuDocket.Product.Analysis||Decided", "OcuDocket.Store.Press||Pending", "OcuDocket.Flow.Action||PressOf" {
        Set definition = ##class(%Dictionary.MethodDefinition).%OpenId(method)
        If '$IsObject(definition) {
            Do $$$AssertTrue(0, method _ " has a definition")
            Continue
        }
        Set text = $ZConvert(definition.Implementation.Read(32000), "U")
        Do $$$AssertTrue(text '= "", method _ " has source to read")
        Do $$$AssertNotTrue(text [ "ORDER BY", method _ " has no ORDER BY")
        Do $$$AssertNotTrue((text [ "$ORDER(") || (text [ "$O("), method _ " does not walk a global with $Order")
        Do $$$AssertNotTrue(text [ "^OCUDOCKET.STORE.PRESSD", method _ " does not walk the press records by id")
        Do $$$AssertNotTrue(text [ "MESSAGEHEADER", method _ " reads no message header")
    }
    Set text = $ZConvert(##class(%Dictionary.MethodDefinition).%OpenId("OcuDocket.Product.Analysis||NamedPress").Implementation.Read(32000), "U")
    Do $$$AssertTrue(text [ "SELECT TARGET FROM OCUDOCKET_FLOW.COMPLETECALL WHERE ISSUEUID = ?", "NamedPress reads its rows with the one constant statement and a ? parameter")
}

Method TestTheProductionHoldsTheWorkflowItemEnabledAndRunning()
{
    If '..Guard() Quit
    Set name = $Parameter("OcuDocket.Ops.WorkflowItem", "ItemName")
    Do $$$AssertEquals(name, "OcuDocket Workflow", "the item is named OcuDocket Workflow")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).HasItem(name, .enabled), "the production holds it")
    Do $$$AssertTrue(enabled, "it is enabled")
    Set production = ##class(Ens.Config.Production).%OpenId($Parameter("OcuDocket.Product.Production", "Name"))
    Set class = ""
    For position = 1:1:production.Items.Count() {
        If production.Items.GetAt(position).Name = name Set class = production.Items.GetAt(position).ClassName
    }
    Do $$$AssertEquals(class, "EnsLib.Workflow.Operation", "it is of the product's workflow operation class")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(name), "and it runs")
}

/// KindOf reads the record of the issue's impacted type by its uid, one constant statement for each head table: the kind it
/// answers and every attribute of the head object as text, read by name. A uid no row holds is the error that names the record and
/// the type, and a type that is not a head object is the error that names the type. The record is written through the data API
/// and removed with the fixture's other records.
Method TestKindOfReadsTheRecordByNameAndRefusesWhatItCannotRead()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.CandidateKpiFixture", probe = "OcuDocket.Test.Product.AnalysisProbe"
    Set uid = $Parameter(fixture, "Kind") _ "__zz-test_kindof", issueUid = "zz-test-issue-kindof", failed = ""
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).Load()
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Attach")
    Do $$$AssertStatusOK(sc, "the fixture is attached")
    If $$$ISERR(sc) {
        Do $ClassMethod(fixture, "Detach")
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
        Quit
    }
    Try {
        $$$ThrowOnError($ClassMethod(fixture, "Record", uid))
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue("OcuCandidate", uid, issueUid))
        Set params = ""
        Set kind = $ClassMethod(probe, "KindFor", {"uid":"zz-analysis-issue", "type":"OcuCandidate", "record":(uid)}, .params)
        Do $$$AssertEquals(kind, $Parameter(fixture, "Kind"), "KindOf answers the kind of the record")
        Set iterator = ##class(OcuDocket.Ops.OcuCandidateObject).Attributes().%GetIterator()
        While iterator.%GetNext(.index, .attribute) {
            Do $$$AssertTrue(params.%IsDefined(attribute.name), "the attribute " _ attribute.name _ " is read")
        }
        Do $$$AssertEquals(params.%Get("kind"), kind, "the kind is an attribute")
        Do $$$AssertEquals(params.%Get("subject"), "zz-test_kindof", "so is the subject")
        Do $$$AssertEquals(params.%Get("state"), "open", "and the state")
        Do $$$AssertEquals(params.%Get("issueUid"), issueUid, "and the issueUid the record holds")
        Do $$$AssertEquals(params.%Get("listedAt"), "", "a NULL attribute is empty text")
        Do $$$AssertEquals(params.%Get("cause"), "", "so is the cause")
        Do $$$AssertTrue(params.%Get("detail") '= "", "the detail is read")
    } Catch exception {
        Set failed = $System.Status.GetErrorText(exception.AsStatus())
    }
    Do $$$AssertEquals(failed, "", "no step of the test failed")
    Set missing = ..KindAttempt({"uid":"zz-analysis-issue", "type":"OcuCandidate", "record":"zz-test-no-such-record"})
    Do $$$AssertTrue(missing [ "The record zz-test-no-such-record of OcuCandidate cannot be read.", "a uid no row holds names the record and the type: " _ missing)
    Set notHead = ..KindAttempt({"uid":"zz-analysis-issue", "type":"OcuSetting", "record":"x"})
    Do $$$AssertTrue(notHead [ "The impacted type OcuSetting of the issue zz-analysis-issue is not a loaded head object.", "a type that is not a head object names the type: " _ notHead)
    Do $ClassMethod(fixture, "PurgeRecords")
    Do $ClassMethod(fixture, "Detach")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
}

/// The error text KindOf raises for the issue, or empty when it answers.
ClassMethod KindAttempt(issue As %DynamicObject) As %String
{
    Set text = ""
    Try {
        Set kind = ##class(OcuDocket.Test.Product.AnalysisProbe).KindFor(issue, .params)
    } Catch exception {
        Set text = $System.Status.GetErrorText(exception.AsStatus())
    }
    Quit text
}

}
