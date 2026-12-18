/// Pins the issue KPI pattern (OcuDocket.Ops.IssueKpiDeclaration) and the production items of Story 3.2 on an installed instance
/// of a stack: the KPI of the test kind zz-test-warning in the product, the head cube it reads, the grant on the cube's listing, the
/// KPIs area that serves nothing for it, the interval of Queue Issue Analysis, the analysis and reconciler items, and the order of
/// the install-time commands. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches step 1 on, makes product issues and analyses by
/// SQL, one of them running, and deletes them. It runs only where an install has ended and stops at once on any other instance,
/// before any change. The install's record
/// ^OcuDocket.Config is put back and the fixture's classes are removed when the class ends.
Class OcuDocket.Test.Flow.IssueKpiTest Extends %UnitTest.TestCase
{

/// The class the forcing test of DW-424 compiles from NoListingDeclarationSource, and removes again.
Parameter NoListingDeclaration = "OcuDocket.Test.Flow.ZzNoListingKpi";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).Load()
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#NoListingDeclaration)
    Kill ^||OcuNoListingCube
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The KPI's cube class, as the cube's logical name gives it.
ClassMethod CubeClass() As %String
{
    Quit ##class(%DeepSee.Utils).%GetCubeClass("OcuHumidPeriodHeads")
}

/// The configuration's item of the name, or empty.
ClassMethod Item(name As %String) As Ens.Config.Item
{
    Set production = ##class(Ens.Config.Production).%OpenId($Parameter("OcuDocket.Product.Production", "Name"))
    Set found = ""
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = name Set found = production.Items.GetAt(i) Quit
    }
    Quit found
}

/// How many items of the name the configuration holds.
ClassMethod Items(name As %String) As %Integer
{
    Set production = ##class(Ens.Config.Production).%OpenId($Parameter("OcuDocket.Product.Production", "Name"))
    Set count = 0
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = name Set count = count + 1
    }
    Quit count
}

/// The value the item's configuration holds for the setting of the target, or empty.
ClassMethod SettingOf(item As Ens.Config.Item, target As %String, name As %String) As %String
{
    Set value = ""
    For i = 1:1:item.Settings.Count() {
        If (item.Settings.GetAt(i).Target = target) && (item.Settings.GetAt(i).Name = name) Set value = item.Settings.GetAt(i).Value
    }
    Quit value
}

/// The time the cube class's definition and compiled class were last changed, one text.
ClassMethod CubeStamp() As %String
{
    Set class = ..CubeClass()
    Quit ##class(%Dictionary.ClassDefinition).%OpenId(class).TimeChanged _ "|" _ ##class(%Dictionary.CompiledClass).%OpenId(class).TimeChanged
}

