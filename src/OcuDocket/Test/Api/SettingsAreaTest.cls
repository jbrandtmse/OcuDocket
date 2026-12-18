/// Pins the settings area (OcuDocket.Api.Settings, contract/settings.json) through the router (Capture.Dispatch) on an installed
/// instance of a stack, with steps "0 1 2a" on: the list of the five settings in the PRD's order with their values, their lines on
/// what they affect and their changeable flag; the four choices of the minimum days, their saves and shelf life compared with the
/// step 2a engine's reference file under the Rounded figures rule (a difference of one in the units and in the dollars); a setting
/// declaration of a later step that is listed by its own Place and catalog keys with no edit to the area; the list with a step off
/// (steps "0 2a" leave the minimum days and the large amount, and steps "0 1" leave no area); and the refusals of the change
/// (a stopped instance, a body that is not exactly two numbers, a value other than 21, 14, 7 and 0, one the engine cannot work
/// with or a number too large to read, an old value other than the four, equal values, and the order of these checks), each of
/// which writes no press record and leaves the state version; every invalid-minimum-days refusal sends no command and answers the
/// catalog's sentence, which names the four values, and a new value outside the four leaves the setting and the shippable stock
/// (when the instance declares its KPI) as they were. The served choices hold the four values of MinimumDays.Values, in its order. The press itself is pinned by
/// OcuDocket.Test.Flow.MinimumDaysTest. Before the tests it stops the weather item and waits until the state version stands still
/// (MinimumDaysTest.Quiet). STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps on and off. The step list, ^OcuDocket.State and
/// the weather item are put back when the class ends.
Class OcuDocket.Test.Api.SettingsAreaTest Extends %UnitTest.TestCase
{

/// The ids of the five settings of steps 0, 1 and 2a, in the order the list serves them.
Parameter Ids = "minimum-days,humidity-threshold,shortest-humid-period,storm-look-ahead,large-amount";

Parameter Steps = "0 1 2a";

Parameter Probe = "OcuDocket.Test.Api.ZzSettingProbe";

Parameter ProbeCatalog = "OcuDocket.Test.Api.ZzSettingProbeText";

/// A setting of a later step that declares no Place and no Shown: it is listed last, and its value is its catalog's value text.
Parameter Late = "OcuDocket.Test.Api.ZzSettingLate";


/// A setting of a later step: it is listed second by its Place, with the words of its own catalog keys.
XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SettingDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter Key = "zz-probe-setting";
    Parameter Default = "5";
    Parameter Place = 2;
    Parameter CatalogKeys = "zzsettingprobe.probe";
    ClassMethod Shown(value As %String) As %String
    {
        Quit "probe " _ value
    }
    }
}

XData LateSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.SettingDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter Key = "zz-late-setting";
    Parameter Default = "1234";
    Parameter CatalogKeys = "zzsettingprobe.late";
    }
}

XData ProbeCatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zzsettingprobe";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zzsettingprobe.probe.name": "Probe setting",
        "zzsettingprobe.probe.affects": "Nothing at all",
        "zzsettingprobe.late.name": "Late setting",
        "zzsettingprobe.late.affects": "Nothing either",
        "zzsettingprobe.late.value": "{value} late units"
    }
    }
    }
}

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// Whether the weather item ran before the class stopped it.
Property WeatherRan As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0, ..WeatherRan = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Kill ^||SettingsAreaStateSaved, ^||SettingsAreaSteps
    Merge ^||SettingsAreaStateSaved = ^OcuDocket.State
    If $Data(^OcuDocket.Config("steps")) Set ^||SettingsAreaSteps = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = ..#Steps
    Set ..Ready = 1
    Set sc = ##class(OcuDocket.Test.Flow.MinimumDaysTest).Quiet(.ran, 0)
    Set ..WeatherRan = ran
    If $$$ISERR(sc) {
        Do ..OnAfterAllTests()
        Quit sc
    }
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Set sc = $$$OK
    If ..Ready {
        Set ..Ready = 0
        Do ..RemoveProbe()
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||SettingsAreaStateSaved
        If $Data(^||SettingsAreaSteps) {
            Set ^OcuDocket.Config("steps") = ^||SettingsAreaSteps
        } Else {
            Kill ^OcuDocket.Config("steps")
        }
        Set sc = ##class(OcuDocket.Test.Flow.MinimumDaysTest).Wake(..WeatherRan)
    }
    Kill ^||SettingsAreaStateSaved, ^||SettingsAreaSteps
    Quit sc
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Set ^OcuDocket.Config("steps") = ..#Steps
    If ..Ready Kill ^OcuDocket.State("changesStopped")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Set ^OcuDocket.Config("steps") = ..#Steps
        Kill ^OcuDocket.State("changesStopped")
    }
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Removes the probe's classes.
ClassMethod RemoveProbe()
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Late)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Probe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ProbeCatalog)
}

