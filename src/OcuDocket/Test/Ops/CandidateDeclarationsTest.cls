/// Pins the declarations of step 2a on an installed instance of the install tier: the installer's declaration step creates the
/// custom object OcuCandidate (rank 2) with exactly its seven attributes, its head cube class (rank 5) and the large-amount setting
/// record (rank 7), a repeat creates and replaces nothing and leaves a changed setting as it is, the head and the cause are those of
/// OcuHumidPeriod, every description holds only letters, digits, spaces, commas and periods, the object is the one head object of
/// the groups kinds and jobs, and the detail attribute holds its declared length through the data API and through SQL, and through
/// the candidate writer, which refuses a detail over it before any write. STACK ONLY,
/// NEVER A DEVELOPMENT SLOT: the object it creates is permanent on the instance, which is a stack made to be removed. Each test
/// first asserts that an install has ended and stops there otherwise, before any change. The install's record ^OcuDocket.Config is
/// put back as it was after each test, and so is the large-amount record (one that was there is removed by the test that checks the declared 10000.00, and made again after it); every record a test writes is deleted after it.
Class OcuDocket.Test.Ops.CandidateDeclarationsTest Extends %UnitTest.TestCase
{

Parameter Object = "OcuDocket.Ops.OcuCandidateObject";

Parameter Cube = "OcuDocket.Ops.OcuCandidateCube";

Parameter Setting = "OcuDocket.Ops.LargeAmountSetting";

Parameter Period = "OcuDocket.Ops.OcuHumidPeriodObject";

/// The attributes of the object, in order, as name:type:maxLength:required (- for the maxLength of a type that has none).
Parameter Shape = "kind:String:32:1 subject:String:48:1 state:String:16:1 issueUid:String:64:0 listedAt:String:20:0 cause:String:16:0 detail:String:32000:1";

/// The uid of the record of the round trip.
Parameter Uid = "zz-test-decision__zz-test_roundtrip";

/// On an instance whose install has ended: the large-amount record is noted, the install's record is saved, and steps 0, 1 and 2a
/// are switched on in it, last, so that a read that fails writes nothing. On any other instance it touches nothing.
Method OnBeforeOneTest(testname As %String) As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Kill ^||OcuDocketCandidateConfig, ^||OcuDocketCandidateHad, ^||OcuDocketCandidateMade, ^||OcuDocketCandidateSaved
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT settingValue FROM SC_Data.OcuSetting WHERE uid = ?", ..Key())
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "the setting record cannot be read: SQLCODE " _ result.%SQLCODE)
    If result.%Next() Set ^||OcuDocketCandidateHad = result.settingValue
    Merge ^||OcuDocketCandidateConfig = ^OcuDocket.Config
    Set ^||OcuDocketCandidateSaved = 1
    Set ^OcuDocket.Config("steps") = "0 1 2a"
    Quit $$$OK
}

/// When OnBeforeOneTest saved the install's record: a large-amount record the test created is deleted, a value it changed is put
/// back, every record noted by Make is deleted, and the install's record is restored. It answers the first of these calls that
/// failed for another reason than a missing record. When nothing was saved it touches nothing.
Method OnAfterOneTest(testname As %String) As %Status
{
    If '$Get(^||OcuDocketCandidateSaved) Quit $$$OK
    Set sc = $$$OK, path = ..Path()
    If '$Data(^||OcuDocketCandidateHad) {
        Set sc = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).Kept(sc, ##class(OcuDocket.Product.DataApi).Delete(path, ..Key()))
    } ElseIf ..Count() = 0 {
        Set record = {}
        Do record.%Set("uid", ..Key(), "string")
        Do record.%Set("settingValue", ^||OcuDocketCandidateHad, "string")
        Set sc = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).Kept(sc, ##class(OcuDocket.Product.DataApi).Create(path, record, .reply))
    } ElseIf ..Value() '= ^||OcuDocketCandidateHad {
        Set sc = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).Kept(sc, ##class(OcuDocket.Product.DataApi).Update(path, ..Key(), {"settingValue": (^||OcuDocketCandidateHad)}))
    }
    Set path = "", uid = ""
    For {
        Set path = $Order(^||OcuDocketCandidateMade(path))
        Quit:path=""
        Set uid = ""
        For {
            Set uid = $Order(^||OcuDocketCandidateMade(path, uid))
            Quit:uid=""
            Set sc = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).Kept(sc, ##class(OcuDocket.Product.DataApi).Delete(path, uid))
        }
    }
    Kill ^||OcuDocketCandidateMade
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketCandidateConfig
    Kill ^||OcuDocketCandidateConfig, ^||OcuDocketCandidateHad, ^||OcuDocketCandidateSaved
    Quit sc
}

