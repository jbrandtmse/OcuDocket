/// Pins OcuDocket.Flow.Shape on an installed instance of a stack. The warning part: the warning of a test humid period shaped from
/// its record with every text from the kind's catalog and every figure from the formatter, with its issue and listedAt once
/// listed, as it stood when failed, with no cause and its soft goods in every other state, with the soft goods block of the one
/// loaded provider (asked with the object, the context and the row as stored; none when it answers an empty string or its step is
/// off), and the refusals. The item part (step 2a): the decisions and jobs of the test kinds zz-test-decision and zz-test-job,
/// written as OcuCandidate records with the detail that ocudocket.items:fields makes (OcuDocket.Test.Product.CandidateKpiFixture),
/// served open, failed, settled and withdrawn, as jobs open, confirmed, failed and listed, with the asks-first rule at the large
/// amount, the rows, the decision list's row, the record texts and the copy of a settled decision (Copy, which the decision log keeps). Each run first clears providers and records an aborted earlier
/// run left. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, writes open records of the test kinds (the
/// reconciler is paused while they exist), compiles test providers and a probe of Shape whose saved copy is a temporary folder
/// (removed after the test, with the folder). It runs only where an install has ended and stops at once
/// on any other instance, before any change. Samples() shapes the same records for the tier 2 script
/// ci/tier2/warning-shape.test.sh, which validates them against the contract.
Class OcuDocket.Test.Flow.ShapeTest Extends %UnitTest.TestCase
{

/// The head object of the test kind.
Parameter Object = "OcuHumidPeriod";

/// The fixture of the test decision and the test job, and the head object of their records.
Parameter Candidates = "OcuDocket.Test.Product.CandidateKpiFixture";

Parameter CandidateObject = "OcuCandidate";

/// The catalog of the test job that has no sentence of its own: kind zz-test-plain.
Parameter PlainCatalog = "OcuDocket.Test.Flow.ZzPlainJobCatalog";

/// The catalog of a test decision kind whose catalog has no .rows.hide and no .weeks.hide key: kind zz-test-bare. It is the
/// zz-test-decision catalog with its prefix changed and those two keys left out (BareDecision).
Parameter BareCatalog = "OcuDocket.Test.Flow.ZzBareDecisionCatalog";

/// The probe of Shape that reads its saved copy from a folder (the source is NoResetTextTest's ShapeSource), for the failure
/// sentences of an install with no saved copy.
Parameter NoResetProbe = "OcuDocket.Test.Flow.ProbeShapeNoReset";

/// The two test soft goods providers.
Parameter ProviderOne = "OcuDocket.Test.Flow.ZzSoftGoodsOne";

Parameter ProviderTwo = "OcuDocket.Test.Flow.ZzSoftGoodsTwo";

/// The source of a test provider: it answers one block for every record.
XData ProviderSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.SoftGoods
    {
    Parameter Step = "@STEP@";
    ClassMethod Block(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
    {
        Quit {"sentence": "Test soft goods: two groups are stored in the humid period.", "units": {"text": "40 units", "value": "40"}, "value": {"text": "$1,000.00", "value": "1000.00"}, "groups": [{"name": "Test group", "units": {"text": "40 units", "value": "40"}, "value": {"text": "$1,000.00", "value": "1000.00"}}]}
    }
    }
}

/// The catalog of a test job whose kind has no .sentence key.
XData PlainJobCatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zz-test-plain";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zz-test-plain.job.title": "Remove expired stock",
        "zz-test-plain.job.figures": "{lots} and {amount}",
        "zz-test-plain.rows.label": "See the lots",
        "zz-test-plain.job.agree": "Agree to remove {amount}",
        "zz-test-plain.job.progress": "Removing {lots}",
        "zz-test-plain.job.confirmed": "Confirmed: {lots}",
        "zz-test-plain.job.result": "Removed {lots} of expired stock.",
        "zz-test-plain.col.value": "Value",
        "zz-test-plain.note.left": "Left out",
        "zz-test-plain.lot.one": "lot",
        "zz-test-plain.lot.many": "lots"
    }
    }
    }
}

/// The source of a test provider that tells what it is asked: its sentence holds the object, the as-of date of the context
/// and every name of the row with its stored text and type.
XData EchoSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.SoftGoods
    {
    Parameter Step = "@STEP@";
    ClassMethod Block(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
    {
        Set asof = $Select($IsObject(context): context.AsOf, 1: "none")
        Set told = ""
        Set iterator = row.%GetIterator()
        While iterator.%GetNext(.key, .value) {
            Set told = told _ $Select(told = "": "", 1: ",") _ key _ "=" _ value _ "(" _ row.%GetTypeOf(key) _ ")"
        }
        Quit {"sentence": (objectName _ "|" _ asof _ "|" _ told), "units": {"text": "1 unit", "value": "1"}, "value": {"text": "$1.00", "value": "1.00"}, "groups": []}
    }
    }
}