/// The answer of the call as an object, and its HTTP status code in status.
ClassMethod Call(url As %String, method As %String, body As %String, Output status As %String) As %DynamicObject
{
    Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch(url, method, .httpStatus, .contentType, body, "screen")
    Set status = $Extract(httpStatus, 1, 3)
    Quit {}.%FromJSON(text)
}

/// The number of press records.
ClassMethod Presses() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit result.%Get("n")
}

/// The ids of the rows of the list, in order, as a comma-joined text.
ClassMethod IdsOf(data As %DynamicArray) As %String
{
    Set ids = ""
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set ids = ids _ $Select(ids = "": "", 1: ",") _ row.id
    }
    Quit ids
}

/// The figures of the step 2a engine's reference file for the as-of date on record, or an empty string when the install's dataset
/// is not the supplied one or the date has no file.
ClassMethod FileFigures() As %DynamicObject
{
    Set dataset = ##class(OcuDocket.Core.Config).Dataset()
    If dataset '= "supplied" Quit ""
    Set args = [(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/"), (dataset), (##class(OcuDocket.Core.Config).AsOf()), ["step-2a-engine"]]
    If $$$ISERR(##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found)) Quit ""
    If '$IsObject(found) || (found.%Size() = 0) Quit ""
    Quit found.%Get(0).figures
}

/// The number in a text of units or money with its thousands separators, as a plain decimal.
ClassMethod Plain(text As %String) As %String
{
    Quit $Replace($Replace(text, ",", ""), "$", "")
}

/// Whether two decimals are at most one apart (the Rounded figures rule).
ClassMethod Near(a As %String, b As %String) As %Boolean
{
    Set difference = a - b
    Quit (difference <= 1) && (difference >= -1)
}

/// Asserts that each saves text of the list is exactly the engine's own figure of the same choice written by the formatter, not
/// within one of it (owner answer U-134: the engine's live values are what the list shows). The engine's figures are asked of the
/// adapter in this process, as the area asks them, so no figure of the expected files is written in this class.
Method AssertSavesAreTheEnginesOwn(choices As %DynamicArray)
{
    Set context = ##class(OcuDocket.Core.Context).%New()
    Do $$$AssertStatusOK(context.Reload(), "the context is read")
    Set args = [(##class(OcuDocket.Product.Dataset).Folder(context.Dataset)), (context.Plain())]
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.minimum_days:instance_choices", args, .worked), "the engine's choices are worked")
    If '$IsObject($Get(worked)) Quit
    Do $$$AssertEquals(worked.%Size(), choices.%Size(), "the engine works as many choices as the list holds")
    Set formatter = "OcuDocket.Text.Formatter"
    For place = 1:1:3 {
        Set found = worked.%Get(place), choice = choices.%Get(place)
        Do $$$AssertEquals(choice.saves, $ClassMethod(formatter, "Count", found.saves.units, "unit", "units") _ ", " _ $ClassMethod(formatter, "Money", found.saves.value), choice.days _ " days: the saves are the engine's figures, exactly")
    }
}

Method TestTheListHoldsTheFiveSettingsInTheOrderOfThePrdWithTheirValuesAndLines()
{
    If '..Guard() Quit
    Set answer = ..Call("/v1/settings", "GET", "", .status)
    Do $$$AssertEquals(status, "200", "the list is served")
    Set data = answer.data
    Do $$$AssertEquals(..IdsOf(data), ..#Ids, "the five settings, in the PRD's order")
    Set rows = {}
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Do rows.%Set(row.id, row)
    }
    Set expected = {}
    Do expected.%Set("minimum-days", ["Minimum days", "21 days", "Shippable stock, the pack-first list, and every decision that depends on the minimum days", 1])
    Do expected.%Set("humidity-threshold", ["Humidity threshold", "90% relative humidity", "The hours that count as humid", 0])
    Do expected.%Set("shortest-humid-period", ["Shortest humid period", "12 hours in a row", "How long a humid period must last", 0])
    Do expected.%Set("storm-look-ahead", ["How far ahead a storm warning looks", "48 hours", "How soon a humid period must start to raise a storm warning", 0])
    Do expected.%Set("large-amount", ["Large amount", "$10,000.00", "The amounts that ask first", 0])
    Set ids = expected.%GetIterator()
    While ids.%GetNext(.id, .words) {
        Set row = rows.%Get(id)
        If '$IsObject(row) {
            Do $$$AssertTrue(0, id _ " is listed")
            Continue
        }
        Do $$$AssertEquals(row.name _ "|" _ row.value _ "|" _ row.affects _ "|" _ +row.changeable, words.%Get(0) _ "|" _ words.%Get(1) _ "|" _ words.%Get(2) _ "|" _ words.%Get(3), id _ ": name, value, line and changeable")
        Do $$$AssertEquals(row.%IsDefined("choices"), (id = "minimum-days"), id _ ": only the minimum days has choices")
    }
}

Method TestTheMinimumDaysHoldItsFourChoicesFromTheEngine()
{
    If '..Guard() Quit
    Set answer = ..Call("/v1/settings", "GET", "", .status)
    Set choices = answer.data.%Get(0).choices
    Do $$$AssertEquals(choices.%Size(), 4, "there are four choices")
    Set days = ""
    Set iterator = choices.%GetIterator()
    While iterator.%GetNext(.index, .choice) {
        Set days = days _ $Select(days = "": "", 1: ",") _ choice.days _ ":" _ +choice.current
    }
    Do $$$AssertEquals(days, "21:1,14:0,7:0,0:0", "21, 14, 7 and 0, with 21 as the current one")
    Set served = ""
    Set iterator = choices.%GetIterator()
    While iterator.%GetNext(.index, .choice) {
        Set served = served _ $Select(served = "": "", 1: ",") _ choice.days
    }
    Do $$$AssertEquals(served, ##class(OcuDocket.Flow.MinimumDays).#Values, "the served days are the four values that MinimumDays.Valid takes, in its order")
    Do $$$AssertEquals(choices.%Get(0).text _ "|" _ choices.%Get(0).saves, "21 days|Nothing", "21 saves nothing")
    Do $$$AssertEquals(choices.%Get(1).text, "14 days", "the text of 14")
    Do $$$AssertEquals(choices.%Get(2).text, "7 days", "the text of 7")
    Do $$$AssertEquals(choices.%Get(3).text _ "|" _ choices.%Get(3).shelfLifeLeft, "0 days (pack until expiry)|None", "0 reads pack until expiry and leaves None")
    Set figures = ..FileFigures()
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Set shelf = ""
    For place = 0:1:2 {
        Set name = "supply.shelf-life-left." _ choices.%Get(place).days
        Set shelf = shelf _ $Select(place = 0: "", 1: "|") _ $Select(figures.%IsDefined(name): figures.%Get(name) _ " days", 1: "no " _ name)
    }
    Do $$$AssertEquals(choices.%Get(0).shelfLifeLeft _ "|" _ choices.%Get(1).shelfLifeLeft _ "|" _ choices.%Get(2).shelfLifeLeft, shelf, "the shelf life of 21, 14 and 7 is the reference file's")
    Do ..AssertSavesAreTheEnginesOwn(choices)
    For place = 1:1:3 {
        Set choice = choices.%Get(place)
        Set text = choice.saves
        Set units = ..Plain($Piece(text, " units, ", 1)), money = ..Plain($Piece(text, " units, ", 2))
        Set name = "supply.saves." _ choice.days
        Do $$$AssertTrue(figures.%IsDefined(name _ ".units"), "the reference file holds " _ name _ ".units")
        Do $$$AssertTrue(..Near(units, figures.%Get(name _ ".units")), choice.days _ " days: the units " _ units _ " are within one of the file's " _ figures.%Get(name _ ".units"))
        Do $$$AssertTrue(..Near(money, figures.%Get(name _ ".value")), choice.days _ " days: the dollars " _ money _ " are within one of the file's " _ figures.%Get(name _ ".value"))
    }
}

Method TestASettingOfALaterStepIsListedByItsOwnPlaceAndCatalogKeys()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#ProbeCatalog, $ClassMethod(fixture, "Source", $ClassName(), "ProbeCatalogSource", ..#ProbeCatalog, "", "0")), "the probe's catalog compiles")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#Probe, $ClassMethod(fixture, "Source", $ClassName(), "ProbeSource", ..#Probe, "", "0")), "the probe's declaration compiles")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#Late, $ClassMethod(fixture, "Source", $ClassName(), "LateSource", ..#Late, "", "0")), "the declaration that has no Place compiles")
    Set failure = ""
    Try {
        Set answer = ..Call("/v1/settings", "GET", "", .status)
        Do $$$AssertEquals(status, "200", "the list is served")
        Do $$$AssertEquals(..IdsOf(answer.data), "minimum-days,zz-probe-setting,humidity-threshold,shortest-humid-period,storm-look-ahead,large-amount,zz-late-setting", "the probe is listed by its Place 2 and the one with no Place last, with no edit to the area")
        Set late = answer.data.%Get(answer.data.%Size() - 1)
        Do $$$AssertEquals(late.name _ "|" _ late.value _ "|" _ late.affects _ "|" _ +late.changeable _ "|" _ late.%IsDefined("choices"), "Late setting|1,234 late units|Nothing either|0|0", "the one with no Place and no Shown reads its catalog's value text with the number written with its thousands separator")
        Set row = answer.data.%Get(1)
        Do $$$AssertEquals(row.name _ "|" _ row.value _ "|" _ row.affects _ "|" _ +row.changeable _ "|" _ row.%IsDefined("choices"), "Probe setting|probe 5|Nothing at all|0|0", "its words are its own catalog's, its value is its default as its Shown writes it, and it cannot be changed")
    } Catch exception {
        Set failure = exception
    }
    Do ..RemoveProbe()
    If $IsObject(failure) Throw failure
    Do $$$AssertEquals(..IdsOf(..Call("/v1/settings", "GET", "", .status).data), ..#Ids, "with the probe removed the five settings are listed again")
}

Method TestASettingWhoseStepIsOffIsNotListed()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = "0 2a"
    Set answer = ..Call("/v1/settings", "GET", "", .status)
    Do $$$AssertEquals(status, "200", "the list is served with steps 0 and 2a")
    Do $$$AssertEquals(..IdsOf(answer.data), "minimum-days,large-amount", "only the minimum days and the large amount are listed")
    Set ^OcuDocket.Config("steps") = "0 1"
    Set answer = ..Call("/v1/settings", "GET", "", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "with step 2a off the area is not found")
}

Method TestTheChangeRefusesAStoppedInstanceAndEveryBadBodyAndWritesNoPressRecord()
{
    If '..Guard() Quit
    Set count = 0
    Set cases($Increment(count)) = $ListBuild("an array", "[]", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("a string", """21""", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("an empty object", "{}", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("one key", "{""oldValue"":21}", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("an extra key", "{""oldValue"":21,""newValue"":14,""x"":1}", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("other keys", "{""old"":21,""new"":14}", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("a string value", "{""oldValue"":""21"",""newValue"":14}", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("a null value", "{""oldValue"":21,""newValue"":null}", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("equal values", "{""oldValue"":21,""newValue"":21}", 400, "invalid-request")
    Set cases($Increment(count)) = $ListBuild("a fraction", "{""oldValue"":21,""newValue"":14.5}", 400, "invalid-minimum-days")
    Set cases($Increment(count)) = $ListBuild("a negative value", "{""oldValue"":21,""newValue"":-1}", 400, "invalid-minimum-days")
    Set cases($Increment(count)) = $ListBuild("a value past the last date", "{""oldValue"":21,""newValue"":9999999}", 400, "invalid-minimum-days")
    Set cases($Increment(count)) = $ListBuild("a whole number outside the four", "{""oldValue"":21,""newValue"":10}", 400, "invalid-minimum-days", 1)
    Set cases($Increment(count)) = $ListBuild("a whole number outside the four, 30", "{""oldValue"":21,""newValue"":30}", 400, "invalid-minimum-days", 1)
    Set cases($Increment(count)) = $ListBuild("a whole number outside the four, 1", "{""oldValue"":21,""newValue"":1}", 400, "invalid-minimum-days", 1)
    Set cases($Increment(count)) = $ListBuild("a whole number outside the four, 9999", "{""oldValue"":21,""newValue"":9999}", 400, "invalid-minimum-days", 1)
    Set cases($Increment(count)) = $ListBuild("an old value outside the four", "{""oldValue"":10,""newValue"":14}", 400, "invalid-minimum-days", 1)
    Set cases($Increment(count)) = $ListBuild("equal values outside the four", "{""oldValue"":10,""newValue"":10}", 400, "invalid-minimum-days", 1)
    Set cases($Increment(count)) = $ListBuild("a new value too large to read", "{""oldValue"":21,""newValue"":1E400}", 400, "invalid-minimum-days", 1)
    Set cases($Increment(count)) = $ListBuild("an old value too large to read", "{""oldValue"":-1E400,""newValue"":14}", 400, "invalid-minimum-days", 1)
    Set cases($Increment(count)) = $ListBuild("an old value that is a fraction", "{""oldValue"":1.5,""newValue"":14}", 400, "invalid-minimum-days")
    Set cases($Increment(count)) = $ListBuild("equal values that are not minimum days, refused for the values first", "{""oldValue"":-1,""newValue"":-1}", 400, "invalid-minimum-days")
    Set presses = ..Presses(), number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Store.DecisionLog).Entries().%Size()
    Set units = ##class(OcuDocket.Test.Flow.MinimumDaysTest).Units()
    If units = "?" Do $$$LogMessage("the shippable-stock KPI is not declared on this instance (no step 2a declarations ran): not compared here; settings.test.sh step 4 and MinimumDaysTest compare it")
    Set minimum = ##class(OcuDocket.Test.Flow.MinimumDaysTest).Minimum()
    Do $$$AssertNotEquals(minimum, "?", "the stored minimum days can be read, so that the comparisons below can fail")
    Set sentence = ##class(OcuDocket.Text.Renderer).Render("common.error.invalid-minimum-days")
    Do $$$AssertTrue($Locate(sentence, "\b21\b.+\b14\b.+\b7\b.+\b0\b") > 0, "the refusal's sentence names the four values, 21, 14, 7 and 0")
    For i = 1:1:count {
        Set case = cases(i)
        Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
        Set answer = ..Call("/v1/settings/minimum-days", "PUT", $List(case, 2), .status)
        Do $$$AssertEquals(status _ "|" _ answer.code, $List(case, 3) _ "|" _ $List(case, 4), $List(case, 1) _ ": " _ $List(case, 3) _ " " _ $List(case, 4))
        Do $$$AssertEquals(..Presses(), presses, $List(case, 1) _ ": no press record was written")
        If $List(case, 4) = "invalid-minimum-days" {
            Do $$$AssertEquals(answer.message, sentence, $List(case, 1) _ ": the message is the catalog's sentence")
            Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(mark, "OcuDocket.Flow.MinimumDays"), 0, $List(case, 1) _ ": no command was sent")
        }
        If $ListGet(case, 5) {
            Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MinimumDaysTest).Minimum(), minimum, $List(case, 1) _ ": the setting still reads " _ minimum)
            If units '= "?" Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MinimumDaysTest).Units(), units, $List(case, 1) _ ": the shippable stock is as it was")
        }
    }
    Do ##class(OcuDocket.Store.State).StopChanges()
    Set answer = ..Call("/v1/settings/minimum-days", "PUT", "{""oldValue"":21,""newValue"":14}", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|changes-stopped", "a stopped instance is refused changes-stopped")
    Do $$$AssertEquals(..Presses(), presses, "and writes no press record")
    Set answer = ..Call("/v1/settings/minimum-days", "PUT", "[]", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "409|changes-stopped", "a stopped instance refuses a bad body changes-stopped too, before it reads the body")
    Kill ^OcuDocket.State("changesStopped")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber() _ "|" _ ##class(OcuDocket.Store.DecisionLog).Entries().%Size(), number _ "|" _ entries, "no refusal moved the state version or wrote an entry")
    Set answer = ..Call("/v1/settings/minimum-days", "GET", "", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "a GET of the change's path is a wrong method, which the area answers as not found")
}


/// While the instance is not ready (its ready marker is held away, as ChangesTest does), a change of the minimum days is refused
/// not-ready at once (DW-751): 409 with the catalog's message, before any press record, with no command sent, and before the
/// body is read. A stopped instance still answers changes-stopped first.
Method TestTheChangeWhileTheInstanceIsNotReadyIsRefusedNotReadyBeforeEveryOtherCheck()
{
    If '..Guard() Quit
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    Set ready = folder _ "ready", held = folder _ "ready-held-by-test"
    If '##class(%File).Exists(ready) {
        Do $$$AssertTrue(0, "the stack's ready marker is there")
        Quit
    }
    Set presses = ..Presses(), mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set minimum = ##class(OcuDocket.Test.Flow.MinimumDaysTest).Minimum()
    Set sentence = ##class(OcuDocket.Text.Renderer).Render("common.error.not-ready")
    Set moved = ##class(%File).Rename(ready, held)
    Set one = "", oneStatus = "", two = "", twoStatus = "", three = "", threeStatus = "", seconds = ""
    If moved {
        Try {
            Set start = ##class(OcuDocket.Core.Clock).Ticks()
            Set one = ..Call("/v1/settings/minimum-days", "PUT", "{""oldValue"":21,""newValue"":14}", .oneStatus)
            Set seconds = ##class(OcuDocket.Flow.Press).Since(start)
            Set two = ..Call("/v1/settings/minimum-days", "PUT", "[]", .twoStatus)
            Do ##class(OcuDocket.Store.State).StopChanges()
            Set three = ..Call("/v1/settings/minimum-days", "PUT", "{""oldValue"":21,""newValue"":14}", .threeStatus)
        } Catch exception {
            Do $$$AssertEquals(exception.DisplayString(), "", "the changes answer without an error")
        }
        Kill ^OcuDocket.State("changesStopped")
        Do ##class(%File).Rename(held, ready)
    }
    Do $$$AssertTrue(moved && ##class(%File).Exists(ready), "the ready marker was held away and is back")
    Do $$$AssertEquals(oneStatus _ "|" _ $Select($IsObject(one): one.code, 1: ""), "409|not-ready", "a change is refused not-ready")
    Do $$$AssertEquals($Select($IsObject(one): one.message, 1: ""), sentence, "with the catalog's not-ready message")
    Do $$$AssertTrue((seconds '= "") && (seconds < 10), "at once: " _ $Select(seconds = "": "no time measured", 1: $FNumber(seconds, "", 3) _ " s"))
    Do $$$AssertEquals(twoStatus _ "|" _ $Select($IsObject(two): two.code, 1: ""), "409|not-ready", "a bad body is refused not-ready, before the body is read")
    Do $$$AssertEquals(threeStatus _ "|" _ $Select($IsObject(three): three.code, 1: ""), "409|changes-stopped", "a stopped instance answers changes-stopped first")
    Do $$$AssertEquals(..Presses(), presses, "no press record was written")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(mark, "OcuDocket.Flow.MinimumDays"), 0, "no command was sent")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MinimumDaysTest).Minimum(), minimum, "and the setting still reads " _ minimum)
}

}
