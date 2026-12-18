/// Pins the move suppliers decision (kind move-suppliers, step 3: python/ocudocket/kinds/move_suppliers.py, OcuDocket.Text.MoveSuppliers,
/// OcuDocket.Ops.MoveSuppliersKpi and OcuDocket.Ops.UnreliableShareSetting) across the routes of a stack: the real plug-in over the
/// supplied dataset the stack installed, as of the as-of date the class sets (ListsCase.AsOf, Friday, December 11, 2026), with the
/// steps 0, 1, 2a and 3 on (the declarations run after them, so that the kind's issue KPI and the setting's record exist). One
/// recompute writes the record, a reconcile raises its issue and records its issueUid, and the class lists the record (ListNow) and
/// reads the decision and its rows through the router. It asserts the title, the recommended short form, the money at risk, the
/// deadline, the options' amounts, the two suppliers the facts name with their counts and the rows, against the catalog and
/// expected/<dataset>/<as-of>/move-suppliers.json and step-1-engine.json (read through Rules.Bridge). A second test sets the setting
/// unreliable-share to 60 through the data API (each write read back), asserts that the recompute names one supplier only, and puts
/// the value back, read back. A third runs with step 3 off and asserts that no record of the kind is written. So that no analysis is
/// left waiting when the class ends, Pass waits until each issue it raises waits on its workflow task (AwaitTask, at most TaskPolls
/// checks 3 seconds apart), and each test keeps the other decisions that the same recompute raises quiet (QuietUids and
/// StepThreeCase: a withdrawn record of each, which the candidate writer does not write over). The class extends StepThreeCase,
/// which holds Pass and the other helpers. The class sets what it asserts on and puts it back when it ends:
/// the steps, the minimum days, the plug-in features, the demo setting and the as-of date; it removes the records of the kind (Clean)
/// and the kind's issue KPI and the setting's record when the product did not hold them before the class ran. STACK ONLY, NEVER A
/// DEVELOPMENT SLOT: it switches steps on and writes records.
Class OcuDocket.Test.Flow.MoveSuppliersListTest Extends OcuDocket.Test.Flow.StepThreeCase
{

Parameter Kind = "move-suppliers";

Parameter KindUid = "move-suppliers__all";

/// The owner of the engine file that holds the on-time counts the facts state.
Parameter EngineOne = "step-1-engine";

/// The records of the real decisions that a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 order-short-parts__all move-suppliers__all";

/// The uids of the other decisions that the same recompute raises, each kept quiet by every test (a QuietFixture record, its kind
/// being the part of the uid before the two underscores). The step 3 decisions and jobs are StepThreeCase's.
Parameter QuietUids = "shipping-rule__all";

/// The key of the setting, and the value the second test sets.
Parameter SettingKey = "unreliable-share";

Parameter SettingLow = 60;

/// Notes whether the product holds the kind's issue KPI and the setting's record, then ShippingRuleCase's preparation, then runs the
/// declarations with the steps on, so that the kind's issue KPI and the setting's record exist.
Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketMoveSuppliersKpi, ^||OcuDocketMoveSuppliersSetting
    If ##class(OcuDocket.Core.Config).InstallEnded() '= "" {
        Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.MoveSuppliersKpi).KpiNameOf())
        If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||OcuDocketMoveSuppliersKpi = 1
        If ..Setting() = "<not-found>" Set ^||OcuDocketMoveSuppliersSetting = 1
    }
    Set sc = ##super()
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Quit sc
}

/// StepThreeCase's preparation of the test, then a withdrawn record of each other decision of QuietUids (QuietFixture), so that
/// the reconciles of a test raise no issue for them and start no analysis that Clean would leave waiting.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Set sc = ##super(testname)
    If $$$ISERR(sc) || '..Ready Quit sc
    For place = 1:1:$Length(..#QuietUids, " ") {
        Set uid = $Piece(..#QuietUids, " ", place)
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(uid, $Piece(uid, "__", 1))
    }
    Quit sc
}

/// Removes the kind's issue KPI and the setting's record only when the product did not hold them before the class ran, then
/// ShippingRuleCase's restore.
ClassMethod Restore()
{
    If $Get(^||OcuDocketMoveSuppliersKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.MoveSuppliersKpi).KpiNameOf())
    If $Get(^||OcuDocketMoveSuppliersSetting) Do ##class(OcuDocket.Product.DataApi).Delete(..SettingPath(), ..#SettingKey)
    Kill ^||OcuDocketMoveSuppliersKpi, ^||OcuDocketMoveSuppliersSetting
    Do ##super()
}

/// ShippingRuleCase's clean, and the issues of the kind's KPI.
ClassMethod Clean()
{
    Do ##super()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.MoveSuppliersKpi).KpiNameOf())
}

