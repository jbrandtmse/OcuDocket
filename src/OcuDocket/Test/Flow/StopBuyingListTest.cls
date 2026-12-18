/// Pins the stop buying decision (kind stop-buying, step 2a: python/ocudocket/kinds/stop_buying.py, OcuDocket.Text.StopBuying and
/// OcuDocket.Ops.StopBuyingKpi) across the routes of a stack: the real plug-in over the supplied dataset the stack installed, as of
/// the as-of date the class sets (ListsCase.AsOf, Friday, December 11, 2026). One recompute writes the records of the two real step
/// 2a decisions, stop buying and the shipping rule (OtherKind), and the class lists both (ListNow, what the reconciler does when it
/// raises the issue) with both kinds recorded as features; the class then reads the decision list, the decision and its rows through
/// the router. It asserts that This week holds the two in the order of the step 2a engine file, stop buying first, and that its money
/// at risk, deadline, facts, options' amounts and effects and rows equal the figures of expected/<dataset>/<as-of>/stop-buying.json
/// and of the step 2a engine file, which it reads through Rules.Bridge (ocudocket_io.expected:read); the notes, the effect's name and
/// the columns are compared with the catalog (Text.Renderer). The class sets what it asserts on and puts it back when it ends: the
/// steps that are on (0, 1 and 2a), the minimum days (21), the plug-in features, the demo setting and the as-of date; the records of
/// both decisions are removed (ShippingRuleCase.Clean), and the kind's issue KPI when the product did not hold it before the class ran.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on and writes the record of the decision.
Class OcuDocket.Test.Flow.StopBuyingListTest Extends OcuDocket.Test.Api.ShippingRuleCase
{

Parameter Kind = "stop-buying";

Parameter KindUid = "stop-buying__all";

/// The expected files the class reads: the kind's, and the engine file of step 2a.
Parameter EngineOwner = "step-2a-engine";

/// The other real step 2a decision that the same recompute raises, listed beside stop buying.
Parameter OtherKind = "shipping-rule";

Parameter OtherUid = "shipping-rule__all";

/// Notes whether the product holds the kind's issue KPI, then ShippingRuleCase's own preparation.
Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketStopBuyingKpi
    If ##class(OcuDocket.Core.Config).InstallEnded() '= "" {
        Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.StopBuyingKpi).KpiNameOf())
        If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||OcuDocketStopBuyingKpi = 1
    }
    Quit ##super()
}

/// Removes the kind's issue KPI only when the product did not hold it before the class ran, then ShippingRuleCase's restore.
ClassMethod Restore()
{
    If $Get(^||OcuDocketStopBuyingKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.StopBuyingKpi).KpiNameOf())
    Kill ^||OcuDocketStopBuyingKpi
    Do ##super()
}

