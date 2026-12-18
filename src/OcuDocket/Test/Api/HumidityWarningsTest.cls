/// Pins the warning part of GET /v1/humidity (OcuDocket.Api.Humidity.Warnings) and the storm warning's issue KPI on an installed
/// instance of a stack, with step 1 on: the recorded sample's warning that the install raised and listed (the baseline of
/// IssueKpiFixture.ListRecorded) is served once, as OcuDocket.Flow.Shape builds it, with the figures of
/// expected/supplied/<as-of>/humidity.json (read through ocudocket_io.expected:read; no value of it is restated here); records
/// the test writes (open and listed, open unlisted, confirmed and listed, withdrawn, settled, failed with the cause product) are
/// served or left out by the state rule, in the order of their start and then their uid; the call's liveWarning is true for a
/// record of the weather source that is open or confirmed (listed or not) or failed, and false for a withdrawn or settled one beside
/// the recorded sample's open and listed record (whether the instance holds a live record of its own is counted apart from the
/// area); a table that does not exist gives no warnings, and any other SQL error and a served record the shape refuses answer internal (area classes made at run time name the
/// table and the kind, as the SQL text of the area is constant); a failed one keeps its sentence in the catalog; no served text
/// says today, tomorrow or now; and the issue KPI OcuStormWarning is the declaration's: its cube, and the cube of the KPI the
/// product holds, is the head cube that only the reconcile builds, and its description holds humidity and fits a product field
/// uncut. The lists it compares hold only the recorded record's warning
/// and the test's own, so a warning another class left does not change them. STACK ONLY,
/// NEVER A DEVELOPMENT SLOT: it switches step 1 on and runs the declarations (ReadingsFixture.StepOne, put back when the class
/// ends), pauses the reconciler for the class, and writes and deletes humid period records of the source weather-source (uids
/// storm-warning__weather-source_zz72-*). No recompute and no reconcile runs while they exist, and the recorded sample's record
/// and its issue are never touched. It runs only where an install has ended. No test asks the real weather service.
Class OcuDocket.Test.Api.HumidityWarningsTest Extends %UnitTest.TestCase
{

/// The head object of the records, and the kind, as the area names them.
Parameter Object = "OcuHumidPeriod";

Parameter Kind = "storm-warning";

/// The uids of the records the tests write are this prefix and a number.
Parameter Prefix = "storm-warning__weather-source_zz72-";

/// The issue KPI declaration under test.
Parameter Declaration = "OcuDocket.Ops.StormWarningKpi";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    Do ..RemoveAreas()
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

/// Deletes the test's records and puts the install's record back, which resumes the reconciler.
Method OnAfterAllTests() As %Status
{
    Do ..RemoveAreas()
    If ..Ready Do ..Clean()
    Quit ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ..RemoveAreas()
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Deletes the records of the test, through the data API.
ClassMethod Clean() As %Integer
{
    Quit ##class(OcuDocket.Test.Product.ReadingsFixture).DeleteWhere(..#Object, "uid LIKE '" _ ..#Prefix _ "%'")
}

/// The uid of the test's record with the number.
ClassMethod Uid(number As %Integer) As %String
{
    Quit ..#Prefix _ number
}

/// The uid of the recorded sample's record, or an empty string when there is none.
ClassMethod RecordedUid() As %String
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedState(.uid)
    Quit uid
}

/// A record of the test: written through IssueKpiFixture.Record with the state, then listed (listedAt set) or failed (cause
/// product) through the candidate writer as asked. start, when it is given, replaces the record's start.
Method Write(number As %Integer, state As %String, how As %String = "", start As %String = "")
{
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = ..Uid(number)
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid, ..#Kind, state, "weather-source"), "record " _ number _ " is written as " _ state)
    If start '= "" Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf(..#Object), uid, {"start": (start)}), "record " _ number _ " starts at " _ start)
    If how = "listed" {
        Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordListed(..#Object, uid, ##class(OcuDocket.Core.Clock).Now(), .written), "record " _ number _ " is listed")
        Do $$$AssertEquals(written, 1, "and the writer wrote it")
    } ElseIf how = "failed" {
        Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(..#Object, uid, "product", .written), "record " _ number _ " is failed with the cause product")
        Do $$$AssertEquals(written, 1, "and the writer wrote it")
    }
}

/// The warnings the call GET /v1/humidity serves, as an array, after checking the status.
Method Served() As %DynamicArray
{
    Set envelope = ##class(OcuDocket.Test.Api.HumidityTest).Envelope(.status)
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "the status is 200: " _ status)
    Quit envelope.data.warnings
}

/// The uids of the warnings that are the recorded record's (recorded) or the test's own, in the order they are served, in one
/// string; a warning another class left is not among them.
ClassMethod UidsOf(warnings As %DynamicArray, recorded As %String) As %String
{
    Set text = ""
    Set iterator = warnings.%GetIterator()
    While iterator.%GetNext(.index, .warning) {
        If (warning.uid '= recorded) && ($Extract(warning.uid, 1, $Length(..#Prefix)) '= ..#Prefix) Continue
        Set text = text _ $Select(text = "": "", 1: " ") _ warning.uid
    }
    Quit text
}

/// The warning of the record with the uid, as OcuDocket.Flow.Shape builds it, after checking the call.
Method Shaped(uid As %String) As %DynamicObject
{
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.context)
    Do $$$AssertStatusOK(sc, "the context loads")
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(..#Object, uid, context, .warning)
    Do $$$AssertStatusOK(sc, "the shape builds the warning of " _ uid)
    Quit $Select($$$ISOK(sc): warning, 1: {})
}

/// The figures of expected/supplied/<as-of>/humidity.json for the install's dataset and as-of date (ReadingsFixture.Stated), as an
/// object of figure name to value; empty when the file is not read.
Method Stated() As %DynamicObject
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).Stated(.figures), "the Humidity area's expected figures of the install's as-of date are read")
    Quit figures
}