Method TestTheKindsKpiIsDefinedOverTheHeadCube()
{
    If '..Guard() Quit
    Set kpi = ##class(OcuDocket.Test.Product.IssueKpiFixture).#KpiName
    Do $$$AssertEquals($ClassMethod(##class(OcuDocket.Test.Product.IssueKpiFixture).#Declaration, "KpiNameOf"), kpi, "the name is Ocu and each part of the kind id with a capital letter")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(kpi, .definition), "the product holds the KPI " _ kpi)
    Do $$$AssertTrue(definition.issueKpi, "it is an issue KPI")
    Do $$$AssertEquals(definition.analysisService, "OcuDocket Analysis", "its analysis is the analysis item")
    Do $$$AssertEquals(definition.defaultIssueSeverity, 3, "its default severity is 3")
    Do $$$AssertEquals(definition.baseObject, "OcuHumidPeriod", "its base object is the head object")
    Set description = definition.description
    Do $$$AssertTrue($Length(description) <= 128, "its description is at most 128 characters: " _ $Length(description))
    Do $$$AssertEquals($Extract(description, $Length(description)), $Char(8230), "and ends in the ellipsis")
    Do $$$AssertEquals(description, ##class(OcuDocket.Text.Renderer).RenderForRecord("zz-test-warning.issue.counted", {}, 128), "it is the title cut to 128")
    Set spec = definition.deepseeKpiSpec
    Do $$$AssertEquals(spec.cube, "OcuHumidPeriodHeads", "the cube is the head cube")
    Do $$$AssertEquals(spec.kpiMeasure, ##class(OcuDocket.Product.Cubes).#HeadCount, "the measure is the head cube's count")
    Do $$$AssertEquals(spec.kpiMeasure, ##class(OcuDocket.Ops.IssueKpiDeclaration).#Measure, "which is the measure the pattern reads")
    Do $$$AssertEquals(spec.kpiConditions.%Get(0), "[Kind].[H1].[Kind].&[zz-test-warning]", "it is filtered by its kind")
    Do $$$AssertEquals(spec.kpiConditions.%Get(1), "[Counted].[H1].[Counted].&[yes]", "and by counted")
    Do $$$AssertEquals(..CubeClass(), "OcuDocket.BI.OcuHumidPeriodHeads", "the cube is a generated class of OcuDocket.BI")
    Do $$$AssertEquals(##class(%DeepSee.Utils).%GetSourceClass("OcuHumidPeriodHeads"), "SC.Data.OcuHumidPeriod", "over the head object's records")
}

Method TestTheServiceAccountMaySelectTheHeadCubesListing()
{
    If '..Guard() Quit
    Do ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    Set table = $Translate(..CubeClass(), ".", "_") _ ".Listing"
    Do $$$AssertTrue($SYSTEM.SQL.Security.CheckPrivilege(user, 1, table, "s"), "the service account may select from " _ table)
}

Method TestTheIssueKpiIsNoTileAndNoTaskCheckRow()
{
    If '..Guard() Quit
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.IssueKpiDeclaration", "KpiName"), "", "the pattern leaves the KPI name empty")
    For path = "/v1/kpis", "/v1/kpis/task-checks" {
        Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch(path, "GET", .httpStatus, .contentType)
        Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", path _ " answers 200: " _ httpStatus)
        Do $$$AssertTrue($IsObject(##class(%Library.DynamicAbstractObject).%FromJSON(body)), path _ " answers a JSON document")
        Do $$$AssertTrue(body '[ "OcuZzTestWarning", path _ " holds no entry for the issue KPI")
    }
}

Method TestTheTimerIsPausedWhileTheFixtureIsLoaded()
{
    If '..Guard() Quit
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.IssueKpiFixture).Paused() >= 1, "the fixture holds a pause of the reconciler")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Production).IsItemRunning($Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")), "so the timer does not run while the class writes open records")
}

Method TestTheQueueIntervalIsOneSecondAndTheItemsAreAddedOnce()
{
    If '..Guard() Quit
    Set before = ##class(OcuDocket.Test.Product.ProductionTest).ClassState()
    Do $$$AssertEquals(..SettingOf(..Item("Queue Issue Analysis"), "Adapter", "CallInterval"), 1, "the configuration holds the interval 1")
    Do $$$AssertNotTrue(##class(Ens.Director).ProductionNeedsUpdate(), "the running production matches its configuration straight after the install, so its host polls every second already")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).UpdateIfNeeded(.updated), "the production is updated when it needs it")
    Do $$$AssertEquals(updated, 0, "and it needed none")
    Do $$$AssertEquals(##class(Ens.Director).GetAdapterSettingValue("Queue Issue Analysis", "CallInterval"), 1, "the director reads the configured interval 1")
    Do $$$AssertEquals(..Items("Queue Issue Analysis"), 1, "Queue Issue Analysis is there once")
    Do $$$AssertEquals(..Items("OcuDocket Analysis"), 1, "the analysis item is there once")
    Do $$$AssertEquals(..Items("OcuDocket Reconciler"), 1, "the reconciler item is there once")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning("OcuDocket Analysis"), "the analysis item runs")
    Do $$$AssertEquals(..Item("OcuDocket Analysis").ClassName, "OcuDocket.Product.Analysis", "it is of the analysis class")
    Do $$$AssertEquals(..Item("OcuDocket Analysis").PoolSize, 1, "with a pool of one")
    Do $$$AssertEquals(..Item("OcuDocket Analysis").Enabled, 1, "and it is enabled")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).HasItem("OcuDocket Reconciler"), "the reconciler item is present")
    Do $$$AssertEquals(..ReconcilerClass(), "OcuDocket.Flow.Reconciler", "it is of the reconciler class")
    Do $$$AssertEquals(##class(OcuDocket.Test.Product.ProductionTest).ClassState(), before, "the product's production class is unchanged")
}

/// The class of the reconciler item.
ClassMethod ReconcilerClass() As %String
{
    Quit ..Item("OcuDocket Reconciler").ClassName
}

/// The product's title and label fields hold 128 characters, and the product raises no issue for a KPI whose description is
/// longer, without an error (SC.Data.Issue.description is MAXLEN 128). So every issue KPI of OcuDocket holds a label and a
/// description of at most 128 characters, in the definition its declaration makes and in the definition the product holds.
Method TestEveryIssueKpiLabelAndDescriptionFitAProductField()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set kind = $Parameter(fixture, "Kind")
    // The control: the catalog's own title and name are longer than 128, so a definition without the cut cannot pass.
    Do $$$AssertTrue($Length(##class(OcuDocket.Text.Renderer).Render(kind _ ".issue.counted")) > 128, "the test kind's title is longer than 128 characters before the cut")
    Do $$$AssertTrue($Length(##class(OcuDocket.Text.Renderer).Render(kind _ ".issue.name")) > 128, "the test kind's name is longer than 128 characters before the cut")
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration")
    Do $$$AssertTrue(declarations.%Size() >= 1, "at least one issue KPI declaration is loaded")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .declaration) {
        Set name = $ClassMethod(declaration, "KpiNameOf")
        Set definition = $ClassMethod(declaration, "Definition", name, $ClassMethod(declaration, "ConditionsOf"), ".counted")
        Do $$$AssertTrue($Length(definition.description) > 0, declaration _ ": the description is not empty")
        Do $$$AssertTrue($Length(definition.description) <= 128, declaration _ ": the description it makes is at most 128 characters: " _ $Length(definition.description))
        Do $$$AssertTrue($Length(definition.label) <= 128, declaration _ ": the label it makes is at most 128 characters: " _ $Length(definition.label))
        Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(name, .stored), declaration _ ": the product holds its KPI")
        Do $$$AssertTrue($Length(stored.description) <= 128, declaration _ ": the description the product holds is at most 128 characters: " _ $Length(stored.description))
        Do $$$AssertTrue($Length(stored.description) > 0, declaration _ ": and it is not empty")
        Do $$$AssertTrue($Length(stored.label) <= 128, declaration _ ": the label the product holds is at most 128 characters: " _ $Length(stored.label))
    }
    Set sc = ##class(OcuDocket.Product.Kpis).Get($Parameter(fixture, "KpiName"), .definition)
    Do $$$AssertEquals(definition.label, ##class(OcuDocket.Text.Renderer).RenderForRecord(kind _ ".issue.name", {}, 128), "the test kind's label is its name cut to 128")
    Do $$$AssertEquals($Extract(definition.label, $Length(definition.label)), $Char(8230), "and ends in the ellipsis")
}

/// An issue KPI declaration whose cube is the one the process-private global ^||OcuNoListingCube names, with no step so that no
/// scan of the loaded declarations finds it.
XData NoListingDeclarationSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.IssueKpiDeclaration
    {
    Parameter Step = "";
    Parameter KindId = "zz-no-listing";
    Parameter HeadObject = "OcuDocket.Ops.OcuHumidPeriodObject";
    ClassMethod CubeNameOf() As %String
    {
        Quit $Get(^||OcuNoListingCube)
    }
    }
}

/// The logical name of a loaded cube of OcuDocket.BI that has no listing, or empty when none is.
ClassMethod CubeWithNoListing() As %String
{
    Set found = ""
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .declaration) {
        If $Parameter(declaration, "HeadObject") '= "" Continue
        Set class = $Parameter(declaration, "CubeClass")
        If '##class(%Dictionary.CompiledClass).%ExistsId(class) Continue
        Set name = $ClassMethod(class, "%GetCubeName")
        Kill listings
        If '##class(%DeepSee.Utils).%CubeExists(name) Continue
        Set sc = ##class(%DeepSee.Utils).%GetCubeListings(name, .listings)
        If $$$ISOK(sc) && '$Data(listings) Set found = name Quit
    }
    Quit found
}

/// DW-424: an issue KPI over a cube with no listing stops the product's task that raises and analyzes issues, so every loaded issue
/// KPI declaration reads a cube that has a listing, and its Check answers OK.
Method TestEveryLoadedIssueKpiReadsACubeWithAListing()
{
    If '..Guard() Quit
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration")
    Do $$$AssertTrue(declarations.%Size() >= 1, "at least one issue KPI declaration is loaded")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .declaration) {
        Set cube = $ClassMethod(declaration, "CubeNameOf")
        Kill listings
        Set sc = ##class(%DeepSee.Utils).%GetCubeListings(cube, .listings)
        Do $$$AssertStatusOK(sc, declaration _ ": the listings of " _ cube _ " are read")
        Do $$$AssertTrue($Data(listings) > 0, declaration _ ": the cube " _ cube _ " has a listing")
        Do $$$AssertStatusOK($ClassMethod(declaration, "Check"), declaration _ ": its Check is OK")
    }
}

/// DW-424, forcing: a declaration whose cube is a loaded BI cube with no listing is refused by Check with NoListingMessage, naming
/// the class and the cube, and its Apply defines no KPI; with a cube that has a listing, Check is OK.
Method TestACubeWithNoListingIsRefusedAndNoKpiIsDefined()
{
    If '..Guard() Quit
    Set class = ..#NoListingDeclaration
    Set bare = ..CubeWithNoListing()
    Do $$$AssertTrue(bare '= "", "a loaded cube of OcuDocket.BI has no listing")
    If bare = "" Quit
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", class, $ClassMethod(fixture, "Source", $ClassName(), "NoListingDeclarationSource", class, "", "")), "the test declaration is compiled")
    Set name = $ClassMethod(class, "KpiNameOf")
    Do ##class(OcuDocket.Product.Kpis).Remove(name)
    Set ^||OcuNoListingCube = "OcuHumidPeriodHeads"
    Do $$$AssertStatusOK($ClassMethod(class, "Check"), "over a cube that has a listing, Check is OK")
    Set ^||OcuNoListingCube = bare
    Set sc = $ClassMethod(class, "Check")
    Do $$$AssertStatusNotOK(sc, "over the cube " _ bare _ ", which has no listing, Check refuses")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ class, "the message names the class: " _ text)
    Do $$$AssertTrue(text [ bare, "the message names the cube: " _ text)
    Do $$$AssertTrue(text [ "has no listing", "the message says that the cube has no listing: " _ text)
    Do $$$AssertEquals(text, $System.Status.GetErrorText($$$ERROR($$$GeneralError, $Replace($Replace($Parameter(class, "NoListingMessage"), "{class}", class), "{cube}", bare))), "it is NoListingMessage")
    Do $$$AssertStatusNotOK($ClassMethod(class, "Apply"), "Apply refuses")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.Kpis).Get(name, .stored), "and the product holds no KPI " _ name)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(class)
    Kill ^||OcuNoListingCube
    Do $$$AssertNotTrue(##class(%Dictionary.ClassDefinition).%ExistsId(class), "the test declaration is removed again")
}

/// The writer's two calls for the head of a candidate list: RecordIssue writes the issue's uid and nothing else, and RecordListed
/// writes the instant once and leaves a record that is listed already as it is.
Method TestTheWriterRecordsTheIssueAndListsARecordOnce()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set object = $Parameter(fixture, "Object")
    Set uid = "zz-test-other__zz-test_20261211T0800Z"
    Do $ClassMethod(fixture, "PurgeRecords")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid, "zz-test-other"), "an open record of a kind with no issue KPI is stored")
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(object, "kind, state, subject, issueUid, listedAt", uid)
    Do $$$AssertEquals(row.issueUid _ "|" _ row.listedAt, "|", "it holds no issue and is not listed")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(object, uid, "zz-test-issue-uid"), "the issue is recorded")
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(object, "kind, state, subject, issueUid, listedAt", uid)
    Do $$$AssertEquals(row.issueUid, "zz-test-issue-uid", "the record holds the issue's uid")
    Do $$$AssertEquals(row.listedAt, "", "and is not listed")
    Do $$$AssertEquals(row.kind _ "|" _ row.state _ "|" _ row.subject, "zz-test-other|open|zz-test_20261211T0800Z", "and its other fields are as they were")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordListed(object, uid, "2026-12-11T10:00:00Z", .written), "the record is listed")
    Do $$$AssertEquals(written, 1, "the writer says that it wrote")
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(object, "issueUid, listedAt, lastUpdatedTime", uid)
    Do $$$AssertEquals(row.listedAt, "2026-12-11T10:00:00Z", "listedAt is the instant")
    Do $$$AssertEquals(row.issueUid, "zz-test-issue-uid", "and the issue's uid is as it was")
    Set stamp = row.lastUpdatedTime
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordListed(object, uid, "2026-12-11T11:00:00Z", .written), "a record that is listed already is listed again")
    Do $$$AssertEquals(written, 0, "the writer says that it wrote nothing")
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(object, "issueUid, listedAt, lastUpdatedTime", uid)
    Do $$$AssertEquals(row.listedAt, "2026-12-11T10:00:00Z", "listedAt is the first instant")
    Do $$$AssertEquals(row.lastUpdatedTime, stamp, "and the record was not written")
    Do $ClassMethod(fixture, "PurgeRecords")
}

/// The writer's failure of a record: an open record becomes failed with the cause, and a record in any other state, or none, is
/// left as it is.
Method TestRecordFailedWritesOnlyAnOpenRecord()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set object = $Parameter(fixture, "Object")
    Set open = "zz-test-other__zz-test_20261211T0810Z", withdrawn = "zz-test-other__zz-test_20261211T0820Z"
    Do $ClassMethod(fixture, "PurgeRecords")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", open, "zz-test-other"), "an open record of a kind with no issue KPI is stored")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", withdrawn, "zz-test-other", "withdrawn"), "a withdrawn record is stored")
    Set columns = "state, cause, kind, subject, lastUpdatedTime"
    Set withdrawnBefore = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(object, columns, withdrawn)
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(object, open, "product", .written), "the open record is failed")
    Do $$$AssertEquals(written, 1, "the writer says that it wrote")
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(object, columns, open)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the record is failed with the cause")
    Do $$$AssertEquals(row.kind _ "|" _ row.subject, "zz-test-other|zz-test_20261211T0810Z", "and its other fields are as they were")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(object, withdrawn, "product", .written), "the withdrawn record is offered")
    Do $$$AssertEquals(written, 0, "the writer says that it wrote nothing")
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(object, columns, withdrawn)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "withdrawn|", "the withdrawn record is still withdrawn, with no cause")
    Do $$$AssertEquals(row.lastUpdatedTime, withdrawnBefore.lastUpdatedTime, "and was not written")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(object, open, "action", .written), "the failed record is offered")
    Do $$$AssertEquals(written, 0, "the writer says that it wrote nothing")
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(object, columns, open).cause, "product", "and its cause is as it was")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(object, "zz-test-other__zz-missing", "product", .written), "a record that does not exist is offered")
    Do $$$AssertEquals(written, 0, "the writer says that it wrote nothing")
    Do $ClassMethod(fixture, "PurgeRecords")
}

