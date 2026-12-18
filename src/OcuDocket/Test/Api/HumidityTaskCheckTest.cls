/// Pins task 3's check (OcuDocket.Api.Humidity.TaskCheck, the call GET /v1/humidity/task-check) on an installed instance of a stack,
/// with step 1 on and the recorded sample's storm warning listed (IssueKpiFixture.LoadHeads brings the instance to that state and
/// UnloadHeads puts the install's record back). On the install's context the answer has the three rows of the recorded warning,
/// named as the shape serves them, each with the README's answer of expected/supplied/<as-of>/humidity.json (read through
/// ocudocket_io.expected:read; no value of it is restated here) and the mark matches, the rule of the settings and the live reading
/// that Payload serves; on other data nothing is compared; CheckRows gives no row without a listed recorded warning (none, a
/// failed one, one of the weather source), a fourth row for a soft goods block (with its expected figure only when soft-goods.json
/// holds both figures; through TaskCheck on the install's context, whose soft-goods.json holds both, the fourth row's expected figure
/// is worked from the file's two figures, read through OcuDocket.Api.Marks.Expected and never restated here), the highest row's now and expected figures rounded down to a whole percent from the fact's value (95.6 reads
/// 95%, its value kept), and a file without one of the three figures answers internal; the rule falls back to the setting
/// declarations' defaults. The texts of the rows and the rule are read from the catalogs and the formatter, never written out,
/// except the rounded down figures of the highest row's own test. STACK ONLY, NEVER A DEVELOPMENT SLOT: LoadHeads runs the install's declarations and lists the recorded
/// warning. LoadHeads and UnloadHeads put the declarations' configuration in and back; the tests delete no record and no test asks the real weather service.
Class OcuDocket.Test.Api.HumidityTaskCheckTest Extends %UnitTest.TestCase
{

Parameter Area = "OcuDocket.Api.Humidity";

/// Whether the class could bring the instance to the state of a step 1 install.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).LoadHeads()
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).UnloadHeads()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The context of the install, loaded.
Method Loaded() As OcuDocket.Core.Context
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.context), "the context loads")
    Quit context
}

/// The figures of humidity.json for the install's dataset and as-of date, as an object of figure name to value.
Method Stated() As %DynamicObject
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).Stated(.figures), "the Humidity area's expected figures of the install's as-of date are read")
    Quit figures
}

/// The answer's live part and the live part of Payload as one text each (null when there is no reading).
ClassMethod LiveText(data As %DynamicAbstractObject) As %String
{
    Quit $Select(data.%GetTypeOf("live") = "object": data.live.%ToJSON(), 1: "null")
}

/// The warning of the recorded sample's record as the area serves it, or an empty string.
Method Recorded() As %DynamicObject
{
    Set found = $ClassMethod(..#Area, "RecordedOf", $ClassMethod(..#Area, "Warnings"))
    Do $$$AssertTrue($IsObject(found), "the area lists the recorded sample's storm warning")
    Quit found
}

/// A warning as CheckRows reads it, from a recorded warning of the area: the same facts, with the source and state given.
ClassMethod Warning(recorded As %DynamicObject, source As %String, state As %String) As %DynamicObject
{
    Set warning = {}.%FromJSON(recorded.%ToJSON())
    Do warning.%Set("source", source)
    Do warning.%Set("state", state)
    Quit warning
}

/// A soft goods block with the groups given (an array of names), 7 units and a value of 1234.5 (written as 1234.50).
ClassMethod Block(names As %DynamicArray) As %DynamicObject
{
    Set groups = []
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        Do groups.%Push({"name":(name), "units":{"text":"1 unit", "value":"1"}, "value":{"text":"$1.00", "value":"1.00"}})
    }
    Quit {"sentence":"A block.", "units":{"text":"7 units", "value":"7"}, "value":{"text":"$1,234.50", "value":"1234.50"}, "groups":(groups)}
}

/// The catalog's word that joins the last two group names.
ClassMethod And() As %String
{
    Quit ##class(OcuDocket.Text.Renderer).Render("humidity.task.and")
}

/// The label of the soft goods row for the group names as joined.
ClassMethod Exposed(names As %String) As %String
{
    Quit ##class(OcuDocket.Text.Renderer).Render("humidity.task.soft-goods", {"groups":(names)})
}