/// The key of the setting record.
ClassMethod Key() As %String
{
    Quit $Parameter(..#Setting, "Key")
}

/// The data API's path of the setting records.
ClassMethod Path() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf(##class(OcuDocket.Ops.OcuSettingObject).#ObjectName)
}

/// The value of the setting record, or <code> when the data API does not answer it.
ClassMethod Value() As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(..Path(), ..Key(), .record)
    Quit $Select($$$ISOK(sc): record.settingValue, 1: "<" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ">")
}

/// How many records of the setting the table holds.
ClassMethod Count() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuSetting WHERE uid = ?", ..Key())
    Do result.%Next()
    Quit result.n
}

/// The time the cube class's definition and compiled class were last changed, one text; empty when there is no such class.
ClassMethod CubeStamp() As %String
{
    Set class = $Parameter(..#Cube, "CubeClass")
    If '##class(%Dictionary.ClassDefinition).%ExistsId(class) Quit ""
    Quit ##class(%Dictionary.ClassDefinition).%OpenId(class).TimeChanged _ "|" _ ##class(%Dictionary.CompiledClass).%OpenId(class).TimeChanged
}

/// The attribute of the declaration by name, from its XData.
ClassMethod Attribute(class As %String, name As %String) As %DynamicObject
{
    Set found = ""
    Set iterator = $ClassMethod(class, "Attributes").%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        If attribute.name = name Set found = attribute
    }
    Quit found
}

