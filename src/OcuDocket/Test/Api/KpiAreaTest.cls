/// Pins OcuDocket.Api.Kpi and OcuDocket.Api.Marks on an installed instance of the install tier (never on a development slot), with
/// the KPIs of Test.Product.KpiFixture and the step list "0 1" (put back after): with step 1 off, so that no KPI is declared, both calls answer an empty
/// list and send nothing; with the fixture loaded the list holds one Kpi for each declaration in grid order, each with the fields
/// of the contract, its figure equal to the cube's MDX value, the share's rows with their counts and the catalog's no-value text for
/// a total of 0; the task checks hold the tasks in ascending order with a mark for each row (matches, then changed once an action
/// has been applied, differs when the README has no answer) and, on other data, no expected value or mark and the catalog's line;
/// two declarations of one task make one check, in ascending order of the task; one call sends one request to the KPI reader.
/// The fixture, the probe declaration and the action record are put back after.
///
/// The tests assert on the fixture's own KPIs and tasks (the ids OcuZzKpi..., the tasks of the fixture) and never on the whole
/// list, so that a real KPI declaration beside them does not break them: the fixture applies and builds the loaded real
/// declarations first (KpiFixture.Declared). The one test of an empty answer switches step 1 off for its calls, so that no
/// declaration is loaded, and puts "0 1" back; every test starts with "0 1".
Class OcuDocket.Test.Api.KpiAreaTest Extends %UnitTest.TestCase
{

Property Loaded As %Boolean [ InitialExpression = 0 ];

/// A second declaration of the fixture's count task (KpiFixture's LotsTask, 902), placed before every fixture declaration in the
/// grid. It reuses the fixture's KPIs OcuZzKpiNone and OcuZzKpiNothing, so it defines nothing.
Parameter Probe = "OcuDocket.Test.Api.ZzKpiTaskProbe";

XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.KpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KpiName = "OcuZzKpiNone";
    Parameter CubeName = "OcuZzKpi";
    Parameter Measure = "LotCount";
    Parameter TotalKpiName = "OcuZzKpiNothing";
    Parameter CatalogKeys = "zzkpi.none";
    Parameter GridPlace = 5;
    Parameter Task = 902;
    }
}

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketKpiAreaSteps, ^||OcuDocketKpiAreaApplied
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketKpiAreaSteps = ^OcuDocket.Config("steps")
    If $Data(^OcuDocket.State("actionApplied")) Set ^||OcuDocketKpiAreaApplied = ^OcuDocket.State("actionApplied")
    Set ^OcuDocket.Config("steps") = "0 1"
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Probe)
    Do ##class(OcuDocket.Test.Product.KpiFixture).Unload()
    If $Data(^||OcuDocketKpiAreaSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketKpiAreaSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    If $Data(^||OcuDocketKpiAreaApplied) {
        Set ^OcuDocket.State("actionApplied") = ^||OcuDocketKpiAreaApplied
    } Else {
        Kill ^OcuDocket.State("actionApplied")
    }
    Kill ^||OcuDocketKpiAreaSteps, ^||OcuDocketKpiAreaApplied
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Kill ^OcuDocket.State("actionApplied")
    Quit $$$OK
}

/// Loads the fixture unless it is loaded.
Method Need()
{
    If ..Loaded Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.KpiFixture).Load(), "the KPI fixture loads")
    Set ..Loaded = 1
}

/// Takes the fixture away.
Method None()
{
    Do ##class(OcuDocket.Test.Product.KpiFixture).Unload()
    Set ..Loaded = 0
}

/// The data of the enveloped answer of the route.
ClassMethod Answer(method As %String) As %DynamicArray
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", method)
    Quit {}.%FromJSON(body).data
}

/// The task check of the task in the data.
ClassMethod TaskOf(data As %DynamicArray, task As %Integer) As %DynamicObject
{
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .check) {
        If check.task = task Quit
    }
    Quit $Select($IsObject($Get(check)) && (check.task = task): check, 1: "")
}