/// Records the two real step 2a decision kinds as the plug-in features the list may serve.
ClassMethod Features(decision As %Boolean)
{
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures([(..#Kind), (..#OtherKind)])
}

/// ShippingRuleCase's Raise for stop buying, then the record of the other decision, which the same recompute wrote, listed too.
ClassMethod Raise() As %Status
{
    Set sc = ##super()
    If $$$ISOK(sc) Set sc = ..ListNow(..#OtherUid)
    Quit sc
}

/// The figures of the owner's expected file for the dataset and the as-of date the class reads at, as an object of figure name to
/// value, read through the bridge.
ClassMethod Figures(owner As %String) As %DynamicObject
{
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(##class(OcuDocket.Core.Config).Dataset())
    Do args.%Push(..#AsOf)
    Do args.%Push([(owner)])
    $$$ThrowOnError(##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found))
    Quit found.%Get(0).figures
}

/// The catalog's text of the kind's key (stop-buying.<name>).
ClassMethod Text(name As %String) As %String
{
    Quit ##class(OcuDocket.Text.Renderer).Render(..#Kind _ "." _ name)
}

/// A money figure as a text of two places, as the expected files write it.
ClassMethod Money(value As %String) As %String
{
    Quit $FNumber(value, "", 2)
}

Method TestStopBuyingIsFirstUnderThisWeekWithTheMoneyAtRiskAndTheDeadlineOfTheFile()
{
    If '..Guard() Quit
    Set own = ..Figures(..#Kind)
    Set engine = ..Figures(..#EngineOwner)
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record")
    Set answer = ..Get("/v1/decisions", .status)
    Do $$$AssertEquals(status, "200", "the list is served")
    Set list = answer.data
    Set group = ""
    Set iterator = list.groups.%GetIterator()
    While iterator.%GetNext(.index, .each) {
        If each.id = "this-week" Set group = each
    }
    Do $$$AssertTrue($IsObject(group), "the list holds the group This week")
    If '$IsObject(group) Quit
    Set uids = ""
    Set iterator = group.decisions.%GetIterator()
    While iterator.%GetNext(.index, .each) {
        Set uids = uids _ $Select(uids = "": "", 1: " ") _ each.uid
    }
    Do $$$AssertEquals(uids, engine.%Get("decision-order.step-2a.1") _ "__all " _ engine.%Get("decision-order.step-2a.2") _ "__all", "This week holds the two step 2a decisions in the order of the step 2a engine file")
    Set first = group.decisions.%Get(0)
    Do $$$AssertEquals(first.uid, ..#KindUid, "stop buying is first under This week")
    Do $$$AssertEquals(first.title, "Stop buying parts that are already covered", "with the title of the contract")
    Do $$$AssertEquals(first.state _ "|" _ first.dueToday, "open|0", "an open decision, not due today")
    Do $$$AssertEquals(first.moneyAtRisk.value, own.%Get("stop-buying.stoppable.value"), "its money at risk is the figure of the kind's file")
    Do $$$AssertEquals(first.moneyAtRisk.text, "$" _ $FNumber(own.%Get("stop-buying.stoppable.value"), ",", 2), "and its text shows it with a dollar sign and cents")
    Do $$$AssertEquals(first.deadline, own.%Get("stop-buying.deadline"), "its deadline is the figure of the kind's file")
    Do $$$AssertEquals(first.deadlineText, "Sunday, December 13", "and its text is the weekday and the date")
    Do $$$AssertEquals(first.recommended, "Cancel " _ $FNumber(own.%Get("stop-buying.stoppable.lines"), ",") _ " purchase order lines", "the recommended option's short form")
    Do $$$AssertEquals(list.groups.%Get(0).id _ "|" _ list.groups.%Get(0).decisions.%Size(), "today|0", "Today comes first and holds no decision")
}

Method TestTheDecisionServesTheFactsOptionsAmountsAndEffectsOfTheFiles()
{
    If '..Guard() Quit
    Set own = ..Figures(..#Kind)
    Set engine = ..Figures(..#EngineOwner)
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record")
    Set answer = ..Get("/v1/decisions/" _ ..#KindUid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set decision = answer.data
    Do $$$AssertEquals(decision.facts.%Size(), 2, "two facts")
    Set first = decision.facts.%Get(0)
    Do $$$AssertEquals(first.figure.value, ..Money(engine.%Get("supply.covered.on-order.value")), "the first fact's figure is the value on order for the covered parts of the engine file")
    Do $$$AssertEquals(first.notes.%Size(), 2, "the forecast and the expiry notes stand beside the first fact")
    Do $$$AssertEquals(first.notes.%Get(0) _ "|" _ first.notes.%Get(1), ..Text("note.forecast") _ "|" _ ..Text("note.expiry"), "the forecast note, then the expiry note")
    Do $$$AssertTrue(first.sentence [ (own.%Get("stop-buying.covered.parts") _ " parts"), "the first fact names the covered parts: " _ first.sentence)
    Do $$$AssertTrue(first.sentence [ ($FNumber(engine.%Get("supply.covered.on-order.lines"), ",") _ " purchase order lines"), "and the lines on order")
    Do $$$AssertTrue(decision.facts.%Get(1).sentence [ ("$" _ $FNumber(own.%Get("stop-buying.stoppable.value"), ",", 2)), "the second fact states the value that can still be stopped: " _ decision.facts.%Get(1).sentence)
    Do $$$AssertTrue(decision.facts.%Get(1).sentence [ ($FNumber(own.%Get("stop-buying.stoppable.units"), ",") _ " units"), "and its units")
    Do $$$AssertEquals(decision.options.%Size(), 3, "three options")
    Set ids = ""
    Set iterator = decision.options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        Set ids = ids _ $Select(ids = "": "", 1: ",") _ option.id
    }
    Do $$$AssertEquals(ids, "cancel,defer,keep", "in the order of the contract")
    For id = "cancel", "defer" {
        Set option = ..OptionOf(decision, id)
        Do $$$AssertEquals(option.amount.value, own.%Get("stop-buying.stoppable.value"), id _ ": the amount is the value of the lines")
        Do $$$AssertEquals(option.asksFirst, 1, id _ " asks first")
        Do $$$AssertEquals(option.effect.%Size() _ "|" _ option.effect.%Get(0).name, "1|" _ ..Text("effect.on-order"), id _ ": one effect line, value on order for covered parts")
        Do $$$AssertEquals(option.effect.%Get(0).before.value, ..Money(engine.%Get("supply.covered.on-order.value")), id _ ": before is the value on order of the engine file")
        Do $$$AssertEquals(option.effect.%Get(0).after.value, own.%Get("stop-buying.after.value"), id _ ": after is the figure of the kind's file")
        Do $$$AssertEquals(option.notes.%Size(), 1, id _ ": one note")
    }
    Set keep = ..OptionOf(decision, "keep")
    Do $$$AssertEquals(keep.%GetTypeOf("amount") _ "|" _ keep.asksFirst _ "|" _ keep.effect.%Size(), "null|0|0", "keep has no amount, no effect and never asks first")
    Do $$$AssertEquals(..OptionOf(decision, "cancel").labels.%Get(0) _ "|" _ ..OptionOf(decision, "defer").labels.%Get(0) _ "|" _ keep.labels.%Get(0), "recommended|cautious|leave-as-is", "the labels")
    Do $$$AssertTrue(decision.options.%ToJSON() '[ "substitute", "no option suggests a substitute part")
}

Method TestTheRowsAreTheStoppableLinesTotalFirstAndAddUpToTheMoneyAtRisk()
{
    If '..Guard() Quit
    Set own = ..Figures(..#Kind)
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record")
    Set answer = ..Get("/v1/decisions/" _ ..#KindUid _ "/rows", .status)
    Do $$$AssertEquals(status, "200", "the rows are served")
    Set rows = answer.data
    Set columns = ""
    For key = "part", "supplier", "ship", "delivery", "units", "value" {
        Set columns = columns _ $Select(columns = "": "", 1: "|") _ ..Text("col." _ key)
    }
    Do $$$AssertEquals(rows.columns.%Get(0) _ "|" _ rows.columns.%Get(1) _ "|" _ rows.columns.%Get(2) _ "|" _ rows.columns.%Get(3) _ "|" _ rows.columns.%Get(4) _ "|" _ rows.columns.%Get(5), columns, "the columns: part, supplier, the two requested dates, units and value")
    Set total = rows.rows.%Get(0)
    Do $$$AssertEquals(total.kind, "total", "the total row is first")
    Do $$$AssertEquals(total.cells.%Get(5).value, own.%Get("stop-buying.stoppable.value"), "its value is the money at risk of the kind's file")
    Set lines = 0, units = 0, value = 0, named = 1, both = 1
    Set iterator = rows.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If index = 0 Continue
        Set lines = lines + 1
        Set units = units + row.cells.%Get(4).value
        Set value = value + row.cells.%Get(5).value
        If (row.cells.%Get(0).text ? 1"PART"1.N) || (row.cells.%Get(1).text ? 1"SUP-"1.N) Set named = 0
        If (row.changedBy.%Size() '= 2) || (row.changedBy.%Get(0) '= "cancel") || (row.changedBy.%Get(1) '= "defer") Set both = 0
    }
    Do $$$AssertEquals(lines, own.%Get("stop-buying.stoppable.lines"), "one row for each line that can still be stopped")
    Do $$$AssertEquals(units, own.%Get("stop-buying.stoppable.units"), "their units add up to the figure of the file")
    Do $$$AssertEquals(..Money(value), own.%Get("stop-buying.stoppable.value"), "their values add up to the money at risk")
    Do $$$AssertTrue(named, "each row names its part and its supplier, not their ids")
    Do $$$AssertTrue(both, "each row is changed by cancel and defer")
    Do $$$AssertEquals(rows.rows.%Get(1).cells.%Get(2).value, own.%Get("stop-buying.deadline"), "the first row is the line with the earliest requested ship date, the deadline")
}

}
