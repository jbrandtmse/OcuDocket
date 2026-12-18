/// The base of the tier 2 tests of the decision list and the strip, not a test: it prepares a stack for records of the test
/// kinds zz-test-decision, zz-test-job and zz-test-warning (OcuDocket.Test.Product.CandidateKpiFixture and IssueKpiFixture) and
/// gives the helpers that write them as listed records and read the areas through the router (Capture.Dispatch). The plug-in
/// features the install recorded, the demo setting and the as-of date (AsOf, the date the tests' deadlines are written for) are
/// replaced for the class and put back, and the records are removed after each test. STACK ONLY, NEVER A DEVELOPMENT SLOT: it
/// switches steps 1 and 2a on and writes test records.
Class OcuDocket.Test.Api.ListsCase Extends %UnitTest.TestCase
{

Parameter Candidates = "OcuDocket.Test.Product.CandidateKpiFixture";

Parameter Shapes = "OcuDocket.Test.Flow.ShapeTest";

Parameter Object = "OcuCandidate";

Parameter ListedAt = "2026-12-11T09:05:00Z";

/// The as-of date the class reads at: the deadlines and groups the tests write and assert are counted from it.
Parameter AsOf = "2026-12-11";

/// The subject with a space and a character above ASCII (it ends with $Char(233), the e acute). A slash cannot be in it: the web
/// server of the instance answers a path holding %2F with its own 404 before the call reaches OcuDocket.
Parameter OddSubject = "zz-te st ";

Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Kill ^||OcuDocketListsFeatures, ^||OcuDocketListsDemo, ^||OcuDocketListsAsOf
    If $Data(^OcuDocket.Config("pluginFeatures")) Set ^||OcuDocketListsFeatures = ^OcuDocket.Config("pluginFeatures")
    If $Data(^OcuDocket.Config("demo")) Set ^||OcuDocketListsDemo = ^OcuDocket.Config("demo")
    If $Data(^OcuDocket.Config("asOf")) Set ^||OcuDocketListsAsOf = ^OcuDocket.Config("asOf")
    Set ^OcuDocket.Config("asOf") = ..#AsOf
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).Load()
    If $$$ISOK(sc) Set sc = $ClassMethod(..#Candidates, "Attach")
    If $$$ISERR(sc) {
        Do ..Restore()
        Quit sc
    }
    Do ..Clean()
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If ..Ready {
        Do ..Clean()
        Do ..Restore()
    }
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Features(1)
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Takes the fixtures away and puts the recorded features, the demo setting and the as-of date back.
ClassMethod Restore()
{
    Do $ClassMethod(..#Candidates, "Detach")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    If $Data(^||OcuDocketListsFeatures) {
        Set ^OcuDocket.Config("pluginFeatures") = ^||OcuDocketListsFeatures
    } Else {
        Kill ^OcuDocket.Config("pluginFeatures")
    }
    If $Data(^||OcuDocketListsDemo) {
        Set ^OcuDocket.Config("demo") = ^||OcuDocketListsDemo
    } Else {
        Kill ^OcuDocket.Config("demo")
    }
    If $Data(^||OcuDocketListsAsOf) {
        Set ^OcuDocket.Config("asOf") = ^||OcuDocketListsAsOf
    } Else {
        Kill ^OcuDocket.Config("asOf")
    }
}

/// Records the test kinds as the features (with the decision kind unless it is left out), the only plug-ins the list may serve.
ClassMethod Features(decision As %Boolean)
{
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures($Select(decision: ["zz-test-decision", "zz-test-job", "zz-test-warning"], 1: ["zz-test-job", "zz-test-warning"]))
}

/// A JSON text as a capture of the output device holds it: the ellipsis and the arrow, which the device cannot write, are a question mark.
ClassMethod Captured(json As %String) As %String
{
    Quit $Translate(json, $Char(8230, 8594), "??")
}

/// Removes the records and the issues the tests made, the record with the odd uid included.
ClassMethod Clean()
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).PurgeIssues()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).PurgeRecords()
    Do $ClassMethod(..#Candidates, "PurgeRecords")
    Do ..RemoveOdd()
}

