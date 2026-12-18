/// Pins the storm warning's soft goods block (OcuDocket.Flow.SoftGoodsBlock) on an installed instance of a stack, with step 1 on and
/// the recorded sample's storm warning listed (IssueKpiFixture.LoadHeads brings the instance to that state and UnloadHeads puts the
/// install's record back), and the step soft-goods added to the steps for the length of a test. The warning that Api.Humidity serves,
/// and the router's GET /v1/humidity with it, carries softGoods with the keys and types of the contract's SoftGoods, whose figures are
/// those of soft-goods.json (read through Api.Marks.Expected; no figure is restated here) for the Default's categories in their order,
/// when the install's minimum days and categories are the Defaults the file was worked with, and whose sentence is the catalog's,
/// rendered from them; with the step off it carries none. Block answers an empty string for another object and for data the engine refuses, still gives the block for a
/// context without the setting (the declaration's Default) and follows the categories of the context. RecordFeatures records
/// soft-goods once with the step on and not with it off. Through the router, task check 3 (GET /v1/humidity/task-check) has a
/// fourth row with the step on, named for the Default's categories, whose README answer and whose figure are worked from
/// soft-goods.json and whose mark is "matches", and has only its first three rows, equal to the step-on ones, with the step off;
/// and the status call (GET /v1/status) lists soft-goods once with the step on, after RecordFeatures, and not with it off.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: LoadHeads runs the install's
/// declarations and lists the recorded warning. The install's record is put back after each test and after the class.
Class OcuDocket.Test.Flow.SoftGoodsBlockTest Extends %UnitTest.TestCase
{

Parameter Provider = "OcuDocket.Flow.SoftGoodsBlock";

Parameter Object = "OcuHumidPeriod";

Parameter Setting = "soft-goods-categories";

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

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||SoftGoodsBlockConfig
    Merge ^||SoftGoodsBlockConfig = ^OcuDocket.Config
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||SoftGoodsBlockConfig
    Kill ^||SoftGoodsBlockConfig
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Adds the step soft-goods to the steps the instance has.
ClassMethod StepOn()
{
    Set steps = ##class(OcuDocket.Core.Config).Steps()
    If '##class(OcuDocket.Core.Config).IsOn("soft-goods", steps) Set ^OcuDocket.Config("steps") = $Get(^OcuDocket.Config("steps")) _ " soft-goods"
}

/// The context of the install, loaded.
Method Loaded() As OcuDocket.Core.Context
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.context), "the context loads")
    Quit context
}

/// The figures of soft-goods.json for the install's dataset and as-of date, or an empty string when there is no file.
Method Stated(context As OcuDocket.Core.Context) As %DynamicObject
{
    Set found = ##class(OcuDocket.Api.Marks).Expected(["soft-goods"], context).%Get("soft-goods")
    Do $$$AssertTrue($IsObject(found), "soft-goods.json of the install's as-of date is read")
    Quit found
}

/// The recorded sample's warning as Api.Humidity serves it, or an empty string.
Method Served() As %DynamicObject
{
    Set found = $ClassMethod("OcuDocket.Api.Humidity", "RecordedOf", $ClassMethod("OcuDocket.Api.Humidity", "Warnings"))
    Do $$$AssertTrue($IsObject(found), "the area lists the recorded sample's storm warning")
    Quit found
}

/// The figure of a count of units as the block writes it.
ClassMethod UnitsText(count As %String) As %String
{
    Quit ##class(OcuDocket.Text.Formatter).Count(count, ##class(OcuDocket.Text.Renderer).Render("humidity.task.unit"), ##class(OcuDocket.Text.Renderer).Render("humidity.task.units"))
}

/// The keys of an object, in order, as text separated by commas.
ClassMethod KeysOf(object As %DynamicObject) As %String
{
    Set keys = ""
    Set iterator = object.%GetIterator()
    While iterator.%GetNext(.key, .value) {
        Set keys = keys _ $Select(keys = "": "", 1: ",") _ key
    }
    Quit keys
}