/// IssueOf takes an issue that is not closed before a closed one, then the lowest uid, and never goes by the row ID (DW-175).
/// StatusOf, Spent, Settled and AnalysisStarted read an issue by its uid, and an empty close list is no error.
Method TestIssueOfPrefersAnIssueThatIsNotClosedAndTheReadsAnswerByUid()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", issues = "OcuDocket.Product.Issues"
    Set trigger = "OcuZzIssueOf", object = $Parameter(fixture, "Object"), record = "zz-test-other__zz-issueof"
    Do $ClassMethod(fixture, "RemoveIssues", trigger)
    Try {
        // The closed issue has the lowest uid and the issue made last has the highest row ID: neither makes it the one chosen.
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", trigger, "zz-issueof-b", record, "workflow action error"), "an issue whose workflow action failed is made")
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", trigger, "zz-issueof-a", record, "closed"), "a closed issue is made")
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", trigger, "zz-issueof-c", record, "open"), "an open issue is made")
        Do $$$AssertStatusOK($ClassMethod(issues, "IssueOf", trigger, object, record, .issueUid, .analyzed), "the issue of the record is found")
        Do $$$AssertEquals(issueUid, "zz-issueof-b", "an issue that is not closed comes before a closed one, and the lowest uid of them first")
        Do $$$AssertEquals(analyzed, 0, "it has no analysis")
        Do $$$AssertEquals($ClassMethod(issues, "StatusOf", "zz-issueof-a"), "closed", "StatusOf reads closed")
        Do $$$AssertEquals($ClassMethod(issues, "StatusOf", "zz-issueof-c"), "open", "StatusOf reads open")
        Do $$$AssertEquals($ClassMethod(issues, "StatusOf", "zz-issueof-missing"), "", "StatusOf reads empty for an issue that does not exist")
        Do $$$AssertEquals($ClassMethod(issues, "Spent", "zz-issueof-a"), 1, "a closed issue is spent")
        Do $$$AssertEquals($ClassMethod(issues, "Spent", "zz-issueof-b"), 1, "an issue whose workflow action failed is spent")
        Do $$$AssertEquals($ClassMethod(issues, "Spent", "zz-issueof-c"), 0, "an open issue with no analysis is not spent")
        Do $$$AssertEquals($ClassMethod(issues, "AnalysisStarted", "zz-issueof-c"), "", "an issue with no analysis has no start")
        Do $$$AssertEquals($ClassMethod(issues, "Settled", "zz-issueof-c"), 1, "and nothing runs that would stop its close")
        Do $$$AssertStatusOK($ClassMethod(issues, "Close", []), "an empty list closes nothing and is no error")
        // The latest analysis, by run sequence, decides: a failed first run, then a completed second one, is not spent.
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-issueof-c", 1, "failed"), "a failed first analysis is made")
        Do $$$AssertEquals($ClassMethod(issues, "Spent", "zz-issueof-c"), 1, "an issue whose latest analysis failed is spent")
        Do $$$AssertEquals($ClassMethod(issues, "Settled", "zz-issueof-c"), 1, "and the product can close it")
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-issueof-c", 2, "completed"), "a completed second analysis is made")
        Do $$$AssertEquals($ClassMethod(issues, "Spent", "zz-issueof-c"), 0, "with a completed latest analysis the issue is not spent")
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-issueof-c", 3, "terminated"), "a terminated third analysis is made")
        Do $$$AssertEquals($ClassMethod(issues, "Spent", "zz-issueof-c"), 1, "an issue whose latest analysis was terminated is spent")
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-issueof-c", 4, "running custom bp"), "a running fourth analysis is made")
        Do $$$AssertEquals($ClassMethod(issues, "Spent", "zz-issueof-c"), 0, "an issue whose latest analysis runs is not spent")
        Do $$$AssertEquals($ClassMethod(issues, "Settled", "zz-issueof-c"), 0, "and the product cannot close it yet")
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-issueof-c", 5, "workflow"), "a fifth analysis that waits on its workflow task is made")
        Do $$$AssertEquals($ClassMethod(issues, "Spent", "zz-issueof-c"), 0, "an issue whose latest analysis waits is not spent")
        Do $$$AssertEquals($ClassMethod(issues, "Settled", "zz-issueof-c"), 1, "and the product can close it (E-46)")
        Do $ClassMethod(fixture, "RemoveIssues", trigger)
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", trigger, "zz-issueof-a", record, "closed"), "now two closed issues are made")
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", trigger, "zz-issueof-b", record, "closed"), "the second")
        Do $$$AssertStatusOK($ClassMethod(issues, "IssueOf", trigger, object, record, .issueUid), "the issue of the record is found")
        Do $$$AssertEquals(issueUid, "zz-issueof-a", "of two closed issues the lowest uid is taken, not the one made last")
    } Catch exception {
        Do $$$AssertFailure("the issue reads raised " _ exception.DisplayString())
    }
    Do $ClassMethod(fixture, "RemoveIssues", trigger)
}