/// The figure of the kind's file: move-suppliers.<name>.
ClassMethod Figure(name As %String) As %String
{
    Quit ..Figures(..#Kind).%Get(..#Kind _ "." _ name)
}

/// A money figure as the screen writes it: a dollar sign, thousands separators and cents.
ClassMethod Dollars(value As %String) As %String
{
    Quit "$" _ $FNumber(value, ",", 2)
}

/// The path of the setting records.
ClassMethod SettingPath() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf(##class(OcuDocket.Ops.OcuSettingObject).#ObjectName)
}

/// The setting's record value, or <code> when there is no record.
ClassMethod Setting() As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(..SettingPath(), ..#SettingKey, .record)
    Quit $Select($$$ISOK(sc): record.settingValue, 1: "<" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ">")
}

/// Sets the setting's record value through the data API and reads it back. The status is the write's, or an error naming what the
/// record reads after the write.
ClassMethod SetSetting(value As %String) As %Status
{
    Set changes = {}
    Do changes.%Set("settingValue", value, "string")
    Set sc = ##class(OcuDocket.Product.DataApi).Update(..SettingPath(), ..#SettingKey, changes)
    If $$$ISERR(sc) Quit sc
    If ..Setting() '= value Quit $$$ERROR($$$GeneralError, "The setting " _ ..#SettingKey _ " reads " _ ..Setting() _ " after it was set to " _ value _ ".")
    Quit $$$OK
}

/// Writes the record of the decision and its issue (Pass), then lists the record, as the reconciler does when the issue's analysis
/// is ready.
ClassMethod Raise() As %Status
{
    Set sc = ..Pass(..#KindUid)
    If $$$ISOK(sc) Set sc = ..ListNow(..#KindUid)
    Quit sc
}

/// The sentences of the served decision's facts, as an array of text.
ClassMethod FactsOf(decision As %DynamicObject) As %DynamicArray
{
    Set sentences = []
    Set iterator = decision.facts.%GetIterator()
    While iterator.%GetNext(.index, .fact) {
        Do sentences.%Push(fact.sentence)
    }
    Quit sentences
}

/// The sentences of the facts that start with the text.
ClassMethod Starting(sentences As %DynamicArray, text As %String) As %Integer
{
    Set found = 0
    Set iterator = sentences.%GetIterator()
    While iterator.%GetNext(.index, .sentence) {
        If $Extract(sentence, 1, $Length(text)) = text Set found = found + 1
    }
    Quit found
}

Method TestTheRealRecomputeWritesTheDecisionAndItIsServedWithItsCatalogWords()
{
    If '..Guard() Quit
    Set uid = ..#KindUid
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Do $$$AssertEquals(..Records(), 1, "one record of the kind")
    Do $$$AssertEquals(..StateOf(uid), "open", "the record is open")
    Do $$$AssertNotEquals(..IssueOf(uid), "", "and holds the product's issue")
    Set answer = ..Get("/v1/decisions/" _ uid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set decision = answer.data
    Do $$$AssertEquals(decision.title, "Move orders away from unreliable suppliers", "its title is the catalog's")
    Do $$$AssertEquals(decision.title, ..Text(..#Kind _ ".decision.title"), "the title is the catalog's decision title")
    Do $$$AssertEquals(decision.moneyAtRisk.value, ..Figure("money-at-risk"), "its money at risk is the figure of the kind's file")
    Do $$$AssertEquals(decision.deadline, ..Figure("deadline"), "its deadline is the figure of the kind's file")
    Do $$$AssertEquals(decision.options.%Size(), 3, "three options")
    Set short = ..OptionOf(decision, "move-short")
    Set all = ..OptionOf(decision, "move-all")
    Set keep = ..OptionOf(decision, "keep")
    Do $$$AssertEquals(short.amount.value, ..Figure("move-short.value"), "move-short's amount is the value it moves")
    Do $$$AssertEquals(all.amount.value, ..Figure("move-all.value"), "move-all's amount is the value it moves")
    Do $$$AssertEquals(keep.%GetTypeOf("amount"), "null", "keep has no amount")
    Do $$$AssertEquals(short.labels.%Get(0) _ "|" _ keep.labels.%Get(0), "recommended|leave-as-is", "move-short is recommended and keep is leave-as-is")
    Set chosen = ..Text(..#Kind _ "." _ $ZConvert(..Figures("step-3-engine").%Get("supplier-choice.supplier"), "L") _ ".name")
    Set late = " (" _ $FNumber(..Figure("move-short.units"), ",") _ " units, " _ ..Dollars(..Figure("move-short.value")) _ "). About " _ ..Figure("move-short.late") _ " of all " _ ..Figure("move-all.lines") _ " lines expected late."
    Do $$$AssertEquals(short.notes.%Get(0), chosen _ " gets " _ ..Figure("move-short.lines") _ " lines" _ late, "move-short's note states the lines expected late out of all the lines on order (DW-622)")
    Do $$$AssertEquals(all.asksFirst, 1, "move-all asks first")
    Do $$$AssertEquals(short.asksFirst, 0, "move-short does not")
    Set reason = "Only the lines for short parts and parts short today can add to a shortfall. Moving all lines leaves fewer lines late (about " _ ..Figure("move-all.late") _ " against about " _ ..Figure("move-short.late") _ "), but the other " _ (..Figure("move-all.lines") - ..Figure("move-short.lines")) _ " lines are for parts that are not short, so their lateness creates no short part. This option moves " _ ..Dollars(..Figure("move-short.value")) _ " of orders, against " _ ..Dollars(..Figure("move-all.value")) _ " for all lines."
    Do $$$AssertEquals(short.reason, reason, "the recommended option's reason, word for word, with its key parameters rendered")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Has(..#Kind _ ".reason.none") _ "|" _ ..Text(..#Kind _ ".reason.none"), "1|", "the empty part of a reason is held and renders as nothing")
    Set facts = ..FactsOf(decision)
    Set one = ..Figures(..#EngineOne)
    Do $$$AssertEquals(..Starting(facts, "Golden Oven Bakery: on time for " _ one.%Get("on-time.sup-0002.on-time") _ " of " _ one.%Get("on-time.sup-0002.delivered") _ " deliveries."), 1, "a fact names Golden Oven Bakery with its counts")
    Do $$$AssertEquals(..Starting(facts, "Prairie Crunch Snacks: on time for " _ one.%Get("on-time.sup-0005.on-time") _ " of " _ one.%Get("on-time.sup-0005.delivered") _ " deliveries."), 1, "a fact names Prairie Crunch Snacks with its counts")
    Do $$$AssertEquals(..Starting(facts, "North Pole Confections:") + ..Starting(facts, "Cocoa Ridge Chocolatiers:") + ..Starting(facts, "Harvest Hollow Nut Co.:") + ..Starting(facts, "Ribbon & Box Packaging:"), 0, "no other supplier is named as unreliable")
    Set list = ..Get("/v1/decisions", .status).data
    Set found = ""
    Set groups = list.groups.%GetIterator()
    While groups.%GetNext(.index, .group) {
        Set rows = group.decisions.%GetIterator()
        While rows.%GetNext(.place, .each) {
            If each.uid = uid Set found = each
        }
    }
    Do $$$AssertTrue($IsObject(found), "the list holds the decision")
    If $IsObject(found) {
        Do $$$AssertEquals(found.recommended, "Move " _ ..Figure("move-short.lines") _ " lines: " _ ..Dollars(..Figure("move-short.value")), "the recommended short form, word for word")
        Do $$$AssertEquals(found.title, "Move orders away from unreliable suppliers", "the list serves the same title")
    }
    Set texts = ##class(OcuDocket.Flow.Shape).RecordTexts(##class(OcuDocket.Test.Flow.ShapeTest).RowOf(uid))
    Do $$$AssertEquals(texts.title, "Move orders away from unreliable suppliers", "the title written to the product's issue is the same")
    Set rows = ..Get("/v1/decisions/" _ uid _ "/rows", .status).data
    Do $$$AssertEquals(status, "200", "the rows are served")
    Set total = rows.rows.%Get(0)
    Do $$$AssertEquals(total.kind, "total", "the total row is first")
    Do $$$AssertEquals(total.cells.%Get(4).value, ..Figure("money-at-risk"), "its main cell is the money at risk")
    Do $$$AssertEquals(rows.rows.%Size() - 1, ..Figure("move-all.lines"), "one row for each line on order")
}

Method TestWithTheSettingAt60OnlyOneSupplierIsNamedAndTheValueIsPutBack()
{
    If '..Guard() Quit
    Set uid = ..#KindUid
    Set was = ..Setting()
    If '$$$AssertEquals(was, "75", "the setting holds its declared value") Quit
    Set sc = ..SetSetting(..#SettingLow)
    Set passed = $$$ERROR($$$GeneralError, "The recompute did not run.")
    Set facts = []
    Try {
        If $$$ISOK(sc) {
            Set passed = ..Pass(uid)
            If $$$ISOK(passed) Set passed = ..ListNow(uid)
            If $$$ISOK(passed) Set facts = ..FactsOf(..Get("/v1/decisions/" _ uid, .status).data)
        }
    } Catch ex {
        Set passed = ex.AsStatus()
    }
    Set back = ..SetSetting(was)
    Do $$$AssertStatusOK(sc, "the setting is set to 60 and read back")
    Do $$$AssertStatusOK(back, "the setting is put back and read back")
    Do $$$AssertEquals(..Setting(), was, "and reads its declared value")
    Do $$$AssertStatusOK(passed, "the recompute writes the record, its issue is raised and the record is listed")
    Do $$$AssertEquals(..Starting(facts, "Prairie Crunch Snacks: on time for"), 1, "Prairie Crunch Snacks is named")
    Do $$$AssertEquals(..Starting(facts, "Golden Oven Bakery:"), 0, "Golden Oven Bakery is not")
}

Method TestWithStep3OffNoRecordOfTheKindIsWritten()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = "0 1 2a"
    Do $$$AssertStatusOK(..Recompute(), "the recompute runs")
    Do $$$AssertEquals(..Records(), 0, "no record of the kind is written")
}

}