/// Asserts that a figure is {text, value} of two strings.
Method AssertFigure(figure As %DynamicObject, where As %String)
{
    If '$$$AssertTrue($IsObject(figure), where _ " is an object") Quit
    Do $$$AssertEquals(..KeysOf(figure), "text,value", where _ " has text and value")
    Do $$$AssertEquals(figure.%GetTypeOf("text"), "string", where _ " text is a string")
    Do $$$AssertEquals(figure.%GetTypeOf("value"), "string", where _ " value is a string")
}

/// The instance's step list without the step soft-goods.
ClassMethod StepsWithout(steps As %String) As %String
{
    Set kept = ""
    For i = 1:1:$Length(steps, " ") {
        Set step = $Piece(steps, " ", i)
        If (step '= "") && (step '= "soft-goods") Set kept = kept _ $Select(kept = "": "", 1: " ") _ step
    }
    Quit kept
}

/// The check of task check 3 as the router answers it, or an empty string, after a failed assertion, when the call does not answer
/// 200 or its answer holds no check.
Method TaskCheckThroughTheRouter() As %DynamicObject
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/humidity/task-check", "GET", .httpStatus, .contentType)
    If '$$$AssertEquals($Extract(httpStatus, 1, 3), "200", "GET /v1/humidity/task-check answers through the router: " _ httpStatus) Quit ""
    Set check = {}.%FromJSON(body).data.check
    If '$$$AssertTrue($IsObject(check), "the task check answer holds its check") Quit ""
    Quit check
}

/// The features of the status call as the router answers it, or an empty string, after a failed assertion, when the call does not
/// answer 200 or its answer holds no list of features.
Method StatusFeaturesThroughTheRouter() As %DynamicArray
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/status", "GET", .httpStatus, .contentType)
    If '$$$AssertEquals($Extract(httpStatus, 1, 3), "200", "GET /v1/status answers through the router: " _ httpStatus) Quit ""
    Set features = {}.%FromJSON(body).data.features
    If '$$$AssertTrue($IsObject(features), "the status answer lists its features") Quit ""
    Quit features
}

/// The number of times a feature is listed.
ClassMethod CountOf(features As %DynamicArray, name As %String) As %Integer
{
    Set count = 0
    Set iterator = features.%GetIterator()
    While iterator.%GetNext(.index, .feature) {
        If feature = name Set count = count + 1
    }
    Quit count
}

