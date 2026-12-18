/// The reader: the business operation OcuDocket Kpi Reader, whose jobs run as the production's user and read the product's KPI
/// values through OcuDocket.Product.Kpis, the one reader. It replies with raw values and stores nothing. It answers only the fixed
/// KPI read: an OcuDocket.Product.KpiReadRequest whose Reads is a JSON array of one or more {name, dimension} objects (WellFormed). Any other
/// message, and any other shape of Reads, is refused with NotTheReadMessage and sends nothing to the product.
Class OcuDocket.Product.KpiReader Extends Ens.BusinessOperation
{

/// The one refusal of everything that is not the fixed KPI read.
Parameter NotTheReadMessage = "The KPI reader answers only a well-formed KPI read.";

/// Whether the JSON text is an array of one or more objects that each hold exactly the string keys name and dimension: the name is
/// Ocu and one or more letters, and the dimension is empty or letters and digits. An empty array is not a read.
ClassMethod WellFormed(reads As %String) As %Boolean
{
    Set ok = 1
    Try {
        Set list = {}.%FromJSON(reads)
        If '$IsObject(list) || ($ClassName(list) '= "%Library.DynamicArray") {
            Set ok = 0
        } ElseIf list.%Size() = 0 {
            Set ok = 0
        } Else {
            Set iterator = list.%GetIterator()
            While ok && iterator.%GetNext(.index, .item) {
                Set ok = ..WellFormedRead(item)
            }
        }
    } Catch {
        Set ok = 0
    }
    Quit ok
}

/// Whether one element of Reads is an object of exactly the keys name and dimension, with their values in shape.
ClassMethod WellFormedRead(item As %RawString) As %Boolean
{
    If '$IsObject(item) || ($ClassName(item) '= "%Library.DynamicObject") Quit 0
    Set count = 0, known = 1
    Set iterator = item.%GetIterator()
    While iterator.%GetNext(.key) {
        Set count = count + 1
        If (key '= "name") && (key '= "dimension") Set known = 0
    }
    If (count '= 2) || 'known Quit 0
    If (item.%GetTypeOf("name") '= "string") || (item.%GetTypeOf("dimension") '= "string") Quit 0
    Set name = item.%Get("name"), dimension = item.%Get("dimension")
    Quit $Match(name, "^" _ ##class(OcuDocket.Product.Kpis).#NamePattern _ "$") && $Match(dimension, "^[A-Za-z0-9]*$")
}

Method Read(pRequest As OcuDocket.Product.KpiReadRequest, Output pResponse As OcuDocket.Product.KpiReadReply) As %Status
{
    Set pResponse = ""
    If '..WellFormed(pRequest.Reads) Quit $$$ERROR($$$GeneralError, ..#NotTheReadMessage)
    Set sc = ##class(OcuDocket.Product.Kpis).Read({}.%FromJSON(pRequest.Reads), .values)
    If $$$ISERR(sc) Quit sc
    Set pResponse = ##class(OcuDocket.Product.KpiReadReply).%New()
    Set pResponse.Values = values.%ToJSON()
    Quit $$$OK
}

/// Every message that the map does not route to Read.
Method OnMessage(pRequest As %Library.Persistent, Output pResponse As %Library.Persistent) As %Status
{
    Set pResponse = ""
    Quit $$$ERROR($$$GeneralError, ..#NotTheReadMessage)
}

XData MessageMap
{
<MapItems>
  <MapItem MessageType="OcuDocket.Product.KpiReadRequest">
    <Method>Read</Method>
  </MapItem>
</MapItems>
}

}
