/// Pins the decision log area (OcuDocket.Api.Log, contract/log.json) against the install's step list: with step 2a on, the router's
/// area finder maps /v1/log to the class with the remainder /, and log is a feature of the status call; with step 2a off the path
/// is served by no area and log is no feature. A dispatch through the router, over the entries that
/// Test.Store.DecisionLogTest.Sample writes (a decision with its copy and its record, a change of the minimum days from the log.setting
/// texts, a confirmed job, a failed action and one that was not put back), answers 200 in the envelope with the entries newest first, each with
/// the by-line, failure sentence and settings strings that the renderer gives for the Log catalog's keys (only "Demo visitor" is
/// fixed wording, so no sentence is written out here), the instant, the as-of date and the decision uid as written, the record
/// only on the entry that has one, and a failed entry with no decision. STACK ONLY, NEVER A DEVELOPMENT SLOT: the sample writes entries and test records. The install-time
/// step list ^OcuDocket.Config("steps") is put back as it was after each test, and the entries the sample wrote are deleted by id.
Class OcuDocket.Test.Api.LogAreaTest Extends %UnitTest.TestCase
{

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketSteps = ^OcuDocket.Config("steps")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If $Data(^||OcuDocketSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketSteps
    Quit $$$OK
}

/// The prefixes of the loaded areas as one text, each between commas.
Method Listed() As %String
{
    Set listed = ",", iterator = ##class(OcuDocket.Api.Area).Prefixes().%GetIterator()
    While iterator.%GetNext(.index, .prefix) {
        Set listed = listed _ prefix _ ","
    }
    Quit listed
}

Method TestStepTwoAOnMapsTheLogPathToItsAreaAndListsTheFeature()
{
    Set ^OcuDocket.Config("steps") = "0 1 2a"
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/log", .remainder), "OcuDocket.Api.Log", "/v1/log is served by the log area")
    Do $$$AssertEquals(remainder, "/", "with the remainder /")
    Do $$$AssertTrue(..Listed() [ ",log,", "log is an area prefix: " _ ..Listed())
    Do $$$AssertTrue(##class(OcuDocket.Api.Status).Get().features.%ToJSON() [ """log""", "log is a feature of the status call")
}

Method TestStepTwoAOffServesNoLogPathAndListsNoFeature()
{
    Set ^OcuDocket.Config("steps") = "0"
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/log", .remainder), "", "/v1/log is served by no area")
    Do $$$AssertTrue(..Listed() '[ ",log,", "log is not an area prefix: " _ ..Listed())
    Do $$$AssertTrue(##class(OcuDocket.Api.Status).Get().features.%ToJSON() '[ """log""", "log is not a feature of the status call")
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/log", .remainder), "", "nor is it with step 2a missing from the list")
}

Method TestADispatchServesTheSampleEntriesNewestFirstWithTheCatalogsTexts()
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" {
        Do $$$AssertTrue(0, "an install has ended on this instance")
        Quit
    }
    Set ^OcuDocket.Config("steps") = "0 1 2a"
    Set sample = ##class(OcuDocket.Test.Store.DecisionLogTest).Sample()
    Set ^OcuDocket.Config("steps") = "0 1 2a"
    Set ids = sample.%Get("ids")
    If '$IsObject(ids) Set ids = []
    Try {
        Do $$$AssertEquals(sample.%Get("error"), "", "the sample was written")
        Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/log", "GET", .httpStatus, .contentType)
        Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", "the status is 200: " _ httpStatus)
        Set answer = {}.%FromJSON(body)
        Do $$$AssertTrue(answer.%IsDefined("asOf") && answer.%IsDefined("dataset") && answer.%IsDefined("stateVersion"), "the envelope's fields")
        Set mine = []
        Set iterator = answer.data.%GetIterator()
        While iterator.%GetNext(.index, .entry) {
            Set found = 0
            Set each = ids.%GetIterator()
            While each.%GetNext(.place, .id) {
                If id = entry.id Set found = 1
            }
            If found Do mine.%Push(entry)
        }
        Do $$$AssertEquals(mine.%Size(), 5, "the five sample entries are served")
        Set order = ""
        Set iterator = mine.%GetIterator()
        While iterator.%GetNext(.index, .entry) {
            Set order = order _ $ListBuild(entry.id)
        }
        Set expected = ""
        For place = 4:-1:0 {
            Set expected = expected _ $ListBuild(ids.%Get(place))
        }
        Do $$$AssertEquals(order, expected, "newest first")
        Set keys = "id,at,asOf,asOfText,result,title,choice,effect,figures,byLine,decision"
        Set renderer = "OcuDocket.Text.Renderer", formatter = "OcuDocket.Text.Formatter"
        Set who = {"who": "Demo visitor"}
        Set screen = $ClassMethod(renderer, "Render", "log.by.screen", who)
        Set stopped = mine.%Get(0)
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ShapeTest).Keys(stopped), keys, "a not-put-back entry has the keys of the contract, in order")
        Do $$$AssertEquals(stopped.result _ "|" _ stopped.effect _ "|" _ stopped.figures.%Size() _ "|" _ stopped.%GetTypeOf("decision") _ "|" _ stopped.byLine, "not-done|" _ $ClassMethod(renderer, "Render", "log.failed.not-put-back") _ "|0|null|" _ screen, "it is not done, with the catalog's could-not-be-put-back sentence, no figures and no decision")
        Do $$$AssertEquals(stopped.at _ "|" _ stopped.asOf, "2026-12-11T14:05:00Z|2026-12-11", "an entry is served with the instant and the as-of date it was written with")
        Set failed = mine.%Get(1)
        Do $$$AssertEquals(failed.result _ "|" _ failed.effect _ "|" _ failed.figures.%Size() _ "|" _ failed.%GetTypeOf("decision"), "not-done|" _ $ClassMethod(renderer, "Render", "log.failed.nothing-changed") _ "|0|null", "a failed entry has the catalog's nothing-was-changed sentence, and no decision though it named one")
        Set job = mine.%Get(2)
        Do $$$AssertEquals(job.result _ "|" _ job.byLine _ "|" _ job.%GetTypeOf("decision"), "done|" _ $ClassMethod(renderer, "Render", "log.by.mcp", who) _ "|null", "the job entry has the catalog's by-line of the mcp channel")
        Set setting = mine.%Get(3)
        Do $$$AssertEquals(setting.title _ "|" _ setting.choice, $ClassMethod(renderer, "Render", "log.setting.title") _ "|" _ $ClassMethod(renderer, "Render", "log.setting.choice", {"days": "14"}), "the settings title and choice are the catalog's")
        Set days = $ClassMethod(formatter, "Change", "21", "14")
        Set stock = $ClassMethod(formatter, "Change", $ClassMethod(formatter, "Count", 41210, "unit", "units"), $ClassMethod(formatter, "Count", 52430, "unit", "units"))
        Do $$$AssertEquals(setting.effect, $Translate($ClassMethod(renderer, "Render", "log.setting.effect", {"days": (days), "stock": (stock)}), $Char(8594), "?"), "the settings effect is the catalog's (the capture's device writes the arrow as ?; the tier 2 script pins the arrow over HTTP)")
        Do $$$AssertEquals(setting.byLine, $ClassMethod(renderer, "Render", "log.by.api", who), "the catalog's by-line of the API channel")
        Do $$$AssertEquals(setting.figures.%ToJSON(), "[{""name"":""Minimum days"",""before"":{""text"":""21 days"",""value"":""21""},""after"":{""text"":""14 days"",""value"":""14""}},{""name"":""Shippable stock"",""before"":{""text"":""41,210 units"",""value"":""41210""},""after"":{""text"":""52,430 units"",""value"":""52430""}}]", "the figures of a done entry are served as they were written")
        Do $$$AssertEquals(setting.asOfText, "Friday, December 11, 2026", "the as-of text is the formatter's date")
        Set decision = mine.%Get(4)
        Do $$$AssertEquals(decision.%GetTypeOf("decision") _ "|" _ decision.byLine, "string|" _ screen, "the decision entry names its decision")
        Do $$$AssertEquals(decision.decision, sample.copy.uid, "the uid of the decision it settled")
        Do $$$AssertEquals(decision.record.%ToJSON(), sample.record.%ToJSON(), "and its record is served as it came in")
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ShapeTest).Keys(decision), keys _ ",record", "with the record key last")
        Do $$$AssertNotTrue(job.%IsDefined("record") || setting.%IsDefined("record"), "an entry with no record has no record key")
    } Catch exception {
        Do $$$AssertTrue(0, "the dispatch test raised: " _ $System.Status.GetErrorText(exception.AsStatus()))
    }
    Set each = ids.%GetIterator()
    While each.%GetNext(.place, .id) {
        Do ##class(OcuDocket.Test.Store.DecisionLogTest).Remove(id)
    }
}

}