Method TestTheServedWarningCarriesTheContractsSoftGoodsWithTheFilesFigures()
{
    If '..Guard() Quit
    Do ..StepOn()
    Set context = ..Loaded()
    If '..AssertSettingsOfTheFile(context) Quit
    Set stated = ..Stated(context)
    Set warning = ..Served()
    If '$IsObject(stated) || '$IsObject(warning) Quit
    Set block = warning.softGoods
    If '$$$AssertTrue($IsObject(block), "the warning carries softGoods") Quit
    Do $$$AssertEquals(..KeysOf(block), "sentence,units,value,groups", "its keys are the contract's, in order")
    Do $$$AssertEquals(block.%GetTypeOf("sentence"), "string", "the sentence is a string")
    Do ..AssertFigure(block.units, "units")
    Do ..AssertFigure(block.value, "value")
    Do $$$AssertEquals(block.%GetTypeOf("groups"), "array", "the groups are an array")
    Do $$$AssertEquals(block.units.value, stated.%Get("soft-goods.units") _ "", "the units are the file's")
    Do $$$AssertEquals(block.units.text, ..UnitsText(stated.%Get("soft-goods.units")), "in the catalog's words")
    Do $$$AssertEquals(block.value.value, stated.%Get("soft-goods.value") _ "", "the value is the file's")
    Do $$$AssertEquals(block.value.text, ##class(OcuDocket.Text.Formatter).Money(stated.%Get("soft-goods.value")), "in dollars with cents")
    Set names = []
    Set iterator = block.groups.%GetIterator()
    While iterator.%GetNext(.index, .group) {
        Do $$$AssertEquals(..KeysOf(group), "name,units,value", "group " _ index _ " has the contract's keys")
        Do ..AssertFigure(group.units, "group " _ index _ " units")
        Do ..AssertFigure(group.value, "group " _ index _ " value")
        Set stem = "soft-goods." _ $ZConvert(group.name, "L")
        Do $$$AssertEquals(group.units.value, stated.%Get(stem _ ".units") _ "", group.name _ " units are the file's")
        Do $$$AssertEquals(group.units.text, ..UnitsText(stated.%Get(stem _ ".units")), group.name _ " units are in the catalog's words")
        Do $$$AssertEquals(group.value.value, stated.%Get(stem _ ".value") _ "", group.name _ " value is the file's")
        Do $$$AssertEquals(group.value.text, ##class(OcuDocket.Text.Formatter).Money(stated.%Get(stem _ ".value")), group.name _ " value is in dollars with cents")
        Do names.%Push(group.name)
    }
    Set default = ##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).Names(##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).#Default)
    Do $$$AssertEquals(names.%ToJSON(), default.%ToJSON(), "the groups are the Default's categories, in its order")
    Set sentence = ##class(OcuDocket.Text.Renderer).Render("soft-goods.block.sentence", {"units":(block.units.text), "groups":(##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).Joined(default)), "value":(block.value.text)})
    Do $$$AssertEquals(block.sentence, sentence, "the sentence is the catalog's, rendered from the figures and the Default's categories")
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/humidity", "GET", .httpStatus, .contentType)
    If '$$$AssertEquals($Extract(httpStatus, 1, 3), "200", "GET /v1/humidity answers through the router") Quit
    Set routed = $ClassMethod("OcuDocket.Api.Humidity", "RecordedOf", {}.%FromJSON(body).data.warnings)
    Set routedBlock = ""
    If $IsObject(routed) Set routedBlock = routed.%Get("softGoods")
    Do $$$AssertEquals($Select($IsObject(routedBlock): routedBlock.%ToJSON(), 1: ""), block.%ToJSON(), "and its recorded warning carries the same block")
}

/// Asserts that the loaded context's settings are those soft-goods.json was worked with: minimum-days and soft-goods-categories
/// each absent or the declaration's Default. A test that compares the served block with the file starts with it, so that a
/// setting record left changed on the instance reads as such and not as a wrong figure.
Method AssertSettingsOfTheFile(context As OcuDocket.Core.Context) As %Boolean
{
    If '$$$AssertTrue($IsObject(context), "the context loads") Quit 0
    Set settings = $Select($IsObject(context.Settings): context.Settings, 1: {})
    Set minimum = settings.%Get("minimum-days")
    Set categories = settings.%Get(..#Setting)
    Set ok = $$$AssertTrue((minimum = "") || (minimum = $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Default")), "the install's minimum days are the Default the file was worked with")
    Set ok = $$$AssertTrue((categories = "") || (categories = $Parameter("OcuDocket.Ops.SoftGoodsCategoriesSetting", "Default")), "the install's soft goods categories are none or the Default") && ok
    Quit ok
}

Method TestWithTheStepOffTheServedWarningCarriesNone()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = "0 1"
    Set loaded = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Flow.SoftGoods")
    Do $$$AssertEquals(loaded.%Size(), 0, "no soft goods provider is loaded")
    Set warning = ..Served()
    If '$IsObject(warning) Quit
    Do $$$AssertEquals(warning.%IsDefined("softGoods"), 0, "the warning has no softGoods")
}

/// The provider layer and the adapter layer each give no block with the step off, on their own: the served warning above is
/// shielded twice (the provider is not loaded and the adapter answers none), so this calls Block itself, as if it were loaded,
/// and pins what Block hands the adapter, the instance's real step list. With the step on the same call gives the block.
Method TestBlockCalledWithTheStepOffGivesNoBlockAndWithItOnGivesIt()
{
    If '..Guard() Quit
    Do ..StepOn()
    Set context = ..Loaded()
    Set on = $ClassMethod(..#Provider, "Block", ..#Object, {}, context)
    Do $$$AssertTrue($IsObject(on), "with the step on the call gives the block")
    Set ^OcuDocket.Config("steps") = "0 1"
    Set off = $ClassMethod(..#Provider, "Block", ..#Object, {}, context)
    Do $$$AssertEquals(off, "", "with the step off the same call gives no block")
}

Method TestBlockAnswersNothingForAnotherObject()
{
    If '..Guard() Quit
    Do ..StepOn()
    Set context = ..Loaded()
    Do $$$AssertEquals($ClassMethod(..#Provider, "Block", "OcuOther", {}, context), "", "another object gets an empty string")
}

Method TestAContextWithoutTheSettingStillGetsTheBlockOfTheDefaultCategories()
{
    If '..Guard() Quit
    Do ..StepOn()
    Set loaded = ..Loaded()
    Set stated = ..Stated(loaded)
    If '$IsObject(stated) Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).ContextWith({}, .context), "a context with no settings")
    Set block = $ClassMethod(..#Provider, "Block", ..#Object, {}, context)
    If '$$$AssertTrue($IsObject(block), "the block is given") Quit
    Do $$$AssertEquals(block.units.value, stated.%Get("soft-goods.units") _ "", "its units are the file's, for the Default categories")
    Do $$$AssertEquals(block.groups.%Size(), 2, "with the Default's two groups")
    Do $$$AssertEquals(context.Settings.%Size(), 0, "and the context's own settings are left as they were")
}

Method TestTheCategoriesOfTheContextChangeTheBlock()
{
    If '..Guard() Quit
    Do ..StepOn()
    Set stated = ..Stated(..Loaded())
    If '$IsObject(stated) Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).ContextWith({"soft-goods-categories":"Cookies"}, .context), "a context with one category")
    Set block = $ClassMethod(..#Provider, "Block", ..#Object, {}, context)
    If '$$$AssertTrue($IsObject(block), "the block is given") Quit
    If '$$$AssertEquals(block.groups.%Size(), 1, "it has one group") Quit
    Do $$$AssertEquals(block.groups.%Get(0).name, "Cookies", "named as the context names the category")
    Do $$$AssertEquals(block.units.value, stated.%Get("soft-goods.cookies.units") _ "", "its total is that group's, the file's figure of the category")
    Do $$$AssertEquals(block.value.value, stated.%Get("soft-goods.cookies.value") _ "", "in units and dollars")
    Set sentence = ##class(OcuDocket.Text.Renderer).Render("soft-goods.block.sentence", {"units":(block.units.text), "groups":(##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).Joined(["Cookies"])), "value":(block.value.text)})
    Do $$$AssertEquals(block.sentence, sentence, "and the sentence names that category alone")
}

Method TestDataTheEngineRefusesGivesNoBlockAndNoFailure()
{
    If '..Guard() Quit
    Do ..StepOn()
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).ContextWith({"soft-goods-categories":"Cookies,,Candy"}, .context), "a context with a blank category")
    Set block = $ClassMethod(..#Provider, "Block", ..#Object, {}, context)
    Do $$$AssertEquals(block, "", "the engine's refusal gives an empty string")
}

/// A failure of the call itself, here a dataset whose manifest cannot be read, is thrown and fails the warning; only the engine's
/// refusal of the data gives an empty string.
Method TestAFailedCallIsThrownAndGivesNoBlock()
{
    If '..Guard() Quit
    Do ..StepOn()
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).ContextWith({}, .context), "a context")
    Set context.Dataset = "no-such-dataset"
    Set thrown = 0, block = ""
    Try {
        Set block = $ClassMethod(..#Provider, "Block", ..#Object, {}, context)
    } Catch exception {
        Set thrown = 1
    }
    Do $$$AssertEquals(thrown, 1, "the failed call is thrown")
    Do $$$AssertEquals(block, "", "and gives no block")
}

Method TestRecordFeaturesRecordsSoftGoodsOnceWithTheStepOnAndNotWithItOff()
{
    If '..Guard() Quit
    Do ..StepOn()
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).RecordFeatures(), "the scan is recorded with the step on")
    Set count = 0
    Set iterator = ##class(OcuDocket.Rules.Bridge).Features().%GetIterator()
    While iterator.%GetNext(.index, .feature) {
        If feature = "soft-goods" Set count = count + 1
    }
    Do $$$AssertEquals(count, 1, "soft-goods is listed once")
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).RecordFeatures(), "the scan is recorded with the step off")
    Do $$$AssertEquals(##class(OcuDocket.Rules.Bridge).Features().%ToJSON() [ "soft-goods", 0, "soft-goods is not listed")
}


/// Task check 3 through the router: with the step on, a fourth row names the Default's categories, carries the README's answer
/// worked from soft-goods.json (the file's units and value, read at run time) and matches it, with every row marked "matches";
/// with the step off the check has the first three rows only, equal to those of the step-on check.
Method TestTaskCheckThreeShowsTheBlocksRowMatchingTheReadmeAndNoneWithTheStepOff()
{
    If '..Guard() Quit
    Set saved = $Get(^OcuDocket.Config("steps"))
    Do ..StepOn()
    Set context = ..Loaded()
    If '..AssertSettingsOfTheFile(context) Quit
    Set stated = ..Stated(context)
    If '$IsObject(stated) Quit
    Set check = ..TaskCheckThroughTheRouter()
    If '$IsObject(check) Quit
    Do $$$AssertEquals(check.compared, 1, "the check compares: the supplied data on its default as-of date")
    If '$$$AssertEquals(check.rows.%Size(), 4, "with the step on the check has four rows") Quit
    Set row = check.rows.%Get(3)
    Set default = ##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).Names(##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).#Default)
    Set joined = ##class(OcuDocket.Ops.SoftGoodsCategoriesSetting).Joined(default)
    Do $$$AssertEquals(row.checked, ##class(OcuDocket.Text.Renderer).Render("humidity.task.soft-goods", {"groups":(joined)}), "the fourth row is named for the Default's categories")
    Set answer = stated.%Get("soft-goods.units") _ "|" _ ##class(OcuDocket.Text.Formatter).MoneyFigure(stated.%Get("soft-goods.value")).value
    Do $$$AssertEquals(row.expected.value, answer, "its README answer is the file's units and value")
    Do $$$AssertEquals(row.now.value, answer, "and the block's figure is the same")
    Do $$$AssertEquals(row.expected.%ToJSON(), row.now.%ToJSON(), "the answer and the figure read alike, text and value")
    For index = 0:1:check.rows.%Size() - 1 {
        Do $$$AssertEquals(check.rows.%Get(index).mark, "matches", "row " _ (index + 1) _ " matches the README")
    }
    Set ^OcuDocket.Config("steps") = ..StepsWithout(saved)
    Set off = ..TaskCheckThroughTheRouter()
    If '$IsObject(off) Quit
    Do $$$AssertEquals(off.compared, 1, "with the step off the check still compares")
    If '$$$AssertEquals(off.rows.%Size(), 3, "with the step off the check has three rows") Quit
    For index = 0:1:2 {
        Do $$$AssertEquals(off.rows.%Get(index).%ToJSON(), check.rows.%Get(index).%ToJSON(), "row " _ (index + 1) _ " is the same as with the step on")
    }
}

/// The status call through the router lists the feature soft-goods once with the step on, once the install's scan is recorded,
/// and not with the step off.
Method TestTheStatusCallListsSoftGoodsOnceWithTheStepOnAndNotWithItOff()
{
    If '..Guard() Quit
    Set saved = $Get(^OcuDocket.Config("steps"))
    Do ..StepOn()
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).RecordFeatures(), "the scan is recorded with the step on")
    Set features = ..StatusFeaturesThroughTheRouter()
    If '$IsObject(features) Quit
    Do $$$AssertEquals(..CountOf(features, "soft-goods"), 1, "the status call lists soft-goods once")
    Set ^OcuDocket.Config("steps") = ..StepsWithout(saved)
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).RecordFeatures(), "the scan is recorded with the step off")
    Set off = ..StatusFeaturesThroughTheRouter()
    If '$IsObject(off) Quit
    Do $$$AssertEquals(..CountOf(off, "soft-goods"), 0, "with the step off the status call does not list it")
}

}
