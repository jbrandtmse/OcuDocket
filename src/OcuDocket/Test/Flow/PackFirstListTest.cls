/// Pins the pack-first list (job pack-first-list of step 2a, OcuDocket.Text.PackFirstList, python/ocudocket/jobs/pack_first_list.py) as
/// the strip consumes it, on an installed instance of a stack, over the supplied dataset as of 2026-12-11. A recompute sent through the
/// gate writes the one record pack-first-list__all; the test lists it (listedAt, as the reconcile does once its issue is ready) and reads
/// the strip and its rows through the router. Every figure comes from expected/supplied/2026-12-11/pack-first-list.json, read at run time
/// through the rules bridge; the class states none. The minimum days are set to 14 by a plan through the executor (a set of the setting
/// minimum-days) and to 60, which lists no lot, and are put back after each test. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps
/// 1 and 2a on (ListsCase), writes and deletes the list's record and its issue, writes and deletes withdrawn records of the two real
/// step 2a decisions (QuietReal, which replaces any record of theirs), and writes the setting minimum-days. It runs only where
/// an install has ended, and stops at once on any other instance, before any change. The tests of the list's figures also need the
/// supplied dataset and fail on any other; the scan test and the Confirm test run on any dataset. The class asserts on the pack-first list
/// only, so each test keeps the two real step 2a decisions quiet (QuietReal: a withdrawn record of each, which the candidate writer
/// leaves as it is, AD-27). Every recompute of the class can still raise the decisions of other step 2a kinds: when the class ends it
/// takes away the issues and records of every candidate kind, each once its analysis stopped waiting or the last check passed
/// (ShippingRuleCase.ClearRaised), so that no later class finds an analysis still running (the analysis item then cannot be
/// restarted), and a clearing that gave up fails the class.
Class OcuDocket.Test.Flow.PackFirstListTest Extends OcuDocket.Test.Api.ListsCase
{

/// The uid of the list's one record, and the setting that moves it.
Parameter ListUid = "pack-first-list__all";

Parameter Setting = "minimum-days";

/// The real shipping rule decision (step 2a) that a recompute raises beside the list, and its kind.
Parameter ShippingUid = "shipping-rule__all";

Parameter ShippingKind = "shipping-rule";

/// The minimum days the install holds before the class runs, put back after each test.
Property Original As %String;

/// Whether the install's dataset is the supplied one, the one the file of figures is for.
Property Supplied As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set sc = ##super()
    If '..Ready Quit sc
    Set ..Supplied = (##class(OcuDocket.Core.Config).Dataset() = "supplied")
    Set sc = ##class(OcuDocket.Core.Context).ReadSettings(.settings)
    Set ..Original = $Select($$$ISOK(sc) && $IsObject($Get(settings)): settings.%Get(..#Setting), 1: "")
    If ..Original = "" {
        Set ..Ready = 0
        Do ..Clean()
        Do ..Restore()
        Quit $$$ERROR($$$GeneralError, "The setting " _ ..#Setting _ " cannot be read.")
    }
    Quit $$$OK
}

/// Puts the minimum days back and takes away what the class's recomputes raised, then ListsCase's own clean and restore. The status
/// is an error when an issue was still being analyzed after the last check of a clearing (ShippingRuleCase.ClearKpi gave up).
Method OnAfterAllTests() As %Status
{
    Set sc = $$$OK
    If ..Ready {
        Do ..Write(..Original)
        Set sc = $$$ADDSC(sc, ..Wipe())
        Try {
            Do ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
        } Catch {
        }
        Set sc = $$$ADDSC(sc, ..Wipe())
        Set sc = $$$ADDSC(sc, ##class(OcuDocket.Test.Api.ShippingRuleCase).ClearRaised())
        Do ..UnquietReal()
    }
    Quit $$$ADDSC(sc, ##super())
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set sc = ##super(testname)
    If ..Ready {
        Do ..Prepare()
        If $$$ISOK(sc) Set sc = ..QuietReal()
    }
    Quit sc
}

/// Prepare after the test. The status is an error when its clearing gave up (Wipe), so that the test that raised the issue fails.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ..Ready Set sc = ..Prepare()
    Quit $$$ADDSC(sc, ##super(testname))
}

/// Puts the minimum days back, removes the list's record and issue, and records the list as the one feature the strip may serve.
/// The status is Wipe's.
Method Prepare() As %Status
{
    Do ..Write(..Original)
    Set sc = ..Wipe()
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["pack-first-list"])
    Quit sc
}

/// Removes the list's issue with its options and analyses, then its record (ShippingRuleCase.ClearKind: an issue never outlives its
/// analysis). The issue is cleared after its analysis stopped waiting, or after the last check, and the status is then an error.
ClassMethod Wipe() As %Status
{
    Quit ##class(OcuDocket.Test.Api.ShippingRuleCase).ClearKind("OcuDocket.Ops.PackFirstListKpi")
}

/// Keeps the two real step 2a decisions, the stop buying decision and the shipping rule decision, from being raised by a recompute
/// of the class: a withdrawn record of each is written before the recompute, and the candidate writer writes nothing for a withdrawn
/// record (AD-27), so the product raises no issue for them and starts no analysis that Wipe would leave waiting. The stop buying
/// record is the fixture's (QuietKinds); the shipping rule record has the same empty shell (QuietFixture). UnquietReal takes both away.
ClassMethod QuietReal() As %Status
{
    Set sc = ##class(OcuDocket.Test.Product.CandidateKpiFixture).QuietKinds()
    If $$$ISERR(sc) Quit sc
    If '##class(%Dictionary.ClassDefinition).%ExistsId("OcuDocket.Ops.ShippingRuleKpi") Quit $$$OK
    Quit ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#ShippingUid, ..#ShippingKind)
}

/// Removes the records QuietReal wrote, when there are any.
ClassMethod UnquietReal()
{
    Do ##class(OcuDocket.Test.Product.CandidateKpiFixture).UnquietKinds()
    Do ##class(OcuDocket.Test.Flow.QuietFixture).Unquiet(..#ShippingUid)
}

/// Sets the setting minimum-days through the executor, as a plan of a decision does.
ClassMethod Write(days As %String)
{
    Set values = {}
    Do values.%Set("settingValue", days, "string")
    Set plan = {"operations": [{"op": "set", "object": (##class(OcuDocket.Ops.OcuSettingObject).#ObjectName), "uid": (..#Setting), "values": (values)}]}
    Set sc = ##class(OcuDocket.Flow.Executor).Apply(plan, "2026-12-11T10:20:30Z", .result, .cause)
    If $$$ISERR(sc) || (result '= "done") Throw ##class(%Exception.General).%New("PackFirstListTest", 5001, , "The setting " _ ..#Setting _ " could not be set to " _ days _ ": " _ cause)
}

/// The figures of the file of the list for the as-of date, as an object of name to value, read through the rules bridge.
ClassMethod Figures() As %DynamicObject
{
    Set args = [(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/"), (##class(OcuDocket.Core.Config).Dataset()), (..#AsOf), ["pack-first-list"]]
    $$$ThrowOnError(##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found))
    Quit found.%Get(0).figures
}

/// A recompute sent through the gate, with the queued reconcile let finish; the outcome is asserted applied.
Method Recompute() As OcuDocket.Flow.Outcome
{
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark)
    If '$IsObject(outcome) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Do $$$AssertEquals(outcome.Outcome, "applied", "the recompute is applied")
    Quit outcome
}

/// The state and listedAt of the list's record, and whether it exists.
ClassMethod Row() As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(..#Object, "state, listedAt, kind", ..#ListUid)
}

/// Recomputes, checks that the record is open, lists it and answers the item the strip serves for it, or an empty string.
Method Raise() As %DynamicObject
{
    Do ..Recompute()
    Set row = ..Row()
    Do $$$AssertEquals(row.found _ "|" _ row.state, "1|open", "the list's record is written and open")
    If 'row.found Quit ""
    If row.listedAt = "" Do $$$AssertStatusOK(..ListNow(..#ListUid), "the record is listed")
    Quit ..Served()
}

/// The item of the list in the strip, or an empty string.
Method Served() As %DynamicObject
{
    Set answer = ..Get("/v1/strip", .status)
    Do $$$AssertEquals(status, "200", "the strip is served")
    If status '= "200" Quit ""
    Set strip = answer.data
    Set found = ""
    Set iterator = strip.jobs.%GetIterator()
    While iterator.%GetNext(.index, .job) {
        If job.uid = ..#ListUid Set found = job
    }
    Do $$$AssertTrue($IsObject(found), "the strip serves the list")
    Quit found
}

/// The rows the strip serves for the list.
Method Rows() As %DynamicObject
{
    Set answer = ..Get("/v1/strip/" _ ..#ListUid _ "/rows", .status)
    Do $$$AssertEquals(status, "200", "the rows are served")
    Quit answer.data
}

/// Asserts the item's title, figures and sentence against the file's figures under the prefix (the plain names or the 14-day names).
Method AssertItem(item As %DynamicObject, figures As %DynamicObject, prefix As %String)
{
    Set lots = figures.%Get(prefix _ ".lots"), units = figures.%Get(prefix _ ".units"), value = figures.%Get(prefix _ ".value")
    Set formatter = "OcuDocket.Text.Formatter", renderer = "OcuDocket.Text.Renderer"
    Set params = {}
    Do params.%Set("lots", $ClassMethod(formatter, "Count", lots, $ClassMethod(renderer, "Render", "pack-first-list.lots.one"), $ClassMethod(renderer, "Render", "pack-first-list.lots.many")), "string")
    Do params.%Set("units", $ClassMethod(formatter, "Count", units, $ClassMethod(renderer, "Render", "pack-first-list.units.one"), $ClassMethod(renderer, "Render", "pack-first-list.units.many")), "string")
    Do params.%Set("value", $ClassMethod(formatter, "Money", value), "string")
    Do $$$AssertEquals(item.title, $ClassMethod(renderer, "Render", "pack-first-list.job.title"), "the title is the catalog's")
    Do $$$AssertEquals(item.figures, $ClassMethod(renderer, "Render", "pack-first-list.job.figures", params), "the figures are the file's lots, units and value")
    Do $$$AssertEquals(item.rows.label, $ClassMethod(renderer, "Render", "pack-first-list.rows.label"), "the rows link has the catalog's label")
}

/// Asserts the rows' total row against the file's figures under the prefix.
Method AssertTotal(rows As %DynamicObject, figures As %DynamicObject, prefix As %String)
{
    Set total = rows.rows.%Get(0)
    Do $$$AssertEquals(total.kind, "total", "the first row is the total row")
    Do $$$AssertEquals(total.cells.%Get(0).value _ "|" _ total.cells.%Get(2).value _ "|" _ total.cells.%Get(3).value, figures.%Get(prefix _ ".lots") _ "|" _ figures.%Get(prefix _ ".units") _ "|" _ figures.%Get(prefix _ ".value"), "its lots, units and value are the file's")
    Do $$$AssertEquals(rows.rows.%Size(), figures.%Get(prefix _ ".lots") + 1, "there is one row for each lot after it")
}

/// The units of the lot with the product's uid, or -1.
ClassMethod UnitsOf(lotUid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT quantity FROM SC_Data.ProductInventory WHERE uid = ?", lotUid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.%GetData(1)
}

/// The name of the part of the lot with the product's uid, as the product holds it, or an empty string.
ClassMethod PartNameOf(lotUid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT p.name FROM SC_Data.ProductInventory i, SC_Data.Product p WHERE i.uid = ? AND p.uid = i.productId", lotUid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// The sum of the units of every lot, a fingerprint of the inventory.
ClassMethod InventoryUnits() As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*), SUM(quantity) FROM SC_Data.ProductInventory")
    If (result.%SQLCODE < 0) || 'result.%Next() Quit "?"
    Quit result.%GetData(1) _ "|" _ result.%GetData(2)
}

Method TestTheScanListsTheJobAtStepTwoAAndTheStripFeatureIsRecorded()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Plugins(.list), "the scan runs")
    Set found = 0
    Set iterator = list.%GetIterator()
    While iterator.%GetNext(.index, .plugin) {
        If (plugin.id = "pack-first-list") && (plugin.group = "jobs") && (plugin.step = "2a") Set found = 1
    }
    Do $$$AssertTrue(found, "the scan lists pack-first-list as a job of step 2a")
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).IsOn("2a"), "step 2a is on")
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures([])
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).RecordFeatures(), "the scan records the features of the plug-ins that are on")
    Do $$$AssertTrue(##class(OcuDocket.Rules.Bridge).Features().%ToJSON() [ """pack-first-list""", "the strip feature pack-first-list is recorded: " _ ##class(OcuDocket.Rules.Bridge).Features().%ToJSON())
}

Method TestTheStripItemIsAListWithNoConfirmAndItsRowsAreTheFilesInLastDayOrder()
{
    If '..Guard() Quit
    If '$$$AssertTrue(..Supplied, "the install's dataset is the supplied one") Quit
    Set figures = ..Figures()
    Set item = ..Raise()
    If '$IsObject(item) Quit
    Do $$$AssertEquals(item.list _ "|" _ item.confirm _ "|" _ item.asksFirst _ "|" _ item.%GetTypeOf("amount"), "1|0|0|null", "a list: no Confirm, no amount and it asks nothing first")
    Do $$$AssertEquals(item.state _ "|" _ item.kind, "open|pack-first-list", "it is open")
    Do ..AssertItem(item, figures, "pack-first-list")
    Do $$$AssertEquals(item.sentence, ##class(OcuDocket.Text.Renderer).Render("pack-first-list.job.sentence", {"used": (##class(OcuDocket.Text.Formatter).Number(figures.%Get("pack-first-list.used")))}), "the sentence says how many units this week's need uses")
    Set rows = ..Rows()
    Do ..AssertTotal(rows, figures, "pack-first-list")
    Do $$$AssertEquals(rows.columns.%Get(0) _ "|" _ rows.columns.%Get(1) _ "|" _ rows.columns.%Get(2) _ "|" _ rows.columns.%Get(3), "Part|Last day to ship|Units|Value", "the columns are the catalog's")
    Set order = $ListFromString(figures.%Get("pack-first-list.order"), " ")
    Do $$$AssertEquals(rows.rows.%Size() - 1, $ListLength(order), "the order names each lot of the list")
    Set previous = ""
    For place = 1:1:$ListLength(order) {
        Set row = rows.rows.%Get(place)
        Do $$$AssertEquals(row.cells.%Get(2).value, ..UnitsOf($List(order, place)), "row " _ place _ " is the lot " _ $List(order, place))
        Do $$$AssertEquals(row.cells.%Get(0).value, ..PartNameOf($List(order, place)), "row " _ place _ " names the part of its lot by the product's name")
        Set day = row.cells.%Get(1).value
        Do $$$AssertTrue('(previous ] day), "row " _ place _ " is not before the row above it: " _ previous _ " " _ day)
        Set previous = day
    }
}

Method TestAPlanThatSetsTheMinimumDaysTo14MovesTheListInTheSameRecompute()
{
    If '..Guard() Quit
    If '$$$AssertTrue(..Supplied, "the install's dataset is the supplied one") Quit
    Set figures = ..Figures()
    Do ..Raise()
    Do ..Write(14)
    Do ..Recompute()
    Set item = ..Served()
    If '$IsObject(item) Quit
    Do ..AssertItem(item, figures, "pack-first-list.14")
    Do $$$AssertEquals(item.sentence, ##class(OcuDocket.Text.Renderer).Render("pack-first-list.job.sentence", {"used": (##class(OcuDocket.Text.Formatter).Number(figures.%Get("pack-first-list.14.used")))}), "the sentence says the 14-day need's units")
    Set rows = ..Rows()
    Do ..AssertTotal(rows, figures, "pack-first-list.14")
    Do $$$AssertEquals(..Row().state, "open", "the record is open still")
    Do ..Write(..Original)
    Do ..Recompute()
    Do ..AssertItem(..Served(), figures, "pack-first-list")
}

Method TestWithNoLotToPackTheRecordStaysOpenAndTheStripReadsZeroLots()
{
    If '..Guard() Quit
    If '$$$AssertTrue(..Supplied, "the install's dataset is the supplied one") Quit
    Do ..Raise()
    Do ..Write(60)
    Do ..Recompute()
    Set row = ..Row()
    Do $$$AssertEquals(row.found _ "|" _ row.state, "1|open", "the record is not withdrawn")
    Set item = ..Served()
    If '$IsObject(item) Quit
    Set formatter = "OcuDocket.Text.Formatter"
    Set params = {}
    Do params.%Set("lots", $ClassMethod(formatter, "Count", 0, ##class(OcuDocket.Text.Renderer).Render("pack-first-list.lots.one"), ##class(OcuDocket.Text.Renderer).Render("pack-first-list.lots.many")), "string")
    Do params.%Set("units", $ClassMethod(formatter, "Count", 0, ##class(OcuDocket.Text.Renderer).Render("pack-first-list.units.one"), ##class(OcuDocket.Text.Renderer).Render("pack-first-list.units.many")), "string")
    Do params.%Set("value", $ClassMethod(formatter, "Money", "0.00"), "string")
    Do $$$AssertEquals(item.figures, ##class(OcuDocket.Text.Renderer).Render("pack-first-list.job.figures", params), "the figures are those of no lot")
    Do $$$AssertTrue(item.figures [ "0 lots", "and say 0 lots: " _ item.figures)
    Do $$$AssertEquals(item.%GetTypeOf("sentence"), "null", "the sentence is hidden")
    Set rows = ..Rows()
    Do $$$AssertEquals(rows.rows.%Size() _ "|" _ rows.rows.%Get(0).kind, "1|total", "the rows are the total row only")
    Do $$$AssertEquals(rows.rows.%Get(0).cells.%Get(0).value, 0, "and it counts 0 lots")
}

Method TestAConfirmOfTheListIsRefusedNotOpenAndChangesNothing()
{
    If '..Guard() Quit
    Do ..Raise()
    Set before = ##class(OcuDocket.Test.Api.DecisionsAreaTest).Fingerprint(), units = ..InventoryUnits()
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set entries = ##class(OcuDocket.Store.DecisionLog).Entries().%Size()
    Set answer = ##class(OcuDocket.Test.Api.StripAreaTest).Post(..#ListUid, "{""amountShown"":null}", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|not-open", "the Confirm is refused not-open")
    Do $$$AssertEquals(##class(OcuDocket.Test.Api.DecisionsAreaTest).Fingerprint(), before, "no press record, entry or record changed and the version did not move")
    Do $$$AssertEquals(##class(OcuDocket.Store.DecisionLog).Entries().%Size(), entries, "no log entry was written")
    Do $$$AssertEquals(..InventoryUnits(), units, "the inventory holds the same lots and units")
    For class = "OcuDocket.Flow.Confirm", "OcuDocket.Flow.CompleteCall", "OcuDocket.Flow.Refusal", "OcuDocket.Flow.FullNameLookup" {
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, class), 0, "no " _ class _ " was sent")
    }
}

}
