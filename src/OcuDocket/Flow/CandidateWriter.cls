/// The one writer of candidate records (AD-27): every record of a custom object that carries the head of a candidate list
/// (CarriesHead) and names a plug-in group in its CandidateGroups is created, updated or withdrawn here and nowhere else, through
/// the data API (Product.DataApi). It works on what a recompute returned (ocudocket_io.recompute:run): for each loaded head object
/// it reads the held rows of the kinds that ran, asks ocudocket.candidates:match for the plan, and applies every plan only after
/// all of them are worked. A row of a kind that did not run, and a row of an object no ran group names, is never read or written.
/// The reconcile (OcuDocket.Flow.Reconcile) records the issue of a record (RecordIssue), sets the instant a record was listed
/// (RecordListed) and fails an open record (RecordFailed) through this class too, and it is the only way it writes the head. The
/// Approve command settles an open record (RecordSettled), and the Confirm command confirms one (RecordConfirmed), through it.
Class OcuDocket.Flow.CandidateWriter Extends %RegisteredObject
{

/// The decimals the product keeps of a Numeric attribute (a Numeric of scale 2 rounds 93.456 to 93.46, as
/// OcuDocket.Ops.OcuHumidityReadingObject records). The match rounds a candidate's value to it, and an Integer's to 0.
Parameter NumericScale = 2;

/// Writes what the recompute's result holds, {ran: [{group, id, step}], candidates: [{kind, group, subject, uid, fields}]}, and
/// sets changed to 1 when any record was created, updated or withdrawn. A group of a ran plug-in that two loaded head objects
/// name, a candidate whose group no loaded head object names, and a candidate whose string field is longer than the maxLength its
/// attribute declares (the value is never cut) are errors that name them, found before any write; the length error names the
/// candidate's uid, the attribute and both lengths. A write error stops at the first failing write; the writes before it stay
/// (the next recompute matches from them) and changed is 1.
ClassMethod Write(result As %DynamicObject, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Set sc = $$$OK
    Try {
        Kill plans
        Set sc = ..Work(result, .plans)
        If $$$ISOK(sc) Set sc = ..Apply(.plans, .changed)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// The class of the loaded head object that names each group: claim(group) = class, and twice(group) = "classA and classB"
/// when two name it. The head objects are AfterInstall.HeadObjects, found among the loaded custom object declarations.
ClassMethod Claims(Output claim, Output twice) [ Private ]
{
    Kill claim, twice, head
    Set heads = ##class(OcuDocket.Ops.AfterInstall).HeadObjects()
    Set iterator = heads.%GetIterator()
    While iterator.%GetNext(.index, .objectName) {
        Set head(objectName) = ""
    }
    Set classes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CustomObjectDeclaration")
    Set iterator = classes.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If '$Data(head($Parameter(class, "ObjectName"))) Continue
        Set groups = $Parameter(class, "CandidateGroups")
        For position = 1:1:$Length(groups, " ") {
            Set group = $Piece(groups, " ", position)
            If group = "" Continue
            If $Data(claim(group)) {
                Set twice(group) = $Select($Data(twice(group)): twice(group) _ " and " _ class, 1: claim(group) _ " and " _ class)
            } Else {
                Set claim(group) = class
            }
        }
    }
}

/// Works the plan of every object that has a ran kind: plans = the count, and plans(n) = {object, numbers, plan} in class order,
/// numbers being the names of the object's Numeric and Integer attributes. Nothing is written.
ClassMethod Work(result As %DynamicObject, ByRef plans) As %Status [ Private ]
{
    Set plans = 0
    Do ..Claims(.claim, .twice)
    Set sc = $$$OK
    Kill kinds
    Set iterator = result.ran.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .item) {
        Set group = item.group
        If $Data(twice(group)) {
            Set sc = $$$ERROR($$$GeneralError, "The plug-in group " _ group _ " is named by two custom objects, " _ twice(group) _ ", so the kind " _ item.id _ " has no one object.")
        } ElseIf $Data(claim(group)) {
            Set kinds(claim(group), item.id) = ""
        }
    }
    Set iterator = result.candidates.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .candidate) {
        If '$Data(claim(candidate.group)) {
            Set sc = $$$ERROR($$$GeneralError, "No loaded custom object holds the candidates of the group " _ candidate.group _ ", so the candidate " _ candidate.uid _ " of the kind " _ candidate.kind _ " cannot be written.")
        }
    }
    Set class = ""
    For {
        Set class = $Order(kinds(class))
        Quit:class=""
        If $$$ISERR(sc) Quit
        Set sc = ..WorkObject(class, .kinds, result.candidates, .plans)
    }
    Quit sc
}

