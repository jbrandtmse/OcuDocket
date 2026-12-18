/// Pins OcuDocket.Ops.ChasedTimeAttribute (the ocuChasedTime attribute of the product's SupplyShipment) and the guard of
/// OcuDocket.Ops.CustomObjectDeclaration on an installed instance of a stack (tier 2): the declaration is loaded at step 0 with
/// the rank of a custom object and its one attribute, the installed definition holds the attribute once with its declared shape and
/// a repeat of Apply adds nothing, a declaration of an object that does not start with Ocu and that the product lacks is refused
/// with NotOursMessage and creates nothing (DW-425), the installer's remains sentence names no product object, no shipment has a
/// chased time after a fresh install, and a PATCH with a misspelled field changes nothing (the product accepts and drops it, or
/// refuses it), which a read back by the data API and by SQL shows (DW-426). The tests change the shipment's chased time only to put it back to null.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it runs only where an install has ended.
Class OcuDocket.Test.Ops.ChasedTimeAttributeTest Extends %UnitTest.TestCase
{

XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CustomObjectDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "ZzNotOursProbe";
    Parameter Description = "A probe of the guard that creates only Ocu objects";
    XData Attributes [ MimeType = application/json ]
    {
    [
      {"name": "zzLabel", "dataType": "String", "maxLength": 64, "required": 0, "description": "A label"}
    ]
    }
    }
}

Parameter Declaration = "OcuDocket.Ops.ChasedTimeAttribute";

Parameter Probe = "OcuDocket.Test.Ops.ZzNotOursProbe";

Parameter ProbeObject = "ZzNotOursProbe";

/// The uid of the shipment a test wrote the chased time of, put back to null after the test.
Property Touched As %String;

/// Puts back a chased time a test left (a test that ended early) and removes the probe; a put-back that fails is this test's error.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ..Touched '= "" {
        Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"), ..Touched, ..Changes("", "null"))
        Set ..Touched = ""
    }
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Probe)
    Quit sc
}

