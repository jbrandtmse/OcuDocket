/// Pins the three step 1 areas (OcuDocket.Api.Kpi, Lots and Humidity) against the install's step list: with step 1 on, the router's
/// area finder maps each of the six contract paths to its class with the right remainder, the three prefixes are features and the
/// Calls catalog renders; the NotBuilt method of the area base class throws the coded error not-built, and a dispatch through the
/// router answers 200 in the envelope for the two Kpi paths, the Humidity call, the Humidity task check and the Lots task
/// check (Test.Api.KpiAreaTest and Test.Api.LotsTest pin their content; the real declarations are applied
/// and their cubes built first, as a step 1 install leaves them) and the next-expiring-lot call itself is left to LotsTest; with
/// step 1 off, no path is served and no prefix is a feature. The dispatch test applies the loaded declarations through
/// Test.BI.DeclaredKpis.Ready first (which notes the KPI definitions it creates), and every test takes away what Ready created. The
/// install-time step list ^OcuDocket.Config("steps") is put back as it was after each test.
Class OcuDocket.Test.Api.StepOneAreasTest Extends %UnitTest.TestCase
{

/// The six paths of the contract, each as path|class|remainder.
ClassMethod Cases() As %List
{
    Quit $ListBuild("/v1/kpis|OcuDocket.Api.Kpi|/", "/v1/kpis/task-checks|OcuDocket.Api.Kpi|/task-checks", "/v1/lots/next-expiring|OcuDocket.Api.Lots|/", "/v1/lots/next-expiring/task-check|OcuDocket.Api.Lots|/task-check", "/v1/humidity|OcuDocket.Api.Humidity|/", "/v1/humidity/task-check|OcuDocket.Api.Humidity|/task-check")
}

/// The three prefixes of the step 1 areas.
ClassMethod Prefixes() As %List
{
    Quit $ListBuild("kpis", "lots/next-expiring", "humidity")
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketSteps = ^OcuDocket.Config("steps")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.BI.DeclaredKpis).Unready()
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

Method TestStepOneOnMapsEachPathToItsAreaWithTheRemainder()
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Set cases = ..Cases()
    For i = 1:1:$ListLength(cases) {
        Set case = $ListGet(cases, i)
        Set class = ##class(OcuDocket.Api.Area).Resolve($Piece(case, "|", 1), .remainder)
        Do $$$AssertEquals(class, $Piece(case, "|", 2), $Piece(case, "|", 1) _ " is served by its area")
        Do $$$AssertEquals(remainder, $Piece(case, "|", 3), $Piece(case, "|", 1) _ " has its remainder")
    }
}

Method TestStepOneOnListsTheThreePrefixes()
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Set listed = ..Listed()
    Set prefixes = ..Prefixes()
    For i = 1:1:$ListLength(prefixes) {
        Do $$$AssertTrue(listed [ ("," _ $ListGet(prefixes, i) _ ","), $ListGet(prefixes, i) _ " is an area prefix: " _ listed)
        Do $$$AssertTrue(##class(OcuDocket.Api.Status).Get().features.%ToJSON() [ ("""" _ $ListGet(prefixes, i) _ """"), $ListGet(prefixes, i) _ " is a feature of the status call")
    }
}

Method TestStepOneOnRendersTheDashboardName()
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertNotEquals(##class(OcuDocket.Text.Renderer).Render("calls.dashboard.name"), "", "the dashboard's name is not empty")
}

Method TestTheNotBuiltMethodOfTheAreaBaseThrowsTheCode()
{
    Set class = "OcuDocket.Api.Area"
    Set code = ""
    Try {
        Do $ClassMethod(class, "NotBuilt")
    } Catch exception {
        If exception.%IsA("OcuDocket.Api.CodedError") Set code = exception.Code
    }
    Do $$$AssertEquals(code, "not-built", class _ " throws not-built")
}

Method TestADispatchThroughTheRouterAnswersTheEnvelope()
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.BI.DeclaredKpis).Ready(), "the loaded declarations apply and their cubes are built, so the list of KPIs can be read")
    Set cases = ..Cases()
    For i = 1:1:$ListLength(cases) {
        Set path = $Piece($ListGet(cases, i), "|", 1)
        Continue:path="/v1/lots/next-expiring"
        Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch(path, "GET", .httpStatus, .contentType)
        Set answer = {}.%FromJSON(body)
        Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", path _ ": the status is 200: " _ httpStatus)
        Do $$$AssertEquals(answer.%GetTypeOf("data"), $Select($Piece($ListGet(cases, i), "|", 2) = "OcuDocket.Api.Kpi": "array", 1: "object"), path _ ": the data in the envelope")
        Do $$$AssertTrue(answer.%IsDefined("asOf") && answer.%IsDefined("dataset") && answer.%IsDefined("stateVersion"), path _ ": the envelope's fields")
    }
}

Method TestStepOneOffServesNoPathAndListsNoPrefix()
{
    Set ^OcuDocket.Config("steps") = "0"
    Set cases = ..Cases()
    For i = 1:1:$ListLength(cases) {
        Set path = $Piece($ListGet(cases, i), "|", 1)
        Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve(path, .remainder), "", path _ " is served by no area")
    }
    Set listed = ..Listed()
    Set prefixes = ..Prefixes()
    For i = 1:1:$ListLength(prefixes) {
        Do $$$AssertTrue(listed '[ ("," _ $ListGet(prefixes, i) _ ","), $ListGet(prefixes, i) _ " is not an area prefix: " _ listed)
        Do $$$AssertTrue(##class(OcuDocket.Api.Status).Get().features.%ToJSON() '[ ("""" _ $ListGet(prefixes, i) _ """"), $ListGet(prefixes, i) _ " is not a feature of the status call")
    }
}

}