/// The marks of the rows of a task check, comma separated.
ClassMethod Marks(check As %DynamicObject) As %String
{
    Set marks = "", iterator = check.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set marks = marks _ $Select(marks = "": "", 1: ",") _ row.%Get("mark", "-")
    }
    Quit marks
}

/// The ids of the fixture's own Kpis in the data (those of the ids that start with OcuZzKpi), comma separated, in the order the
/// answer holds them.
ClassMethod Ids(data As %DynamicArray) As %String
{
    Set ids = "", iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .kpi) {
        If $Extract(kpi.id, 1, 8) = "OcuZzKpi" Set ids = ids _ $Select(ids = "": "", 1: ",") _ kpi.id
    }
    Quit ids
}

/// The Kpi of the id in the data, or an empty string.
ClassMethod KpiOf(data As %DynamicArray, id As %String) As %DynamicObject
{
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .kpi) {
        If kpi.id = id Quit
    }
    Quit $Select($IsObject($Get(kpi)) && (kpi.id = id): kpi, 1: "")
}

/// The task of the fixture's share declaration and of its count declaration.
ClassMethod ShareTask() As %Integer
{
    Quit $Parameter("OcuDocket.Test.Product.KpiFixture", "ShareTask")
}

ClassMethod LotsTask() As %Integer
{
    Quit $Parameter("OcuDocket.Test.Product.KpiFixture", "LotsTask")
}

/// Whether the tasks of the data are in ascending order, each once.
ClassMethod Ascending(data As %DynamicArray) As %Boolean
{
    Set last = "", ascending = 1, iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .check) {
        If (last '= "") && ('(check.task > last)) Set ascending = 0
        Set last = check.task
    }
    Quit ascending
}

/// The number of requests that the production holds for the KPI reader item.
ClassMethod ReaderMessages() As %Integer
{
    Set row = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) n FROM Ens.MessageHeader WHERE TargetConfigName = ?", $Parameter("OcuDocket.Ops.KpiReaderItem", "ItemName"))
    Do row.%Next()
    Quit +row.n
}

/// With step 1 off no KPI declaration is loaded, the real ones included, so both calls answer empty and send nothing to the
/// reader. The list of steps is "0 1" again after, also when an assertion throws.
Method TestWithNoKpiDeclaredBothCallsAnswerEmptyAndSendNothing()
{
    Do ..None()
    Set failure = ""
    Try {
        Set ^OcuDocket.Config("steps") = "0"
        Do ..AssertNothingDeclared()
    } Catch exception {
        Set failure = exception
    }
    Set ^OcuDocket.Config("steps") = "0 1"
    If $IsObject(failure) Throw failure
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.KpiFixture).Declared(), "the loaded declarations apply with step 1 on")
}

