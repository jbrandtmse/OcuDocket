/// Pins the issue KPI pattern over OcuCandidate (OcuDocket.Ops.CandidateKpiDeclaration, step 2a) on an installed instance of a
/// stack: the KPI of the test decision zz-test-decision in the product, the one head cube it reads (OcuCandidateHeads, filtered by
/// the kind and counted), the grant on the cube's listing, and the 128 characters of every issue KPI's label and description. STACK
/// ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, creates the permanent custom object OcuCandidate and deletes
/// product issues. It runs only where an install has ended and stops at once on any other instance, before any change. The
/// install's record ^OcuDocket.Config is put back and the fixture's classes are removed when the class ends.
Class OcuDocket.Test.Flow.CandidateKpiTest Extends %UnitTest.TestCase
{

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = $ClassMethod(..#Fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do $ClassMethod(..#Fixture, "Unload")
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The head cube's class, as the cube's logical name gives it.
ClassMethod CubeClass() As %String
{
    Quit ##class(%DeepSee.Utils).%GetCubeClass("OcuCandidateHeads")
}

Method TestTheDecisionKpiIsDefinedOverTheOneCandidateHeadCube()
{
    If '..Guard() Quit
    Set kpi = $Parameter(..#Fixture, "KpiName")
    Set declaration = $Parameter(..#Fixture, "Declaration")
    Do $$$AssertEquals($ClassMethod(declaration, "KpiNameOf"), "OcuZzTestDecision", "the name is Ocu and each part of the kind id with a capital letter")
    Do $$$AssertEquals($Parameter(declaration, "HeadObject"), "OcuDocket.Ops.OcuCandidateObject", "the declaration's head object is OcuCandidate's, set by the pattern")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(kpi, .definition), "the product holds the KPI " _ kpi)
    Do $$$AssertTrue(definition.issueKpi, "it is an issue KPI")
    Do $$$AssertEquals(definition.baseObject, "OcuCandidate", "its base object is the candidate object")
    Do $$$AssertEquals(definition.analysisService, "OcuDocket Analysis", "its analysis is the analysis item")
    Set spec = definition.deepseeKpiSpec
    Do $$$AssertEquals(spec.cube, "OcuCandidateHeads", "the cube is the candidate head cube")
    Do $$$AssertEquals(spec.kpiMeasure, ##class(OcuDocket.Product.Cubes).#HeadCount, "the measure is the head cube's count")
    Do $$$AssertEquals(spec.kpiConditions.%Get(0), "[Kind].[H1].[Kind].&[zz-test-decision]", "it is filtered by its kind")
    Do $$$AssertEquals(spec.kpiConditions.%Get(1), "[Counted].[H1].[Counted].&[yes]", "and by counted")
    Do $$$AssertEquals(..CubeClass(), "OcuDocket.BI.OcuCandidateHeads", "the cube is a generated class of OcuDocket.BI")
    Do $$$AssertEquals(##class(%DeepSee.Utils).%GetSourceClass("OcuCandidateHeads"), "SC.Data.OcuCandidate", "over the candidate object's records")
}

Method TestTheServiceAccountMaySelectTheCandidateHeadCubesListing()
{
    If '..Guard() Quit
    Do ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    Set table = $Translate(..CubeClass(), ".", "_") _ ".Listing"
    Do $$$AssertTrue($SYSTEM.SQL.Security.CheckPrivilege(user, 1, table, "s"), "the service account may select from " _ table)
}

Method TestEveryIssueKpiLabelAndDescriptionOfAKindFitsAProductField()
{
    If '..Guard() Quit
    Set kind = $Parameter(..#Fixture, "Kind")
    Do $$$AssertTrue($Length(##class(OcuDocket.Text.Renderer).Render(kind _ ".issue.counted")) > 128, "the test decision's title is longer than 128 characters before the cut")
    Do $$$AssertTrue($Length(##class(OcuDocket.Text.Renderer).Render(kind _ ".issue.name")) > 128, "and so is its name")
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CandidateKpiDeclaration")
    Do $$$AssertTrue(declarations.%Size() >= 1, "at least one candidate KPI declaration is loaded")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .declaration) {
        Set name = $ClassMethod(declaration, "KpiNameOf")
        Set definition = $ClassMethod(declaration, "Definition", name, $ClassMethod(declaration, "ConditionsOf"), ".counted")
        Do $$$AssertTrue($Length(definition.description) > 0, declaration _ ": the description is not empty")
        Do $$$AssertTrue($Length(definition.description) <= 128, declaration _ ": the description it makes is at most 128 characters: " _ $Length(definition.description))
        Do $$$AssertTrue($Length(definition.label) <= 128, declaration _ ": the label it makes is at most 128 characters: " _ $Length(definition.label))
        Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(name, .stored), declaration _ ": the product holds its KPI")
        Do $$$AssertTrue($Length(stored.description) <= 128, declaration _ ": the description the product holds is at most 128 characters: " _ $Length(stored.description))
        Do $$$AssertTrue($Length(stored.label) <= 128, declaration _ ": the label the product holds is at most 128 characters: " _ $Length(stored.label))
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get($Parameter(..#Fixture, "KpiName"), .definition), "the product holds the test decision's KPI")
    Do $$$AssertEquals(definition.label, ##class(OcuDocket.Text.Renderer).RenderForRecord(kind _ ".issue.name", {}, 128), "its label is its name cut to 128")
    Do $$$AssertEquals($Extract(definition.label, $Length(definition.label)), $Char(8230), "and ends in the ellipsis")
}

Method TestTheTimerIsPausedWhileTheFixtureIsLoaded()
{
    If '..Guard() Quit
    Do $$$AssertTrue($ClassMethod(..#Fixture, "Paused") >= 1, "the fixture holds a pause of the reconciler")
}

}
