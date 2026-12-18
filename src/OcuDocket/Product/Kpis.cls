/// The product's KPI framework (scbi/v1), through Client: the one writer of a KPI definition and the one reader of a KPI's raw
/// values. Every definition is raw, so the product never works a percentage; a share is worked from two raw values by the code
/// that asks for them. A KPI listing is never called.
Class OcuDocket.Product.Kpis Extends %RegisteredObject
{

/// The KPI framework's path below the product's API root.
Parameter Root = "scbi/v1/";

/// The name of an OcuDocket KPI: Ocu and letters.
Parameter NamePattern = "Ocu[A-Za-z]+";

/// The label the product gives the one value of an unexpanded read.
Parameter OneLabel = "kpi";

/// The refusal of a definition whose value type is not raw.
Parameter NotRawMessage = "The KPI {name} is not raw: every OcuDocket KPI is defined raw.";

/// The refusal of a definition whose name is not Ocu and letters.
Parameter BadNameMessage = "The KPI name {name} is not Ocu and letters.";

/// The refusal of a read that names no KPI.
Parameter BadReadMessage = "A KPI read names a KPI and, when it is expanded, a dimension.";

/// Creates the KPI definition, or replaces it when one of its name exists, so that a second run leaves it as the first made it.
/// The definition is {name, label, description, type, deepseeKpiSpec} as the product's KPI definition call takes it. It is
/// refused, and nothing is sent, when its value type is not raw or its name is not Ocu and letters.
ClassMethod Define(definition As %DynamicObject) As %Status
{
    Set name = definition.%Get("name")
    If '$Match(name _ "", "^" _ ..#NamePattern _ "$") Quit $$$ERROR($$$GeneralError, $Replace(..#BadNameMessage, "{name}", name))
    Set spec = definition.%Get("deepseeKpiSpec")
    If '$IsObject(spec) || (spec.%Get("valueType") '= "raw") Quit $$$ERROR($$$GeneralError, $Replace(..#NotRawMessage, "{name}", name))
    Set path = ..#Root _ "kpi/definitions"
    Set sc = ..Get(name, .existing)
    If $$$ISOK(sc) Quit ##class(OcuDocket.Product.Client).Send("PUT", path _ "/" _ name, definition, .reply)
    If ##class(OcuDocket.Api.CodedError).CodeOf(sc) '= "not-found" Quit sc
    Quit ##class(OcuDocket.Product.Client).Send("POST", path, definition, .reply)
}

/// The product's definition of the KPI, as the KPI definition call answers it. A name that has none is not-found; a name that is
/// not Ocu and letters is refused, and nothing is sent, so the definitions collection itself is never read.
ClassMethod Get(name As %String, Output definition As %DynamicObject) As %Status
{
    Set definition = ""
    If '$Match(name _ "", "^" _ ..#NamePattern _ "$") Quit $$$ERROR($$$GeneralError, $Replace(..#BadNameMessage, "{name}", name))
    Quit ##class(OcuDocket.Product.Client).Send("GET", ..#Root _ "kpi/definitions/" _ name, "", .definition)
}

/// Deletes the KPI definition. A name that has none is not an error; a name that is not Ocu and letters is refused, and nothing is sent.
ClassMethod Remove(name As %String) As %Status
{
    If '$Match(name _ "", "^" _ ..#NamePattern _ "$") Quit $$$ERROR($$$GeneralError, $Replace(..#BadNameMessage, "{name}", name))
    Set sc = ##class(OcuDocket.Product.Client).Send("DELETE", ..#Root _ "kpi/definitions/" _ name, "", .reply)
    If $$$ISERR(sc) && (##class(OcuDocket.Api.CodedError).CodeOf(sc) = "not-found") Quit $$$OK
    Quit sc
}

/// Reads raw values. reads is an array of {name, dimension}: dimension is empty for the KPI's one value, else the name of one of
/// its dimensions, which gives one value for each member. values is an object of "<name>|<dimension>" to an array of
/// {label, value}, the value as a canonical numeric string. A read that the product answers with a 500 (a KPI that has no
/// value) is {"noValue": true} in place of the array. Any other failure is the error status. Nothing is cached.
ClassMethod Read(reads As %DynamicArray, Output values As %DynamicObject) As %Status
{
    Set values = {}
    Set sc = $$$OK
    Set iterator = reads.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .read) {
        Set name = read.%Get("name"), dimension = read.%Get("dimension", "")
        If '$Match(name _ "", "^" _ ..#NamePattern _ "$") || '$Match(dimension _ "", "[A-Za-z0-9]*") {
            Set sc = $$$ERROR($$$GeneralError, ..#BadReadMessage)
        } Else {
            Set sc = ##class(OcuDocket.Product.Client).Send("GET", ..#Root _ "kpi/values/" _ name _ $Select(dimension = "": "", 1: "?expandDimension=" _ dimension), "", .reply, .httpCode)
            If $$$ISOK(sc) {
                Do values.%Set(name _ "|" _ dimension, ..Entries(reply))
            } ElseIf httpCode = 500 {
                Do values.%Set(name _ "|" _ dimension, {"noValue":true})
                Set sc = $$$OK
            }
        }
    }
    If $$$ISERR(sc) Set values = ""
    Quit sc
}

/// The {label, value} entries of one answer, the value as a canonical numeric string with its leading zero ("0.5", "-0.25"), the
/// decimal string that OcuDocket.Text.Formatter takes.
ClassMethod Entries(reply As %DynamicObject) As %DynamicArray
{
    Set entries = []
    If '$IsObject(reply) || ('reply.%IsDefined("values")) Quit entries
    Set iterator = reply.values.%GetIterator()
    While iterator.%GetNext(.index, .item) {
        Set value = item.%Get("value") _ ""
        If $Extract(value) = "." Set value = "0" _ value
        If $Extract(value, 1, 2) = "-." Set value = "-0" _ $Extract(value, 2, *)
        Do entries.%Push({"label":(item.%Get("label")_""), "value":(value)})
    }
    Quit entries
}

}
