/// Pins the shipping rule decision (kind shipping-rule, step 2a: python/ocudocket/kinds/shipping_rule.py, OcuDocket.Text.ShippingRule
/// and OcuDocket.Ops.ShippingRuleKpi) through the router (Capture.Dispatch), over the real plug-in and the supplied dataset the
/// stack installed, as of the as-of date the class sets (ListsCase.AsOf, Friday, December 11, 2026). The class sets what it
/// asserts on and puts it back when it ends: the minimum days (Minimum, 21), the steps that are on (Steps, 0, 1 and 2a), the
/// plug-in features, the demo setting and the as-of date; it needs the dataset to be the supplied one (Dataset) and says so when it
/// is not. Each test sends a recompute (Flow.Recompute.Apply), so the record of the decision is written by the plug-in and listed
/// here (the reconciler is paused), and then reads the decision list, the decision and its rows: the title, the group and the
/// deadline text, the four options with their agree labels, the amount each lower option asks first for, the effect line and the
/// rows with a count as the main number, total first. Ten more tests pin the minimum days at a lower value (no decision, the
/// open record withdrawn), step 2a off (nothing of the kind is loaded), a decision that is settled (it is not raised again when the
/// minimum days is back at 21 and its condition holds), the cube of the shippable stock standing at the minimum days after a write of
/// them (a figure of the reference file), the status of ClearDecision, which is an error when it gave up and is OK with the minute task held, the same status of
/// ClearKpi for the pack-first list's KPI and of ClearRaised for the three KPIs, and the teardown of ShippingRuleCase: a test that
/// ends while its decision is analyzed leaves no analysis, and an issue the product closed under its waiting analysis is an error
/// naming the issue, its analysis ended too. Six more pin ClearKpi's give-up message (an analysis that never moved hangs, and is named with
/// its decision and state, also when a step 3 class gives up, the master task is named suspended when it is held, what the polls
/// keep of each issue and the clauses made of it, the verdict of a changed state, and the count and kept error of the product's
/// status check); the three that give up use an issue of a trigger no KPI has. A give-up leaves the KPI's issues in place (a cleanup
/// never deletes an issue under a running analysis), so each give-up test removes its own. Two more pin DW-774: ClearDecision ends
/// an analysis whose issue the product closed under it (the hosted state) and leaves no analysis and no issue, and QuietState counts
/// an analysis at its task or ended as quiet, an issue the product closed under it included. One more pins DW-846: ClearKpi leaves the
/// issues in place when the end of such an analysis fails. It states no other figure: the amounts are compared with the
/// amounts the same answer serves, and the tier 1 tests (python/tests/test_shipping_rule.py) compare every figure with expected/.
/// The record of the kind is removed, and its issue KPI when the product did not hold it before the class ran (the fixtures run every
/// declaration with step 2a on, which makes it). STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on,
/// changes the minimum days and writes the record of the decision, and two tests hold the product's minute task (MinuteTask) while
/// they run. The class asserts on the shipping rule only, so each test keeps
/// the real stop buying decision quiet (QuietStopBuying): no issue of it is raised and no analysis of it is left running.
Class OcuDocket.Test.Api.ShippingRuleTest Extends OcuDocket.Test.Api.ShippingRuleCase
{

Parameter QuietStopBuying As BOOLEAN = 1;

Method TestTheDecisionListHoldsTheShippingRuleDecisionThisWeekWithItsTitleAndDeadline()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record")
    Set answer = ..Get("/v1/decisions", .status)
    Do $$$AssertEquals(status, "200", "the list is served")
    Set found = ""
    Set group = ""
    Set iterator = answer.data.groups.%GetIterator()
    While iterator.%GetNext(.index, .each) {
        Set inner = each.decisions.%GetIterator()
        While inner.%GetNext(.place, .row) {
            If row.uid = ..#KindUid Set found = row, group = each.id
        }
    }
    Do $$$AssertTrue($IsObject(found), "the list holds " _ ..#KindUid)
    If '$IsObject(found) Quit
    Do $$$AssertEquals(group, "this-week", "in the group This week")
    Do $$$AssertEquals(found.title, "Keep or relax the 3-week shipping rule", "with the title of the contract")
    Do $$$AssertEquals(found.deadlineText, "Saturday, December 12", "the deadline text is the day after the as-of date")
    Do $$$AssertEquals(found.state _ "|" _ found.dueToday, "open|0", "an open decision, not due today")
    Do $$$AssertEquals(found.recommended, "Keep the 3-week rule", "the recommended option is keeping the rule")
    Do $$$AssertEquals(answer.data.count.value, "1", "and it is the one decision counted")
}

Method TestTheDecisionServesFourOptionsWhoseAgreeLabelsStateTheAmountAndWhichOnesAskFirst()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record")
    Set answer = ..Get("/v1/decisions/" _ ..#KindUid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set decision = answer.data
    Do $$$AssertEquals(decision.title _ "|" _ decision.deadlineText, "Keep or relax the 3-week shipping rule|Saturday, December 12", "the title and the deadline text")
    Do $$$AssertEquals(decision.options.%Size(), 4, "four options")
    Set ids = ""
    Set iterator = decision.options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        Set ids = ids _ $Select(ids = "": "", 1: ",") _ option.id
    }
    Do $$$AssertEquals(ids, "keep-21,relax-14,relax-7,relax-0", "in the order of the contract")
    Set keep = ..OptionOf(decision, "keep-21")
    Do $$$AssertEquals(keep.agreeLabel _ "|" _ keep.asksFirst _ "|" _ keep.%GetTypeOf("amount"), "Approve|0|null", "keeping the rule has no amount and never asks first")
    Do $$$AssertEquals(keep.labels.%Size(), 3, "its three labels")
    Do $$$AssertEquals(keep.name, "Keep the 3-week rule", "its name")
    Set longest = 0
    For id = "relax-14", "relax-7", "relax-0" {
        Set option = ..OptionOf(decision, id)
        Do $$$AssertEquals(option.asksFirst, 1, id _ " asks first")
        Do $$$AssertEquals(option.agreeLabel, "Agree to " _ option.effect.%Get(0).after.text _ ": saves " _ option.amount.text, id _ ": the agree label states the minimum days and the served amount")
        Do $$$AssertEquals(option.effect.%Size() _ "|" _ option.effect.%Get(0).name _ "|" _ option.effect.%Get(0).before.text, "1|Minimum days|21 days", id _ ": the effect line is the minimum days before and after")
        If $Length(option.agreeLabel) > longest Set longest = $Length(option.agreeLabel)
        Do $$$AssertTrue($Length(option.notes.%Get(0)) > 0, id _ ": the note states what it saves")
    }
    Do $$$AssertTrue(longest <= ..#MostAgree, "the longest agree label is at most " _ ..#MostAgree _ " characters: " _ longest)
    Do $$$AssertEquals(decision.moneyAtRisk.value _ "|" _ decision.moneyAtRisk.text, ..OptionOf(decision, "relax-0").amount.value _ "|" _ ..OptionOf(decision, "relax-0").amount.text, "the money at risk is what packing until expiry saves")
    Do $$$AssertEquals(decision.facts.%Size(), 3, "three facts: the expiring stock, the share with expired stock and the shelf life")
    Do $$$AssertTrue(decision.facts.%Get(0).counts.share.text [ "%", "the first fact shows its share with its two counts")
    Do $$$AssertTrue(decision.facts.%Get(1).counts.share.text [ "%", "and so does the second")
}

Method TestTheRowsAreServedWithTheCountAsTheMainNumberTotalFirstAndTheLotsAddingUpToIt()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record")
    Set answer = ..Get("/v1/decisions/" _ ..#KindUid _ "/rows", .status)
    Do $$$AssertEquals(status, "200", "the rows are served, past the main number check of the interface")
    Set rows = answer.data
    Do $$$AssertEquals(rows.asOf, ..#AsOf, "with the as-of date")
    Do $$$AssertEquals(rows.columns.%Get(0) _ "|" _ rows.columns.%Get(1) _ "|" _ rows.columns.%Get(2) _ "|" _ rows.columns.%Get(3), "Part|Units|Value|Expiry date", "the columns are part, units, value and expiry date")
    Set total = rows.rows.%Get(0)
    Do $$$AssertEquals(total.kind, "total", "the total row is first")
    Do $$$AssertTrue(total.cells.%Get(1).text [ "units", "its units cell is a count of units")
    Set units = 0
    Set value = 0
    Set lots = 0
    Set named = 1
    Set iterator = rows.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If index = 0 Continue
        Do $$$AssertEquals(row.kind, "row", "row " _ index _ " is a lot")
        Set lots = lots + 1
        Set units = units + row.cells.%Get(1).value
        Set value = value + row.cells.%Get(2).value
        If row.cells.%Get(0).text ? 1"PART"1.N Set named = 0
    }
    Do $$$AssertTrue(lots > 0, "the rows hold lots")
    Do $$$AssertEquals(units, total.cells.%Get(1).value, "the units of the lots add up to the units of the total row, the main number")
    Do $$$AssertEquals($FNumber(value, "", 2), $FNumber(total.cells.%Get(2).value, "", 2), "and so do their values")
    Do $$$AssertEquals(lots, total.cells.%Get(0).value, "and the lots to the lots of the total row")
    Do $$$AssertTrue(named, "every lot row names its part with the product's name, not its id")
}

Method TestAMinimumDaysThatIsAlreadyRelaxedRaisesNoDecisionAndWithdrawsTheOpenRecord()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Raise(), "at the minimum days the class asserts on, the recompute writes the decision's record")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(..#Kind)], .before), "the records are read")
    Do $$$AssertEquals(before.%Get(0).state, "open", "the record is open")
    Do $$$AssertStatusOK(..SetMinimum(..#Relaxed), "the minimum days is relaxed")
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.Recompute).Apply(context, .changed)
    Do $$$AssertStatusOK(sc, "the recompute runs at the relaxed value")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(..#Kind)], .after), "the records are read again")
    Do $$$AssertEquals(after.%Size() _ "|" _ after.%Get(0).state, "1|withdrawn", "the one record is withdrawn, and no other is written")
    Do $$$AssertStatusOK(..SetMinimum(..#Minimum), "the minimum days is put back")
}

Method TestWithStepTwoAOffNothingOfTheKindIsLoadedAndNoRecordIsWritten()
{
    If '..Guard() Quit
    Set catalog = ##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Text.Catalog").%Get(..#Kind)
    Do $$$AssertEquals(catalog, "OcuDocket.Text.ShippingRule", "with step 2a on, its catalog is loaded")
    Do $$$AssertTrue(..Position(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CandidateKpiDeclaration"), "OcuDocket.Ops.ShippingRuleKpi") > 0, "and its issue KPI declaration")
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Text.Catalog").%Get(..#Kind), "", "with step 2a off, its catalog is not loaded")
    Do $$$AssertEquals(..Position(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CandidateKpiDeclaration"), "OcuDocket.Ops.ShippingRuleKpi"), 0, "nor its issue KPI declaration")
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Flow.Recompute).Apply(context, .changed)
    Do $$$AssertStatusOK(sc, "the recompute runs with step 2a off")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(..#Kind)], .rows), "with step 2a off the candidate object is not declared, so no record of the kind can be read")
    Set ^OcuDocket.Config("steps") = ..#Steps
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(..#Kind)], .rows), "with step 2a on again, the records of the kind are read")
    Do $$$AssertEquals(rows.%Size(), 0, "the recompute with step 2a off wrote no record of the kind")
}

Method TestASettledDecisionIsNotRaisedAgainWhenTheMinimumDaysIsBackAt21()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(..#Kind)], .before), "the records are read")
    Set detail = before.%Get(0).detail
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#Object)
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(path, ..#KindUid, {"state": "settled"}), "the decision is settled (the way the Approve command settles it)")
    Do $$$AssertStatusOK(..SetMinimum(..#Relaxed), "the minimum days is relaxed")
    Do $$$AssertStatusOK(..Recompute(), "a recompute runs at the relaxed value")
    Do $$$AssertStatusOK(..SetMinimum(..#Minimum), "the minimum days is set back to 21 (a data API write, as Settings would write it)")
    Do $$$AssertStatusOK(..Recompute(), "a recompute runs with the condition holding again")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(..#Kind)], .after), "the records are read again")
    Do $$$AssertEquals(after.%Size(), 1, "the kind holds one record: no new record was written")
    Do $$$AssertEquals(after.%Get(0).uid _ "|" _ after.%Get(0).state, ..#KindUid _ "|settled", "it is still settled")
    Do $$$AssertEquals(after.%Get(0).detail, detail, "its detail is as it was: the settled record is not written")
}

/// A write of the minimum days through the helper leaves the shippable-stock cube at the days the setting holds, at once and not at
/// the next recompute: the KPI reads the reference file's shippable units at 14 days, then at 21 days (the figures are the file's).
Method TestAWriteOfTheMinimumDaysBuildsTheShippableStockCubeAtTheDaysItHolds()
{
    If '..Guard() Quit
    Set figures = ##class(OcuDocket.Test.BI.Reference).FileFigures(##class(OcuDocket.Core.Config).AsOf())
    Do $$$AssertTrue($IsObject(figures), "the reference file of the as-of date is read")
    If '$IsObject(figures) Quit
    Do $$$AssertNotEquals(+figures.%Get(##class(OcuDocket.Test.BI.ShippableStockTest).#Units14), +figures.%Get(##class(OcuDocket.Test.BI.ShippableStockTest).#Units21), "the file's two figures differ, so the cube's state tells the days apart")
    Do $$$AssertStatusOK(..SetMinimum(..#Relaxed), "the minimum days is relaxed")
    Do $$$AssertEquals(##class(OcuDocket.Test.BI.ShippableStockTest).Units(), +figures.%Get(##class(OcuDocket.Test.BI.ShippableStockTest).#Units14), "the KPI reads the file's shippable units at 14 days with no recompute between")
    Do $$$AssertStatusOK(..SetMinimum(..#Minimum), "the minimum days is put back")
    Do $$$AssertEquals(##class(OcuDocket.Test.BI.ShippableStockTest).Units(), +figures.%Get(##class(OcuDocket.Test.BI.ShippableStockTest).#Units21), "the KPI reads the file's shippable units at 21 days with no recompute between")
}

/// ClearDecision tells its caller when it gave up: with nothing of the kind raised it answers OK, and with an issue that has no
/// analysis yet, which counts as still being analyzed, after its last check (one check here) it answers an error that says so, and
/// leaves the issue in place (a cleanup never deletes an issue under an analysis that runs). The test then removes the issue.
Method TestClearDecisionAnswersAnErrorWhenAnIssueIsStillBeingAnalyzedAndOkWhenNothingIs()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set kpi = ##class(OcuDocket.Ops.ShippingRuleKpi).KpiNameOf()
    Do ..Clean()
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Do $$$AssertStatusOK(..ClearDecision(mark, 1), "with nothing of the kind raised the clearing ends quietly")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", kpi, "zz-clear-issue", "zz-clear-record", "open"), "an issue of the KPI is made, which has no analysis yet")
    Set analyzing = ..Analyzing(kpi, .read)
    Do $$$AssertTrue(analyzing, "the KPI is being analyzed")
    Do $$$AssertStatusOK(read, "the issues of the KPI are read")
    Set sc = ..ClearDecision(mark, 1)
    Do $$$AssertStatusNotOK(sc, "the clearing that gave up with an issue still being analyzed is an error")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ "neither ended nor reached its workflow task", "and the error says what was still running: " _ $System.Status.GetErrorText(sc))
    Do $$$AssertTrue(..Analyzing(kpi), "the issue was left in place")
    Do $ClassMethod(fixture, "ClearIssues", kpi)
    Do $$$AssertNotTrue(..Analyzing(kpi), "and the test removed it")
}

/// ClearKpi tells its caller when it gave up, for any KPI, the pack-first list's included: once what the earlier recomputes raised
/// is cleared after its analyses stopped (ClearRaised), with nothing of the KPI raised it answers OK, and with an issue that has no
/// analysis yet, which counts as still being analyzed, after its last check (one check here) it answers an error that names the KPI
/// and says so, and leaves the issue in place. The test then removes the issue.
Method TestClearKpiAnswersAnErrorNamingThePackFirstListWhenItsIssueIsStillBeingAnalyzedAndOkWhenNothingIs()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set kpi = ##class(OcuDocket.Ops.PackFirstListKpi).KpiNameOf()
    Do $$$AssertStatusOK(..ClearRaised(), "what the earlier recomputes raised is cleared once its analyses stopped")
    Do ..Clean()
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Do $$$AssertStatusOK(..ClearKpi(kpi, mark, 1), "with nothing of the KPI raised the clearing ends quietly")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", kpi, "zz-clear-kpi-issue", "zz-clear-kpi-record", "open"), "an issue of the KPI is made, which has no analysis yet")
    Set analyzing = ..Analyzing(kpi, .read)
    Do $$$AssertTrue(analyzing, "the KPI is being analyzed")
    Do $$$AssertStatusOK(read, "the issues of the KPI are read")
    Set sc = ..ClearKpi(kpi, mark, 1)
    Do $$$AssertStatusNotOK(sc, "the clearing that gave up with an issue still being analyzed is an error")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ kpi, "and the error names the KPI: " _ text)
    Do $$$AssertTrue(text [ "neither ended nor reached its workflow task", "and says what was still running: " _ text)
    Do $$$AssertTrue(..Analyzing(kpi), "the issue was left in place")
    Do $ClassMethod(fixture, "ClearIssues", kpi)
    Do $$$AssertNotTrue(..Analyzing(kpi), "and the test removed it")
}

/// ClearRaised clears every kind of step 2a and tells its caller when any gave up: a recompute with step 2a on writes a record of each
/// of the three kinds, and ClearRaised leaves no record of them and no issue of their KPIs, and answers OK; then, with an issue of
/// each of the three KPIs that has no analysis yet, which counts as still being analyzed, after the last check (one check here) it
/// answers an error that names all three KPIs, and leaves the three issues in place. The test then removes them.
Method TestClearRaisedAnswersAnErrorNamingEveryKpiWhoseIssueIsStillBeingAnalyzed()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set kinds = $ListBuild("OcuDocket.Ops.ShippingRuleKpi", "OcuDocket.Ops.PackFirstListKpi", "OcuDocket.Ops.RemoveExpiredStockKpi")
    Set kpis = ""
    For i = 1:1:$ListLength(kinds) {
        Set kpis = kpis _ $ListBuild($ClassMethod($List(kinds, i), "KpiNameOf"))
    }
    Do $$$AssertStatusOK(..Recompute(), "a recompute with step 2a on runs")
    For i = 1:1:$ListLength(kinds) {
        Set kind = $Parameter($List(kinds, i), "KindId")
        Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(kind)], .rows), "the records of " _ kind _ " are read")
        Do $$$AssertTrue(rows.%Size() > 0, "the recompute wrote a record of " _ kind)
    }
    Do $$$AssertStatusOK(..ClearRaised(), "what the recompute raised is cleared once its analyses stopped")
    For i = 1:1:$ListLength(kinds) {
        Set kind = $Parameter($List(kinds, i), "KindId")
        Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, [(kind)], .rows), "the records of " _ kind _ " are read again")
        Do $$$AssertEquals(rows.%Size(), 0, "no record of " _ kind _ " is left")
        Set issues = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = ?", $List(kpis, i))
        Do $$$AssertTrue(issues.%Next() && (issues.n = 0), "no issue of " _ $List(kpis, i) _ " is left")
    }
    Do ..Clean()
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    For i = 1:1:$ListLength(kpis) {
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", $List(kpis, i), "zz-clear-raised-" _ i, "zz-clear-raised-record-" _ i, "open"), "an issue of the KPI " _ i _ " is made, which has no analysis yet")
    }
    Set sc = ..ClearRaised(mark, 1)
    Do $$$AssertStatusNotOK(sc, "the clearing that gave up with issues still being analyzed is an error")
    Set text = $System.Status.GetErrorText(sc)
    For i = 1:1:$ListLength(kpis) {
        Do $$$AssertTrue(text [ $List(kpis, i), "and the error names the KPI " _ i _ ": " _ text)
        Do $$$AssertTrue(..Analyzing($List(kpis, i)), "the issue of the KPI " _ i _ " was left in place")
        Do $ClassMethod(fixture, "ClearIssues", $List(kpis, i))
        Do $$$AssertNotTrue(..Analyzing($List(kpis, i)), "and the test removed it")
    }
}

/// The give-up of ClearKpi names a hung analysis with its decision: an issue with no analysis, of a trigger no KPI has (so the
/// product's minute task leaves it alone), after two checks, hangs, and the whole text is the sentence that names the KPI and the
/// checks, the issue with its candidate uid, its issue status, no analysis and no task, the ages of the wait, and the state of the
/// product's master task (running: the test releases it first when it is held). The issue is left in place, and the test removes it.
Method TestAGiveUpNamesAHungAnalysisWithItsDecisionAndState()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set kpi = "zz-kpi-stuck"
    Do ..Clean()
    If ##class(OcuDocket.Test.Product.MinuteTask).Held() Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Release(), "the product's minute task runs")
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", kpi, "zz-stuck-issue", "zz-stuck-record", "open"), "an issue of the trigger is made, which has no analysis")
    Set sc = ..ClearKpi(kpi, mark, 2)
    Do $$$AssertStatusNotOK(sc, "the clearing that gave up is an error")
    Set text = $System.Status.GetOneStatusText(sc)
    Set n = $Piece($Piece(text, "first seen ", 2), " s", 1)
    Do $$$AssertTrue(n >= 3, "the issue was seen for at least 3 s: " _ n)
    Do $$$AssertEquals(text, "An analysis of the KPI zz-kpi-stuck neither ended nor reached its workflow task within 2 checks, so the cleanup left the KPI's issues in place. zz-stuck-issue of the decision zz-stuck-record: hangs (issue open, analysis none, task none, first seen " _ n _ " s and last changed " _ n _ " s before the last check). The product's master task: running.", "the whole text of the give-up")
    Do $$$AssertTrue(..Analyzing(kpi), "the issue was left in place")
    Do $ClassMethod(fixture, "ClearIssues", kpi)
    Do $$$AssertNotTrue(..Analyzing(kpi), "and the test removed it")
}

/// The same give-up made by a step 3 class (StepThreeCase, whose own StateOf is a record's state) names the issue's own state, as
/// every class below ShippingRuleCase does when its class clean-up (ClearRaised) gives up.
Method TestAGiveUpOfAStepThreeClassNamesTheIssuesOwnState()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set kpi = "zz-kpi-step-three"
    Do ..Clean()
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", kpi, "zz-step-three-issue", "zz-step-three-record", "open"), "an issue of the trigger is made, which has no analysis")
    Set sc = ##class(OcuDocket.Test.Flow.StepThreeCase).ClearKpi(kpi, mark, 2)
    Do $$$AssertStatusNotOK(sc, "the clearing that gave up is an error")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ "zz-step-three-issue of the decision zz-step-three-record: hangs (issue open, analysis none, task none", "a step 3 class names the issue with its own state: " _ text)
    Do $$$AssertTrue(..Analyzing(kpi), "the issue was left in place")
    Do $ClassMethod(fixture, "ClearIssues", kpi)
    Do $$$AssertNotTrue(..Analyzing(kpi), "and the test removed it")
}

/// The same give-up with the product's minute task held names it as suspended, which tells the product's scheduler from the wait
/// of the test. The minute task is released in every path.
Method TestAGiveUpNamesTheMasterTaskSuspended()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set kpi = "zz-kpi-held"
    Do ..Clean()
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Hold(), "the product's minute task is held")
    Try {
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", kpi, "zz-held-issue", "zz-held-record", "open"), "an issue of the trigger is made, which has no analysis")
        Set sc = ..ClearKpi(kpi, mark, 2)
        Do $$$AssertStatusNotOK(sc, "the clearing that gave up is an error")
        Set text = $System.Status.GetErrorText(sc)
        Do $$$AssertTrue(text [ "master task: suspended", "it names the master task as suspended: " _ text)
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran without an error")
    }
    Do $ClassMethod(fixture, "ClearIssues", kpi)
    If ##class(OcuDocket.Test.Product.MinuteTask).Held() Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Release(), "the product's minute task is released")
}

/// What the polls of ClearKpi keep of each issue (Track): its first state and instant, its latest state and poll, whether and when
/// its state changed, the clause that names them, and the clauses of a give-up (GiveUpClauses): only the issues the last poll saw,
/// in uid order, with their ages before the last check.
Method TestTrackKeepsEachIssuesFirstStateAgesAndMovement()
{
    Set open = "open|none|none|none", running = "open|1|running custom bp|none", workflow = "open|1|workflow|none"
    Set states("zz-a") = open, states("zz-b") = running
    Do ..Track(.states, 1, 100, .book)
    Kill states
    Set states("zz-a") = open, states("zz-b") = workflow, states("zz-c") = open
    Do ..Track(.states, 2, 103, .book)
    Kill states
    Set states("zz-a") = open, states("zz-b") = running
    Do ..Track(.states, 3, 106, .book)
    Do $$$AssertEquals(book("zz-a"), open, "an issue keeps the state of the first poll that saw it")
    Do $$$AssertEquals(book("zz-a", "firstAt") _ "," _ book("zz-a", "changedAt") _ "," _ book("zz-a", "moved") _ "," _ book("zz-a", "poll"), "100,100,0,3", "an issue that never changed: first instant, no change, latest poll")
    Do $$$AssertEquals(book("zz-b", "firstAt") _ "," _ book("zz-b", "changedAt") _ "," _ book("zz-b", "moved") _ "," _ book("zz-b", "poll"), "100,106,1,3", "an issue that changed twice: the instant of its last change")
    Do $$$AssertEquals(book("zz-b"), running, "an issue that came back to its first state still keeps it as its first")
    Do $$$AssertEquals(book("zz-b", "last"), running, "and its latest")
    Do $$$AssertEquals(book("zz-c", "poll"), 2, "an issue the last poll did not see keeps the poll that did")
    Do $$$AssertEquals(..Verdict(book("zz-b"), book("zz-b", "last"), book("zz-b", "moved")), "still analyzing", "an issue that came back to its first state is still analyzing")
    Do $$$AssertEquals(..Verdict(book("zz-a"), book("zz-a", "last"), book("zz-a", "moved")), "hangs", "an issue that never changed hangs")
    Set clause = ..Clause("zz-b", "zz-record", running, running, 6, 0, 1)
    Do $$$AssertTrue(clause [ "zz-b of the decision zz-record: still analyzing (issue open, analysis 1 running custom bp, task none, first seen 6 s and last changed 0 s before the last check).", "the clause: " _ clause)
    Set clauses = ..GiveUpClauses(.book, 3, 106)
    Do $$$AssertEquals(clauses, "zz-a of the decision none: hangs (issue open, analysis none, task none, first seen 6 s and last changed 6 s before the last check). zz-b of the decision none: still analyzing (issue open, analysis 1 running custom bp, task none, first seen 6 s and last changed 0 s before the last check).", "the clauses of the give-up")
}

/// The verdict is a hang for two equal states, and still analyzing when the issue's status, the analysis's run, its status or its
/// task differs between the first check and the last.
Method TestVerdictTellsAHangFromAnAnalysisStillMoving()
{
    Set state = "open|1|running custom bp|none"
    Do $$$AssertEquals(..Verdict(state, state), "hangs", "equal states hang")
    Do $$$AssertEquals(..Verdict(state, "confirmed|1|running custom bp|none"), "still analyzing", "another issue status is still analyzing")
    Do $$$AssertEquals(..Verdict(state, "open|2|running custom bp|none"), "still analyzing", "another run is still analyzing")
    Do $$$AssertEquals(..Verdict(state, "open|1|workflow|none"), "still analyzing", "another analysis status is still analyzing")
    Do $$$AssertEquals(..Verdict(state, "open|1|running custom bp|7"), "still analyzing", "another task is still analyzing")
}

/// The product's status check keeps its errors and ClearKpi counts them: on the stack the check answers OK and keeps nothing;
/// Checked answers an error as it is and keeps it, and Keep keeps the count and the first text (without its error prefix);
/// KeptLine, the line that LogKept logs, holds both and clears the record; TallyCheck counts the answers, the errors and the first
/// error; and the give-up names that count and the first one's text.
Method TestTheProductStatusCheckErrorIsKeptLoggedAndNamedInTheGiveUp()
{
    If '..Guard() Quit
    Kill ^||OcuDocketCheckStatus
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.DecisionPlanCase).CheckStatus(), "the product's status check answers OK on the stack")
    Do ..Kept(.count)
    Do $$$AssertEquals(count, 0, "and keeps nothing")
    Kill ^||OcuDocketCheckStatus
    Set first = $$$ERROR($$$GeneralError, "zz first failure of the check")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Checked(first), first, "the check answers the status it was given")
    Do ..Keep($$$ERROR($$$GeneralError, "zz second failure of the check"))
    Do ..Keep($$$OK)
    Set text = ..Kept(.count)
    Do $$$AssertEquals(count, 2, "two errors are kept")
    Do $$$AssertEquals(text, "zz first failure of the check", "with the text of the first, without its error prefix")
    Set line = ..KeptLine("a test")
    Do $$$AssertTrue((line [ "2 time(s)") && (line [ "zz first failure of the check"), "the line holds the count and the first text: " _ line)
    Set text = ..Kept(.count)
    Do $$$AssertEquals(count, 0, "the record is cleared")
    Do $$$AssertEquals(..KeptLine("a test"), "", "and no line is made for an empty record")
    Do ..TallyCheck($$$OK, .checks)
    Do ..TallyCheck(first, .checks)
    Do ..TallyCheck($$$ERROR($$$GeneralError, "zz second failure of the check"), .checks)
    Do $$$AssertEquals($Get(checks) _ "," _ $Get(checks("errors")), "3,2", "three answers are counted, two of them errors")
    Set message = $System.Status.GetErrorText(..GiveUp("zz-kpi", 40, "", "running", $Get(checks("errors")), $Get(checks), $Get(checks("first"))))
    Do $$$AssertTrue(message [ "answered an error 2 of 3 times, the first: zz first failure of the check", "the give-up names the count and the first text: " _ message)
    Do $$$AssertNotTrue(message [ "ERROR #5001: zz first", "the first text carries no prefix of its own")
    Set message = $System.Status.GetErrorText(..GiveUp("zz-kpi", 40, "", "running", 0, 3, ""))
    Do $$$AssertNotTrue(message [ "status check", "a give-up with no error says nothing of the status check")
}

/// The window that the teardown of ShippingRuleCase closes (DW-600): a test that ends while its decision's analysis has started and
/// does not wait on its task yet. With the product's minute task held, a recompute writes the record, reconciles are sent until the
/// record holds its issue (the reconcile starts the analysis), and the test waits, with no status check, until the issue holds an
/// uncompleted analysis that does not read workflow. Then the teardown (OnAfterOneTest) runs, and no uncompleted analysis of the issue
/// is left. The minute task is released in every path.
Method TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Hold(), "the product's minute task is held")
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.MinuteTask).Held(), "and the task manager reads it as suspended")
    Try {
        Do $$$AssertStatusOK(..Recompute(), "a recompute writes the decision's record, which is not listed")
        Set issue = ""
        For poll = 1:1:30 {
            Do $ClassMethod(fixture, "SendCommand", ##class(OcuDocket.Flow.Reconcile).%New())
            Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
            If issue '= "" Quit
            Hang 1
        }
        Do $$$AssertNotEquals(issue, "", "the record holds its issue, so the product started its analysis")
        If issue '= "" {
            Set analyzed = 0
            For check = 1:1:60 {
                If (##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue) > 0) && (##class(OcuDocket.Test.Product.IssueKpiFixture).LatestAnalysis(issue).%Get("status") '= ##class(OcuDocket.Product.Issues).#Waiting) {
                    Set analyzed = 1
                    Quit
                }
                Hang 1
            }
            Do $$$AssertTrue(analyzed, "the analysis of the issue runs and does not wait on its task yet")
            Do $$$AssertStatusOK(..OnAfterOneTest("TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis"), "the teardown ends the analysis")
            Do $$$AssertNotTrue(##class(OcuDocket.Test.Product.MinuteTask).Held(), "and releases the product's minute task")
            Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue), 0, "and no uncompleted analysis of the issue is left")
        }
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran without an error")
    }
    If ##class(OcuDocket.Test.Product.MinuteTask).Held() Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Release(), "the product's minute task is released")
}

/// The wait of ClearDecision does not depend on the minute task (DW-508). With the product's minute task held, a recompute writes
/// the record, reconciles are sent until the record holds its issue (the reconcile starts the analysis), and ClearDecision, at 10
/// checks, answers OK: its checks run the product's own status check (DecisionPlanCase.CheckStatus), which moves the analysis to
/// its task, so the KPI goes quiet while the task is held. The clearing closes the issue, which ends its analysis after the call
/// returns, so the test waits for that end (DecisionPlanCase.AwaitUntil ended, capped) and then no uncompleted analysis of the issue
/// is left. The minute task is released in every path.
Method TestClearDecisionGoesQuietWithTheMinuteTaskHeld()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Hold(), "the product's minute task is held")
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.MinuteTask).Held(), "and the task manager reads it as suspended")
    Try {
        Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
        Do $$$AssertStatusOK(..Recompute(), "a recompute writes the decision's record, which is not listed")
        Set issue = ""
        For poll = 1:1:30 {
            Do $ClassMethod(fixture, "SendCommand", ##class(OcuDocket.Flow.Reconcile).%New())
            Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
            If issue '= "" Quit
            Hang 1
        }
        Do $$$AssertNotEquals(issue, "", "the record holds its issue, so the product started its analysis")
        If issue '= "" {
            Set analyzed = 0
            For check = 1:1:60 {
                If (##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue) > 0) && (##class(OcuDocket.Test.Product.IssueKpiFixture).LatestAnalysis(issue).%Get("status") '= ##class(OcuDocket.Product.Issues).#Waiting) {
                    Set analyzed = 1
                    Quit
                }
                Hang 1
            }
            Do $$$AssertTrue(analyzed, "the analysis of the issue runs and does not wait on its task yet")
            Set sc = ..ClearDecision(mark, 10)
            Do $$$AssertStatusOK(sc, "the clearing ends quietly with the minute task held: " _ $System.Status.GetErrorText(sc))
            Do $$$AssertNotTrue(..Analyzing(##class(OcuDocket.Ops.ShippingRuleKpi).KpiNameOf()), "and the issue of the KPI was cleared all the same")
            Do ##class(OcuDocket.Test.Flow.DecisionPlanCase).AwaitUntil("ended", "", issue)
            Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue), 0, "and no uncompleted analysis of the issue is left")
        } Else {
            Do ..ClearDecision(mark, 10)
        }
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran without an error")
    }
    If ##class(OcuDocket.Test.Product.MinuteTask).Held() Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Release(), "the product's minute task is released")
}

/// The teardown of ShippingRuleCase keeps the signature of the product's own close (DW-632) and still leaves nothing running: the
/// decision's record is written, listed once the analysis of its issue is ready (DecisionPlanCase.ListNow) and its analysis waits
/// on its task; the issue is then written closed, as the product's own close leaves it. OnAfterOneTest answers an error that names
/// the issue, and no uncompleted analysis of the issue is left.
Method TestTheTeardownReportsAnIssueClosedUnderItsWaitingAnalysis()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Recompute(), "a recompute writes the decision's record, which is not listed")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.DecisionPlanCase).ListNow(..#KindUid), "the record is listed once the analysis of its issue is ready")
    Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
    Set waits = (issue '= "") && ##class(OcuDocket.Test.Flow.DecisionPlanCase).AwaitUntil("settled", "", issue) && ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Waits(issue)
    Do $$$AssertTrue(waits, "the analysis of the issue " _ issue _ " waits on its task")
    If 'waits Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).SetIssueStatus(issue, ##class(OcuDocket.Product.Issues).#Closed), "the issue is written closed under its waiting analysis")
    Set sc = ..OnAfterOneTest("TestTheTeardownReportsAnIssueClosedUnderItsWaitingAnalysis")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertStatusNotOK(sc, "the teardown answers an error")
    Do $$$AssertTrue(text [ issue, "that names the issue: " _ text)
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue), 0, "and no uncompleted analysis of the issue is left")
}

/// DW-774, the hosted state: the product closed the issue of the decision under its waiting analysis, which had reached its task.
/// The record is written and listed once the analysis waits on its task, the issue is written closed, and ClearDecision answers OK
/// (the analysis counts as at its task, and the cleanup ends it with the teardown's own reopen) with no uncompleted analysis of the
/// issue and no issue of the KPI left. It logs the seconds from the start to the analysis at its task (analysis_to_task_seconds, only
/// when the analysis reached it) and the seconds the clearing took (clear_seconds).
Method TestClearDecisionEndsAnAnalysisWhoseIssueTheProductClosedUnderIt()
{
    If '..Guard() Quit
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    Do $$$AssertStatusOK(..Recompute(), "a recompute writes the decision's record, which is not listed")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.DecisionPlanCase).ListNow(..#KindUid), "the record is listed once the analysis of its issue is ready")
    Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
    Set waits = (issue '= "") && ##class(OcuDocket.Test.Flow.DecisionPlanCase).AwaitUntil("settled", "", issue) && ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Waits(issue)
    If waits Do $$$LogMessage("analysis_to_task_seconds=" _ $FNumber(##class(OcuDocket.Core.Clock).Ticks() - began, "", 3))
    Do $$$AssertTrue(waits, "the analysis of the issue " _ issue _ " waits on its task")
    If 'waits Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).SetIssueStatus(issue, ##class(OcuDocket.Product.Issues).#Closed), "the issue is written closed under its waiting analysis")
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ..ClearDecision(mark, 2)
    Do $$$LogMessage("clear_seconds=" _ $FNumber(##class(OcuDocket.Core.Clock).Ticks() - began, "", 3))
    Do $$$AssertStatusOK(sc, "the clearing ends quietly: " _ $System.Status.GetErrorText(sc))
    Do ##class(OcuDocket.Test.Flow.DecisionPlanCase).AwaitUntil("ended", "", issue)
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(issue), 0, "and no uncompleted analysis of the issue is left")
    Set left = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = ?", ##class(OcuDocket.Ops.ShippingRuleKpi).KpiNameOf())
    Do $$$AssertTrue(left.%Next() && (left.n = 0), "and no issue of the KPI is left")
}

/// DW-846: when the end of an analysis the product closed its issue under fails, EndClosedUnder answers that error, and ClearKpi
/// answers it and leaves the KPI's issues in place, so that no issue is deleted under an analysis that could not be ended. The test
/// runs ClearKpi through OcuDocket.Test.Api.ShippingRuleEndFails, whose end of one such analysis (EndOneClosedUnder) fails, over an
/// issue of a trigger no KPI has that reads closed while its analysis waits with a workflow task written (ClosedUnderAnalysis, quiet
/// at the first check): the status names the issue, and the issue is still there afterwards. The test clears the trigger first and
/// removes its issue at the end (ClearIssues).
Method TestClearKpiLeavesTheIssuesInPlaceWhenTheEndOfAnAnalysisFails()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set kpi = "zz-kpi-end-fails", issue = "zz-end-fails-issue"
    Do ..Clean()
    Do $ClassMethod(fixture, "ClearIssues", kpi)
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", kpi, issue, "zz-end-fails-record", ##class(OcuDocket.Product.Issues).#Closed), "an issue of the trigger is made, closed")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", issue, 1, ##class(OcuDocket.Product.Issues).#Waiting, "zz-end-fails-task"), "its analysis waits with a workflow task written")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.DecisionPlanCase).ClosedUnderAnalysis(issue), "so the issue reads closed under its waiting analysis")
    Set sc = ##class(OcuDocket.Test.Api.ShippingRuleEndFails).ClearKpi(kpi, mark, 2)
    Do $$$AssertStatusNotOK(sc, "the clearing answers the error of the end")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ ("The end of the analysis of the issue " _ issue _ " failed."), "and it names that error: " _ $System.Status.GetErrorText(sc))
    Do $$$AssertEquals(..IssuesOf(kpi), 1, "the issue was left in place")
    Do $ClassMethod(fixture, "ClearIssues", kpi)
    Do $$$AssertEquals(..IssuesOf(kpi), 0, "and the test removed it")
}

/// The number of issues of the KPI.
ClassMethod IssuesOf(kpi As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = ?", kpi)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.n
}

/// What counts as quiet for the cleanup (QuietState, over the four pieces of IssueStateOf): an analysis that ended, or that waits on
/// its workflow task while its issue reads workflow or closed (the product closed it under the analysis). A pure test: no stack
/// state.
Method TestQuietStateCountsAnAnalysisAtItsTaskOrEndedAsQuiet()
{
    For state = "workflow|1|workflow|7", "closed|1|workflow|525", "closed|1|completed|525", "open|1|failed|none", "open|1|terminated|none" {
        Do $$$AssertEquals(..QuietState(state), 1, state _ " is quiet")
    }
    For state = "open|none|none|none", "open|1|running custom bp|none", "closed|1|running custom bp|none", "workflow|1|workflow|none", "unreadable|1|workflow|7", "workflow action triggered|1|workflow|7" {
        Do $$$AssertEquals(..QuietState(state), 0, state _ " is not quiet")
    }
}

/// The place of the class name in the array of names, 0 when it is not there.
ClassMethod Position(names As %DynamicArray, name As %String) As %Integer
{
    Set position = 0
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .each) {
        If each = name Set position = index + 1
    }
    Quit position
}

}
