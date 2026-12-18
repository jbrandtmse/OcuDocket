/// The product's data API (scdata/v1), through Client. A record is addressed by the path of its object (PathOf) and its uid,
/// never by a row ID or a creation time. A lot is a productinventories record.
Class OcuDocket.Product.DataApi Extends %RegisteredObject
{

/// The data API's path below the product's API root.
Parameter Root = "scdata/v1/";

/// The record with the uid, in record. An unknown uid is not-found.
ClassMethod Get(path As %String, uid As %String, Output record As %DynamicAbstractObject) As %Status
{
    Quit ##class(OcuDocket.Product.Client).Send("GET", ..Address(path, uid), "", .record)
}

/// Creates the record, which carries its uid. The product's answer is in reply. A uid that exists is an error (internal).
ClassMethod Create(path As %String, record As %DynamicObject, Output reply As %DynamicAbstractObject) As %Status
{
    Quit ##class(OcuDocket.Product.Client).Send("POST", ..Address(path), record, .reply)
}

/// Changes the fields of the changes object on the record with the uid (a PATCH).
ClassMethod Update(path As %String, uid As %String, changes As %DynamicObject) As %Status
{
    Quit ##class(OcuDocket.Product.Client).Send("PATCH", ..Address(path, uid), changes, .reply)
}

/// Deletes the record with the uid.
ClassMethod Delete(path As %String, uid As %String) As %Status
{
    Quit ##class(OcuDocket.Product.Client).Send("DELETE", ..Address(path, uid), "", .reply)
}

/// The path of an object's records: its name in lower case, and s. A name that ends in a consonant and y ends in ies instead
/// (ProductInventory is productinventories, which the product serves; productinventorys is not a path). Two product objects are
/// served under other names, which this method does not give: BOM (billofmaterials) and MfgOrder (manufacturingorders).
ClassMethod PathOf(objectName As %String) As %String
{
    Set lower = $ZConvert(objectName, "L")
    Set last = $Extract(lower, *), beforeLast = $Extract(lower, *-1)
    If (last = "y") && (beforeLast '= "") && ("aeiou" '[ beforeLast) Quit $Extract(lower, 1, *-1) _ "ies"
    Quit lower _ "s"
}

/// The path of the call, below the product's API root: the data API, the object's path and, when there is one, the uid.
ClassMethod Address(path As %String, uid As %String = "") As %String [ Private ]
{
    Quit ..#Root _ path _ $Select(uid = "": "", 1: "/" _ $ZConvert(uid, "O", "URL"))
}

}
