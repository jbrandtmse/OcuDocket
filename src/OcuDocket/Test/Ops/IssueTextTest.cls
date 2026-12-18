/// Pins the text of an issue's analysis (OcuDocket.Ops.IssueKpiDeclaration.Text, the text the product keeps in the analysis
/// record, rootCauseAnalysis): a parameter whose value names an entry <kind>.<parameter>.<value> of the kind's catalog is
/// written as that entry's text (the storm warning's source is "Recorded sample" or "Weather source", never the id
/// recorded-sample), an instant is written in the record form with UTC, a value that names no entry is written as given, and the
/// text is cut to 512 characters; a warning that replaces another (a replaced parameter) ends with the sentence that names the
/// start of the one it replaces. The first test reads the analysis of the installed recorded warning, as the product's analysis
/// process wrote it when the warning was first listed (by this class or an earlier one; no test deletes it), so it pins the code
/// that was loaded then: after loading other code onto a stack, restore the stack (ci/stack.sh restore) before running this class.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches step 1 on and runs the declarations, which seed the sample
/// and list its warning (IssueKpiFixture.ListRecorded). It runs only where an install has ended and stops at once on any other
/// instance, before any change. It stores no row of the sample, deletes no record and no issue, and writes no candidate. The
/// install's record ^OcuDocket.Config is put back and the reconciler resumed when the class ends.
Class OcuDocket.Test.Ops.IssueTextTest Extends %UnitTest.TestCase
{

/// The kind whose analysis text is pinned.
Parameter Kind = "storm-warning";

/// An ISO 8601 instant, as far as the minute, anywhere in a text.
Parameter InstantPattern = "(?s).*\d{4}-\d{2}-\d{2}T\d{2}:\d{2}.*";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// On an instance whose install has ended: pauses the reconciler, saves the install's record, switches steps 0 and 1 on and runs the
/// declarations, which list the recorded warning. On any other instance it touches nothing.
Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

/// Puts the install's record back and resumes the reconciler; the class stored nothing else.
Method OnAfterAllTests() As %Status
{
    Set restored = ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    Do $$$AssertStatusOK(restored, "the install's record is put back and the reconciler resumed")
    Quit restored
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The parameters of a storm warning's analysis text, with the source id given: every value is a string, as the analysis writes them.
ClassMethod Params(source As %String) As %DynamicObject
{
    Quit {"source": (source), "start": "2026-12-11T09:00:00Z", "dataTime": "2026-12-11T05:30:00Z", "hours": "12", "highest": "93"}
}

/// The analysis of the installed recorded warning's issue, as the analysis process wrote it: it names the source "Recorded sample"
/// and gives its instants in the record form ending UTC, and holds neither the id recorded-sample nor an ISO 8601 instant.
Method TestTheRecordedWarningsAnalysisNamesItsSourceAndGivesUtcInstants()
{
    If '..Guard() Quit
    Set state = ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedState(.uid)
    If '$$$AssertEquals(state, "listed", "the recorded warning is listed") Quit
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT rootCauseAnalysis FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE impactedObjectId = ?)", uid)
    Set rows = 0
    While result.%Next() {
        Set rows = rows + 1
        Set text = result.%Get("rootCauseAnalysis")
        Do $$$AssertTrue(text [ "Recorded sample", "the analysis names the source as Recorded sample")
        Do $$$AssertTrue(text [ "UTC", "the analysis gives its instants in UTC")
        Do $$$AssertTrue(text '[ "recorded-sample", "the analysis holds no raw source id")
        Do $$$AssertNotTrue($Match(text, ..#InstantPattern), "the analysis holds no ISO 8601 instant")
    }
    Do $$$AssertEquals(rows, 1, "the recorded warning's issue has one analysis")
}

/// The text of a live warning (source weather-source) names the source "Weather source" and writes both instants in the record form.
Method TestALiveWarningsTextNamesItsSourceAndGivesBothInstantsInTheRecordForm()
{
    If '..Guard() Quit
    Set text = ##class(OcuDocket.Ops.IssueKpiDeclaration).Text(..#Kind, ..Params("weather-source"))
    Do $$$AssertTrue(text [ "Weather source", "the text names the source as Weather source")
    Do $$$AssertTrue(text '[ "weather-source", "the text holds no raw source id")
    Do $$$AssertTrue(text [ "from Friday, December 11, 2026, 9:00 AM UTC", "the start is written in the record form")
    Do $$$AssertTrue(text [ "of Friday, December 11, 2026, 5:30 AM UTC", "the time of the data is written in the record form")
    Do $$$AssertNotTrue($Match(text, ..#InstantPattern), "the text holds no ISO 8601 instant")
}

/// A warning that replaces another (U-120) has the issue text, a space and the replaces sentence, with the replaced start in the
/// record form; without a replaced start the text is today's, and an empty one adds nothing.
Method TestAReplacingWarningsTextNamesTheStartOfTheWarningItReplaces()
{
    If '..Guard() Quit
    Set declaration = "OcuDocket.Ops.IssueKpiDeclaration"
    Set plain = $ClassMethod(declaration, "Text", ..#Kind, ..Params("weather-source"))
    Set params = ..Params("weather-source")
    Do params.%Set("replaced", "2026-12-11T07:00:00Z")
    Set text = $ClassMethod(declaration, "Text", ..#Kind, params)
    Set sentence = "This warning replaces the storm warning for the humid period from Friday, December 11, 2026, 7:00 AM UTC: a newer forecast moved the period's start."
    Do $$$AssertEquals(text, plain _ " " _ sentence, "the text is the issue text, a space and the replaces sentence")
    Do $$$AssertTrue(plain '[ "replaces", "without a replaced start the text is the issue text alone")
    Do $$$AssertNotTrue($Match(text, ..#InstantPattern), "the text holds no ISO 8601 instant")
    Do $$$AssertTrue($Length(text) <= 512, "the text is at most 512 characters")
    Do params.%Set("replaced", "")
    Do $$$AssertEquals($ClassMethod(declaration, "Text", ..#Kind, params), plain, "an empty replaced start adds nothing")
    Do $$$AssertEquals($ClassMethod(declaration, "Replaced", params), "", "the base declaration replaces nothing")
}

/// QA, Story 20.5: a replacing warning's text, the issue text and the replaces sentence together, is cut to 512 characters as a
/// whole, not only each sentence alone: the issue text alone (with a long data time of 20 words, written as given) is under 512
/// characters, so adding the sentence passes 512 and the one cut that holds is the cut of the whole. The text is at most 512
/// characters long, ends in the ellipsis and lacks the end of the sentence.
Method TestAReplacingWarningsTextIsCutToTheWholeOf512Characters()
{
    If '..Guard() Quit
    Set declaration = "OcuDocket.Ops.IssueKpiDeclaration"
    Set words = ""
    For i = 1:1:20 Set words = words _ $Select(words = "": "", 1: " ") _ "xxxxxxxx"
    Set params = ..Params("weather-source")
    Do params.%Set("dataTime", words)
    Set alone = $ClassMethod(declaration, "Text", ..#Kind, params)
    Do $$$AssertTrue(($Length(alone) > 400) && ($Length(alone) < 512) && ($Extract(alone, $Length(alone)) '= $Char(8230)), "the issue text alone is long and not cut")
    Do params.%Set("replaced", "2026-12-11T07:00:00Z")
    Set text = $ClassMethod(declaration, "Text", ..#Kind, params)
    Do $$$AssertTrue($Length(text) <= 512, "the text is at most 512 characters")
    Do $$$AssertEquals($Extract(text, $Length(text)), $Char(8230), "a cut text ends in the ellipsis")
    Do $$$AssertTrue(text '[ "moved the period's start", "and the end of the sentence that did not fit is gone")
}

/// The highest humidity in the text is the whole percent rounded down, as the screen shows it (U-128): a stored 95.6 reads "up to 95
/// percent", never 96 and never 95.6, and the other parameters and the stored value are as given.
Method TestTheHighestIsWrittenRoundedDownAsTheScreenShowsIt()
{
    If '..Guard() Quit
    Set declaration = "OcuDocket.Ops.IssueKpiDeclaration"
    Set params = ..Params("weather-source")
    Do params.%Set("highest", "95.6")
    Set text = $ClassMethod(declaration, "Text", ..#Kind, params)
    Do $$$AssertTrue(text [ "for 12 hours, up to 95 percent.", "95.6 reads up to 95 percent: " _ text)
    Do $$$AssertTrue(text '[ "up to 96", "it never reads 96")
    Do $$$AssertTrue(text '[ "95.6", "and holds no fraction")
    Do $$$AssertEquals(params.%Get("highest"), "95.6", "the stored value of the parameters is as given")
    Do params.%Set("highest", "100")
    Do $$$AssertTrue($ClassMethod(declaration, "Text", ..#Kind, params) [ "up to 100 percent.", "a whole value stays")
    Do params.%Set("highest", "93")
    Do $$$AssertTrue($ClassMethod(declaration, "Text", ..#Kind, params) [ "up to 93 percent.", "a whole figure below 100 reads as it is")
}

/// A value that names no entry of the catalog is written as given.
Method TestAValueThatNamesNoEntryIsWrittenAsGiven()
{
    If '..Guard() Quit
    Set text = ##class(OcuDocket.Ops.IssueKpiDeclaration).Text(..#Kind, ..Params("no-such-source"))
    Do $$$AssertTrue(text [ "The data is from no-such-source, of", "the unknown source is written as given")
    Do $$$AssertTrue(text [ "from Friday, December 11, 2026, 9:00 AM UTC", "its instants are still written in the record form")
}

/// The text is cut to 512 characters, after the entries are filled in, and a cut text ends in the ellipsis.
Method TestTheTextIsCutTo512Characters()
{
    If '..Guard() Quit
    Set params = ..Params("weather-source")
    Do params.%Set("dataTime", $Translate($Justify("", 700), " ", "x"))
    Set text = ##class(OcuDocket.Ops.IssueKpiDeclaration).Text(..#Kind, params)
    Do $$$AssertTrue($Length(text) <= 512, "the text is at most 512 characters")
    Do $$$AssertEquals($Extract(text, $Length(text)), $Char(8230), "a cut text ends in the ellipsis")
    Do $$$AssertTrue(text [ "Weather source", "the source is named before the cut")
}

}