/// The changes {<the attribute's name>: value} of a PATCH; type is string or null.
ClassMethod Changes(value As %String, type As %String = "string") As %DynamicObject
{
    Set changes = {}
    Do changes.%Set($Parameter(..#Declaration, "AttributeName"), value, type)
    Quit changes
}

/// The uid of the first supply shipment.
ClassMethod First() As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data.SupplyShipment ORDER BY uid")
    Quit $Select(result.%Next(): result.%GetData(1), 1: "")
}

/// The chased time of the shipment as SQL reads it: the text, empty for NULL, or (no row) for a uid with none.
ClassMethod SqlChased(uid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT ocuChasedTime FROM SC_Data.SupplyShipment WHERE uid = ?", uid)
    If result.%SQLCODE < 0 Quit "(SQLCODE " _ result.%SQLCODE _ ")"
    Quit $Select(result.%Next(): result.%GetData(1), 1: "(no row)")
}

/// The SQLCODE of reading the misspelled column of the shipment: negative when the column does not exist.
ClassMethod SqlMisspelled(uid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT ocuChaseTime FROM SC_Data.SupplyShipment WHERE uid = ?", uid)
    Quit result.%SQLCODE
}

/// How many times the definition of the object lists the attribute.
ClassMethod Listed(object As %String, name As %String, Output attribute As %DynamicObject) As %Integer
{
    Set attribute = ""
    Set sc = ##class(OcuDocket.Product.DataModel).Definition(object, .definition)
    If $$$ISERR(sc) Quit -1
    Set found = 0
    Set iterator = definition.attributes.%GetIterator()
    While iterator.%GetNext(.index, .each) {
        If each.name = name {
            Set found = found + 1
            Set attribute = each
        }
    }
    Quit found
}

Method TestTheDeclarationIsLoadedAtStepZeroWithItsOneAttribute()
{
    Set loaded = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CustomObjectDeclaration")
    Set found = 0
    Set iterator = loaded.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If class = ..#Declaration Set found = 1
    }
    Do $$$AssertTrue(found, "the declaration is loaded")
    Do $$$AssertEquals($Parameter(..#Declaration, "Step") _ "|" _ $Parameter(..#Declaration, "Rank"), "0|2", "at step 0, with the rank of a custom object")
    Do $$$AssertEquals($Parameter(..#Declaration, "ObjectName"), "SupplyShipment", "on the product's supply shipment")
    Set attributes = $ClassMethod(..#Declaration, "Attributes")
    Do $$$AssertEquals($IsObject(attributes) && (attributes.%Size() = 1), 1, "it declares one attribute")
    Do $$$AssertEquals(attributes.%Get(0).name, $Parameter(..#Declaration, "AttributeName"), "whose name is the declaration's constant")
    Do $$$AssertEquals(attributes.%Get(0).dataType _ "|" _ attributes.%Get(0).maxLength _ "|" _ attributes.%Get(0).required, "String|20|0", "a string of 20 characters, not required")
    Do $$$AssertEquals($Extract(attributes.%Get(0).name, 1, 3), "ocu", "and its name starts with ocu")
    Do $$$AssertEquals(attributes.%Get(0).description [ "-", 0, "its description holds no hyphen")
}

Method TestTheInstalledDefinitionHoldsTheAttributeOnceAndARepeatAddsNothing()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set name = $Parameter(..#Declaration, "AttributeName")
    If '$$$AssertEquals(..Listed("SupplyShipment", name, .attribute), 1, "the definition lists the attribute once") Quit
    Do $$$AssertEquals(attribute.dataType _ "|" _ attribute.maxLength _ "|" _ +attribute.required _ "|" _ +attribute.isCustom, "String|20|0|1", "with its declared type, length and required, as a custom attribute")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataModel).Definition("SupplyShipment", .before), "the definition is read")
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "a repeat of the declaration passes")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataModel).Definition("SupplyShipment", .after), "and the definition is read again")
    Do $$$AssertEquals(after.%ToJSON(), before.%ToJSON(), "it is the same: the repeat added nothing")
    Do $$$AssertEquals(..Listed("SupplyShipment", name, .attribute), 1, "and the attribute is still listed once")
}

Method TestADeclarationOfAnObjectThatIsNotOursAndMissingIsRefusedAndCreatesNothing()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ProbeSource", ..#Probe, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#Probe, text), "the probe declaration compiles")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Product.DataModel).Definition(..#ProbeObject, .definition)), "not-found", "the product has no such object")
    Set sc = $ClassMethod(..#Probe, "Apply")
    Do $$$AssertStatusNotOK(sc, "the declaration stops")
    Set message = $Replace($Parameter("OcuDocket.Ops.CustomObjectDeclaration", "NotOursMessage"), "{name}", ..#ProbeObject)
    Do $$$AssertEquals($System.Status.GetOneStatusText(sc), message, "with the stop message that names the object")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Product.DataModel).Definition(..#ProbeObject, .definition)), "not-found", "and the object is still not found: nothing was created")
    Set remains = ##class(OcuDocket.Ops.Installer).Remains()
    Do $$$AssertEquals(remains [ ..#ProbeObject, 0, "the installer's remains sentence does not name the probe")
    Do $$$AssertEquals(remains [ "SupplyShipment", 0, "nor the product's own object")
    Do $$$AssertTrue(remains [ "OcuSetting", "but it still names the custom objects that are OcuDocket's")
}

Method TestNoSupplyShipmentHasAChasedTimeAfterAFreshInstall()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL AND ocuChasedTime <> ''")
    Do $$$AssertEquals(result.%SQLCODE, 0, "the column reads by SQL")
    Do result.%Next()
    Do $$$AssertEquals(result.%GetData(1), 0, "no supply shipment has a chased time")
}

Method TestAMisspelledFieldChangesNothingAndTheRealOneReadsBack()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set path = ##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment")
    Set uid = ..First()
    If '$$$AssertTrue(uid '= "", "the dataset holds a supply shipment") Quit
    Set name = $Parameter(..#Declaration, "AttributeName")
    Set misspelled = $Extract(name, 1, 8) _ $Extract(name, 10, *)
    Do $$$AssertNotEquals(misspelled, name, "the misspelled name differs from the attribute's")
    Set first = "2026-12-11T10:20:30Z", second = "2026-12-12T11:21:31Z"
    Set ..Touched = uid
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(path, uid, ..Changes(first)), "a PATCH of the attribute is accepted")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(path, uid, .record), "the shipment is read through the data API")
    Do $$$AssertEquals(record.%Get(name), first, "it holds the instant")
    Do $$$AssertEquals(..SqlChased(uid), first, "and SQL reads the same instant")
    Set changes = {}
    Do changes.%Set(misspelled, second, "string")
    Set sc = ##class(OcuDocket.Product.DataApi).Update(path, uid, changes)
    Do $$$LogMessage("the product answered the PATCH with the misspelled field: " _ $Select($$$ISOK(sc): "2xx (accepted)", 1: "refused (" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ")"))
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(path, uid, .record), "the shipment is read again, whether the product accepted or refused it")
    Do $$$AssertEquals(record.%Get(name), first, "the attribute is unchanged")
    Do $$$AssertEquals(record.%IsDefined(misspelled), 0, "the misspelled field was not kept: the shipment has none")
    Do $$$AssertEquals(..SqlChased(uid), first, "SQL reads the attribute unchanged")
    Do $$$AssertTrue(..SqlMisspelled(uid) < 0, "and the table has no column of the misspelled name")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(path, uid, ..Changes("", "null")), "the attribute is put back to null")
    Set ..Touched = ""
    Do $$$AssertEquals(..SqlChased(uid), "", "SQL reads it as NULL")
}

}