/// The source of a test provider that gives no block: it does not override Block, which answers an empty string.
XData NoBlockSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.SoftGoods
    {
    Parameter Step = "@STEP@";
    }
}

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).Load()
    If $$$ISOK(sc) Set sc = $ClassMethod(..#Candidates, "Attach")
    If $$$ISERR(sc) {
        Do $ClassMethod(..#Candidates, "Detach")
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
        Quit sc
    }
    Do ..Clean()
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do $ClassMethod(..#Candidates, "Detach")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    Quit $$$OK
}

/// The temporary folder a test made to stand for a saved copy, or empty.
Property CopyFolder As %String;

/// Takes away the providers and the records the test made, and the folder that stood for a saved copy.
Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    Kill ^||OcuDocketTest("folder")
    If ..CopyFolder '= "" Do ##class(%File).RemoveDirectoryTree(..CopyFolder)
    Set ..CopyFolder = ""
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Removes both providers, then the issues and the records of the test kind.
ClassMethod Clean()
{
    Do ..Remove(..#ProviderOne)
    Do ..Remove(..#ProviderTwo)
    Do ..Remove(..#PlainCatalog)
    Do ..Remove(..#BareCatalog)
    Do ..Remove(..#NoResetProbe)
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).PurgeIssues()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).PurgeRecords()
    Do $ClassMethod(..#Candidates, "PurgeRecords")
}

/// Compiles the provider of the name from the XData (ProviderSource unless another is given), at step 1 unless another is given.
ClassMethod Provide(name As %String, xdata As %String = "ProviderSource", step As %String = "1")
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    $$$ThrowOnError($ClassMethod(fixture, "Create", name, $ClassMethod(fixture, "Source", $ClassName(), xdata, name, "", step)))
}

/// Removes the provider of the name when it exists.
ClassMethod Remove(name As %String)
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
}

/// The uid of the test record of the name.
ClassMethod UidOf(name As %String) As %String
{
    Quit ##class(OcuDocket.Test.Product.IssueKpiFixture).#Kind _ "__zz-test_" _ name
}

/// Writes the test record of the name (source recorded-sample), takes it to the state the name says (listed: its issue and
/// listedAt; failed: failed by the product; open or soft: left open), and answers its warning as the shape serves it.
ClassMethod Make(name As %String) As %DynamicObject
{
    Set uid = ..UidOf(name)
    $$$ThrowOnError(##class(OcuDocket.Test.Product.IssueKpiFixture).Record(uid, ##class(OcuDocket.Test.Product.IssueKpiFixture).#Kind, "open", "recorded-sample"))
    If name = "listed" {
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(..#Object, uid, "zz-test-issue-1"))
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordListed(..#Object, uid, "2026-12-11T09:05:00Z"))
    } ElseIf name = "failed" {
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(..#Object, uid, "product"))
    }
    $$$ThrowOnError(##class(OcuDocket.Flow.Shape).Warning(..#Object, uid, , .warning))
    Quit warning
}

/// Not a test: the shaped warnings {open, listed, failed, softGoods} and the shaped items {decisionOpen, decisionFailed,
/// decisionSettled, decisionRow, rows, jobOpen, jobList, jobConfirmed, jobFailed} of the test records, for the tier 2 script. It
/// loads the fixtures, and removes its records and its provider and unloads the fixtures on every path. A failure is the text in
/// error.
ClassMethod Samples() As %DynamicObject
{
    Set samples = {}
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" {
        Do samples.%Set("error", "No install has ended on this instance: the samples are made only on a stack.")
        Quit samples
    }
    Try {
        $$$ThrowOnError(##class(OcuDocket.Test.Product.IssueKpiFixture).Load())
        $$$ThrowOnError($ClassMethod(..#Candidates, "Attach"))
        Do ..Clean()
        Do samples.%Set("open", ..Make("open"))
        Do samples.%Set("listed", ..Make("listed"))
        Do ..Provide(..#ProviderOne)
        Do samples.%Set("softGoods", ..Make("soft"))
        Do samples.%Set("failed", ..Make("failed"))
        Do ..ItemSamples(samples)
    } Catch ex {
        Do samples.%Set("error", $System.Status.GetErrorText(ex.AsStatus()))
    }
    Try {
        Do ..Clean()
    } Catch ex {
        If 'samples.%IsDefined("error") Do samples.%Set("error", $System.Status.GetErrorText(ex.AsStatus()))
    }
    Do $ClassMethod(..#Candidates, "Detach")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    Quit samples
}

/// The context of the item tests: the as-of date 2026-12-11, and the setting large-amount when one is given.
ClassMethod Context(large As %String = "") As OcuDocket.Core.Context
{
    Set context = ##class(OcuDocket.Core.Context).%New()
    Set context.AsOf = "2026-12-11"
    Set context.Settings = {}
    If large '= "" Do context.Settings.%Set("large-amount", large, "string")
    Quit context
}

/// The uid of the test decision of the name, and of the test job of the name.
ClassMethod DecisionUid(name As %String) As %String
{
    Quit $Parameter(..#Candidates, "Kind") _ "__zz-test_" _ name
}

ClassMethod JobUid(name As %String) As %String
{
    Quit $Parameter(..#Candidates, "JobKind") _ "__zz-test_" _ name
}

/// Writes the record of the test decision of the name in the state, with the item (the fixture's test decision when none is
/// given); a state failed is reached through the writer, with the cause action.
ClassMethod WriteDecision(name As %String, state As %String = "open", item As %DynamicObject = "") As %String
{
    Set uid = ..DecisionUid(name)
    If '$IsObject(item) Set item = $ClassMethod(..#Candidates, "DecisionItem")
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, $Parameter(..#Candidates, "Kind"), $Select(state = "failed": "open", 1: state), item))
    If state = "failed" {
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(..#CandidateObject, uid, "action"))
    }
    Quit uid
}

/// Writes the record of the test job of the name in the state (failed through the writer, with the cause product); acts says
/// whether its module has a plan.
ClassMethod WriteJob(name As %String, state As %String = "open", acts As %Boolean = 1, item As %DynamicObject = "") As %String
{
    Set uid = ..JobUid(name)
    If '$IsObject(item) Set item = $ClassMethod(..#Candidates, "JobItem")
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, $Parameter(..#Candidates, "JobKind"), $Select(state = "failed": "open", 1: state), item, "jobs", acts))
    If state = "failed" {
        $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(..#CandidateObject, uid, "product"))
    }
    Quit uid
}

/// The item of the uid as the shape serves it: an exception when the shape answers an error.
ClassMethod Serve(uid As %String, context As OcuDocket.Core.Context, settled As %DynamicObject = "") As %DynamicObject
{
    $$$ThrowOnError(##class(OcuDocket.Flow.Shape).Item(uid, context, settled, .item))
    Quit item
}

/// The decision log extras of a settled decision.
ClassMethod Settled() As %DynamicObject
{
    Quit {"chosenOption": "cancel", "approvedBy": "Sam", "channel": "screen", "approvedAt": "2026-12-11T14:05:00Z", "logEntry": "log-0001"}
}

/// The record of the uid as a row of its columns, read by SQL, as a decision list or a record text needs it.
ClassMethod RowOf(uid As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow(..#CandidateObject, "uid, kind, subject, state, issueUid, listedAt, cause, detail", uid)
}

/// Adds the item samples to the object.
ClassMethod ItemSamples(samples As %DynamicObject)
{
    Set context = ..Context()
    Set fixture = ..#Candidates
    Do samples.%Set("decisionOpen", ..Serve(..WriteDecision("open"), context))
    Do samples.%Set("decisionFailed", ..Serve(..WriteDecision("failed", "failed"), context))
    Do samples.%Set("decisionSettled", ..Serve(..WriteDecision("settled", "settled"), context, ..Settled()))
    Do samples.%Set("decisionRow", ##class(OcuDocket.Flow.Shape).DecisionRowOf(..RowOf(..DecisionUid("open")), context))
    $$$ThrowOnError(##class(OcuDocket.Rules.Bridge).Call("ocudocket.items:rows", [($Parameter(fixture, "Kind")), "kinds", ($ClassMethod(fixture, "DecisionItem"))], .rows))
    Do samples.%Set("rows", ##class(OcuDocket.Flow.Shape).RowsOf($Parameter(fixture, "Kind"), rows, context))
    Do samples.%Set("jobOpen", ..Serve(..WriteJob("open"), context))
    Set noAmount = $ClassMethod(fixture, "JobItem")
    Do noAmount.%Set("amount", "", "null")
    Do samples.%Set("jobList", ..Serve(..WriteJob("list", "open", 0, noAmount), context))
    Do samples.%Set("jobConfirmed", ..Serve(..WriteJob("confirmed", "confirmed"), context))
    Do samples.%Set("jobFailed", ..Serve(..WriteJob("failed", "failed"), context))
}

/// The JSON text with every character above 127 written as its \u escape, so that a terminal session prints it as ASCII.
ClassMethod Ascii(json As %String) As %String
{
    Set out = ""
    For i = 1:1:$Length(json) {
        Set code = $Ascii(json, i)
        If code > 127 {
            Set hex = $ZHex(code)
            Set out = out _ "\u" _ $Extract("0000", 1, 4 - $Length(hex)) _ $ZConvert(hex, "L")
        } Else {
            Set out = out _ $Extract(json, i)
        }
    }
    Quit out
}

/// The names of the keys of the object, in order, joined by commas.
ClassMethod Keys(object As %DynamicObject) As %String
{
    Set keys = ""
    Set iterator = object.%GetIterator()
    While iterator.%GetNext(.key) {
        Set keys = keys _ $Select(keys = "": "", 1: ",") _ key
    }
    Quit keys
}

Method TestAnOpenWarningIsShapedFromItsRecordWithEveryTextFromTheCatalog()
{
    If '..Guard() Quit
    Set render = "OcuDocket.Text.Renderer"
    Set warning = ..Make("open")
    Do $$$AssertEquals(..Keys(warning), "uid,kind,subject,state,issueUid,listedAt,title,facts,source,dataTime,assumption", "the keys are the head, the title, the facts, the source, the data time and the assumption: no cause, no softGoods")
    Do $$$AssertEquals(warning.uid, ..UidOf("open"), "the uid as stored")
    Do $$$AssertEquals(warning.kind, "zz-test-warning", "the kind as stored")
    Do $$$AssertEquals(warning.subject, "zz-test_open", "the subject as stored")
    Do $$$AssertEquals(warning.state, "open", "the state as stored")
    Do $$$AssertEquals(warning.%GetTypeOf("issueUid"), "null", "an empty issueUid is JSON null")
    Do $$$AssertEquals(warning.%GetTypeOf("listedAt"), "null", "an empty listedAt is JSON null")
    Do $$$AssertEquals(warning.title, $ClassMethod(render, "Render", "zz-test-warning.warning.title", {"length":"12 hours", "highest":"93%"}), "the title takes the figures' texts")
    Do $$$AssertEquals(warning.title, "Test warning: high humidity for 12 hours, up to 93%.", "and reads as the catalog line says")
    Do $$$AssertEquals(warning.source, "recorded-sample", "the source as stored")
    Do $$$AssertEquals(warning.dataTime, "2026-12-11T05:30:00Z", "the data time as stored")
    Do $$$AssertEquals(warning.assumption, $ClassMethod(render, "Render", "zz-test-warning.warning.assumption"), "the assumption is its render")
    Set facts = warning.facts
    Do $$$AssertEquals(facts.%Size(), 3, "three facts, in the order of the list")
    Set start = facts.%Get(0)
    Do $$$AssertEquals(start.name, $ClassMethod(render, "Render", "zz-test-warning.start.name"), "the start's name is its render")
    Do $$$AssertEquals(start.at, "2026-12-11T09:00:00Z", "the start is the instant as stored")
    Do $$$AssertEquals(start.%GetTypeOf("at"), "string", "as a string")
    Do $$$AssertNotTrue(start.%IsDefined("figure"), "and has no figure")
    Do $$$AssertEquals(start.notes.%Size(), 0, "and no notes")
    Set length = facts.%Get(1)
    Do $$$AssertEquals(length.name, $ClassMethod(render, "Render", "zz-test-warning.length.name"), "the length's name is its render")
    Do $$$AssertEquals(length.figure.text, "12 hours", "the length's text is the count with its noun")
    Do $$$AssertEquals(length.figure.value, "12", "and its value is the stored number")
    Do $$$AssertEquals(length.figure.%GetTypeOf("value"), "string", "as a string")
    Do $$$AssertNotTrue(length.%IsDefined("at"), "and has no at")
    Do $$$AssertEquals(length.notes.%Size(), 0, "and no notes")
    Set highest = facts.%Get(2)
    Do $$$AssertEquals(highest.name, $ClassMethod(render, "Render", "zz-test-warning.highest.name"), "the highest's name is its render")
    Do $$$AssertEquals(highest.figure.text, "93%", "the highest's text is the humidity")
    Do $$$AssertEquals(highest.figure.value, "93", "and its value is the stored number")
    Do $$$AssertEquals(highest.figure.%GetTypeOf("value"), "string", "as a string")
    Do $$$AssertEquals(highest.notes.%Size(), 1, "the one fact with a note has one")
    Do $$$AssertEquals(highest.notes.%Get(0), $ClassMethod(render, "Render", "zz-test-warning.highest.note"), "which is its render")
    Do $$$AssertEquals(highest.notes.%Get(0), "A test note: the highest reading of the period.", "as the catalog says")
}

Method TestAListedWarningCarriesItsIssueAndListedAt()
{
    If '..Guard() Quit
    Set warning = ..Make("listed")
    Do $$$AssertEquals(warning.issueUid, "zz-test-issue-1", "the issueUid is the stored string")
    Do $$$AssertEquals(warning.%GetTypeOf("issueUid"), "string", "as a string")
    Do $$$AssertEquals(warning.listedAt, "2026-12-11T09:05:00Z", "the listedAt is the stored instant")
    Do $$$AssertEquals(warning.%GetTypeOf("listedAt"), "string", "as a string")
    Do $$$AssertEquals(warning.state, "open", "the state is still open")
}

Method TestAFailedWarningIsServedAsItStoodWithItsCauseAndNoSoftGoods()
{
    If '..Guard() Quit
    Do ..Provide(..#ProviderOne)
    Set warning = ..Make("failed")
    Do $$$AssertEquals(warning.state, "failed", "the state is failed")
    Do $$$AssertEquals(warning.cause, "product", "with its cause")
    Do $$$AssertEquals(..Keys(warning), "uid,kind,subject,state,issueUid,listedAt,cause,title,facts,source,dataTime,assumption", "the cause follows the head, and there is no softGoods though a provider is loaded")
    Do $$$AssertEquals(warning.facts.%Size(), 3, "its facts as stored")
    Do $$$AssertEquals(warning.facts.%Get(1).figure.text, "12 hours", "with their figures")
}

Method TestAWarningInAnyOtherStateHasNoCauseAndKeepsItsSoftGoods()
{
    If '..Guard() Quit
    Do ..Provide(..#ProviderOne)
    For state = "confirmed", "settled", "withdrawn" {
        Set uid = ..UidOf(state)
        $$$ThrowOnError(##class(OcuDocket.Test.Product.IssueKpiFixture).Record(uid, , state, "recorded-sample"))
        Set sc = ##class(OcuDocket.Flow.Shape).Warning(..#Object, uid, , .warning)
        Do $$$AssertStatusOK(sc, "a " _ state _ " warning is served")
        Do $$$AssertEquals(warning.state, state, "with its state as stored")
        Do $$$AssertEquals(..Keys(warning), "uid,kind,subject,state,issueUid,listedAt,title,facts,source,dataTime,assumption,softGoods", "a " _ state _ " warning has no cause and keeps the provider's soft goods")
    }
}

Method TestSoftGoodsArePresentOnlyWhenOneProviderGivesThem()
{
    If '..Guard() Quit
    Set uid = ..UidOf("soft")
    Set object = ..#Object
    Set first = ..Make("soft")
    Do $$$AssertNotTrue(first.%IsDefined("softGoods"), "with no provider loaded there is no softGoods")
    Do ..Provide(..#ProviderOne)
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(object, uid, , .warning)
    Do $$$AssertStatusOK(sc, "with one provider the warning is served")
    Do $$$AssertTrue(warning.%IsDefined("softGoods"), "and has the block")
    Set expected = $ClassMethod(..#ProviderOne, "Block", object, {}, "")
    Do $$$AssertEquals(warning.softGoods.%ToJSON(), expected.%ToJSON(), "which is exactly the provider's block")
    Do $$$AssertEquals(..Keys(warning), "uid,kind,subject,state,issueUid,listedAt,title,facts,source,dataTime,assumption,softGoods", "after the assumption")
    Do ..Remove(..#ProviderOne)
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(object, uid, , .warning)
    Do $$$AssertStatusOK(sc, "with the provider removed the warning is served")
    Do $$$AssertNotTrue(warning.%IsDefined("softGoods"), "and has no softGoods")
    Do ..Provide(..#ProviderOne)
    Do ..Provide(..#ProviderTwo)
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(object, uid, , .warning)
    Do $$$AssertStatusNotOK(sc, "with two providers the warning is an error")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "coded internal")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ ..#ProviderOne, "the text names the first provider")
    Do $$$AssertTrue(text [ ..#ProviderTwo, "and the second")
}

Method TestAProviderIsAskedWithTheObjectTheContextAndTheRowAsStored()
{
    If '..Guard() Quit
    Set uid = ..UidOf("echo")
    Set object = ..#Object
    Do ..Make("echo")
    Do ..Provide(..#ProviderOne, "EchoSource")
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    Do $$$AssertTrue($IsObject(context) && (context.AsOf '= ""), "the test has a context with an as-of date")
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(object, uid, context, .warning)
    Do $$$AssertStatusOK(sc, "the warning is served")
    Set told = warning.softGoods.sentence
    Set expected = object _ "|" _ context.AsOf _ "|uid=" _ uid _ "(string),kind=zz-test-warning(string),subject=zz-test_echo(string),state=open(string),issueUid=(string),listedAt=(string),cause=(string),source=recorded-sample(string),dataTime=2026-12-11T05:30:00Z(string),start=2026-12-11T09:00:00Z(string),hours=12(string),highest=93(string)"
    Do $$$AssertEquals(told, expected, "the provider is asked with the object, the context given and the row: head, cause, source, data time and the fact columns, as stored text")
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(object, uid, , .warning)
    Do $$$AssertStatusOK(sc, "with no context the warning is served too")
    Do $$$AssertTrue($Piece(warning.softGoods.sentence, "|", 2) = "none", "and the provider is given none")
}

Method TestAProviderWithNoBlockOrWithItsStepOffGivesNoSoftGoods()
{
    If '..Guard() Quit
    Set uid = ..UidOf("quiet")
    Set object = ..#Object
    Do ..Make("quiet")
    Do ..Provide(..#ProviderTwo, "NoBlockSource")
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(object, uid, , .warning)
    Do $$$AssertStatusOK(sc, "a provider that answers an empty string does not stop the warning")
    Do $$$AssertNotTrue(warning.%IsDefined("softGoods"), "and the warning has no softGoods")
    Do ..Provide(..#ProviderTwo, "NoBlockSource", "zz-off")
    Do ..Provide(..#ProviderOne)
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(object, uid, , .warning)
    Do $$$AssertStatusOK(sc, "a second provider whose step is off is not counted: no error")
    Do $$$AssertTrue(warning.%IsDefined("softGoods"), "and the provider whose step is on gives the block")
}

Method TestANonHeadObjectAndAMissingRecordAreRefused()
{
    If '..Guard() Quit
    Set sc = ##class(OcuDocket.Flow.Shape).Warning("OcuSetting", ..UidOf("open"), , .warning)
    Do $$$AssertStatusNotOK(sc, "an object that carries no head is refused")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "as internal")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ "does not carry the head of a candidate list", "the text says the object carries no head")
    Do $$$AssertEquals(warning, "", "with no warning")
    Set sc = ##class(OcuDocket.Flow.Shape).Warning(..#Object, "zz-test-warning__zz-test_none", , .warning)
    Do $$$AssertStatusNotOK(sc, "a uid with no row is refused")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "as not-found")
}


/// The served item of the test decision of the name, written open unless a state is given.
Method Decision(name As %String, state As %String = "open") As %DynamicObject
{
    Quit ..Serve(..WriteDecision(name, state), ..Context())
}

Method TestAnOpenDecisionIsServedFromItsRecordWithEveryTextFromTheCatalog()
{
    If '..Guard() Quit
    Set item = ..Decision("open")
    Set kind = $Parameter(..#Candidates, "Kind")
    Do $$$AssertEquals(..Keys(item), "uid,kind,subject,state,issueUid,listedAt,title,deadline,deadlineText,dueToday,moneyAtRisk,facts,options,weeks,rows", "the keys are the head, the title, the deadline, the money at risk, the facts, the options, the weeks and the rows link")
    Do $$$AssertEquals(item.uid _ "|" _ item.kind _ "|" _ item.subject _ "|" _ item.state, ..DecisionUid("open") _ "|" _ kind _ "|zz-test_open|open", "the head as stored")
    Do $$$AssertEquals(item.%GetTypeOf("issueUid") _ " " _ item.%GetTypeOf("listedAt"), "null null", "an empty issueUid and listedAt are JSON null")
    Do $$$AssertEquals(item.title, "Stop buying 172 lines.", "the title takes the count of the item's params")
    Do $$$AssertEquals(item.deadline _ "|" _ item.deadlineText, "2026-12-13|Sunday, December 13", "the deadline and its text from the formatter and the as-of date")
    Do $$$AssertEquals(item.dueToday _ " " _ item.%GetTypeOf("dueToday"), "0 boolean", "it is not due today, as a JSON boolean")
    Do $$$AssertEquals(item.moneyAtRisk.text _ "|" _ item.moneyAtRisk.value _ "|" _ item.moneyAtRisk.%GetTypeOf("value"), "$343,457.50|343457.50|string", "the money at risk is a money figure")
    Set facts = item.facts
    Do $$$AssertEquals(facts.%Size(), 2, "two facts")
    Do $$$AssertEquals(facts.%Get(0).sentence, "On order for the covered parts: 172 lines.", "the first fact's sentence")
    Do $$$AssertEquals(facts.%Get(0).figure.text _ "|" _ facts.%Get(0).figure.value, "$415,894.50|415894.50", "with its money figure")
    Do $$$AssertEquals(facts.%Get(0).notes.%Get(0), "Covered means the stock lasts past the horizon.", "and its note")
    Do $$$AssertNotTrue(facts.%Get(0).%IsDefined("counts"), "and no counts")
    Set second = facts.%Get(1)
    Do $$$AssertEquals(second.figure.text _ "|" _ second.figure.value, "7 parts|7", "the second fact's figure is a count with its noun")
    Do $$$AssertEquals(second.counts.share.text _ "|" _ second.counts.share.value, "87.5%|87.5", "its two counts: the share to one decimal")
    Do $$$AssertEquals(second.counts.count.text _ "|" _ second.counts.total.text _ "|" _ second.counts.count.%GetTypeOf("value"), "7|8|string", "and the count and the total as figures")
    Do $$$AssertEquals(second.notes.%Size(), 0, "and no notes")
    Set options = item.options
    Do $$$AssertEquals(options.%Size(), 3, "three options, in the order of the item")
    Set cancel = options.%Get(0)
    Do $$$AssertEquals(cancel.id _ "|" _ cancel.productNumber _ "|" _ cancel.labels.%Get(0), "cancel|1|recommended", "the recommended option")
    Do $$$AssertEquals(cancel.name, $ClassMethod("OcuDocket.Text.Renderer", "Render", kind _ ".option.cancel.name"), "its name is its render, whole")
    Do $$$AssertEquals($Length(cancel.name), 80, "of 80 characters, uncut")
    Do $$$AssertEquals(cancel.amount.text _ "|" _ cancel.amount.value, "$343,457.50|343457.50", "its amount")
    Do $$$AssertEquals(cancel.asksFirst, 1, "asks first, as a JSON boolean: " _ cancel.%GetTypeOf("asksFirst"))
    Do $$$AssertEquals(cancel.agreeLabel _ "|" _ cancel.progressText, "Agree to cancel $343,457.50|Canceling 172 lines" _ $Char(8230), "its agree label and progress text")
    Do $$$AssertEquals(cancel.reason, "Cover is measured against the forecast.", "and, being recommended, its reason")
    Do $$$AssertEquals(cancel.effect.%Size(), 1, "one effect line")
    Do $$$AssertEquals(cancel.effect.%Get(0).name _ "|" _ cancel.effect.%Get(0).before.text _ "|" _ cancel.effect.%Get(0).after.text, "Value on order for covered parts|$415,894.50|$72,437.00", "from before to after")
    Set half = options.%Get(1)
    Do $$$AssertEquals(half.labels.%Get(0) _ "|" _ half.agreeLabel, "cautious|Agree to cancel $9,999.99", "the option's own parameter is laid over the item's")
    Do $$$AssertNotTrue(half.%IsDefined("reason"), "only the recommended option has a reason")
    Set keep = options.%Get(2)
    Do $$$AssertEquals(keep.labels.%Get(0) _ "|" _ keep.%GetTypeOf("amount") _ "|" _ keep.asksFirst, "leave-as-is|null|0", "the leave-as-is option has no amount and does not ask first")
    Do $$$AssertEquals(keep.effect.%Size() _ "|" _ keep.notes.%Get(0), "0|The lines stay on order.", "no effect and its note")
    Do $$$AssertEquals(item.rows.label _ "|" _ item.rows.path, "See the lines|/ocudocket/api/v1/decisions/" _ ..DecisionUid("open") _ "/rows", "the rows link")
    Set weeks = item.weeks
    Do $$$AssertEquals(weeks.label _ "|" _ weeks.columns.%Get(0), "Week by week|Need", "the week table's label and column")
    Do $$$AssertEquals(weeks.weeks.%Get(0).week _ "|" _ weeks.weeks.%Get(0).weekText _ "|" _ weeks.weeks.%Get(0).cells.%Get(0).text, "2026-12-14|Monday, December 14, 2026|12", "and its week")
}

Method TestADecisionDueOnTheAsOfDateIsDueTodayAndItsRowIsTheListRow()
{
    If '..Guard() Quit
    Set item = $ClassMethod(..#Candidates, "DecisionItem")
    Set item.deadline = "2026-12-11"
    Set uid = ..WriteDecision("today", "open", item)
    Set served = ..Serve(uid, ..Context())
    Do $$$AssertEquals(served.dueToday _ "|" _ served.deadlineText, "1|Today, December 11", "a deadline on the as-of date is due today")
    Set row = ##class(OcuDocket.Flow.Shape).DecisionRowOf(..RowOf(uid), ..Context())
    Do $$$AssertEquals(..Keys(row), "uid,state,title,deadline,deadlineText,dueToday,moneyAtRisk,recommended", "the list row's keys")
    Do $$$AssertEquals(row.uid _ "|" _ row.state _ "|" _ row.title _ "|" _ row.deadline _ "|" _ row.deadlineText, uid _ "|open|Stop buying 172 lines.|2026-12-11|Today, December 11", "its head, title and deadline")
    Do $$$AssertEquals(row.dueToday _ "|" _ row.moneyAtRisk.text _ "|" _ row.recommended, "1|$343,457.50|Cancel the lines", "due today, the money at risk and the recommended option's short text")
    Set later = ##class(OcuDocket.Flow.Shape).DecisionRowOf(..RowOf(..WriteDecision("later")), ..Context())
    Do $$$AssertEquals(later.dueToday _ "|" _ later.deadlineText, "0|Sunday, December 13", "a later deadline is not due today")
    Set failed = ##class(OcuDocket.Flow.Shape).DecisionRowOf(..RowOf(..WriteDecision("failedrow", "failed")), ..Context())
    Do $$$AssertEquals(failed.state, "failed", "a failed decision is a row of the list too")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Shape).DecisionRowOf(..RowOf(..WriteDecision("settledrow", "settled")), ..Context()), "", "a settled decision is no row of the list")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Shape).DecisionRowOf(..RowOf(..WriteJob("jobrow")), ..Context()), "", "and a job is none")
}

Method TestAFailedDecisionIsServedWithItsCauseAndNoRowsAndASettledOneWithTheLogExtras()
{
    If '..Guard() Quit
    Set failed = ..Decision("failed", "failed")
    Do $$$AssertEquals(..Keys(failed), "uid,kind,subject,state,issueUid,listedAt,title,deadline,deadlineText,dueToday,moneyAtRisk,facts,options,weeks,cause,failure", "a failed decision has its cause and its failure, and no rows link")
    Do $$$AssertEquals(failed.state _ "|" _ failed.cause, "failed|action", "failed with the cause action")
    Do $$$AssertEquals(failed.failure, ##class(OcuDocket.Text.Renderer).Render("items.failed.decision-action"), "the failure sentence is the catalog's")
    Do $$$AssertEquals(failed.failure, "This decision failed when it was approved. It cannot be approved again before the next reset.", "as the experience says")
    Do $$$AssertEquals(failed.options.%Size(), 3, "and its options as stored")
    Set settled = ..Serve(..WriteDecision("settled", "settled"), ..Context(), ..Settled())
    Do $$$AssertEquals(..Keys(settled), "uid,kind,subject,state,issueUid,listedAt,title,deadline,deadlineText,dueToday,moneyAtRisk,facts,options,weeks,chosenOption,approvedBy,channel,approvedAt,logEntry", "a settled decision has the extras and no rows link")
    Do $$$AssertEquals(settled.chosenOption _ "|" _ settled.approvedBy _ "|" _ settled.channel _ "|" _ settled.approvedAt _ "|" _ settled.logEntry, "cancel|Sam|screen|2026-12-11T14:05:00Z|log-0001", "the extras as given")
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..DecisionUid("settled"), ..Context(), , .none)
    Do $$$AssertStatusNotOK(sc, "a settled decision given no extras is an error")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "internal")
    Set bare = ..Settled()
    Do bare.%Remove("logEntry")
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..DecisionUid("settled"), ..Context(), bare, .none)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "extras with one missing are internal too")
}

/// A failed decision and a failed job, served by a probe of Shape whose saved copy is a folder: with no capture-time the failure is
/// the sentence that names no reset, with one it is the sentence that ends in the reset.
Method TestAFailedDecisionAndJobAreServedWithTheNoResetSentenceWhereThereIsNoSavedCopy()
{
    If '..Guard() Quit
    Set probe = ..#NoResetProbe
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    $$$ThrowOnError($ClassMethod(fixture, "Create", probe, $ClassMethod(fixture, "Source", "OcuDocket.Test.Flow.NoResetTextTest", "ShapeSource", probe, "")))
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set ..CopyFolder = ##class(%File).NormalizeDirectory(file)
    Do ##class(%File).CreateDirectoryChain(..CopyFolder)
    Set ^||OcuDocketTest("folder") = ..CopyFolder
    Set context = ..Context()
    Set decisionUid = ..WriteDecision("noreset", "failed")
    Set jobUid = ..WriteJob("noreset", "failed")
    Do $$$AssertStatusOK($ClassMethod(probe, "Item", decisionUid, context, "", .decision), "the probe serves the failed decision")
    Do $$$AssertStatusOK($ClassMethod(probe, "Item", jobUid, context, "", .job), "and the failed job")
    Do $$$AssertEquals(decision.failure, "This decision failed when it was approved. It cannot be approved again.", "a failed decision, no saved copy: the sentence names no reset")
    Do $$$AssertEquals(job.failure, "This job could not be made ready. It cannot be confirmed.", "a failed job, no saved copy: the sentence names no reset")
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(..CopyFolder _ "capture-time")
    Do stream.WriteLine("2026-12-11T14:00:00Z")
    Do $$$AssertStatusOK(stream.%Save(), "wrote capture-time")
    Do $$$AssertStatusOK($ClassMethod(probe, "Item", decisionUid, context, "", .decision), "the probe serves the failed decision again")
    Do $$$AssertStatusOK($ClassMethod(probe, "Item", jobUid, context, "", .job), "and the failed job again")
    Do $$$AssertEquals(decision.failure, "This decision failed when it was approved. It cannot be approved again before the next reset.", "a failed decision, a saved copy: the sentence as today")
    Do $$$AssertEquals(job.failure, "This job could not be made ready. It cannot be confirmed before the next reset.", "a failed job, a saved copy: the sentence as today")
}

Method TestACopyOfADecisionIsItsSettledItemWithNoRows()
{
    If '..Guard() Quit
    Set uid = ..WriteDecision("copyopen")
    Set extras = ..Settled()
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Shape).Copy(uid, ..Context(), extras, .copy), "an open decision has a copy")
    Do $$$AssertEquals(..Keys(copy), "uid,kind,subject,state,issueUid,listedAt,title,deadline,deadlineText,dueToday,moneyAtRisk,facts,options,weeks,chosenOption,approvedBy,channel,approvedAt,logEntry", "the copy has the extras and no rows link")
    Do $$$AssertEquals(copy.state _ "|" _ copy.chosenOption _ "|" _ copy.approvedBy _ "|" _ copy.channel _ "|" _ copy.approvedAt _ "|" _ copy.logEntry, "settled|cancel|Sam|screen|2026-12-11T14:05:00Z|log-0001", "its state is settled and it carries the extras as given")
    Set settledUid = ..WriteDecision("copysettled", "settled")
    Set served = ..Serve(settledUid, ..Context(), extras)
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Shape).Copy(settledUid, ..Context(), extras, .again), "a settled decision has a copy too")
    Do $$$AssertEquals(again.%ToJSON(), served.%ToJSON(), "its copy is equal to Item of the record in state settled")
    Do copy.%Set("uid", settledUid, "string")
    Do copy.%Set("subject", served.subject, "string")
    Do $$$AssertEquals(copy.%ToJSON(), served.%ToJSON(), "and the copy of the open decision is the same, but for the uid and the subject")
}

Method TestAnAnswerSentenceIsTheKindsResultKeyElseTheOptionsName()
{
    If '..Guard() Quit
    Set uid = ..WriteDecision("result")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Shape).ResultSentence(uid, "cancel", ..Context(), .sentence), "cancel has a sentence")
    Do $$$AssertEquals(sentence, "You canceled 172 lines.", "the catalog's result key, rendered with the item's params")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Shape).ResultSentence(uid, "half", ..Context(), .sentence), "half has a sentence")
    Do $$$AssertEquals(sentence, "Cancel half of the lines", "an option with no result key is answered with its own name")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Shape).ResultSentence(uid, "keep", ..Context(), .sentence), "keep has a sentence")
    Do $$$AssertEquals(sentence, "You kept everything on order. Nothing was changed.", "a leave-as-is with a result key says it")
    Set sc = ##class(OcuDocket.Flow.Shape).ResultSentence(uid, "nothing-like-it", ..Context(), .sentence)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc) _ "|" _ sentence, "invalid-request|", "an option the decision does not have is invalid-request, with no sentence")
    Set sc = ##class(OcuDocket.Flow.Shape).ResultSentence(..WriteJob("resultjob"), "cancel", ..Context(), .sentence)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "a job has no answer sentence")
    Set sc = ##class(OcuDocket.Flow.Shape).ResultSentence(..DecisionUid("resultnothing"), "cancel", ..Context(), .sentence)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "a uid with no record is not-found")
}

Method TestACopyIsRefusedForAnUnknownOptionAJobAFailedDecisionAnUnknownUidAndBadExtras()
{
    If '..Guard() Quit
    Set uid = ..WriteDecision("copyrefused")
    Set extras = ..Settled()
    Do extras.%Set("chosenOption", "nothing-like-it")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(uid, ..Context(), extras, .copy)
    Do $$$AssertStatusNotOK(sc, "a chosen option that is not one of the options is refused")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc) _ "|" _ copy, "invalid-request|", "as invalid-request, with no copy")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(..WriteJob("copyjob"), ..Context(), ..Settled(), .copy)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "a job has no copy")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(..WriteDecision("copyfailed", "failed"), ..Context(), ..Settled(), .copy)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "a failed decision has no copy")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(..WriteDecision("copywithdrawn", "withdrawn"), ..Context(), ..Settled(), .copy)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "nor a withdrawn one")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(..DecisionUid("copynothing"), ..Context(), ..Settled(), .copy)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "a uid with no record is not-found")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(uid, ..Context(), "", .copy)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "no extras is internal")
    Set bare = ..Settled()
    Do bare.%Remove("logEntry")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(uid, ..Context(), bare, .copy)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc) _ "|" _ copy, "internal|", "extras with one missing are internal, and give no copy")
    Set bare = ..Settled()
    Do bare.%Remove("chosenOption")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(uid, ..Context(), bare, .copy)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc) _ "|" _ copy, "internal|", "extras with no chosen option are internal too, not an unknown option")
    Set sc = ##class(OcuDocket.Flow.Shape).Copy(uid, "", ..Settled(), .copy)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "a copy with no context has no as-of date and is an error")
}

Method TestAWithdrawnOrConfirmedOrUnknownCandidateIsNotFound()
{
    If '..Guard() Quit
    For state = "withdrawn", "confirmed" {
        Set sc = ##class(OcuDocket.Flow.Shape).Item(..WriteDecision(state, state), ..Context(), , .item)
        Do $$$AssertStatusNotOK(sc, "a " _ state _ " decision is not served")
        Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "as not-found")
        Do $$$AssertEquals(item, "", "with no item")
    }
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..DecisionUid("nothing"), ..Context(), , .item)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "a uid with no record is not-found")
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..WriteJob("settledjob", "settled"), ..Context(), , .item)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "a settled job is not-found")
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..WriteJob("withdrawnjob", "withdrawn"), ..Context(), , .item)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "and so is a withdrawn job")
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..DecisionUid("open"), "", , .item)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "(the uid has no record yet)")
    Do ..WriteDecision("open")
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..DecisionUid("open"), "", , .item)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "an item with no context has no as-of date and is an error: the shape reads no clock")
}

