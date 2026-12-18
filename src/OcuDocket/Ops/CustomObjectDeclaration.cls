/// The type base of the custom object declarations (rank 2): an object of the product's data model and its attributes. The
/// product creates the object's class and table, and its records are reached through the data API by uid. A custom object is
/// permanent: the data model API cannot rename or delete one, so only the installer creates them. A concrete declaration sets
/// ObjectName, Description and the XData Attributes, a JSON array of {name, dataType, maxLength, required, description}. Only an
/// object whose name starts with Ocu is ever created; a declaration may also name one of the product's own objects (such as
/// SupplyShipment), and then only adds the attributes it lacks, each named ocu<Name>.
Class OcuDocket.Ops.CustomObjectDeclaration Extends OcuDocket.Core.Declaration [ Abstract ]
{

Parameter Rank = 2;

Parameter TypeName = "custom object";

/// The object's name: a capital letter, then letters and digits.
Parameter ObjectName;

/// What the object is for. It holds no hyphen.
Parameter Description;

/// Whether the object's records carry the head of a candidate list (uid, kind, subject, state, issueUid, listedAt): 1 makes the
/// installer wait, after the install, until every candidate of the object is listed.
Parameter CarriesHead As BOOLEAN = 0;

/// The plug-in groups (warnings, jobs, kinds), space separated, whose candidates the object holds: the candidate writer
/// (OcuDocket.Flow.CandidateWriter) writes a plug-in's candidates into the one loaded head object that names its group. Empty for
/// an object that holds none.
Parameter CandidateGroups As STRING;

/// The stop message for an object whose records are at another path than the data API client works out.
Parameter PathMessage = "OcuDocket was not installed: the product answered the path {found} for {name}, and OcuDocket works out {expected}.";

/// The stop message for a missing object whose name does not start with Ocu: only an Ocu object is ever created.
Parameter NotOursMessage = "OcuDocket was not installed: the product has no object named {name}, and OcuDocket creates only objects whose names start with Ocu.";

/// The stop message for an attribute list that is not a JSON array.
Parameter AttributesMessage = "OcuDocket was not installed: the attributes of {name} are not a JSON array.";

/// A missing object whose name starts with Ocu is created with every attribute. A missing object with any other name is never
/// created: the install stops with NotOursMessage. An object that exists, whether OcuDocket's or the product's, gets only the
/// attributes it lacks. Nothing that exists is created again.
ClassMethod Apply() As %Status
{
    Set attributes = ..Attributes()
    If '$IsObject(attributes) Quit $$$ERROR($$$GeneralError, $Replace(..#AttributesMessage, "{name}", ..#ObjectName))
    Set sc = ##class(OcuDocket.Product.DataModel).Definition(..#ObjectName, .definition)
    If $$$ISOK(sc) Quit ..AddMissing(attributes, definition)
    If ##class(OcuDocket.Api.CodedError).CodeOf(sc) '= "not-found" Quit sc
    If $Extract(..#ObjectName, 1, 3) '= "Ocu" Quit $$$ERROR($$$GeneralError, $Replace(..#NotOursMessage, "{name}", ..#ObjectName))
    Set sc = ##class(OcuDocket.Product.DataModel).Create(..#ObjectName, ..#Description, attributes, .reply)
    If $$$ISERR(sc) Quit sc
    Quit ..CheckPath(reply)
}

/// The attributes the XData holds, as a JSON array; empty when it holds anything else.
ClassMethod Attributes() As %DynamicArray
{
    Set attributes = ""
    Try {
        Set stream = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||Attributes").Data
        Set parsed = {}.%FromJSON(stream)
        If $ClassName(parsed) = "%Library.DynamicArray" Set attributes = parsed
    } Catch {
        Set attributes = ""
    }
    Quit attributes
}

/// Adds each attribute the definition lacks, in the XData's order.
ClassMethod AddMissing(attributes As %DynamicArray, definition As %DynamicObject) As %Status
{
    Kill present
    Set held = definition.attributes
    Set iterator = held.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Set present(attribute.name) = ""
    }
    Set sc = $$$OK
    Set iterator = attributes.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .attribute) {
        If '$Data(present(attribute.name)) Set sc = ##class(OcuDocket.Product.DataModel).AddAttribute(..#ObjectName, attribute)
    }
    Quit sc
}

/// The path the product answers for the object must be the one the data API client works out.
ClassMethod CheckPath(reply As %DynamicObject) As %Status
{
    Set found = ""
    Set expected = ##class(OcuDocket.Product.DataApi).PathOf(..#ObjectName)
    If $IsObject(reply) {
        Set list = reply.%Get("Custom Objects:")
        If $IsObject(list) {
            Set iterator = list.%GetIterator()
            While iterator.%GetNext(.index, .entry) {
                If entry.objName = ..#ObjectName Set found = entry.APIPath
            }
        }
    }
    If found = expected Quit $$$OK
    Quit $$$ERROR($$$GeneralError, $Replace($Replace($Replace(..#PathMessage, "{found}", found), "{name}", ..#ObjectName), "{expected}", expected))
}

}