/// Works the plan of one object: its declared attributes, the candidates of its ran kinds, the rows held of those kinds, and the
/// match (one bridge call), told the decimals kept of each Numeric and Integer attribute. A candidate of its ran kinds with a
/// string field longer than the maxLength of the attribute of that name is refused (no plan, so nothing is written). An object
/// with no candidate and no held row adds no plan.
ClassMethod WorkObject(class As %String, ByRef kinds, candidates As %DynamicArray, ByRef plans) As %Status [ Private ]
{
    Set objectName = $Parameter(class, "ObjectName")
    Set attributes = [], numbers = [], places = {}, limits = {}
    Set declared = $ClassMethod(class, "Attributes")
    Set iterator = declared.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Do attributes.%Push(attribute.name)
        If attribute.%GetTypeOf("maxLength") = "number" Do limits.%Set(attribute.name, attribute.maxLength, "number")
        If (attribute.dataType = "Numeric") || (attribute.dataType = "Integer") {
            Do numbers.%Push(attribute.name)
            Do places.%Set(attribute.name, $Select(attribute.dataType = "Numeric": ..#NumericScale, 1: 0), "number")
        }
    }
    Set returned = [], sc = $$$OK
    Set iterator = candidates.%GetIterator()
    While iterator.%GetNext(.index, .candidate) {
        If '$Data(kinds(class, candidate.kind)) Continue
        Set sc = ..CheckLengths(candidate, limits)
        If $$$ISERR(sc) Quit
        Do returned.%Push(candidate)
    }
    If $$$ISERR(sc) Quit sc
    Kill ofClass
    Merge ofClass = kinds(class)
    Set sc = ..Held(objectName, attributes, .ofClass, .held)
    If $$$ISERR(sc) Quit sc
    If (returned.%Size() = 0) && (held.%Size() = 0) Quit $$$OK
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket.candidates:match", [(returned), (held), (attributes), (places)], .answer)
    If $$$ISERR(sc) Quit sc
    If (answer.plan.%Size() > 0) {
        Set plans = plans + 1
        Set plans(plans) = {"object": (objectName), "numbers": (numbers), "plan": (answer.plan)}
    }
    Quit $$$OK
}

/// Refuses a candidate with a string field longer than the maxLength declared for the attribute of that name (limits = {attribute:
/// maxLength}), with an error that names the candidate's uid, the attribute and both lengths. A field that is no attribute, and a
/// value that is not a string, are left to the match.
ClassMethod CheckLengths(candidate As %DynamicObject, limits As %DynamicObject) As %Status [ Private ]
{
    If candidate.%GetTypeOf("fields") '= "object" Quit $$$OK
    Set fields = candidate.fields, length = 0
    Set iterator = limits.%GetIterator()
    While iterator.%GetNext(.name, .limit) {
        If fields.%GetTypeOf(name) '= "string" Continue
        Set length = $Length(fields.%Get(name))
        If length > limit Quit
        Set length = 0
    }
    If length = 0 Quit $$$OK
    Quit $$$ERROR($$$GeneralError, "The candidate " _ candidate.uid _ " cannot be written: its " _ name _ " is " _ length _ " characters, and the most is " _ limit _ ".")
}

/// The class of the loaded custom object declaration whose ObjectName is the object name, or an empty string when none is loaded.
ClassMethod DeclarationOf(objectName As %String) As %String
{
    Set found = ""
    Set classes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CustomObjectDeclaration")
    Set iterator = classes.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If $Parameter(class, "ObjectName") = objectName Set found = class
    }
    Quit found
}

/// The records of the object whose kind is one of kinds (an array of kind ids), as an array of objects with the uid and every
/// attribute its declaration names, in uid order. It is the one read of an object's records outside a recompute (Held), and writes
/// nothing. An object with no loaded declaration is an error; no kind gives no row.
ClassMethod Records(objectName As %String, kinds As %DynamicArray, Output rows As %DynamicArray) As %Status
{
    Set rows = []
    Set class = ..DeclarationOf(objectName)
    If class = "" Quit $$$ERROR($$$GeneralError, "No loaded custom object declaration names the object " _ objectName _ ".")
    Kill ofKinds
    Set iterator = kinds.%GetIterator()
    While iterator.%GetNext(.index, .kind) {
        Set ofKinds(kind) = ""
    }
    If '$Data(ofKinds) Quit $$$OK
    Set attributes = []
    Set iterator = $ClassMethod(class, "Attributes").%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Do attributes.%Push(attribute.name)
    }
    Quit ..Held(objectName, attributes, .ofKinds, .rows)
}