/// Whether the text holds the word today, tomorrow or now (any case).
ClassMethod SaysTime(text As %String) As %Boolean
{
    Quit $Match($ZConvert(text, "L"), ".*\b(today|tomorrow|now)\b.*")
}

/// (a) The recorded sample's warning, raised and listed by the install, is served once, and it is what the shape builds for its
/// record, with the figures of humidity.json.
Method TestTheInstalledRecordedWarningIsServedOnceAsTheShapeBuildsIt()
{
    If '..Guard() Quit
    Set uid = ..RecordedUid()
    If '$$$AssertNotEquals(uid, "", "the install holds the recorded sample's storm warning record") Quit
    Set served = "", count = 0
    Set iterator = ..Served().%GetIterator()
    While iterator.%GetNext(.index, .warning) {
        If warning.uid = uid Set served = warning, count = count + 1
    }
    Do $$$AssertEquals(count, 1, "the recorded record's warning is served once")
    If count '= 1 Quit
    Do $$$AssertEquals(served.%ToJSON(), ..Shaped(uid).%ToJSON(), "it is what the shape builds for the record")
    Set figures = ..Stated()
    Do $$$AssertEquals(served.source, "recorded-sample", "its source is the recorded sample")
    Do $$$AssertEquals(served.dataTime, figures.%Get("sample.recorded-at"), "its dataTime is the recorded time humidity.json states")
    Do $$$AssertEquals(served.state, "open", "it is open")
    Do $$$AssertNotEquals(served.issueUid, "", "it holds the issue the product raised")
    Do $$$AssertNotEquals(served.listedAt, "", "and its listedAt")
    Set facts = served.facts
    Do $$$AssertEquals(facts.%Size(), 3, "it has three facts")
    If facts.%Size() = 3 {
        Do $$$AssertEquals(facts.%Get(0).at, figures.%Get("humid-period.start"), "the start fact is the start humidity.json states")
        Do $$$AssertEquals(facts.%Get(1).figure.value, figures.%Get("humid-period.hours"), "the length fact's value is the hours humidity.json states")
        Do $$$AssertEquals(facts.%Get(2).figure.value, figures.%Get("humid-period.highest"), "the highest fact's value is the humidity humidity.json states")
        Set params = {"length": (facts.%Get(1).figure.text), "highest": (facts.%Get(2).figure.text)}
        Do $$$AssertEquals(served.title, ##class(OcuDocket.Text.Renderer).Render("storm-warning.warning.title", params), "its title is the catalog's, filled with the facts' figure texts")
    }
    Do $$$AssertTrue(served.title [ "humidity", "its title holds humidity")
    Do $$$AssertEquals(served.assumption, ##class(OcuDocket.Text.Renderer).Render("storm-warning.warning.assumption"), "its assumption is the catalog's")
    Do $$$AssertEquals(served.%IsDefined("softGoods"), 0, "it has no soft goods block")
}

/// (b) A record is served when it is open or confirmed with a listedAt, or failed; a withdrawn, settled or unlisted one is not.
/// They are served in the order of their start and then their uid: the failed record 6 is written before record 1, which shares
/// its start, so the order of the two is their uid's and not the order they were stored in.
Method TestTheStateRuleServesListedAndFailedRecordsInTheOrderOfStartThenUid()
{
    If '..Guard() Quit
    Do ..Write(6, "open", "failed")
    Do ..Write(1, "open", "listed")
    Do ..Write(2, "open")
    Do ..Write(3, "confirmed", "listed", "2026-12-10T08:00:00Z")
    Do ..Write(4, "withdrawn")
    Do ..Write(5, "settled")
    Set warnings = ..Served()
    Set recorded = ..RecordedUid()
    Do $$$AssertEquals(..UidsOf(warnings, recorded), recorded _ " " _ ..Uid(3) _ " " _ ..Uid(1) _ " " _ ..Uid(6), "served: the recorded one (started first), the confirmed one (an earlier start), then the open one and the failed one by uid")
    Set iterator = warnings.%GetIterator()
    While iterator.%GetNext(.index, .warning) {
        Do $$$AssertEquals(warning.%ToJSON(), ..Shaped(warning.uid).%ToJSON(), warning.uid _ " is exactly what the shape builds")
    }
}

/// (c) A failed record is served with state failed and cause product, and the catalog holds its sentence.
Method TestAFailedRecordIsServedWithItsCauseAndTheCatalogHoldsItsSentence()
{
    If '..Guard() Quit
    Do ..Write(6, "open", "failed")
    Set found = ""
    Set iterator = ..Served().%GetIterator()
    While iterator.%GetNext(.index, .warning) {
        If warning.uid = ..Uid(6) Set found = warning
    }
    If '$$$AssertTrue($IsObject(found), "the failed record is served") Quit
    Do $$$AssertEquals(found.state, "failed", "its state is failed")
    Do $$$AssertEquals(found.cause, "product", "its cause is product")
    Do $$$AssertEquals(found.%IsDefined("softGoods"), 0, "it has no soft goods block")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Render("storm-warning.warning.failed"), "This warning could not be made ready.", "the catalog's sentence for a warning that could not be made ready")
}

/// (d) No served title, assumption or fact name says today, tomorrow or now.
Method TestNoServedTextSaysTodayTomorrowOrNow()
{
    If '..Guard() Quit
    Do ..Write(1, "open", "listed")
    Do ..Write(6, "open", "failed")
    Set warnings = ..Served()
    Do $$$AssertTrue(warnings.%Size() >= 3, "the recorded warning and the two written are served")
    Do $$$AssertTrue(..SaysTime("Sorry, not now"), "the check finds a word that is there")
    Set iterator = warnings.%GetIterator()
    While iterator.%GetNext(.index, .warning) {
        Do $$$AssertNotTrue(..SaysTime(warning.title), warning.uid _ ": the title says no time word")
        Do $$$AssertNotTrue(..SaysTime(warning.assumption), warning.uid _ ": the assumption says none")
        Set facts = warning.facts.%GetIterator()
        While facts.%GetNext(.number, .fact) {
            Do $$$AssertNotTrue(..SaysTime(fact.name), warning.uid _ ": the fact name " _ fact.name _ " says none")
        }
    }
}

/// (e) The issue KPI declaration: its KPI name, its cube (the head cube of the humid periods, which only the reconcile builds),
/// the KPI the product holds, and its description.
Method TestTheStormWarningIssueKpiIsHeldOverTheHeadCubeWithAnUncutDescription()
{
    If '..Guard() Quit
    Set declaration = ..#Declaration
    Do $$$AssertEquals($ClassMethod(declaration, "KpiNameOf"), "OcuStormWarning", "the KPI is OcuStormWarning")
    Set cube = "OcuDocket.Ops.OcuHumidPeriodCube"
    Do $$$AssertEquals($ClassMethod(declaration, "CubeNameOf"), $ClassMethod($Parameter(cube, "CubeClass"), "%GetCubeName"), "its cube is the cube of the humid period cube declaration")
    Do $$$AssertEquals(+$Parameter(cube, "OverCandidates"), 1, "which is built over the candidates, by the reconcile only")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get("OcuStormWarning", .held), "the product holds the KPI")
    Do $$$AssertEquals($Select($IsObject(held) && $IsObject(held.deepseeKpiSpec): held.deepseeKpiSpec.cube, 1: ""), $ClassMethod(declaration, "CubeNameOf"), "the product's KPI is defined over that cube")
    Set expected = ##class(OcuDocket.Text.Renderer).RenderForRecord("storm-warning.issue.counted", {}, 128)
    Do $$$AssertTrue(expected [ "humidity", "the title of the issues holds humidity")
    Do $$$AssertNotTrue(expected [ $Char(8230), "and is not cut")
    Do $$$AssertEquals(held.description, expected, "the KPI's description is that title")
    Do $$$AssertTrue($Length(held.label) <= 128, "its label fits a product field")
}

/// The liveWarning of the call GET /v1/humidity, after checking the status and that it is a JSON boolean.
Method LiveWarning() As %Boolean
{
    Set envelope = ##class(OcuDocket.Test.Api.HumidityTest).Envelope(.status)
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "the status is 200: " _ status)
    Do $$$AssertEquals(envelope.data.%GetTypeOf("liveWarning"), "boolean", "liveWarning is a JSON boolean")
    Quit +envelope.data.liveWarning
}

/// The number of storm warning records of the source weather-source that are open, confirmed or failed and are not the test's
/// own, read apart from the area (-1 when the read fails).
ClassMethod OthersLive() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data." _ ..#Object _ " WHERE kind = ? AND source = ? AND state IN ('open', 'confirmed', 'failed') AND uid NOT LIKE ?", ..#Kind, "weather-source", ..#Prefix _ "%")
    If result.%SQLCODE < 0 Quit -1
    If 'result.%Next() Quit -1
    Quit +result.%Get("n")
}

/// (g) liveWarning is true when a storm warning record of the weather source is open or confirmed, listed or not yet listed, or
/// failed; it is false when there is none, or when it is withdrawn or settled, with the recorded sample's open and listed record
/// (another source) beside it. Whether the instance holds a live record of its own is counted apart from the area (OthersLive);
/// when it holds one, the cases that expect false are not shown.
Method TestLiveWarningIsTrueForAnOpenUnlistedOrFailedLiveRecordAndFalseOtherwise()
{
    If '..Guard() Quit
    Set others = ..OthersLive()
    If '$$$AssertTrue(others >= 0, "the live records of the weather source are counted apart from the area") Quit
    Do $$$AssertNotEquals(..RecordedUid(), "", "the recorded sample's record, of another source, is there")
    If others Do $$$LogMessage("the instance holds " _ others _ " live storm warning records of its own, so the cases that expect false are not shown")
    If 'others Do $$$AssertEquals(..LiveWarning(), 0, "no live record of the weather source, the recorded sample's beside it: false")
    Do ..Write(1, "open")
    Do $$$AssertEquals(..LiveWarning(), 1, "an open record not yet listed: true")
    Do ..Clean()
    Do ..Write(2, "open", "listed")
    Do $$$AssertEquals(..LiveWarning(), 1, "an open record listed: true")
    Do ..Clean()
    Do ..Write(3, "confirmed")
    Do $$$AssertEquals(..LiveWarning(), 1, "a confirmed record not yet listed: true")
    Do ..Clean()
    Do ..Write(4, "open", "failed")
    Do $$$AssertEquals(..LiveWarning(), 1, "a failed record: true")
    Do ..Clean()
    Do ..Write(5, "withdrawn")
    Do ..Write(6, "settled")
    If 'others Do $$$AssertEquals(..LiveWarning(), 0, "a withdrawn and a settled record: false")
}

/// (f) The error rows of the area, with area classes made at run time from a template that overrides the head object and the kind
/// (the SQL text of Warnings is constant: it reads the class parameters): a table that does not exist gives no warning; any other
/// SQL error (a table without the head's columns) and a served record that the shape refuses (a kind whose texts the catalog does
/// not hold) answer internal, not a list without it. The classes have no step, so no router finds them; they are deleted after
/// the test, also when it fails.
Method TestAMissingTableGivesNoWarningsAndARecordTheShapeRefusesAnswersInternal()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..MakeArea(..#NoTableClass, "OcuZz72NoSuchObject", ..#Kind), "an area whose head object names no table compiles")
    Set code = ""
    Set none = ..WarningsOfArea(..#NoTableClass, .code)
    Do $$$AssertEquals(code, "", "a table that does not exist raises nothing")
    Do $$$AssertEquals($Select($IsObject(none): none.%Size(), 1: -1), 0, "and gives no warnings")
    Do $$$AssertStatusOK(..MakeArea(..#NoHeadClass, "OcuHumidityReading", "zz72-none"), "an area whose head object names a table without the head's columns compiles")
    Do ..WarningsOfArea(..#NoHeadClass, .code)
    Do $$$AssertEquals(code, "internal", "a table without the head's columns answers internal")
    Set kind = "zz72-nokind"
    Set uid = ..Uid(7)
    Do $$$AssertStatusOK(..MakeArea(..#NoKindClass, ..#Object, kind), "an area of a kind the catalog does not hold compiles")
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "Record", uid, kind, "open", "weather-source"), "a record of that kind is written")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordListed(..#Object, uid, ##class(OcuDocket.Core.Clock).Now(), .written), "and listed")
    Do ..WarningsOfArea(..#NoKindClass, .code)
    Do $$$AssertEquals(code, "internal", "the call answers internal")
    Do ..RemoveAreas()
}

/// The area classes of test (f).
Parameter NoTableClass = "OcuDocket.Test.Api.Zz72NoTableArea";

Parameter NoHeadClass = "OcuDocket.Test.Api.Zz72NoHeadArea";

Parameter NoKindClass = "OcuDocket.Test.Api.Zz72NoKindArea";

XData AreaSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Api.Humidity
    {
    Parameter Step = "";
    Parameter WarningObject = "@OBJECT@";
    Parameter WarningKind = "@KIND@";
    }
}

/// Makes and compiles the area class with the head object and the kind, from the template.
ClassMethod MakeArea(name As %String, object As %String, kind As %String) As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set text = $ClassMethod(fixture, "Source", $ClassName(), "AreaSource", name, "zz72")
    Set text = $Replace($Replace(text, "@OBJECT@", object), "@KIND@", kind)
    Quit $ClassMethod(fixture, "Create", name, text)
}

/// The answer of Warnings of the area class, and in code the code of the error it raised, or an empty string.
ClassMethod WarningsOfArea(name As %String, Output code As %String) As %DynamicArray
{
    Set code = ""
    Set warnings = ""
    Try {
        Set warnings = $ClassMethod(name, "Warnings")
    } Catch ex {
        Set code = ex.Code
    }
    Quit warnings
}

/// Deletes the area classes of test (f).
ClassMethod RemoveAreas()
{
    For name = ..#NoTableClass, ..#NoHeadClass, ..#NoKindClass {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    }
}

}