/// Elapsed counts the whole seconds from one instant to another, across a day and a year, and Overdue says whether that reaches
/// the 120 seconds a warning's analysis may take. Neither reads a clock.
Method TestElapsedCountsWholeSeconds()
{
    Set class = "OcuDocket.Flow.Reconcile"
    Do $$$AssertEquals($ClassMethod(class, "Elapsed", "2026-12-11T10:00:00Z", "2026-12-11T10:00:00Z"), 0, "the same instant is 0 seconds")
    Do $$$AssertEquals($ClassMethod(class, "Elapsed", "2026-12-11T10:00:00Z", "2026-12-11T10:01:59Z"), 119, "a minute and 59 seconds is 119")
    Do $$$AssertEquals($ClassMethod(class, "Elapsed", "2026-12-11T23:59:30Z", "2026-12-12T00:00:10Z"), 40, "across a day boundary it is 40")
    Do $$$AssertEquals($ClassMethod(class, "Elapsed", "2026-12-31T23:59:59Z", "2027-01-01T00:00:00Z"), 1, "across a year boundary it is 1")
    Do $$$AssertEquals($ClassMethod(class, "Elapsed", "2026-12-10T00:00:00Z", "2026-12-12T00:00:01Z"), 172801, "two days and a second is 172801")
    Do $$$AssertEquals($ClassMethod(class, "Elapsed", "2026-12-12T00:00:10Z", "2026-12-11T23:59:30Z"), -40, "an instant before the first is negative")
    Do $$$AssertEquals($ClassMethod(class, "Overdue", "2026-12-11T10:00:00Z", "2026-12-11T10:02:00Z"), 1, "120 seconds are overdue for a warning's analysis")
    Do $$$AssertEquals($ClassMethod(class, "Overdue", "2026-12-11T10:00:00Z", "2026-12-11T10:01:59Z"), 0, "119 are not")
    Do $$$AssertEquals($ClassMethod(class, "Overdue", "2026-12-11T23:59:30Z", "2026-12-12T00:01:30Z"), 1, "120 across a day boundary are")
}

