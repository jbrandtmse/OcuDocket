/// Pins OcuDocket.Product.DataModel and OcuDocket.Ops.CustomObjectDeclaration on an installed instance of the install tier. The
/// probe object OcuZzProbe is created only when it is missing (a custom object is permanent: the data model API cannot remove
/// one), a second run of the declaration creates nothing and adds nothing, and a declaration with one more attribute adds
/// exactly that attribute. The test holds the service account's third role between OnBeforeAllTests and OnAfterAllTests, and the
/// probe declarations are made at run time and removed again. It never runs on a development slot.
Class OcuDocket.Test.Product.DataModelTest Extends %UnitTest.TestCase
{

XData ObjectSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CustomObjectDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter ObjectName = "OcuZzProbe";
    Parameter Description = "Probe object of the data model test";
    XData Attributes [ MimeType = application/json ]
    {
    [
      @ATTRIBUTES@
    ]
    }
    }
}

Parameter Object = "OcuZzProbe";

Parameter First = "OcuDocket.Test.Product.ZzProbeObject";

Parameter More = "OcuDocket.Test.Product.ZzProbeObjectMore";

Parameter LabelAttribute = "{""name"": ""zzLabel"", ""dataType"": ""String"", ""maxLength"": 64, ""required"": 0, ""description"": ""A label""}";

Method OnBeforeAllTests() As %Status
{
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.ServiceAccount).Raise(), "the service account takes its third role")
    Set ..Added = "zzAdded" _ (100000 + $Random(900000))
    Do $$$AssertStatusOK(..Make(..#First, ..#LabelAttribute), "the first probe declaration compiles")
    Do $$$AssertStatusOK(..Make(..#More, ..#LabelAttribute _ "," _ "{""name"": """ _ ..Added _ """, ""dataType"": ""String"", ""maxLength"": 16, ""description"": ""One more attribute""}"), "the second probe declaration compiles")
    Do $$$AssertStatusOK($ClassMethod(..#First, "Apply"), "the probe object exists before any test runs")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#First)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#More)
    Do ##class(OcuDocket.Ops.ServiceAccount).Lower()
    Quit $$$OK
}

/// The name of the attribute the second declaration adds.
Property Added As %String;

/// Makes a probe declaration with the attributes (JSON objects separated by commas).
Method Make(name As %String, attributes As %String) As %Status
{
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ObjectSource", name, "", "0")
    Quit ##class(OcuDocket.Test.Core.ClassFixture).Create(name, $Replace(text, "@ATTRIBUTES@", attributes))
}

/// The names of the attributes the object holds, comma separated and sorted.
ClassMethod Names(object As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataModel).Definition(object, .definition)
    If $$$ISERR(sc) Quit "(" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ")"
    Kill names
    Set iterator = definition.attributes.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Set names(attribute.name) = ""
    }
    Set list = "", name = ""
    For {
        Set name = $Order(names(name))
        Quit:name=""
        Set list = list _ $Select(list = "": "", 1: ",") _ name
    }
    Quit list
}

Method TestAMissingObjectIsNotFoundAndAProductObjectIsRead()
{
    Set sc = ##class(OcuDocket.Product.DataModel).Definition("OcuZzNoSuchObject", .definition)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-found", "an object that does not exist is not-found")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataModel).Definition("ProductInventory", .definition), "a product object is read")
    Do $$$AssertEquals(definition.objectName, "ProductInventory", "with its name")
    Do $$$AssertTrue(..Names("ProductInventory") [ "quantity", "and its attributes")
}

Method TestADescriptionWithAHyphenIsRefusedBeforeItIsSent()
{
    Set attribute = {"name": "zzHyphen", "dataType": "String", "maxLength": 8, "required": 0, "description": "has a - hyphen"}
    Set sc = ##class(OcuDocket.Product.DataModel).AddAttribute(..#Object, attribute)
    Do $$$AssertStatusNotOK(sc, "AddAttribute refuses it")
    Do $$$AssertTrue($SYSTEM.Status.GetOneStatusText(sc) [ "holds no hyphen", "with a plain message")
    Do $$$AssertEquals(..Names(..#Object) [ "zzHyphen", 0, "and nothing was added")
}

Method TestTheDeclarationCreatesTheObjectOnlyWhenItIsMissingAndNeverAgain()
{
    Do $$$AssertStatusOK($ClassMethod(..#First, "Apply"), "the declaration applies, creating the object when it is missing")
    Set names = ..Names(..#Object)
    Do $$$AssertTrue(names [ "zzLabel", "the object holds the declared attribute")
    Do $$$AssertStatusOK($ClassMethod(..#First, "Apply"), "a second run passes: it creates nothing that exists")
    Do $$$AssertEquals(..Names(..#Object), names, "and changes no attribute")
    Do $$$AssertStatusOK($ClassMethod(..#First, "Apply"), "so does a third")
}

Method TestTheDeclarationAddsAnAttributeTheObjectLacks()
{
    Do $$$AssertStatusOK($ClassMethod(..#First, "Apply"), "the object exists")
    Do $$$AssertEquals(..Names(..#Object) [ ..Added, 0, "it lacks the new attribute")
    Do $$$AssertStatusOK($ClassMethod(..#More, "Apply"), "the second declaration applies")
    Do $$$AssertTrue(..Names(..#Object) [ ..Added, "the object holds the new attribute, sent with a required field the declaration did not give")
    Set before = ..Names(..#Object)
    Do $$$AssertStatusOK($ClassMethod(..#More, "Apply"), "a repeat passes")
    Do $$$AssertEquals(..Names(..#Object), before, "and adds nothing")
    Do $$$AssertStatusOK($ClassMethod(..#First, "Apply"), "the first declaration, which does not name the new attribute, passes")
    Do $$$AssertEquals(..Names(..#Object), before, "and removes nothing")
}

Method TestARecordOfTheProbeObjectIsReachedThroughItsPath()
{
    Do $$$AssertStatusOK($ClassMethod(..#First, "Apply"), "the object exists")
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#Object)
    Do ##class(OcuDocket.Product.DataApi).Delete(path, "zz-record")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Create(path, {"uid": "zz-record", "zzLabel": "one"}, .reply), "a record is created at the path")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(path, "zz-record", .record), "and read back")
    Do $$$AssertEquals(record.zzLabel, "one", "with its value")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete(path, "zz-record"), "and deleted")
}

}
