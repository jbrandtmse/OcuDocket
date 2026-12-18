/// The product's data model API (scmodel/v1), through Client. Writing needs the third role of the service account, which it
/// holds only while the installer runs. Every attribute carries required, and no description holds a hyphen.
Class OcuDocket.Product.DataModel Extends %RegisteredObject
{

/// The data model API's path below the product's API root.
Parameter Root = "scmodel/v1/";

/// The uid length of a custom object, which declares none.
Parameter DefaultUidLength = 50;

/// The stop message for a description the product would refuse.
Parameter HyphenMessage = "A description sent to the product's data model holds no hyphen. Check the description of {name}.";

/// The definition of the object, in definition: its objectName, className, description and attributes. An object that does not
/// exist is not-found.
ClassMethod Definition(name As %String, Output definition As %DynamicAbstractObject) As %Status
{
    Quit ##class(OcuDocket.Product.Client).Send("GET", ..#Root _ "objects/" _ $ZConvert(name, "O", "URL"), "", .definition)
}

/// The most characters the uid of a record of the object may hold: the declared MAXLEN of the uid property of the object's
/// compiled class SC.Data.<objectName>, or 50 when the class declares none (the limit of a custom object).
ClassMethod UidLength(objectName As %String) As %Integer
{
    Set property = ##class(%Dictionary.CompiledProperty).%OpenId("SC.Data." _ objectName _ "||uid")
    If '$IsObject(property) Quit ..#DefaultUidLength
    Set length = +property.Parameters.GetAt("MAXLEN")
    Quit $Select(length > 0: length, 1: ..#DefaultUidLength)
}

/// Creates the custom object with its attributes (an array of {name, dataType, maxLength, required, description}). The
/// product's answer, which lists the custom objects with their APIPath, is in reply.
ClassMethod Create(name As %String, description As %String, attributes As %DynamicArray, Output reply As %DynamicAbstractObject) As %Status
{
    Set reply = ""
    Set body = {"objectName": (name), "description": (description), "attributes": []}
    Set sc = ..Check(name, description)
    Set iterator = attributes.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .attribute) {
        Set sc = ..Check(attribute.name, attribute.description)
        If $$$ISOK(sc) Do body.attributes.%Push(..Complete(attribute))
    }
    If $$$ISERR(sc) Quit sc
    Quit ##class(OcuDocket.Product.Client).Send("POST", ..#Root _ "objects", body, .reply)
}

/// Adds one attribute ({name, dataType, maxLength, required, description}) to the object.
ClassMethod AddAttribute(name As %String, attribute As %DynamicObject) As %Status
{
    Set sc = ..Check(attribute.name, attribute.description)
    If $$$ISERR(sc) Quit sc
    Quit ##class(OcuDocket.Product.Client).Send("POST", ..#Root _ "attributes/" _ $ZConvert(name, "O", "URL"), ..Complete(attribute), .reply)
}

/// The attribute with its required field set: an attribute that does not say is not required. Every attribute sent carries the
/// field (defect D6).
ClassMethod Complete(attribute As %DynamicObject) As %DynamicObject [ Private ]
{
    Set complete = {}.%FromJSON(attribute.%ToJSON())
    If complete.%GetTypeOf("required") = "unassigned" Do complete.%Set("required", 0)
    Quit complete
}

/// An error when the description holds a hyphen. Nothing is sent.
ClassMethod Check(name As %String, description As %String) As %Status [ Private ]
{
    If $Get(description) '[ "-" Quit $$$OK
    Quit $$$ERROR($$$GeneralError, $Replace(..#HyphenMessage, "{name}", name))
}

}