Method TestAJobIsServedByItsStateAndWhetherItsModuleHasAPlan()
{
    If '..Guard() Quit
    Set context = ..Context()
    Set open = ..Serve(..WriteJob("open"), context)
    Do $$$AssertEquals(..Keys(open), "uid,kind,subject,state,issueUid,listedAt,cause,title,list,figures,sentence,facts,rows,amount,asksFirst,confirm,agreeLabel,progressText,failure", "the keys of a job")
    Do $$$AssertEquals(open.title _ "|" _ open.figures _ "|" _ open.sentence, "Remove expired stock|7 lots " _ $Char(183) _ " $19,302.50|1 packaging lot is left out.", "its title, figures and sentence")
    Do $$$AssertEquals(open.list _ "|" _ open.confirm _ "|" _ open.asksFirst, "0|1|1", "an open job with a plan has Confirm and asks first at $19,302.50")
    Do $$$AssertEquals(open.agreeLabel _ "|" _ open.progressText, "Agree to remove $19,302.50|Removing 7 lots" _ $Char(8230), "its agree label and progress text")
    Do $$$AssertEquals(open.rows.label _ "|" _ open.rows.path, "See the lots|/ocudocket/api/v1/strip/" _ ..JobUid("open") _ "/rows", "its rows link is on the strip")
    Do $$$AssertEquals(open.amount.text _ "|" _ open.%GetTypeOf("cause") _ "|" _ open.%GetTypeOf("failure"), "$19,302.50|null|null", "its amount, and no cause and no failure")
    Do $$$AssertEquals(open.facts.%Size(), 0, "and no facts")
    Set confirmed = ..Serve(..WriteJob("confirmed", "confirmed"), context)
    Do $$$AssertEquals(confirmed.state _ "|" _ confirmed.confirm _ "|" _ confirmed.%GetTypeOf("agreeLabel") _ "|" _ confirmed.%GetTypeOf("progressText"), "confirmed|0|null|null", "a confirmed job has no Confirm and no texts for it")
    Do $$$AssertEquals(confirmed.rows.label, "See the lots", "and keeps its rows link")
    Set failed = ..Serve(..WriteJob("failed", "failed"), context)
    Do $$$AssertEquals(failed.state _ "|" _ failed.cause _ "|" _ failed.confirm, "failed|product|0", "a failed job has its cause and no Confirm")
    Do $$$AssertEquals(failed.%GetTypeOf("rows") _ "|" _ failed.%GetTypeOf("agreeLabel"), "null|null", "no rows link and no texts")
    Do $$$AssertEquals(failed.failure, "This job could not be made ready. It cannot be confirmed before the next reset.", "and the failure sentence of its cause")
    Set item = $ClassMethod(..#Candidates, "JobItem")
    Do item.%Set("amount", "", "null")
    Set list = ..Serve(..WriteJob("list", "open", 0, item), context)
    Do $$$AssertEquals(list.list _ "|" _ list.confirm _ "|" _ list.%GetTypeOf("amount") _ "|" _ list.asksFirst _ "|" _ list.%GetTypeOf("agreeLabel"), "1|0|null|0|null", "a job whose module has no plan is a list: no Confirm, no amount, no texts")
    Do $$$AssertEquals(list.%GetTypeOf("sentence") _ "|" _ list.rows.label, "string|See the lots", "it keeps its sentence and its rows link")
}

/// Whether the option at the place asks first, for the item with its amount, at the large amount given ("" for no record).
Method AsksFirst(place As %Integer, amount As %String, large As %String = "") As %Boolean
{
    Set item = $ClassMethod(..#Candidates, "DecisionItem")
    Do item.options.%Get(place).%Set("amount", amount, $Select(amount = "": "null", 1: "string"))
    Quit ..Serve(..WriteDecision("asks" _ place _ $Translate(amount, ".") _ $Translate(large, "."), "open", item), ..Context(large)).options.%Get(place).asksFirst
}

Method TestAnOptionAsksFirstAtOrAboveTheLargeAmountUnlessItIsLeaveAsIsOrHasNone()
{
    If '..Guard() Quit
    Do $$$AssertEquals(##class(OcuDocket.Ops.LargeAmountSetting).#Default, "10000.00", "the declared default is 10000.00")
    Do $$$AssertEquals(..AsksFirst(1, "9999.99"), 0, "9999.99 is under the large amount: it does not ask first (no large-amount record: the declared default)")
    Do $$$AssertEquals(..AsksFirst(1, "10000.00"), 1, "10000.00 is at the large amount: it asks first")
    Do $$$AssertEquals(..AsksFirst(1, ""), 0, "an option with no amount does not")
    Do $$$AssertEquals(..AsksFirst(2, "343457.50"), 0, "a leave-as-is option at 343457.50 does not either")
    Do $$$AssertEquals(..AsksFirst(1, "9999.99", "5000.00"), 1, "with the setting at 5000.00, 9999.99 asks first")
    Do $$$AssertEquals(..AsksFirst(1, "4999.99", "5000.00"), 0, "and 4999.99 does not")
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..WriteDecision("badlarge"), ..Context("plenty"), , .item)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "a large-amount setting that is no amount is an error")
    Set sc = ##class(OcuDocket.Flow.Shape).Item(..WriteDecision("digitslarge"), ..Context($Char(1637, 1632, 1632, 1632)), , .item)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "and so is one written in digits other than 0 to 9 (Arabic-Indic 5000 reads as 0)")
}

/// Whether the test job with the amount ("" for none) asks first, at the large amount given ("" for no record). The total row of
/// the job holds its amount.
Method JobAsksFirst(amount As %String, large As %String = "") As %Boolean
{
    Set item = $ClassMethod(..#Candidates, "JobItem")
    Do item.%Set("amount", amount, "string")
    Do item.rows.rows.%Get(0).cells.%Get(0).%Set("money", amount, "string")
    Quit ..Serve(..WriteJob("asks" _ $Translate(amount, ".") _ $Translate(large, "."), "open", 1, item), ..Context(large)).asksFirst
}

Method TestAJobAsksFirstAtOrAboveTheLargeAmountAndTheSettingMovesTheLine()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..JobAsksFirst("9999.99"), 0, "a job at 9999.99 does not ask first (no large-amount record: the declared default 10000.00)")
    Do $$$AssertEquals(..JobAsksFirst("10000.00"), 1, "a job at 10000.00 asks first")
    Do $$$AssertEquals(..JobAsksFirst("9999.99", "5000.00"), 1, "with the setting at 5000.00, a job at 9999.99 asks first")
    Do $$$AssertEquals(..JobAsksFirst("4999.99", "5000.00"), 0, "and one at 4999.99 does not")
}