Method TestTheObjectsAttributesAreExactlyTheSevenOfTheDesign()
{
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.StepOneShapesTest).Shape(..#Object), ..#Shape, "names, types, maxLength and required, in order: the head, the cause and the one detail")
    Do $$$AssertEquals($Parameter(..#Object, "ObjectName"), "OcuCandidate", "the object's name")
    Do $$$AssertEquals($Parameter(..#Object, "Step") _ "|" _ $Parameter(..#Object, "Rank") _ "|" _ $Parameter(..#Object, "CarriesHead"), "2a|2|1", "step 2a, rank 2, and it carries the head of a candidate list")
    Do $$$AssertEquals($Parameter(..#Object, "CandidateGroups"), "kinds jobs", "it holds the candidates of the kinds and the jobs")
    Do $$$AssertEquals($Parameter(..#Cube, "Step") _ "|" _ $Parameter(..#Cube, "Rank") _ "|" _ $Parameter(..#Cube, "CubeClass") _ "|" _ $Parameter(..#Cube, "HeadObject") _ "|" _ $Parameter(..#Cube, "OverCandidates"), "2a|5|OcuDocket.BI.OcuCandidateHeads|" _ ..#Object _ "|1", "its head cube is declared at rank 5 over its records")
    Do $$$AssertEquals($Parameter(..#Setting, "Step") _ "|" _ $Parameter(..#Setting, "Rank") _ "|" _ $Parameter(..#Setting, "Key") _ "|" _ $Parameter(..#Setting, "Default"), "2a|7|large-amount|10000.00", "the large amount is a setting of step 2a that starts at 10000.00, with its cents")
}

Method TestTheHeadAndTheCauseAreTheOnesOfTheHumidPeriodObjectAndEveryDescriptionIsPlain()
{
    For name = "kind", "subject", "state", "issueUid", "listedAt", "cause" {
        Set here = ..Attribute(..#Object, name), there = ..Attribute(..#Period, name)
        Do $$$AssertTrue($IsObject(here) && $IsObject(there), name _ " is in both objects")
        If '$IsObject(here) || '$IsObject(there) Continue
        Do $$$AssertEquals(here.dataType _ "|" _ here.maxLength _ "|" _ +here.required, there.dataType _ "|" _ there.maxLength _ "|" _ +there.required, name _ " has the type, the length and the required of the periods object's")
        If name '= "subject" Do $$$AssertEquals(here.description, there.description, name _ " has its description")
    }
    Set iterator = $ClassMethod(..#Object, "Attributes").%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Do $$$AssertTrue($Match(attribute.description, "[A-Za-z0-9 ,.]+"), attribute.name _ ": the description holds only letters, digits, spaces, commas and periods")
    }
    Do $$$AssertTrue($Match($Parameter(..#Object, "Description"), "[A-Za-z0-9 ,.]+"), "and so does the object's")
}

Method TestTheInstallerCreatesTheObjectTheCubeAndTheSettingAndARepeatChangesNothing()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    If $Data(^||OcuDocketCandidateHad) Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete(..Path(), ..Key()), "a large-amount record that was already there is removed first, and put back after the test")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataModel).Definition("OcuCandidate", .first), "the product holds the object")
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.StepOneShapesTest).Mismatch(..#Object, first), "", "it holds every declared attribute and no other custom one")
    Set custom = 0
    Set iterator = first.attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        If +attribute.isCustom Set custom = custom + 1
    }
    Do $$$AssertEquals(custom, 7, "exactly seven custom attributes")
    Do $$$AssertTrue(##class(%Dictionary.CompiledClass).%ExistsId("OcuDocket.BI.OcuCandidateHeads"), "the head cube class is generated")
    Do $$$AssertEquals(..Value(), "10000.00", "the large-amount record holds 10000.00")
    Do $$$AssertEquals(..Count(), 1, "one record of it")
    Set stamp = ..CubeStamp()
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(..Path(), ..Key(), {"settingValue": "5000.00"}), "the large amount is changed")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs again")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataModel).Definition("OcuCandidate", .second), "the definition is read again")
    Do $$$AssertEquals(second.%ToJSON(), first.%ToJSON(), "it reads back the same after the repeat")
    Do $$$AssertEquals(..CubeStamp(), stamp, "the cube class was not made again")
    Do $$$AssertEquals(..Value(), "5000.00", "the changed large amount stays")
    Do $$$AssertEquals(..Count(), 1, "still one record of it")
}

Method TestTheDeclarationsRunInTheirRanksAndTheSettingIsDeclaredOnlyWithStep2a()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set ordered = ##class(OcuDocket.Core.Declaration).Ordered(1, 7)
    Kill position
    Set iterator = ordered.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        Set position(class) = index
    }
    For class = ..#Object, ..#Cube, ..#Setting {
        Do $$$AssertTrue($Data(position(class)), class _ " is listed with step 2a on")
    }
    Do $$$AssertTrue($Get(position(..#Object)) < $Get(position(..#Cube)), "the object runs before the cube")
    Do $$$AssertTrue($Get(position(..#Cube)) < $Get(position(..#Setting)), "and the cube before the setting")
    Do $$$AssertEquals(##class(OcuDocket.Ops.SettingDeclaration).Defaults().%Get(..Key()), "10000.00", "the declared defaults hold the large amount as text")
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertNotTrue(##class(OcuDocket.Ops.SettingDeclaration).Defaults().%IsDefined(..Key()), "with step 2a off there is no such setting")
}

Method TestTheObjectIsTheOneHeadObjectOfTheKindsAndJobsGroups()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set found = 0
    Set iterator = ##class(OcuDocket.Ops.AfterInstall).HeadObjects().%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = "OcuCandidate" Set found = 1
    }
    Do $$$AssertTrue(found, "the installer's wait follows OcuCandidate with step 2a on")
    Kill claims
    Set classes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CustomObjectDeclaration")
    Set iterator = classes.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        Set groups = $Parameter(class, "CandidateGroups")
        For place = 1:1:$Length(groups, " ") {
            If $Piece(groups, " ", place) '= "" Set claims($Piece(groups, " ", place)) = $Get(claims($Piece(groups, " ", place))) + 1
        }
    }
    Do $$$AssertEquals($Get(claims("kinds")) _ "|" _ $Get(claims("jobs")) _ "|" _ $Get(claims("warnings")), "1|1|1", "each of the three groups is claimed by exactly one object")
}

Method TestTheDetailRoundTripsAtItsLengthThroughTheDataApiAndSql()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Set length = ..Attribute(..#Object, "detail").maxLength
    Do $$$AssertEquals(length, 32000, "the declared length of the detail")
    Set path = ##class(OcuDocket.Product.DataApi).PathOf("OcuCandidate")
    Set text = $Translate($Justify("", length), " ", "x")
    Set ^||OcuDocketCandidateMade(path, ..#Uid) = ""
    Set record = {"uid": (..#Uid), "kind": "zz-test-decision", "subject": "zz-test_roundtrip", "state": "settled", "detail": (text)}
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Create(path, record, .reply), "a record whose detail is as long as it can be is created")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(path, ..#Uid, .got), "it is read through the data API")
    Do $$$AssertEquals($Length(got.detail) _ " " _ (got.detail = text), length _ " 1", "the detail comes back whole through the data API")
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuCandidate", "uid, kind, subject, state, detail", ..#Uid)
    Do $$$AssertTrue(row.found, "it is read by SQL: " _ row.message)
    Do $$$AssertEquals($Length(row.detail) _ " " _ (row.detail = text), length _ " 1", "and whole through SQL")
    Do $$$AssertEquals(row.kind _ " " _ row.state, "zz-test-decision settled", "with its head")
    Set long = {"uid": (..#Uid _ "-long"), "kind": "zz-test-decision", "subject": "zz-test_long", "state": "settled", "detail": (text _ "y")}
    Set ^||OcuDocketCandidateMade(path, ..#Uid _ "-long") = ""
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.DataApi).Create(path, long, .reply), "a detail one character longer is refused by the product")
}

/// The test decision's item with one more note key on its first fact, long enough that ocudocket.items:fields makes a detail of
/// exactly length characters (the item acts, as a plug-in with a plan does).
ClassMethod PaddedItem(length As %Integer) As %DynamicObject
{
    Set fixture = "OcuDocket.Test.Product.CandidateKpiFixture"
    Set kind = $Parameter(fixture, "Kind")
    Set item = $ClassMethod(fixture, "DecisionItem")
    Set notes = item.facts.%Get(0).notes
    Do notes.%Push(kind _ ".pad.x")
    Set sc = $ClassMethod(fixture, "DetailOf", kind, "kinds", item, 1, .detail)
    If $$$ISERR(sc) Quit item
    Do notes.%Set(notes.%Size() - 1, kind _ ".pad." _ $Translate($Justify("", length - $Length(detail) + 1), " ", "x"))
    Quit item
}

/// What the writer is handed for the kind's candidate of the subject: the result of a recompute that ran the kind, with the
/// candidate's detail as given.
ClassMethod ResultOf(subject As %String, detail As %String) As %DynamicObject
{
    Set kind = $Parameter("OcuDocket.Test.Product.CandidateKpiFixture", "Kind")
    Quit {"ran": [{"group": "kinds", "id": (kind), "step": "2a"}], "candidates": [{"kind": (kind), "group": "kinds", "subject": (subject), "uid": (kind _ "__" _ subject), "fields": {"detail": (detail)}}]}
}

Method TestTheWriterStoresADetailOfItsLengthAndRefusesOneOverItWithNoRecord()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Set fixture = "OcuDocket.Test.Product.CandidateKpiFixture"
    Set kind = $Parameter(fixture, "Kind"), limit = ..Attribute(..#Object, "detail").maxLength
    Set path = ##class(OcuDocket.Product.DataApi).PathOf("OcuCandidate")
    Set uid = kind _ "__zz-test_limit", other = kind _ "__zz-test_other", longcause = kind _ "__zz-test_cause"
    Set ^||OcuDocketCandidateMade(path, uid) = "", ^||OcuDocketCandidateMade(path, other) = "", ^||OcuDocketCandidateMade(path, longcause) = ""
    Do $$$AssertEquals(limit, 32000, "the declared length of the detail")
    Set sc = $ClassMethod(fixture, "DetailOf", kind, "kinds", ..PaddedItem(limit + 1), 1, .over)
    Do $$$AssertStatusNotOK(sc, "the interface refuses an item whose detail is one character over the limit")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ ("the candidate " _ kind _ "__all: its detail is 32001 characters, and the most is 32000"), "the refusal names the uid and both lengths: " _ text)
    Set raw = $Translate($Justify("", limit + 1), " ", "x")
    Do $$$AssertStatusOK($ClassMethod(fixture, "DetailOf", kind, "kinds", ..PaddedItem(limit), 1, .exact), "an item whose detail is exactly the limit is accepted")
    Do $$$AssertEquals($Length(exact), limit, "its detail is 32000 characters")
    Set result = ..ResultOf("zz-test_other", exact)
    Set second = ..ResultOf("zz-test_limit", raw)
    Do result.candidates.%Push(second.candidates.%Get(0))
    Set sc = ##class(OcuDocket.Flow.CandidateWriter).Write(result, .changed)
    Do $$$AssertStatusNotOK(sc, "the writer refuses a candidate whose detail is 32001 characters")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ ("The candidate " _ uid _ " cannot be written: its detail is " _ (limit + 1) _ " characters, and the most is " _ limit _ "."), "the refusal names the uid, the attribute and both lengths: " _ text)
    Do $$$AssertEquals(changed, 0, "nothing was changed")
    Do $$$AssertEquals(+##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuCandidate", "kind", uid).found, 0, "the refused candidate has no record")
    Do $$$AssertEquals(+##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuCandidate", "kind", other).found, 0, "nor has the valid candidate that comes first in its batch")
    Set third = ..ResultOf("zz-test_cause", exact)
    Set most = ..Attribute(..#Object, "cause").maxLength
    Set third.candidates.%Get(0).fields.cause = $Translate($Justify("", most + 1), " ", "x")
    Set sc = ##class(OcuDocket.Flow.CandidateWriter).Write(third, .changed)
    Do $$$AssertStatusNotOK(sc, "the writer refuses a cause over its declared length, as it does a detail")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ ("The candidate " _ longcause _ " cannot be written: its cause is " _ (most + 1) _ " characters, and the most is " _ most _ "."), "the refusal names the uid, the attribute and both lengths: " _ text)
    Do $$$AssertEquals(+##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuCandidate", "kind", longcause).found, 0, "and the candidate has no record")
    Set sc = ##class(OcuDocket.Flow.CandidateWriter).Write(..ResultOf("zz-test_limit", exact), .changed)
    Do $$$AssertStatusOK(sc, "the writer writes a candidate whose detail is exactly 32000 characters")
    Do $$$AssertEquals(changed, 1, "and reports a change")
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuCandidate", "kind, state, detail", uid)
    Do $$$AssertTrue(row.found, "its record is read by SQL: " _ row.message)
    Do $$$AssertEquals($Length(row.detail) _ " " _ (row.detail = exact) _ " " _ row.state, limit _ " 1 open", "the detail comes back whole and the record is open")
}

}