Method TestTheReconcileIsSentAfterTheRecomputeAtInstall()
{
    Set commands = ##class(OcuDocket.Ops.AfterInstall).InstallCommands()
    Do $$$AssertEquals(commands.%Get(0), "OcuDocket.Flow.Recompute", "the recompute is sent first")
    Do $$$AssertEquals(commands.%Get(1), "OcuDocket.Flow.Reconcile", "and the reconcile second")
    Do $$$AssertEquals(+$Parameter("OcuDocket.Flow.Reconcile", "InstallOrder"), 2, "its install order is 2")
}

Method TestARepeatChangesNothing()
{
    If '..Guard() Quit
    Set kpi = ##class(OcuDocket.Test.Product.IssueKpiFixture).#KpiName
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(kpi, .before), "the KPI is read")
    Set stamp = ..CubeStamp()
    Set interval = ..SettingOf(..Item("Queue Issue Analysis"), "Adapter", "CallInterval")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declarations run again")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(kpi, .after), "the KPI is read again")
    Do $$$AssertEquals(after.%ToJSON(), before.%ToJSON(), "the KPI is as it was")
    Do $$$AssertEquals(..CubeStamp(), stamp, "the head cube class was not written or compiled again")
    Do $$$AssertEquals(..SettingOf(..Item("Queue Issue Analysis"), "Adapter", "CallInterval"), interval, "the interval is as it was")
    Do $$$AssertEquals(..Items("OcuDocket Analysis"), 1, "and the analysis item is there once")
    Do $$$AssertEquals(..Items("OcuDocket Reconciler"), 1, "and the reconciler item is there once")
    Do $$$AssertEquals(..Items("Queue Issue Analysis"), 1, "and Queue Issue Analysis is there once")
}

}