/// DW-307: a job whose module has no plan has no Confirm, so it never asks first, whatever its amount.
Method TestAJobWithNoPlanNeverAsksFirstWhateverItsAmount()
{
    If '..Guard() Quit
    Set context = ..Context()
    Set item = $ClassMethod(..#Candidates, "JobItem")
    Do $$$AssertEquals(item.amount, "19302.50", "the test job's amount is above the large amount 10000.00")
    Set noPlan = ..Serve(..WriteJob("noplan", "open", 0, item), context)
    Do $$$AssertEquals(noPlan.list _ "|" _ noPlan.confirm _ "|" _ noPlan.asksFirst _ "|" _ noPlan.%GetTypeOf("agreeLabel") _ "|" _ noPlan.%GetTypeOf("progressText"), "1|0|0|null|null", "a job with no plan is a list that asks nothing")
    Set withPlan = ..Serve(..WriteJob("withplan", "open", 1, item), context)
    Do $$$AssertEquals(withPlan.confirm _ "|" _ withPlan.asksFirst, "1|1", "the same job with a plan asks first")
}

/// A job with a plan and no amount has a Confirm and never asks first, at any large amount: the empty amount asks nothing (the chase
/// overdue shipments job).
Method TestAJobWithAPlanAndNoAmountDoesNotAskFirstAtASmallLargeAmount()
{
    If '..Guard() Quit
    Set item = $ClassMethod(..#Candidates, "JobItem")
    Do item.%Set("amount", "", "null")
    Set served = ..Serve(..WriteJob("planNoAmount", "open", 1, item), ..Context("0.01"))
    Do $$$AssertEquals(served.confirm _ "|" _ served.list _ "|" _ served.%GetTypeOf("amount") _ "|" _ served.asksFirst, "1|0|null|0", "a job with a plan and a null amount has a Confirm, is no list, states no amount and asks nothing first at a large amount of 0.01")
    Set zero = ..Serve(..WriteJob("planNoAmountZero", "open", 1, item), ..Context("0"))
    Do $$$AssertEquals(zero.confirm _ "|" _ zero.asksFirst, "1|0", "and at a large amount of 0, which any amount reaches, a null amount still asks nothing first")
    Do $$$AssertEquals(..JobAsksFirst("19302.50", "0.01"), 1, "the same job with an amount above 0.01 asks first")
}

Method TestARowServesTheInstantItWasChasedAtAndARowWithoutItServesNone()
{
    If '..Guard() Quit
    Set fixture = ..#Candidates
    Set kind = $Parameter(fixture, "Kind")
    Set item = $ClassMethod(fixture, "DecisionItem")
    Do item.rows.rows.%Get(1).%Set("chasedAt", "2026-12-12T09:30:00Z", "string")
    Do item.rows.rows.%Get(2).%Set("chasedAt", "2026-12-12T09:31:00Z", "string")
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.items:rows", [(kind), "kinds", (item)], .rows)
    If '$$$AssertStatusOK(sc, "the interface gives the rows of the item, two of them with a chased instant") Quit
    Set shown = ##class(OcuDocket.Flow.Shape).RowsOf(kind, rows, ..Context())
    Do $$$AssertEquals(shown.rows.%Get(1).chasedAt _ "|" _ shown.rows.%Get(1).%GetTypeOf("chasedAt"), "2026-12-12T09:30:00Z|string", "a row serves its chased instant as the string it was given")
    Do $$$AssertEquals(shown.rows.%Get(2).chasedAt, "2026-12-12T09:31:00Z", "a left-out row does too")
    Do $$$AssertNotTrue(shown.rows.%Get(0).%IsDefined("chasedAt"), "the total row serves none")
    Set plain = ##class(OcuDocket.Flow.Shape).RowsOf(kind, ..PlainRows(kind), ..Context())
    Do $$$AssertNotTrue(plain.rows.%Get(1).%IsDefined("chasedAt"), "a row given none serves none")
    Do $$$AssertNotTrue(plain.rows.%Get(2).%IsDefined("chasedAt"), "and neither does a left-out row")
}

/// The rows the interface gives for the test decision, with no chased instant.
ClassMethod PlainRows(kind As %String) As %DynamicObject
{
    Do ##class(OcuDocket.Rules.Bridge).Call("ocudocket.items:rows", [(kind), "kinds", ($ClassMethod(..#Candidates, "DecisionItem"))], .rows)
    Quit rows
}

Method TestAJobEffectIsTheStatedLinesWithTheJobsParamsAndEmptyWhenItStatesNone()
{
    If '..Guard() Quit
    Set effect = ##class(OcuDocket.Flow.Shape).JobEffect(..RowOf(..WriteJob("effect")))
    Do $$$AssertEquals(effect.%ToJSON(), "[{""name"":""Expired stock"",""before"":{""text"":""8 lots"",""value"":""8""},""after"":{""text"":""1 lot"",""value"":""1""}}]", "the stated line is an EffectLine with its name from the catalog and its figures before and after")
    Set item = $ClassMethod(..#Candidates, "JobItem")
    Do item.%Remove("effect")
    Set none = ##class(OcuDocket.Flow.Shape).JobEffect(..RowOf(..WriteJob("noeffect", "open", 1, item)))
    Do $$$AssertEquals(none.%ToJSON(), "[]", "a job that states none has an empty effect")
    Set detail = $ClassMethod(..#Candidates, "JobItem")
    Do $$$AssertEquals(detail.effect.%Size(), 1, "and the fixture's job states one line")
}

Method TestJobTextsAreTheFallbackSentenceTheChoiceAndTheTitleAndTheKindsResultKeyWinsWhenItHasOne()
{
    If '..Guard() Quit
    Set context = ..Context()
    Set uid = ..WriteJob("texts")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Shape).JobTexts(uid, context, .sentence, .choice, .title), "the texts are worked")
    Do $$$AssertTrue('##class(OcuDocket.Text.Renderer).Has("zz-test-job.job.result"), "the test job's catalog has no .job.result key")
    Do $$$AssertEquals(sentence _ "|" _ choice _ "|" _ title, "You confirmed ""Remove expired stock"".|Confirmed: 7 lots|Remove expired stock", "the fallback sentence, the choice and the title")
    Do ..Provide(..#PlainCatalog, "PlainJobCatalogSource", "2a")
    Set item = {}.%FromJSON($Replace($ClassMethod(..#Candidates, "JobItem").%ToJSON(), $Parameter(..#Candidates, "JobKind"), "zz-test-plain"))
    Set plain = "zz-test-plain__zz-test_all"
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", plain, "zz-test-plain", "open", item, "jobs", 1))
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Shape).JobTexts(plain, context, .sentence, .choice, .title), "the texts of a kind with a result key are worked")
    Do $$$AssertEquals(sentence _ "|" _ choice, "Removed 7 lots of expired stock.|Confirmed: 7 lots", "the kind's .job.result is the sentence")
    Set sc = ##class(OcuDocket.Flow.Shape).JobTexts(..WriteDecision("nojob"), context, .sentence, .choice, .title)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc) _ "|" _ sentence _ choice _ title, "not-found|", "a decision's uid is not-found and gives no text")
    Set sc = ##class(OcuDocket.Flow.Shape).JobTexts(..JobUid("nobody"), context, .sentence, .choice, .title)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "so is a uid with no record")
}

/// A kind whose catalog has no <kind>.job.confirmed key has no texts for a Confirm: JobTexts is internal and gives no text.
Method TestJobTextsOfAKindWithNoConfirmedKeyAreInternalAndEmpty()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set source = $ClassMethod(fixture, "Source", $ClassName(), "PlainJobCatalogSource", ..#PlainCatalog, "", "2a")
    Set cut = $Replace(source, """zz-test-plain.job.confirmed""", """zz-test-plain.job.confirmedx""")
    Do $$$AssertNotEquals(cut, source, "the key of the choice is renamed in the catalog's source")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#PlainCatalog, cut), "the catalog without its confirmed key is loaded")
    Set item = {}.%FromJSON($Replace($ClassMethod(..#Candidates, "JobItem").%ToJSON(), $Parameter(..#Candidates, "JobKind"), "zz-test-plain"))
    Set plain = "zz-test-plain__zz-test_all"
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", plain, "zz-test-plain", "open", item, "jobs", 1))
    Set sc = ##class(OcuDocket.Flow.Shape).JobTexts(plain, ..Context(), .sentence, .choice, .title)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "the missing key is internal")
    Do $$$AssertEquals(sentence _ "|" _ choice _ "|" _ title, "||", "and the three texts are empty")
}

Method TestADecisionWithNoWeeksIsServedWithNoWeeksKey()
{
    If '..Guard() Quit
    Set item = $ClassMethod(..#Candidates, "DecisionItem")
    Do item.%Remove("weeks")
    Set served = ..Serve(..WriteDecision("noweeks", "open", item), ..Context())
    Do $$$AssertNotTrue(served.%IsDefined("weeks"), "a decision whose item holds no weeks has no weeks key")
    Do $$$AssertEquals(..Keys(served), "uid,kind,subject,state,issueUid,listedAt,title,deadline,deadlineText,dueToday,moneyAtRisk,facts,options,rows", "its keys are those of a decision with the weeks left out")
}

/// Writes the record of the test decision of the name whose week table holds the one column given: a catalog key, or a {key,
/// fallback} object. The detail is the stored part of the fixture's item (so the interface's own check has passed) with the column
/// put in place after it, so that a column the interface would refuse reaches OcuDocket.Flow.Shape too.
ClassMethod WriteWeekColumn(name As %String, column) As %String
{
    Set kind = $Parameter(..#Candidates, "Kind")
    Set item = $ClassMethod(..#Candidates, "DecisionItem")
    $$$ThrowOnError($ClassMethod(..#Candidates, "DetailOf", kind, "kinds", item, 1, .text))
    Set detail = {}.%FromJSON(text)
    Do detail.weeks.columns.%Set(0, column)
    Set uid = ..DecisionUid(name)
    Set record = {"uid": (uid), "kind": (kind), "subject": ($Piece(uid, "__", 2)), "state": "open"}
    Do record.%Set("detail", detail.%ToJSON(), "string")
    $$$ThrowOnError(##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf(..#CandidateObject), record, .reply))
    Quit uid
}

/// The first week table heading served for the record, or the error text when the item is refused.
ClassMethod WeekHeadingOf(uid As %String) As %String
{
    Set sc = ##class(OcuDocket.Flow.Shape).Item(uid, ..Context(), "", .item)
    If $$$ISERR(sc) Quit "refused: " _ $System.Status.GetErrorText(sc)
    Quit item.weeks.columns.%Get(0)
}

/// mutation: HeadingOf serves the key's own text when the catalog lacks the key, or serves the raw fallback key when it is no key of
/// the kind's catalog -> the fallback and the refused-item asserts of this test go red.
Method TestAWeekColumnIsAKeyOrAKeyWithAFallbackAndNeverARawKey()
{
    If '..Guard() Quit
    Set kind = $Parameter(..#Candidates, "Kind")
    Set other = "common.error.not-open"
    Do $$$AssertEquals(..WeekHeadingOf(..WriteWeekColumn("weekplain", kind _ ".col.need")), "Need", "a plain key column serves the key's text, as before")
    Do $$$AssertEquals(..WeekHeadingOf(..WriteWeekColumn("weekown", {"key": (kind _ ".col.part"), "fallback": (kind _ ".col.need")})), "Part", "a {key, fallback} column serves the key's text when the catalog holds the key")
    Set served = ..WeekHeadingOf(..WriteWeekColumn("weekback", {"key": (kind _ ".part008.need"), "fallback": (kind _ ".col.need")}))
    Do $$$AssertEquals(served, "Need", "a key the catalog lacks serves the fallback's text")
    Do $$$AssertNotTrue(served [ "part008", "and never the raw key")
    Set served = ..WeekHeadingOf(..WriteWeekColumn("weekother", {"key": (other), "fallback": (kind _ ".col.need")}))
    Do $$$AssertEquals(served, "Need", "a key of another kind serves the fallback's text, not the other kind's")
    Set served = ..WeekHeadingOf(..WriteWeekColumn("weeknone", {"key": (kind _ ".part008.need"), "fallback": (kind _ ".col.nothing")}))
    Do $$$AssertEquals($Extract(served, 1, 8), "refused:", "a fallback the catalog lacks refuses the item")
    Do $$$AssertNotTrue(served [ "Need", "and serves no heading")
    Set served = ..WeekHeadingOf(..WriteWeekColumn("weekforeign", {"key": (kind _ ".part008.need"), "fallback": (other)}))
    Do $$$AssertEquals($Extract(served, 1, 8), "refused:", "a fallback of another kind refuses the item although the catalog holds it")
    Set served = ..WeekHeadingOf(..WriteWeekColumn("weekraw", {"key": (kind _ ".part008.need"), "fallback": (kind _ ".part008.short")}))
    Do $$$AssertEquals($Extract(served, 1, 8), "refused:", "and so does a fallback that is a missing key too")
}

Method TestAJobWhoseKindHasNoSentenceKeyIsServedWithSentenceNull()
{
    If '..Guard() Quit
    Do ..Provide(..#PlainCatalog, "PlainJobCatalogSource", "2a")
    Set plain = "zz-test-plain"
    Do $$$AssertNotTrue(##class(OcuDocket.Text.Renderer).Has(plain _ ".job.sentence"), "the kind has no sentence key")
    Set item = {}.%FromJSON($Replace($ClassMethod(..#Candidates, "JobItem").%ToJSON(), $Parameter(..#Candidates, "JobKind"), plain))
    Set uid = plain _ "__zz-test_all"
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, plain, "open", item, "jobs", 1))
    Set served = ..Serve(uid, ..Context())
    Do $$$AssertEquals(served.%GetTypeOf("sentence"), "null", "the sentence is JSON null")
    Do $$$AssertTrue(served.%IsDefined("sentence"), "and the key is there")
    Do $$$AssertEquals(served.title _ "|" _ served.figures, "Remove expired stock|7 lots and $19,302.50", "the rest of the job is served from its catalog")
}

/// A job's sentence is served only when the item's params hold every placeholder of the sentence: otherwise it is JSON null.
Method TestAJobSentenceWithAPlaceholderIsServedOnlyWhenTheItemHoldsThatParameter()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set plain = "zz-test-plain"
    Set source = $ClassMethod(fixture, "Source", $ClassName(), "PlainJobCatalogSource", ..#PlainCatalog, "", "2a")
    Set key = """zz-test-plain.job.title"""
    Set with = $Replace(source, key, """zz-test-plain.job.sentence"": ""The need uses {used} of these."", " _ key)
    Do $$$AssertNotEquals(with, source, "the sentence is added to the catalog's source")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#PlainCatalog, with), "the catalog with a sentence that has a placeholder is loaded")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Names(plain _ ".job.sentence").%ToJSON(), "[""used""]", "Names gives the sentence's placeholders")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Names(plain _ ".job.title").%Size(), 0, "and none for a text with no placeholder")
    Set item = {}.%FromJSON($Replace($ClassMethod(..#Candidates, "JobItem").%ToJSON(), $Parameter(..#Candidates, "JobKind"), plain))
    Set without = plain _ "__zz-test_without"
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", without, plain, "open", item, "jobs", 1))
    Set served = ..Serve(without, ..Context())
    Do $$$AssertEquals(served.%GetTypeOf("sentence"), "null", "an item with no used parameter is served with sentence null")
    Do item.params.%Set("used", {"number": 7})
    Set given = plain _ "__zz-test_with"
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", given, plain, "open", item, "jobs", 1))
    Set served = ..Serve(given, ..Context())
    Do $$$AssertEquals(served.sentence, "The need uses 7 of these.", "an item with the parameter is served with the sentence")
}

/// The item the shape serves for the stored row of the uid, with the uid of the row changed to the one given: the row is read, never
/// written, so a uid that the product's own paths cannot hold is no record to clean up.
Method ServeAs(uid As %String, name As %String, group As %String = "kinds") As %DynamicObject
{
    Set row = ..RowOf($Select(group = "kinds": ..WriteDecision(name), 1: ..WriteJob(name)))
    Do row.%Set("uid", uid, "string")
    Quit ##class(OcuDocket.Flow.Shape).ItemOf(row, ..Context())
}

Method TestTheRowsLinkHoldsTheUidUrlEncodedSoASpaceOrASlashStaysOneSegment()
{
    If '..Guard() Quit
    Set uid = "zz-test-decision__zz-test_a b/c"
    Set decision = ..ServeAs(uid, "linkdecision")
    Do $$$AssertEquals(decision.uid, uid, "the decision keeps its uid whole, with the space and the slash")
    Do $$$AssertEquals(decision.rows.path, "/ocudocket/api/v1/decisions/zz-test-decision__zz-test_a%20b%2Fc/rows", "the decision's rows link holds the uid URL-encoded, the slash too")
    Do $$$AssertEquals($Length(decision.rows.path, "/"), 7, "so the path has no segment more than the area, the uid and rows")
    Set job = ..ServeAs("zz-test-job__zz-test_a b/c", "linkjob", "jobs")
    Do $$$AssertEquals(job.rows.path, "/ocudocket/api/v1/strip/zz-test-job__zz-test_a%20b%2Fc/rows", "and so does the job's")
    Set plain = ..Serve(..WriteDecision("plainlink"), ..Context())
    Do $$$AssertEquals(plain.rows.path, "/ocudocket/api/v1/decisions/" _ ..DecisionUid("plainlink") _ "/rows", "a uid with only letters, digits, hyphens and underscores is written as it is")
}

/// Compiles the catalog of the kind zz-test-bare from the entries of the fixture's decision catalog: the same words under the prefix
/// zz-test-bare, without the two hide keys. The item of the kind is the fixture's decision item written for that prefix.
ClassMethod ProvideBare()
{
    Set entries = $ClassMethod($Parameter(..#Candidates, "Catalog"), "Entries")
    Set bare = {}
    Set iterator = entries.%GetIterator()
    While iterator.%GetNext(.key, .value) {
        If ($Extract(key, $Length(key) - 9, *) = ".rows.hide") || ($Extract(key, $Length(key) - 10, *) = ".weeks.hide") Continue
        Do bare.%Set($Replace(key, "zz-test-decision.", "zz-test-bare."), $Replace(value, "zz-test-decision.", "zz-test-bare."), "string")
    }
    Set text = "Class " _ ..#BareCatalog _ " Extends OcuDocket.Text.Catalog" _ $Char(10) _ "{" _ $Char(10) _ "Parameter Prefix = ""zz-test-bare"";" _ $Char(10) _ "Parameter Step = ""2a"";" _ $Char(10) _ "XData Entries [ MimeType = application/json ]" _ $Char(10) _ "{" _ $Char(10) _ ..Ascii(bare.%ToJSON()) _ $Char(10) _ "}" _ $Char(10) _ "}" _ $Char(10)
    $$$ThrowOnError(##class(OcuDocket.Test.Core.ClassFixture).Create(..#BareCatalog, text))
}

Method TestTheRowsLinkAndTheWeekTableServeTheirHideWordsAfterTheLabelWhenTheCatalogHasThem()
{
    If '..Guard() Quit
    Set decision = ..Serve(..WriteDecision("hide"), ..Context())
    Do $$$AssertEquals(..Keys(decision.rows), "label,hideLabel,path", "the rows link has its hideLabel between its label and its path")
    Do $$$AssertEquals(decision.rows.label _ "|" _ decision.rows.hideLabel, "See the lines|Hide the lines", "the words of the link closed and open")
    Do $$$AssertEquals(..Keys(decision.weeks), "label,hideLabel,columns,weeks", "the week table has its hideLabel after its label")
    Do $$$AssertEquals(decision.weeks.label _ "|" _ decision.weeks.hideLabel, "Week by week|Hide the weeks", "its words closed and open")
    Set job = ..Serve(..WriteJob("hide"), ..Context())
    Do $$$AssertEquals(..Keys(job.rows) _ "|" _ job.rows.hideLabel, "label,hideLabel,path|Hide the lots", "a job's rows link too")
}

Method TestTheHideLabelIsLeftOutWhenTheKindsCatalogHasNoSuchKey()
{
    If '..Guard() Quit
    Do ..ProvideBare()
    Set bare = "zz-test-bare"
    Do $$$AssertNotTrue(##class(OcuDocket.Text.Renderer).Has(bare _ ".rows.hide") || ##class(OcuDocket.Text.Renderer).Has(bare _ ".weeks.hide"), "the kind has neither key")
    Set item = {}.%FromJSON($Replace($ClassMethod(..#Candidates, "DecisionItem").%ToJSON(), "zz-test-decision", bare))
    Set uid = bare _ "__zz-test_all"
    $$$ThrowOnError($ClassMethod(..#Candidates, "RecordItem", uid, bare, "open", item, "kinds", 1))
    Set served = ..Serve(uid, ..Context())
    Do $$$AssertEquals(..Keys(served.rows), "label,path", "the rows link has no hideLabel")
    Do $$$AssertEquals(..Keys(served.weeks), "label,columns,weeks", "nor has the week table")
}

Method TestTheRowsLinkWritesAUidAboveAsciiAsUtf8PercentEncoding()
{
    If '..Guard() Quit
    Set uid = "zz-test-decision__zz/te st " _ $Char(233)
    Set decision = ..ServeAs(uid, "linkutf")
    Do $$$AssertEquals(decision.rows.path, "/ocudocket/api/v1/decisions/zz-test-decision__zz%2Fte%20st%20%C3%A9/rows", "the slash is %2F, the space %20 and the e acute its two UTF-8 bytes")
}

Method TestTheRecordTextsAreCutToWhatTheProductKeeps()
{
    If '..Guard() Quit
    Set uid = ..WriteDecision("record")
    Set texts = ##class(OcuDocket.Flow.Shape).RecordTexts(..RowOf(uid))
    Do $$$AssertEquals(texts.options.%Size(), 3, "a text for each option")
    Set cancel = texts.options.%Get(0)
    Do $$$AssertEquals(cancel.productNumber, 1, "the product number of the first option")
    Do $$$AssertTrue($Length(cancel.name) <= 64, "an option name of 80 characters is cut to at most 64: " _ $Length(cancel.name))
    Do $$$AssertEquals($Extract(cancel.name, $Length(cancel.name)), $Char(8230), "and ends in the ellipsis")
    Do $$$AssertTrue($Length(cancel.description) <= 512, "a record text of 700 characters is cut to at most 512: " _ $Length(cancel.description))
    Do $$$AssertEquals($Extract(cancel.description, $Length(cancel.description)), $Char(8230), "and ends in the ellipsis")
    Do $$$AssertTrue(cancel.description [ "Friday, December 11, 2026, 2:05 PM UTC", "the instant parameter is written with its date and UTC: " _ cancel.description)
    Do $$$AssertTrue(cancel.description [ "172 lines for $343,457.50", "the other parameters are their texts")
    Set keep = texts.options.%Get(2)
    Do $$$AssertEquals(keep.productNumber _ "|" _ keep.name _ "|" _ keep.description, "3|Keep everything on order|Kept everything on order.", "a short text is not cut")
    Do $$$AssertEquals(texts.title, "Stop buying 172 lines.", "the title is the decision title of the kind, rendered")
    Do $$$AssertTrue($Length(texts.title) <= 128, "and at most 128 characters")
    Set recommended = 0, labelled = ""
    Set iterator = texts.options.%GetIterator()
    While iterator.%GetNext(.index, .option) {
        Set recommended = recommended + option.recommended
        If option.recommended Set labelled = labelled _ option.productNumber
    }
    Do $$$AssertEquals(recommended, 1, "exactly one option is recommended")
    Do $$$AssertEquals(labelled, 1, "and it is the cancel option, the one with the label recommended")
    Do $$$AssertEquals(cancel.%GetTypeOf("recommended"), "boolean", "recommended is a boolean")
    Set job = ..RowOf(..WriteJob("recordjob"))
    Try {
        Do ##class(OcuDocket.Flow.Shape).RecordTexts(job)
        Set threw = 0
    } Catch {
        Set threw = 1
    }
    Do $$$AssertEquals(threw, 1, "a job has no options to write: the record texts are an error")
}

Method TestTheRowsAreServedWithTheirFiguresNotesAndTheOptionsThatChangeThem()
{
    If '..Guard() Quit
    Set fixture = ..#Candidates
    Set kind = $Parameter(fixture, "Kind")
    Do $$$AssertStatusOK(##class(OcuDocket.Rules.Bridge).Call("ocudocket.items:rows", [(kind), "kinds", ($ClassMethod(fixture, "DecisionItem"))], .rows), "the interface gives the rows of the item")
    Set shown = ##class(OcuDocket.Flow.Shape).RowsOf(kind, rows, ..Context())
    Do $$$AssertEquals(..Keys(shown), "asOf,asOfText,columns,rows", "the keys of the rows")
    Do $$$AssertEquals(shown.asOf _ "|" _ shown.asOfText _ "|" _ shown.columns.%Get(0) _ "|" _ shown.columns.%Get(1), "2026-12-11|Friday, December 11, 2026|Part|Value", "the as-of date, its text and the columns")
    Do $$$AssertEquals(shown.rows.%Size(), 3, "three rows")
    Set total = shown.rows.%Get(0)
    Do $$$AssertEquals(total.kind _ "|" _ total.cells.%Get(0).text _ "|" _ total.cells.%Get(1).text _ "|" _ total.cells.%Get(1).value, "total||$343,457.50|343457.50", "the total row first, its text cell empty")
    Set row = shown.rows.%Get(1)
    Do $$$AssertEquals(row.kind _ "|" _ row.cells.%Get(0).text _ "|" _ row.changedBy.%Get(0), "row|Gingerbread|cancel", "a row with the option that changes it")
    Set left = shown.rows.%Get(2)
    Do $$$AssertEquals(left.kind _ "|" _ left.note _ "|" _ left.changedBy.%Size(), "left-out|Left out|0", "the left-out row last, with its note")
    Do $$$AssertNotTrue(row.%IsDefined("note"), "a row that is not left out has no note")
    Try {
        Do ##class(OcuDocket.Flow.Shape).RowsOf("other-kind", rows, ..Context())
        Set threw = 0
    } Catch {
        Set threw = 1
    }
    Do $$$AssertEquals(threw, 1, "a key of another kind is refused")
}

/// The writer's listed-at read has one statement for each head object: an object with none is the error that names it, and nothing
/// is written.
Method TestAListedAtReadOfAnObjectWithNoStatementIsTheErrorThatNamesIt()
{
    If '..Guard() Quit
    Set sc = ##class(OcuDocket.Flow.CandidateWriter).RecordListed("OcuZzNoSuchTable", "zz-test-none", "2026-12-01T00:00:00Z", .written)
    Do $$$AssertStatusNotOK(sc, "the read of an object with no statement is an error")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ "The row zz-test-none of OcuZzNoSuchTable cannot be read", "that names the row and the object: " _ $System.Status.GetErrorText(sc))
    Do $$$AssertEquals(written, 0, "nothing is written")
}

}