/// The assertions of the no-declaration test, under the step list "0".
Method AssertNothingDeclared()
{
    Set before = ..ReaderMessages()
    Do $$$AssertEquals(##class(OcuDocket.Api.Kpi).Declarations(0).%Size(), 0, "no KPI declaration is loaded")
    Set list = ..Answer("List"), checks = ..Answer("TaskChecks")
    Do $$$AssertEquals(list.%Size() + checks.%Size(), 0, "both answers are empty")
    Do $$$AssertEquals(..ReaderMessages(), before, "and no request reached the KPI reader")
    Do $$$AssertEquals(..Ids(list), "", "none of them is a fixture KPI")
    Do $$$AssertEquals(..TaskOf(checks, ..ShareTask()), "", "the share task is not checked")
    Do $$$AssertEquals(..TaskOf(checks, ..LotsTask()), "", "nor is the count task")
    Set before = ..ReaderMessages()
    Do ##class(OcuDocket.Api.Kpi).Gather([], .values)
    Do $$$AssertEquals(values.%ToJSON() _ "|" _ (..ReaderMessages() - before), "{}|0", "a call that reads nothing sends nothing")
}

Method TestTheListHoldsEveryDeclarationInGridOrder()
{
    Do ..Need()
    Set data = ..Answer("List")
    Do $$$AssertEquals(..Ids(data), "OcuZzKpiShare,OcuZzKpiLots,OcuZzKpiNone", "one Kpi for each fixture declaration, by grid place")
    Set allowed = ",id,name,figure,units,setting,rows,definition,", required = $ListBuild("id", "name", "figure", "units", "definition")
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .kpi) {
        If $Extract(kpi.id, 1, 8) '= "OcuZzKpi" Continue
        Set fields = kpi.%GetIterator()
        While fields.%GetNext(.field) {
            Do $$$AssertTrue(allowed [ ("," _ field _ ","), kpi.id _ " has only fields of the contract: " _ field)
        }
        For i = 1:1:$ListLength(required) {
            Do $$$AssertTrue(kpi.%IsDefined($ListGet(required, i)), kpi.id _ " has " _ $ListGet(required, i))
        }
        Do $$$AssertEquals(kpi.figure.%GetTypeOf("text") _ kpi.figure.%GetTypeOf("value"), "stringstring", kpi.id _ "'s figure is text and value, both strings")
        Do $$$AssertTrue(kpi.definition.%IsDefined("counted") && kpi.definition.%IsDefined("against") && kpi.definition.%IsDefined("leftOut"), kpi.id _ " has its three terms")
    }
}

Method TestAFigureEqualsTheCubesValue()
{
    Do ..Need()
    Set fixture = "OcuDocket.Test.Product.KpiFixture"
    Set data = ..Answer("List")
    Set lots = ..KpiOf(data, "OcuZzKpiLots")
    Do $$$AssertEquals(lots.figure.value, $ClassMethod(fixture, "MdxValue"), "the count's value is the cube's")
    Do $$$AssertEquals(lots.figure.text, ##class(OcuDocket.Text.Formatter).Number($ClassMethod(fixture, "MdxValue")), "its text is the formatter's")
    Do $$$AssertEquals(lots.units, ##class(OcuDocket.Text.Renderer).Render("zzkpi.lots.units"), "its units are the catalog's")
    Do $$$AssertEquals(lots.name, ##class(OcuDocket.Text.Renderer).Render("zzkpi.lots.name"), "so is its name")
    Set terms = ##class(OcuDocket.Text.Renderer).Render("zzkpi.lots.counted") _ "|" _ ##class(OcuDocket.Text.Renderer).Render("zzkpi.lots.against") _ "|" _ ##class(OcuDocket.Text.Renderer).Render("zzkpi.lots.left-out")
    Do $$$AssertEquals(lots.definition.counted _ "|" _ lots.definition.against _ "|" _ lots.definition.leftOut, terms, "and so are its definition's three terms")
    Do $$$AssertEquals(lots.rows.%Size(), $ClassMethod(fixture, "Parts").%Size(), "it has a row for each part")
    Do $$$AssertEquals(lots.rows.%Get(2).value.value, $ClassMethod(fixture, "MdxValue", "LotCount", $ClassMethod(fixture, "PartFilter", lots.rows.%Get(2).name)), "a row's value is the cube's")
    Do $$$AssertEquals(lots.%IsDefined("setting"), 0, "a KPI whose catalog has no line has no setting")
    Set share = ..KpiOf(data, "OcuZzKpiShare")
    Set shareFigure = ##class(OcuDocket.Text.Formatter).ShareFigure($ClassMethod(fixture, "MdxValue", "LotCount", $Parameter(fixture, "PartFilter")), $ClassMethod(fixture, "MdxValue"))
    Do $$$AssertEquals(share.figure.%ToJSON(), shareFigure.%ToJSON(), "the share is worked from the two raw values")
}

Method TestTheShareRowsCarryTheirTwoCounts()
{
    Do ..Need()
    Set fixture = "OcuDocket.Test.Product.KpiFixture"
    Set share = ..KpiOf(..Answer("List"), "OcuZzKpiShare")
    Set parts = $ClassMethod(fixture, "Parts")
    Do $$$AssertEquals(share.rows.%Size(), parts.%Size(), "a row for each part")
    For i = 0:1:parts.%Size() - 1 {
        Set row = share.rows.%Get(i)
        Set whole = $ClassMethod(fixture, "MdxValue", "LotCount", $ClassMethod(fixture, "PartFilter", parts.%Get(i)))
        Set part = $Select($ClassMethod(fixture, "PartFilter", parts.%Get(i)) = $Parameter(fixture, "PartFilter"): whole, 1: 0)
        Do $$$AssertEquals(row.name, parts.%Get(i), "row " _ i _ " is " _ parts.%Get(i))
        Do $$$AssertEquals(row.counts.count.value _ "/" _ row.counts.total.value, part _ "/" _ whole, row.name _ " has its two counts")
        Do $$$AssertEquals(row.counts.share.%ToJSON(), row.value.%ToJSON(), row.name _ "'s share is its value")
        Do $$$AssertEquals(row.value.%ToJSON(), ##class(OcuDocket.Text.Formatter).ShareFigure(part, whole).%ToJSON(), row.name _ "'s share is worked from them")
    }
}

Method TestAShareWhoseTotalIsZeroIsTheCatalogsNoValueText()
{
    Do ..Need()
    Set none = ..KpiOf(..Answer("List"), "OcuZzKpiNone")
    Do $$$AssertEquals(none.id, "OcuZzKpiNone", "the third Kpi is the one with a total of 0")
    Do $$$AssertEquals(none.figure.text, ##class(OcuDocket.Text.Renderer).Render("kpis.share.no-value"), "its figure is the no-value text")
    Do $$$AssertEquals(none.figure.value, "", "with no value")
}

/// The product's 500 (a KPI with no value) reaches Answer as {"noValue": true} in place of the entries. A share serves the
/// catalog's no-value text, with a no-value row for each member of its total when its count has no value and for each member of
/// its count when its total has none; a KPI that is not a share answers internal, and never the raw error.
Method TestAKpiThatTheProductHasNoValueForNeverReachesTheAnswerAsARawError()
{
    Do ..Need()
    Set fixture = "OcuDocket.Test.Product.KpiFixture"
    Set share = $Parameter(fixture, "Share"), lots = $Parameter(fixture, "Lots")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "the context loads")
    Set none = ##class(OcuDocket.Text.Renderer).Render("kpis.share.no-value")
    Set one = [{"label":"kpi", "value":"5"}], members = [{"label":"MEMBER-A", "value":"3"}, {"label":"MEMBER-B", "value":"2"}]
    Set gone = {"noValue":true}
    Set values = {"OcuZzKpiShare|":(one), "OcuZzKpiShare|part":(members), "OcuZzKpiAll|":(gone), "OcuZzKpiAll|part":(gone)}
    Set kpi = $ClassMethod(share, "Answer", values, context)
    Do $$$AssertEquals(kpi.figure.text _ "|" _ kpi.figure.value, none _ "|", "a share whose total has no value is the no-value text")
    Do $$$AssertEquals(kpi.rows.%Size(), 2, "its rows are still there")
    For i = 0:1:1 {
        Do $$$AssertEquals(kpi.rows.%Get(i).value.text _ "|" _ kpi.rows.%Get(i).value.value, none _ "|", "row " _ i _ " has no value either")
    }
    Set checkRows = $ClassMethod(share, "CheckRows", values, context)
    Do $$$AssertEquals(checkRows.%Get(0).now.text, none, "and so does the share's check row")
    Set values = {"OcuZzKpiShare|":(gone), "OcuZzKpiShare|part":(gone), "OcuZzKpiAll|":([{"label":"kpi", "value":"8"}]), "OcuZzKpiAll|part":(members)}
    Set kpi = $ClassMethod(share, "Answer", values, context)
    Do $$$AssertEquals(kpi.figure.text, none, "a share whose count has no value is the no-value text")
    Do $$$AssertEquals(kpi.rows.%Size(), 2, "with one row for each member of its total")
    For i = 0:1:1 {
        Do $$$AssertEquals(kpi.rows.%Get(i).name _ "|" _ kpi.rows.%Get(i).value.text _ "|" _ kpi.rows.%Get(i).value.value, members.%Get(i).label _ "|" _ none _ "|", "row " _ i _ " is its member, with no value")
    }
    Set values = {"OcuZzKpiLots|":(gone), "OcuZzKpiLots|part":(gone)}
    Set code = ""
    Try {
        Set kpi = $ClassMethod(lots, "Answer", values, context)
    } Catch exception {
        Set code = $Select(exception.Name = "OcuDocket.Api.CodedError": exception.Code, 1: "other: " _ exception.DisplayString())
    }
    Do $$$AssertEquals(code, "internal", "a KPI that is not a share and has no value answers internal")
}

Method TestTheSettingIsTheCatalogsLineWithTheSettings()
{
    Do ..Need()
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    Do $$$AssertStatusOK(sc, "the context loads")
    Set share = ..KpiOf(..Answer("List"), "OcuZzKpiShare")
    Do $$$AssertEquals(share.setting, ##class(OcuDocket.Text.Renderer).Render("zzkpi.share.line", context.Settings), "the setting is the line with the settings in it")
    Set days = context.Settings.%Get("minimum-days")
    Do $$$AssertTrue(days '= "", "the minimum days setting has a value")
    Do $$$AssertTrue(share.setting [ days, "and holds the minimum days")
}

Method TestAShareAnswerOfTheREADMEIsRoundedLikeTheTile()
{
    Do ..Need()
    Set figure = $ClassMethod(##class(OcuDocket.Test.Product.KpiFixture).#Share, "ExpectedFigureOf", "62.46")
    Do $$$AssertEquals(figure.text, "62.5%", "the text has one decimal")
    Do $$$AssertEquals(figure.value, "62.5", "and so does the value that is compared")
}

Method TestTheTaskChecksHoldTheTasksInOrderWithTheirMarks()
{
    Do ..Need()
    Set data = ..Answer("TaskChecks")
    Do $$$AssertTrue(..Ascending(data), "the tasks are in ascending order")
    Set share = ..TaskOf(data, ..ShareTask()), lots = ..TaskOf(data, ..LotsTask())
    Do $$$AssertTrue($IsObject(share) && $IsObject(lots), "the fixture's two tasks are checked")
    Do $$$AssertTrue(share.task < lots.task, "the share task comes before the count task")
    Set types = "", iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .check) {
        Set types = types _ $Select(check.%GetTypeOf("task") = "number": "", 1: check.task _ " ")
    }
    Do $$$AssertEquals(types, "", "every task is a number, whatever other tasks are declared beside the fixture's")
    Do $$$AssertEquals(share.compared, 1, "the supplied default is compared")
    Do $$$AssertEquals(share.%GetTypeOf("compared"), "boolean", "compared is a boolean")
    Do $$$AssertEquals(share.%IsDefined("notCompared"), 0, "and has no notCompared")
    Set marks = ..Marks(share)
    Do $$$AssertEquals(marks, "matches" _ $Replace($Justify("", ##class(OcuDocket.Test.Product.KpiFixture).Parts().%Size()), " ", ",matches"), "every row of the share task matches")
    Set want = "matches"
    For i = 1:1:##class(OcuDocket.Test.Product.KpiFixture).Parts().%Size() {
        Set want = want _ "," _ $Select(i = 3: "differs", 1: "matches")
    }
    Do $$$AssertEquals(..Marks(lots), want, "every row of the count task matches but the third part's, the KPI's own row included")
    Do $$$AssertEquals(lots.rows.%Get(3).mark, "differs", "the third part")
    Do $$$AssertEquals(lots.rows.%Get(3).expected.value, lots.rows.%Get(3).now.value + 1, "its expected value is the README's")
    Do $$$AssertEquals(lots.rows.%Get(0).checked, ##class(OcuDocket.Text.Renderer).Render("zzkpi.lots.name"), "the first row is the KPI")
    Do $$$AssertEquals(lots.rows.%Get(0).now.value, ##class(OcuDocket.Test.Product.KpiFixture).MdxValue(), "with the cube's value")
}

/// A declaration that does not override ExpectedOf (the fixture's tasks) gets the plain lookup as the README answer of each row: the
/// declaration's ExpectedFigureOf of the owner's figure that the row's key names, or none when the figures lack the key. Both the
/// hook and the answer of the route are compared with that lookup.
Method TestTheDefaultOfTheExpectedHookIsTheLookupOfTheTaskCheck()
{
    Do ..Need()
    Set fixture = "OcuDocket.Test.Product.KpiFixture"
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    Set context.Settings = {}
    Set owner = $Parameter($Parameter(fixture, "Share"), "ExpectedOwner")
    Set figures = ##class(OcuDocket.Api.Marks).Expected([(owner)], context).%Get(owner)
    Do $$$AssertTrue($IsObject(figures), "the fixture's README figures are read")
    Do ##class(OcuDocket.Api.Kpi).Gather(##class(OcuDocket.Api.Kpi).Declarations(1), .values)
    Set data = ..Answer("TaskChecks")
    Set rowsSeen = 0
    For pair = $ListBuild(..ShareTask(), $Parameter(fixture, "Share")), $ListBuild(..LotsTask(), $Parameter(fixture, "Lots")) {
        Set class = $ListGet(pair, 2), served = ..TaskOf(data, $ListGet(pair, 1))
        Do $$$AssertEquals(##class(%Dictionary.CompiledMethod).%OpenId(class _ "||ExpectedOf").Origin, "OcuDocket.Ops.KpiDeclaration", class _ " does not override ExpectedOf")
        Set rows = $ClassMethod(class, "CheckRows", values, context), iterator = rows.%GetIterator()
        While iterator.%GetNext(.index, .row) {
            Set rowsSeen = rowsSeen + 1
            Set before = $Select(figures.%IsDefined(row.expectedKey): $ClassMethod(class, "ExpectedFigureOf", figures.%Get(row.expectedKey) _ ""), 1: "")
            Set hook = $ClassMethod(class, "ExpectedOf", figures, row.expectedKey)
            Do $$$AssertEquals($Select($IsObject(hook): hook.%ToJSON(), 1: "none"), $Select($IsObject(before): before.%ToJSON(), 1: "none"), class _ " row " _ index _ ": the hook gives the lookup's answer")
            Set out = served.rows.%Get(index)
            Do $$$AssertEquals($Select(out.%IsDefined("expected"): out.expected.%ToJSON(), 1: "none"), $Select($IsObject(before): before.%ToJSON(), 1: "none"), class _ " row " _ index _ ": the route serves the lookup's answer")
        }
    }
    Do $$$AssertTrue(rowsSeen > 0, "the fixture's tasks have rows")
    Do $$$AssertEquals($ClassMethod($Parameter(fixture, "Share"), "ExpectedOf", figures, "no-such-key-in-the-readme"), "", "a key the figures lack has no answer")
    Do $$$AssertEquals($ClassMethod($Parameter(fixture, "Share"), "ExpectedOf", "", "zz-share"), "", "figures that are no object have no answer")
}

Method TestADifferingRowIsChangedOnceAnActionHasBeenApplied()
{
    Do ..Need()
    Set ^OcuDocket.State("actionApplied") = 1
    Set lots = ..TaskOf(..Answer("TaskChecks"), ..LotsTask())
    Do $$$AssertEquals(lots.rows.%Get(3).mark, "changed", "the row that differs reads as changed")
    Do $$$AssertEquals(..Marks(lots) [ "differs", 0, "and none differs")
    Do $$$AssertEquals(lots.rows.%Get(1).mark, "matches", "a row that matches still matches")
}

Method TestOnOtherDataNothingIsComparedAndNothingIsMarked()
{
    Do ..Need()
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    Set context.Settings = {}
    Set context.AsOf = "2026-12-14"
    Do $$$AssertEquals(##class(OcuDocket.Api.Marks).Compared(context), 0, "another as-of date is not compared")
    Set rows = [{"checked":"A row", "now":{"text":"8", "value":"8"}, "expected":{"text":"9", "value":"9"}}]
    Set check = ##class(OcuDocket.Api.Marks).Check(7, rows, context)
    Do $$$AssertEquals(check.task, 7, "the task")
    Do $$$AssertEquals(check.compared, 0, "compared is false")
    Do $$$AssertEquals(check.%GetTypeOf("compared"), "boolean", "a boolean")
    Do $$$AssertEquals(check.notCompared, ##class(OcuDocket.Text.Renderer).Render("checks.task.other-data", {"date":(##class(OcuDocket.Text.Formatter).Date(##class(OcuDocket.Core.Config).#DefaultAsOf))}), "it carries the catalog's line")
    Do $$$AssertTrue(check.notCompared [ "Friday, December 11, 2026", "which names the README's date")
    Set row = check.rows.%Get(0)
    Do $$$AssertEquals(row.%IsDefined("expected") + row.%IsDefined("mark"), 0, "the row has no expected value and no mark")
    Do $$$AssertEquals(row.checked _ "|" _ row.now.value, "A row|8", "but it keeps what was checked and its value now")
    Set context.AsOf = ##class(OcuDocket.Core.Config).#DefaultAsOf
    Set context.Dataset = "other"
    Do $$$AssertEquals(##class(OcuDocket.Api.Marks).Compared(context), 0, "another dataset is not compared")
    Set context.Dataset = ##class(OcuDocket.Core.Config).#DefaultDataset
    Set check = ##class(OcuDocket.Api.Marks).Check(7, rows, context)
    Do $$$AssertEquals(check.compared, 1, "the supplied default is compared")
    Do $$$AssertEquals(check.rows.%Get(0).mark, "differs", "and the row that differs is marked")
}

Method TestTheTaskChecksOfAnotherAsOfDateCarryTheCatalogsLine()
{
    Do ..Need()
    New %ocuContext
    Set %ocuContext = ##class(OcuDocket.Core.Context).Recorded()
    Set %ocuContext.Settings = {}
    Set %ocuContext.AsOf = "2026-12-14"
    Do ..AssertNothingCompared(..Answer("TaskChecks"))
}

Method TestTheTaskChecksOfAnotherDatasetCarryTheCatalogsLine()
{
    Do ..Need()
    New %ocuContext
    Set %ocuContext = ##class(OcuDocket.Core.Context).Recorded()
    Set %ocuContext.Settings = {}
    Set %ocuContext.Dataset = "other"
    Do ..AssertNothingCompared(..Answer("TaskChecks"))
}

/// Asserts that the task checks hold the fixture's two tasks and that every task compared nothing: the catalog's line, and no
/// expected value and no mark in any row.
Method AssertNothingCompared(data As %DynamicArray)
{
    Do $$$AssertTrue($IsObject(..TaskOf(data, ..ShareTask())) && $IsObject(..TaskOf(data, ..LotsTask())), "the fixture's tasks are served")
    Set line = ##class(OcuDocket.Text.Renderer).Render("checks.task.other-data", {"date":(##class(OcuDocket.Text.Formatter).Date(##class(OcuDocket.Core.Config).#DefaultAsOf))})
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .check) {
        Do $$$AssertEquals(check.compared, 0, "task " _ check.task _ " compared nothing")
        Do $$$AssertEquals(check.%Get("notCompared"), line, "and says so with the catalog's line")
        Set rows = check.rows.%GetIterator(), plain = 1
        While rows.%GetNext(.rowIndex, .row) {
            If row.%IsDefined("expected") || row.%IsDefined("mark") Set plain = 0
        }
        Do $$$AssertTrue(plain, "task " _ check.task _ " has no expected value and no mark")
    }
}

Method TestARowWithNoReadmeAnswerDiffers()
{
    Do ..Need()
    Do ##class(%File).Delete(##class(OcuDocket.Test.Product.KpiFixture).ExpectedPath())
    Set data = ..Answer("TaskChecks")
    Set every = 1, seen = 0
    For task = ..ShareTask(), ..LotsTask() {
        Set check = ..TaskOf(data, task)
        If '$IsObject(check) Continue
        Set rows = check.rows.%GetIterator()
        While rows.%GetNext(.rowIndex, .row) {
            Set seen = seen + 1
            If row.%IsDefined("expected") || (row.mark '= "differs") Set every = 0
        }
    }
    Do $$$AssertTrue(seen > 0, "the fixture's tasks have rows")
    Do $$$AssertTrue(every, "with no file every row of the fixture's tasks has no expected value and differs")
    Set ..Loaded = 0
}

/// One call reads every KPI it needs in one request to the reader item (U-54: one message pair for each GET).
Method TestOneCallSendsOneRequestToTheReader()
{
    Do ..Need()
    For method = "List", "TaskChecks" {
        Set before = ..ReaderMessages()
        Do ..Answer(method)
        Do $$$AssertEquals(..ReaderMessages() - before, 1, method _ " sends one request to the KPI reader")
    }
}

/// Two declarations of one task make one check that holds the rows of both, in grid order, and the checks stay in ascending order
/// of the task when the grid order differs: the probe declaration of the count task, placed first in the grid, is compiled for
/// the one call and removed again.
Method TestTwoDeclarationsOfOneTaskMakeOneCheckInTaskOrder()
{
    Do ..Need()
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#Probe, $ClassMethod(fixture, "Source", $ClassName(), "ProbeSource", ..#Probe, "", "1"))
    Do $$$AssertStatusOK(sc, "a second declaration of the count task, placed first in the grid, compiles")
    Set data = ..Answer("TaskChecks")
    Do $ClassMethod(fixture, "Remove", ..#Probe)
    Set checks = 0, iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .check) {
        If check.task = ..LotsTask() Set checks = checks + 1
    }
    Do $$$AssertEquals(checks, 1, "the count task has one check")
    Do $$$AssertTrue(..Ascending(data), "the checks are in ascending order of the task, not of the grid")
    Set lots = ..TaskOf(data, ..LotsTask())
    Do $$$AssertEquals(lots.rows.%Size(), 2 + ##class(OcuDocket.Test.Product.KpiFixture).Parts().%Size(), "it holds the probe's row and the count's rows")
    Do $$$AssertEquals(lots.rows.%Get(0).checked, ##class(OcuDocket.Text.Renderer).Render("zzkpi.none.name"), "the probe's row first, by grid place")
}

Method TestADeclarationThatNamesNoReadmeFigureUsesItsKpiNameInLowerCase()
{
    Do ..Need()
    Set none = $Parameter("OcuDocket.Test.Product.KpiFixture", "None")
    Set rows = $ClassMethod(none, "CheckRows", {}, ##class(OcuDocket.Core.Context).Recorded())
    Do $$$AssertEquals(rows.%Get(0).expectedKey, "ocuzzkpinone", "the README figure is the KPI name in lower case, a valid figure name")
}

Method TestADispatchThroughTheRouterAnswersTheEnvelope()
{
    Do ..Need()
    For path = "/v1/kpis", "/v1/kpis/task-checks" {
        Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch(path, "GET", .httpStatus, .contentType)
        Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", path _ " answers 200: " _ httpStatus)
        Set answer = {}.%FromJSON(body)
        Do $$$AssertEquals(answer.%GetTypeOf("data"), "array", path _ " has an array of data")
        Do $$$AssertTrue(answer.%IsDefined("asOf") && answer.%IsDefined("stateVersion"), path _ " is in the envelope")
        Do $$$AssertTrue(answer.data.%Size() > 0, path _ " holds the fixture's rows")
    }
}

}