/// The uid of the test decision of the name.
ClassMethod Uid(name As %String) As %String
{
    Quit $ClassMethod(..#Shapes, "DecisionUid", name)
}

/// The uid with a space and an e acute in its subject.
ClassMethod OddUid() As %String
{
    Quit $Parameter(..#Candidates, "Kind") _ "__" _ ..#OddSubject _ $Char(233)
}

/// The path part of a uid as the rows link writes it: UTF-8 percent-encoded, a slash as %2F. The router is given the uid as the
/// web server hands it over (decoded), so a test passes the uid itself in the URL it dispatches.
ClassMethod Encoded(uid As %String) As %String
{
    Quit $Replace($ZConvert($ZConvert(uid, "O", "UTF8"), "O", "URL"), "/", "%2F")
}

/// The item of the test decision with the deadline and, when one is given, the money at risk (the total row is that money).
ClassMethod Item(deadline As %String, money As %String = "") As %DynamicObject
{
    Set item = $ClassMethod(..#Candidates, "DecisionItem")
    Do item.%Set("deadline", deadline)
    If money '= "" {
        Do item.%Set("moneyAtRisk", money)
        Do item.rows.rows.%Get(0).cells.%Get(1).%Set("money", money)
    }
    Quit item
}

/// Writes the record of the test decision of the name in the state (listed at ListedAt unless it is not to be), with the deadline
/// and the money.
ClassMethod Put(name As %String, state As %String = "open", deadline As %String = "2026-12-13", money As %String = "", listed As %Boolean = 1) As %String
{
    Set uid = ..Uid(name)
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, $Parameter(..#Candidates, "Kind"), state, ..Item(deadline, money), "kinds", 1, $Select(listed: ..#ListedAt, 1: ""), $Select(state = "failed": "action", 1: "")))
    Quit uid
}

/// Writes a listed test job.
ClassMethod PutJob(name As %String) As %String
{
    Set uid = $ClassMethod(..#Shapes, "JobUid", name)
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, $Parameter(..#Candidates, "JobKind"), "open", $ClassMethod(..#Candidates, "JobItem"), "jobs", 1, ..#ListedAt))
    Quit uid
}

/// Writes a listed open test warning of the name, from the source (the recorded sample unless another is given).
ClassMethod PutWarning(name As %String, source As %String = "recorded-sample") As %String
{
    Set uid = $ClassMethod(..#Shapes, "UidOf", name)
    $$$ThrowOnError(##class(OcuDocket.Test.Product.IssueKpiFixture).Record(uid, , "open", source))
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordListed("OcuHumidPeriod", uid, ..#ListedAt))
    Quit uid
}

/// Writes the records of the HTTP checks of a stack that holds the three test catalogs and no issue KPI: four decisions (open,
/// open and due today, failed, and one not listed), one decision whose subject holds a space and an e acute, one open job, and a
/// live and a recorded warning, all listed but the one; and records the three test kinds as the features. Unseed is its other half.
ClassMethod Seed()
{
    Do ..Put("open")
    Do ..Put("today", "open", "2026-12-11", "500.00")
    Do ..Put("failed", "failed", "2026-12-25", "50.00")
    Do ..Put("unlisted", "open", "2026-12-13", "900.00", 0)
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", ..OddUid(), $Parameter(..#Candidates, "Kind"), "open", ..Item("2026-12-13"), "kinds", 1, ..#ListedAt))
    Do ..PutJob("open")
    Do ..PutWarning("live", "weather-source")
    Do ..PutWarning("recorded")
    Do ..Features(1)
}

/// Removes the records of Seed and of the tests (the issues of the test kind too).
ClassMethod Unseed()
{
    Do ..Clean()
}

/// The call of the url through the router: the answer as an object, and its HTTP status code in status.
ClassMethod Get(url As %String, Output status As %String) As %DynamicObject
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch(url, "GET", .httpStatus, .contentType)
    Set status = $Extract(httpStatus, 1, 3)
    Quit {}.%FromJSON(body)
}

/// Lists the candidate record with the uid at ListedAt, through the data API with the uid written as UTF-8 percent-encoding (the
/// writer's own call writes a character above ASCII in another form, which the product does not find). Only for a test record.
ClassMethod ListNow(uid As %String) As %Status
{
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#Object)
    Quit ##class(OcuDocket.Product.Client).Send("PATCH", ##class(OcuDocket.Product.DataApi).#Root _ path _ "/" _ ..Encoded(uid), {"listedAt": (..#ListedAt)}, .reply)
}

/// Deletes the record with the odd uid, when it exists, through the data API with the uid written as a caller writes it.
ClassMethod RemoveOdd()
{
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#Object)
    Do ##class(OcuDocket.Product.Client).Send("DELETE", ##class(OcuDocket.Product.DataApi).#Root _ path _ "/" _ ..Encoded(..OddUid()), "", .reply)
}

Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

}