/// The figure text of the soft goods row for a count of units and a money amount.
ClassMethod Worth(units As %String, amount As %String) As %String
{
    Set count = ##class(OcuDocket.Text.Formatter).Count(units, ##class(OcuDocket.Text.Renderer).Render("humidity.task.unit"), ##class(OcuDocket.Text.Renderer).Render("humidity.task.units"))
    Quit ##class(OcuDocket.Text.Renderer).Render("humidity.task.exposed", {"units":(count), "value":(##class(OcuDocket.Text.Formatter).MoneyFigure(amount).text)})
}

/// A length in hours as the storm warning's catalog words it.
ClassMethod Hours(count As %String) As %String
{
    Quit ##class(OcuDocket.Text.Formatter).Count(count, ##class(OcuDocket.Text.Renderer).Render("storm-warning.length.one"), ##class(OcuDocket.Text.Renderer).Render("storm-warning.length.many"))
}

/// (a) On the install's context the answer is {check, live, rule}: task 3, compared, the recorded warning's three rows named as
/// the shape serves them, each now and expected equal to humidity.json's figures and marked matches; live is what Payload serves.
Method TestTheFreshAnswerHasThreeRowsThatMatchTheReadme()
{
    If '..Guard() Quit
    Set context = ..Loaded()
    Set answer = $ClassMethod(..#Area, "TaskCheck", context)
    Do $$$AssertEquals(answer.%GetTypeOf("check"), "object", "the answer has a check")
    Do $$$AssertEquals(answer.%GetTypeOf("rule"), "object", "and a rule")
    Do $$$AssertTrue(answer.%IsDefined("live"), "and a live part, a reading or null")
    Set check = answer.check
    Do $$$AssertEquals(check.task, 3, "the check is task 3")
    Do $$$AssertTrue(check.compared, "it compared")
    Do $$$AssertEquals(check.%IsDefined("notCompared"), 0, "with no notCompared sentence")
    Set rows = check.rows
    If '$$$AssertEquals(rows.%Size(), 3, "three rows") Quit
    Set figures = ..Stated()
    Set recorded = ..Recorded()
    If '$IsObject(recorded) Quit
    For i = 0:1:2 {
        Do $$$AssertEquals(rows.%Get(i).checked, recorded.facts.%Get(i).name, "row " _ i _ " is named as the shape served the fact")
        Do $$$AssertEquals(rows.%Get(i).mark, "matches", "row " _ i _ " matches the README")
    }
    Do $$$AssertEquals(rows.%Get(0).checked, ##class(OcuDocket.Text.Renderer).Render("storm-warning.start.name"), "the first row is the start")
    Do $$$AssertEquals(rows.%Get(1).checked, ##class(OcuDocket.Text.Renderer).Render("storm-warning.length.name"), "the second is the length")
    Do $$$AssertEquals(rows.%Get(2).checked, ##class(OcuDocket.Text.Renderer).Render("storm-warning.highest.name"), "the third is the highest humidity")
    Do $$$AssertEquals(rows.%Get(0).now, figures.%Get("humid-period.start"), "the start now is the README's instant")
    Do $$$AssertEquals(rows.%Get(0).expected, figures.%Get("humid-period.start"), "and its expected value")
    Do $$$AssertEquals(rows.%Get(1).now.value, figures.%Get("humid-period.hours") _ "", "the length's now value is the README's hours")
    Do $$$AssertEquals(rows.%Get(1).expected.value, figures.%Get("humid-period.hours") _ "", "and its expected value")
    Do $$$AssertEquals(rows.%Get(1).expected.text, rows.%Get(1).now.text, "the same words")
    Do $$$AssertEquals(rows.%Get(2).now.value, figures.%Get("humid-period.highest") _ "", "the highest now value is the README's")
    Do $$$AssertEquals(rows.%Get(2).expected.value, figures.%Get("humid-period.highest") _ "", "and its expected value")
    Do $$$AssertEquals(rows.%Get(2).expected.text, rows.%Get(2).now.text, "the same words")
    Do $$$AssertEquals(rows.%Get(1).now.text, recorded.facts.%Get(1).figure.text, "the text is the shape's figure text")
    Do $$$AssertEquals(..LiveText(answer), ..LiveText($ClassMethod(..#Area, "Payload")), "live is the reading Payload serves")
}

/// (b) The rule is the settings of the install: the threshold, the shortest period and the storm look-ahead, as figures with their
/// texts.
Method TestTheRuleIsTheSettingsOfTheInstall()
{
    If '..Guard() Quit
    Set context = ..Loaded()
    Set rule = $ClassMethod(..#Area, "TaskCheck", context).rule
    Set threshold = context.Settings.%Get($Parameter("OcuDocket.Ops.HumidityThresholdSetting", "Key"))
    Set hours = context.Settings.%Get($Parameter("OcuDocket.Ops.ShortestHumidPeriodSetting", "Key"))
    Do $$$AssertNotEquals(threshold, "", "the install holds the threshold setting")
    Do $$$AssertEquals(rule.threshold.value, threshold, "the threshold's value is the setting")
    Do $$$AssertEquals(rule.threshold.text, ##class(OcuDocket.Text.Formatter).Humidity(threshold), "and its text")
    Do $$$AssertEquals(rule.hours.value, hours, "the hours' value is the setting")
    Do $$$AssertEquals(rule.hours.text, $ClassMethod(..#Area, "HoursText", hours), "and its text")
    Set lookAhead = context.Settings.%Get($Parameter("OcuDocket.Ops.StormLookAheadSetting", "Key"))
    Do $$$AssertNotEquals(lookAhead, "", "the install holds the storm look-ahead setting")
    Do $$$AssertEquals(rule.lookAhead.value, lookAhead, "the look-ahead's value is the setting")
    Do $$$AssertEquals(rule.lookAhead.text, $ClassMethod(..#Area, "HoursText", lookAhead), "and its text")
}

/// (c) On other data (another as-of date) nothing is compared: the other-data sentence, the three rows with no expected value
/// and no mark, and a task check that needs no humidity.json.
Method TestOtherDataComparesNothing()
{
    If '..Guard() Quit
    Set context = ..Loaded()
    Set context.AsOf = "2026-12-14"
    Set check = $ClassMethod(..#Area, "TaskCheck", context).check
    Do $$$AssertNotTrue(check.compared, "it did not compare")
    Do $$$AssertEquals(check.notCompared, ##class(OcuDocket.Text.Renderer).Render("checks.task.other-data", {"date":(##class(OcuDocket.Text.Formatter).Date(##class(OcuDocket.Core.Config).#DefaultAsOf))}), "the other-data sentence")
    If '$$$AssertEquals(check.rows.%Size(), 3, "three rows") Quit
    For i = 0:1:2 {
        Set row = check.rows.%Get(i)
        Do $$$AssertTrue(row.%IsDefined("now"), "row " _ i _ " has its value now")
        Do $$$AssertEquals(row.%IsDefined("expected") + row.%IsDefined("mark"), 0, "row " _ i _ " has no expected value and no mark")
    }
}

/// (d) With no listed recorded warning, CheckRows gives no row: no warning at all, a failed recorded one, and one of the weather
/// source. A recorded one that is confirmed gives its rows.
Method TestNoListedRecordedWarningGivesNoRow()
{
    If '..Guard() Quit
    Set recorded = ..Recorded()
    If '$IsObject(recorded) Quit
    Set figures = {}
    Do $$$AssertEquals($ClassMethod(..#Area, "CheckRows", [], figures, {}).%Size(), 0, "no warning gives no row")
    Do $$$AssertEquals($ClassMethod(..#Area, "CheckRows", [(..Warning(recorded, "recorded-sample", "failed"))], figures, {}).%Size(), 0, "a failed recorded warning gives none")
    Do $$$AssertEquals($ClassMethod(..#Area, "CheckRows", [(..Warning(recorded, "weather-source", "open"))], figures, {}).%Size(), 0, "a warning of the weather source gives none")
    Do $$$AssertEquals($ClassMethod(..#Area, "CheckRows", [(..Warning(recorded, "recorded-sample", "confirmed"))], figures, {}).%Size(), 3, "a confirmed recorded one gives its three rows")
    Set both = [(..Warning(recorded, "recorded-sample", "failed")), (..Warning(recorded, "weather-source", "open")), (..Warning(recorded, "recorded-sample", "open"))]
    Do $$$AssertEquals($ClassMethod(..#Area, "CheckRows", both, figures, {}).%Size(), 3, "the first listed recorded warning is the one that gives them")
}

/// (e) A soft goods block gives a fourth row: its groups named, its units and value as one figure; its expected figure comes only
/// when both figures of soft-goods.json are given.
Method TestASoftGoodsBlockGivesAFourthRow()
{
    If '..Guard() Quit
    Set recorded = ..Recorded()
    If '$IsObject(recorded) Quit
    Set area = ..#Area
    Set warning = ..Warning(recorded, "recorded-sample", "open")
    Do warning.%Set("softGoods", ..Block(["Cookies", "Candy", "Pasta"]))
    Set none = $ClassMethod(area, "CheckRows", [(warning)], {}, {})
    If '$$$AssertEquals(none.%Size(), 4, "four rows") Quit
    Set row = none.%Get(3)
    Do $$$AssertEquals(row.checked, ..Exposed("Cookies, Candy " _ ..And() _ " Pasta"), "the groups are joined with a comma and, before the last, and")
    Do $$$AssertEquals(row.now.text, ..Worth(7, "1234.50"), "its figure is the units and the value")
    Do $$$AssertEquals(row.now.value, "7|1234.50", "its value holds both")
    Do $$$AssertEquals(row.%IsDefined("expected"), 0, "with no soft-goods.json it has no expected figure")
    Set one = $ClassMethod(area, "CheckRows", [(warning)], {}, {"soft-goods.units":7})
    Do $$$AssertEquals(one.%Get(3).%IsDefined("expected"), 0, "with one of its two figures it has none")
    Set both = $ClassMethod(area, "CheckRows", [(warning)], {}, {"soft-goods.units":7, "soft-goods.value":"1234.5"})
    Do $$$AssertEquals(both.%Get(3).expected.value, "7|1234.50", "with both it has the expected figure, the value written with its cents")
    Do $$$AssertEquals(both.%Get(3).expected.text, row.now.text, "in the same words")
    Do warning.%Set("softGoods", ..Block(["Cookies", "Candy"]))
    Do $$$AssertEquals($ClassMethod(area, "CheckRows", [(warning)], {}, {}).%Get(3).checked, ..Exposed("Cookies " _ ..And() _ " Candy"), "two groups are joined with and")
    Do warning.%Set("softGoods", ..Block(["Cookies"]))
    Do $$$AssertEquals($ClassMethod(area, "CheckRows", [(warning)], {}, {}).%Get(3).checked, ..Exposed("Cookies"), "one group stands alone")
    Do warning.%Set("softGoods", {"sentence":"A block.", "units":{"text":"1 unit", "value":"1"}, "value":{"text":"$5.00", "value":"5.00"}, "groups":[{"name":"Cookies", "units":{"text":"1 unit", "value":"1"}, "value":{"text":"$5.00", "value":"5.00"}}]})
    Set single = $ClassMethod(area, "CheckRows", [(warning)], {}, {}).%Get(3).now.text
    Do $$$AssertEquals(single, ..Worth(1, "5.00"), "one unit is written with the catalog's singular")
    Do $$$AssertNotEquals(single, ..Worth(2, "5.00"), "which is not the plural")
}

/// The highest row's now and expected figures are rounded down to a whole percent, from the fact's value, with the values
/// untouched, whatever text the served fact carries; with no figures the row still reads its now figure rounded down.
Method TestTheHighestRowIsRoundedDown()
{
    If '..Guard() Quit
    Set recorded = ..Recorded()
    If '$IsObject(recorded) Quit
    Set area = ..#Area
    Set warning = ..Warning(recorded, "recorded-sample", "open")
    Do warning.facts.%Get(2).%Set("figure", {"text":"fact-text", "value":"95.6"})
    Set rows = $ClassMethod(area, "CheckRows", [(warning)], {"humid-period.start":"2030-01-02T03:00:00Z", "humid-period.hours":7, "humid-period.highest":"95.6"}, {})
    Set row = rows.%Get(2)
    Do $$$AssertEquals(row.now.text, "95%", "now reads 95%")
    Do $$$AssertEquals(row.now.value, "95.6", "and keeps its value")
    Do $$$AssertEquals(row.expected.text, "95%", "expected reads 95%")
    Do $$$AssertEquals(row.expected.value, "95.6", "and keeps its value")
    Do $$$AssertEquals(warning.facts.%Get(2).figure.text, "fact-text", "the warning's own fact is not changed")
    Set none = $ClassMethod(area, "CheckRows", [(warning)], {}, {})
    Do $$$AssertEquals(none.%Get(2).now.text, "95%", "with no figures now still reads 95%")
    Do $$$AssertEquals(none.%Get(2).%IsDefined("expected"), 0, "and has no expected figure")
}

/// (f) A figure of humidity.json that the rows need and the file lacks answers internal, as does a file that is not there.
Method TestAFileWithoutAFigureAnswersInternal()
{
    If '..Guard() Quit
    Set area = ..#Area
    Set full = {"humid-period.start":"2030-01-02T03:00:00Z", "humid-period.hours":7, "humid-period.highest":"95"}
    Do $$$AssertEquals($ClassMethod(area, "RequireFigures", full).%ToJSON(), full.%ToJSON(), "a file with the three figures is given as it is")
    Set cases = $ListBuild("", "{}", "{""humid-period.hours"":7,""humid-period.highest"":""95""}", "{""humid-period.start"":""x"",""humid-period.highest"":""95""}", "{""humid-period.start"":""x"",""humid-period.hours"":7}")
    For i = 1:1:$ListLength(cases) {
        Set text = $List(cases, i)
        Set code = ""
        Try {
            Do $ClassMethod(area, "RequireFigures", $Select(text = "": "", 1: {}.%FromJSON(text)))
        } Catch exception {
            If exception.%IsA("OcuDocket.Api.CodedError") Set code = exception.Code
        }
        Do $$$AssertEquals(code, "internal", "case " _ i _ " answers internal")
    }
}

/// (g) The rule falls back to the setting declarations' defaults when the context holds no record, and the record wins when it is
/// there; a single hour is written in the singular.
Method TestTheRuleFallsBackToTheDefaults()
{
    If '..Guard() Quit
    Set area = ..#Area
    Set context = ..Loaded()
    Set context.Settings = {}
    Set rule = $ClassMethod(area, "Rule", context)
    Set threshold = $Parameter("OcuDocket.Ops.HumidityThresholdSetting", "Default")
    Set hours = $Parameter("OcuDocket.Ops.ShortestHumidPeriodSetting", "Default")
    Do $$$AssertEquals(rule.threshold.value, threshold, "the threshold is its declaration's default")
    Do $$$AssertEquals(rule.threshold.text, ##class(OcuDocket.Text.Formatter).Humidity(threshold), "in the formatter's words")
    Do $$$AssertEquals(rule.hours.value, hours, "the hours are their declaration's default")
    Do $$$AssertEquals(rule.hours.text, ..Hours(hours), "in the catalog's words")
    Set context.Settings = {"humidity-threshold":"75", "shortest-humid-period":"1"}
    Set rule = $ClassMethod(area, "Rule", context)
    Do $$$AssertEquals(rule.threshold.text, ##class(OcuDocket.Text.Formatter).Humidity("75"), "a record of the threshold wins")
    Do $$$AssertEquals(rule.threshold.value, "75", "with its value")
    Do $$$AssertEquals(rule.hours.text, ..Hours(1), "a record of the hours wins, in the singular")
    Do $$$AssertEquals(rule.hours.value, "1", "with its value")
    Do $$$AssertEquals(rule.lookAhead.value, $Parameter("OcuDocket.Ops.StormLookAheadSetting", "Default"), "the look-ahead is its declaration's default when the record has none")
    Do $$$AssertEquals(rule.lookAhead.text, ..Hours($Parameter("OcuDocket.Ops.StormLookAheadSetting", "Default")), "in the catalog's words")
    Set context.Settings = {"storm-look-ahead":"72"}
    Set rule = $ClassMethod(area, "Rule", context)
    Do $$$AssertEquals(rule.lookAhead.text, ..Hours(72), "a record of the look-ahead wins")
    Do $$$AssertEquals(rule.lookAhead.value, "72", "with its value")
}

/// (h) The call through the router answers 200 with {check, live, rule} in the envelope.
Method TestTheCallAnswersTheTaskCheckInTheEnvelope()
{
    If '..Guard() Quit
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/humidity/task-check", "GET", .httpStatus, .contentType)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", "the status is 200: " _ httpStatus)
    Set envelope = {}.%FromJSON(body)
    Set data = envelope.data
    Do $$$AssertEquals(data.check.task, 3, "task 3")
    Do $$$AssertEquals(data.check.rows.%Size(), 3, "three rows")
    Do $$$AssertTrue(data.%IsDefined("live") && data.%IsDefined("rule"), "with live and rule")
}

/// (i) The answer's live part is the live reading of the payload it answers from, and null when the payload has none.
Method TestTheLivePartIsThePayloadsReading()
{
    If '..Guard() Quit
    Set context = ..Loaded()
    Set warnings = $ClassMethod(..#Area, "Warnings")
    Set reading = {"source":"weather-source", "marker":"live-part"}
    Set withLive = $ClassMethod(..#Area, "TaskCheck", context, {"live":(reading), "warnings":(warnings)})
    Do $$$AssertEquals(withLive.%GetTypeOf("live"), "object", "a payload with a reading gives a live object")
    Do $$$AssertEquals(withLive.live.marker, "live-part", "and it is that reading")
    Set without = $ClassMethod(..#Area, "TaskCheck", context, {"live":null, "warnings":(warnings)})
    Do $$$AssertEquals(without.%GetTypeOf("live"), "null", "a payload with no reading gives live null")
    Do $$$AssertEquals(without.check.rows.%Size(), 3, "and the rows come from the payload's warnings")
}

/// (j) Through TaskCheck on the install's context, which compares and whose expected/ folder holds soft-goods.json, a recorded
/// warning with a soft goods block gives four rows: the three facts still match the README, and the fourth names the groups, holds
/// the block's own figure and has the README answer worked from the file's two figures (units and value, as ExposedFigure writes
/// them), read through Api.Marks.Expected.
Method TestASoftGoodsBlockThroughTheCheckHasTheReadmeAnswerOfItsFile()
{
    If '..Guard() Quit
    Set context = ..Loaded()
    Set recorded = ..Recorded()
    If '$IsObject(recorded) Quit
    Set warning = ..Warning(recorded, "recorded-sample", "open")
    Do warning.%Set("softGoods", ..Block(["Cookies", "Candy"]))
    Set answer = "", code = ""
    Try {
        Set answer = $ClassMethod(..#Area, "TaskCheck", context, {"live":null, "warnings":[(warning)]})
    } Catch exception {
        Set code = $Select(exception.%IsA("OcuDocket.Api.CodedError"): exception.Code, 1: exception.DisplayString())
    }
    If '$$$AssertEquals(code, "", "the call answers with a soft goods block") Quit
    Set check = answer.check
    Do $$$AssertTrue(check.compared, "it compared")
    If '$$$AssertEquals(check.rows.%Size(), 4, "four rows") Quit
    For i = 0:1:2 {
        Do $$$AssertEquals(check.rows.%Get(i).mark, "matches", "row " _ i _ " still matches the README")
    }
    Set stated = ##class(OcuDocket.Api.Marks).Expected(["soft-goods"], context).%Get("soft-goods")
    If '$$$AssertTrue($IsObject(stated), "the install's folder holds soft-goods.json") Quit
    Set units = stated.%Get("soft-goods.units")
    Set value = ##class(OcuDocket.Text.Formatter).MoneyFigure(stated.%Get("soft-goods.value")).value
    Set row = check.rows.%Get(3)
    Do $$$AssertEquals(row.checked, ..Exposed("Cookies " _ ..And() _ " Candy"), "the fourth row names the groups")
    Do $$$AssertEquals(row.now.value, "7|1234.50", "and holds the block's units and value")
    If '$$$AssertTrue(row.%IsDefined("expected"), "with soft-goods.json it has a README answer") Quit
    Do $$$AssertEquals(row.expected.value, units _ "|" _ value, "worked from the file's two figures")
    Do $$$AssertEquals(row.expected.text, ..Worth(units, value), "in the catalog's words")
}

}