/// The rows of the object's table whose kind is one of kinds (an array of kind ids), as an array of objects with the uid and every
/// declared attribute, a NULL as "".
ClassMethod Held(objectName As %String, attributes As %DynamicArray, ByRef kinds, Output held As %DynamicArray) As %Status [ Private ]
{
    Set held = []
    Set list = "", kind = ""
    For {
        Set kind = $Order(kinds(kind))
        Quit:kind=""
        Set list = list _ $ListBuild(kind)
    }
    If objectName = "OcuCandidate" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT * FROM SC_Data.OcuCandidate WHERE kind %INLIST ? ORDER BY uid", list)
    } ElseIf objectName = "OcuHumidPeriod" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT * FROM SC_Data.OcuHumidPeriod WHERE kind %INLIST ? ORDER BY uid", list)
    } Else {
        Quit $$$ERROR($$$GeneralError, "The rows of " _ objectName _ " cannot be read: no statement for the object.")
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The rows of " _ objectName _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set row = {"uid": (result.%Get("uid"))}
        Set iterator = attributes.%GetIterator()
        While iterator.%GetNext(.index, .name) {
            Do row.%Set(name, result.%Get(name))
        }
        Do held.%Push(row)
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The rows of " _ objectName _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

/// A decimal crosses the bridge as a string, and the data API takes a number for a Numeric or an Integer attribute: each of the
/// named attributes that the values hold as a string is made a JSON number.
ClassMethod AsNumbers(values As %DynamicObject, names As %DynamicArray) [ Private ]
{
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If values.%IsDefined(name) && (values.%GetTypeOf(name) = "string") && (values.%Get(name) '= "") Do values.%Set(name, +values.%Get(name), "number")
    }
}

/// Records the uid of the product's issue on the record of the object with the uid. The record's other fields are left as they are.
ClassMethod RecordIssue(objectName As %String, uid As %String, issueUid As %String) As %Status
{
    Quit ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf(objectName), uid, {"issueUid":(issueUid)})
}

/// Sets listedAt on the record of the object with the uid. A record whose listedAt is set already is left as it is. written is 1
/// when the record was written.
ClassMethod RecordListed(objectName As %String, uid As %String, listedAt As %String, Output written As %Boolean) As %Status
{
    Set written = 0
    If objectName = "OcuCandidate" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT listedAt FROM SC_Data.OcuCandidate WHERE uid = ?", uid)
    } ElseIf objectName = "OcuHumidPeriod" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT listedAt FROM SC_Data.OcuHumidPeriod WHERE uid = ?", uid)
    } Else {
        Quit $$$ERROR($$$GeneralError, "The row " _ uid _ " of " _ objectName _ " cannot be read: no statement for the object.")
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The row " _ uid _ " of " _ objectName _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    If result.%Next() && (result.%GetData(1) '= "") Quit $$$OK
    Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf(objectName), uid, {"listedAt":(listedAt)})
    If $$$ISOK(sc) Set written = 1
    Quit sc
}

/// Fails the record of the object with the uid: its state becomes failed and its cause the cause (action or product). Only a
/// record that reads open is written; any other is left as it is. written is 1 when the record was written.
ClassMethod RecordFailed(objectName As %String, uid As %String, cause As %String, Output written As %Boolean) As %Status
{
    Quit ..WriteOpen(objectName, uid, {"state":"failed", "cause":(cause)}, .written)
}

/// Settles the record of the object with the uid: its state becomes settled. Only a record that reads open is written; any other
/// is left as it is. written is 1 when the record was written.
ClassMethod RecordSettled(objectName As %String, uid As %String, Output written As %Boolean) As %Status
{
    Quit ..WriteOpen(objectName, uid, {"state":"settled"}, .written)
}

/// Confirms the record of the object with the uid: its state becomes confirmed. Only a record that reads open is written; any other
/// is left as it is. written is 1 when the record was written.
ClassMethod RecordConfirmed(objectName As %String, uid As %String, Output written As %Boolean) As %Status
{
    Quit ..WriteOpen(objectName, uid, {"state":"confirmed"}, .written)
}

/// Writes the values to the record of the object with the uid when its state reads open, and to no other record. The state is read
/// by SQL. written is 1 when the record was written.
ClassMethod WriteOpen(objectName As %String, uid As %String, values As %DynamicObject, Output written As %Boolean) As %Status [ Private ]
{
    Set written = 0
    If objectName = "OcuCandidate" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT state FROM SC_Data.OcuCandidate WHERE uid = ?", uid)
    } ElseIf objectName = "OcuHumidPeriod" {
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT state FROM SC_Data.OcuHumidPeriod WHERE uid = ?", uid)
    } Else {
        Quit $$$ERROR($$$GeneralError, "The row " _ uid _ " of " _ objectName _ " cannot be read: no statement for the object.")
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The row " _ uid _ " of " _ objectName _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    If 'result.%Next() || (result.%GetData(1) '= "open") Quit $$$OK
    Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf(objectName), uid, values)
    If $$$ISOK(sc) Set written = 1
    Quit sc
}

/// Applies the plans in order, each plan's steps in uid order: create posts the record, update and withdraw patch the values.
/// changed is 1 after the first step that was written. It stops at the first error.
ClassMethod Apply(ByRef plans, Output changed As %Boolean) As %Status [ Private ]
{
    Set changed = 0
    Set sc = $$$OK
    For number = 1:1:plans {
        Set path = ##class(OcuDocket.Product.DataApi).PathOf(plans(number).object)
        Set iterator = plans(number).plan.%GetIterator()
        While $$$ISOK(sc) && iterator.%GetNext(.index, .step) {
            Do ..AsNumbers(step.values, plans(number).numbers)
            If step.op = "create" {
                Set sc = ##class(OcuDocket.Product.DataApi).Create(path, step.values, .reply)
            } Else {
                Set sc = ##class(OcuDocket.Product.DataApi).Update(path, step.uid, step.values)
            }
            If $$$ISOK(sc) Set changed = 1
        }
        If $$$ISERR(sc) Quit
    }
    Quit sc
}

}
