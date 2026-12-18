/// The executor: it applies the rows of a change plan to the product's data, all or nothing. Apply is the one public method. A
/// plan is the operations of items.check_plan: a list of {op, object, uid, values} where op is set, create or delete.
///
/// Apply refuses while changes are stopped (CodedError changes-stopped, no call made). It then checks every row before the first
/// write: the op and the object name, the row's own uid (a set or a delete names a row that exists, a create names one that does
/// not and is no longer than the object's uid length), and each supplierId, productId and purchaseOrderId value (it names an
/// existing Supplier, Product or PurchaseOrder row, or the uid of a create earlier in the plan). A row that fails a check makes
/// no call and leaves every row as it was.
///
/// Then, for each row in order, it resolves the row's values (Resolved), records the row's before-state in
/// OcuDocket.Store.Journal and makes one write call through the data API (Call). The values are sent as the plan gives
/// them, except that each value equal to the string @now is the instant at, and a decimal string for a property the
/// product declares as a number is sent as that number: the executor works out no value and reads no stored value of an
/// order. A string that is not a decimal number for a property the product declares as a number fails its row before
/// the row's read, journal row and call, so nothing of the row is sent: the run fails at that row and puts back the
/// rows before it, in reverse order. When the call of row k fails, it first reads row k again through the data API
/// (Reread), because the product may have committed the call and then answered an error: row k is changed when, for a
/// set, a sent field's value differs from its before-state (an absent field and null are equal), for a create, the row
/// exists, and for a delete, the row is gone. It then puts back rows k to 1 when row k is changed, else rows k-1
/// to 1, in reverse order from the journal, through Call: a set gets its old values back (a field that was empty is sent as
/// null), a create is deleted, a delete is created again with the same uid, and a deleted purchase order's lines are created
/// again after it, each line tried also after one fails. When a put-back call fails it goes on with the other rows, keeps the
/// run's journal rows and stops changes (OcuDocket.Store.State.StopChanges). A journal that cannot be read ends the same way,
/// with no put-back call, and so does a re-read of row k that fails (the state of the row is unknown); a row with no journal row
/// (a failure before it was journaled) is not re-read.
///
/// A create is read back through Read after its call succeeds (the data API may answer 201 and drop a field it does not know): a
/// read that fails, or a field that the create sent with a value (not null and not an empty string) that the served record lacks
/// (absent, null or an empty string), is the row's failure ("created without" the fields, or "could not be read back"). The run then
/// handles it as any failed row k (see RowKChanged): it reads row k again and puts back every row before it, and the created row too
/// when that read finds it; when that read fails with any answer but not found, it stops changes instead. The values are compared by
/// presence only: the data API may serve a number or a date in another form.
///
/// The executor reads the product's records only through the data API (OcuDocket.Product.DataApi), and the uid length of an
/// object through OcuDocket.Product.DataModel: it makes no SQL read of a product table. Every read goes through Read.
///
/// A row's before-state is the record as the product holds it just before that row's call. The check keeps each record it
/// fetched, and the first row of the plan that names an object and uid journals that record, so that the row costs no read of its
/// own. A row reads again when an earlier row of the plan named the same uid, and a delete of a purchase order always reads again
/// (its before-state holds its lines, which rows on other uids change). The reuse rests on a product fact that ExecutorTest pins:
/// a write of one row leaves the own fields of every other row as they were (a write of a line leaves its order's fields, and a set
/// of an order leaves its lines); only an order's nested list of lines follows its lines.
///
/// result is done (status OK), failed (nothing is changed), not-put-back (changes are stopped and the journal keeps the run) or
/// refused (changes were stopped). cause is the place, the uid and the reason of a failure, for the event log: no caller shows
/// it.
Class OcuDocket.Flow.Executor Extends %RegisteredObject
{

/// The fields of a record that the data API fills and refuses on a create.
Parameter ReadOnlyFields = "recordCreatedTime,lastUpdatedTime";

/// A decimal number as a whole value: an optional minus, digits, and an optional dot followed by digits.
Parameter Decimal = "-?[0-9]+(\.[0-9]+)?";

/// Applies the operations of the plan. at is the instant that a value @now becomes.
ClassMethod Apply(plan As %DynamicObject, at As %String, Output result As %String, Output cause As %String) As %Status
{
    Set result = "", cause = ""
    If ##class(OcuDocket.Store.State).ChangesStopped() {
        Set result = "refused", cause = "Changes are stopped."
        Quit ##class(OcuDocket.Api.CodedError).%New("changes-stopped").AsStatus()
    }
    Set failure = "", run = 0, place = 0
    Kill records, touched
    Try {
        Set operations = $Select($IsObject(plan) && (plan.%GetTypeOf("operations") = "array"): plan.operations, 1: "")
        If '$IsObject(operations) {
            Set failure = "The plan holds no list of operations."
        } Else {
            Set failure = ..Check(operations, .records)
            If failure = "" {
                Set run = ##class(OcuDocket.Store.Journal).Start()
                For place = 1:1:operations.%Size() {
                    Set failure = ..WriteRow(run, place, operations.%Get(place - 1), at, .records, .touched)
                    If failure '= "" Quit
                }
            }
        }
    } Catch exception {
        Set failure = "Row " _ place _ " raised " _ exception.DisplayString()
    }
    If failure = "" {
        If run Do ##class(OcuDocket.Store.Journal).Clear(run)
        Set result = "done"
        Quit $$$OK
    }
    Set result = "failed", cause = failure
    If run {
        Set below = place, detail = ""
        Set known = ..RowKChanged(run, place, .changed, .detail)
        If known && changed Set below = place + 1
        If known Set known = ..PutBack(run, below, .detail)
        If known {
            Do ##class(OcuDocket.Store.Journal).Clear(run)
        } Else {
            Do ##class(OcuDocket.Store.State).StopChanges()
            Set result = "not-put-back", cause = cause _ " " _ detail
        }
    }
    Quit $$$ERROR($$$GeneralError, cause)
}

/// Whether row k, whose call failed, is changed in the product (changed), read again through Reread and compared with the
/// before-state of its journal row. A run with no journal row at the place (the failure came before the row was journaled), or a
/// journal that cannot be read (PutBack then reports it), leaves changed 0 and answers 1. A re-read that fails answers 0, and
/// detail names the row: the state of the row is unknown.
ClassMethod RowKChanged(run As %Integer, place As %Integer, Output changed As %Boolean, Output detail As %String) As %Boolean [ Private ]
{
    Set changed = 0, detail = ""
    Try {
        Set sc = ##class(OcuDocket.Store.Journal).Rows(run, place + 1, .rows)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    If $$$ISERR(sc) || (rows.%Size() = 0) Quit 1
    Set row = rows.%Get(0)
    If row.place '= place Quit 1
    Set label = ..Label(place, row.operation, row.object, row.uid)
    Set known = 0
    Try {
        Set path = ##class(OcuDocket.Product.DataApi).PathOf(row.object)
        Set sc = ..Reread(path, row.uid, .record)
        If $$$ISOK(sc) {
            Set known = 1
            If row.operation = "create" {
                Set changed = 1
            } ElseIf row.operation = "set" {
                Set changed = ..Differs(row.before.record, record, row.before.fields)
            }
        } ElseIf (row.operation '= "set") && (##class(OcuDocket.Api.CodedError).CodeOf(sc) = "not-found") {
            Set known = 1
            Set changed = (row.operation = "delete")
        } Else {
            Set reason = ..Reason(sc)
        }
    } Catch exception {
        Set reason = exception.DisplayString()
    }
    If 'known Set detail = label _ " could not be read again after its call failed (" _ $Get(reason) _ ")."
    Quit known
}

/// Reads row k again after its call failed. A subclass may override it to fail the read.
ClassMethod Reread(path As %String, uid As %String, Output record As %DynamicObject) As %Status [ Private ]
{
    Quit ..Read(path, uid, .record)
}

/// The one read of a product record: the data API's Get of the uid on the path. A subclass may override it to watch the reads.
ClassMethod Read(path As %String, uid As %String, Output record As %DynamicObject) As %Status [ Private ]
{
    Quit ##class(OcuDocket.Product.DataApi).Get(path, uid, .record)
}

/// Whether any of the fields has a different value in the two records (a set's before-state and its re-read). A field that is
/// absent and a field that is null are equal.
ClassMethod Differs(before As %DynamicObject, now As %DynamicObject, fields As %DynamicArray) As %Boolean [ Private ]
{
    Set differs = 0
    Set iterator = fields.%GetIterator()
    While 'differs && iterator.%GetNext(.index, .field) {
        Set oldType = before.%GetTypeOf(field), newType = now.%GetTypeOf(field)
        Set oldEmpty = ((oldType = "unassigned") || (oldType = "null")), newEmpty = ((newType = "unassigned") || (newType = "null"))
        If oldEmpty && newEmpty Continue
        If oldEmpty '= newEmpty {
            Set differs = 1
        } ElseIf oldType '= newType {
            Set differs = 1
        } ElseIf (oldType = "object") || (oldType = "array") {
            Set differs = (before.%Get(field).%ToJSON() '= now.%Get(field).%ToJSON())
        } ElseIf before.%Get(field) '= now.%Get(field) {
            Set differs = 1
        }
    }
    Quit differs
}

/// The failure of the first row that fails a check, or empty when every row passes. Nothing is written. records holds each
/// record the check fetched, by object and uid.
ClassMethod Check(operations As %DynamicArray, ByRef records) As %String [ Private ]
{
    Set failure = ""
    For place = 1:1:operations.%Size() {
        Set failure = ..CheckRow(place, operations.%Get(place - 1), .state, .records)
        If failure '= "" Quit
    }
    Quit failure
}

/// The failure of one row, or empty. state holds, for each object and uid the plan has touched so far, 1 when the row exists
/// after the earlier rows and 0 when it does not. records holds each record fetched, by object and uid.
ClassMethod CheckRow(place As %Integer, operation As %DynamicAbstractObject, ByRef state, ByRef records) As %String [ Private ]
{
    If '$IsObject(operation) || (operation.%GetTypeOf("op") '= "string") || (operation.%GetTypeOf("object") '= "string") || (operation.%GetTypeOf("uid") '= "string") {
        Quit "Row " _ place _ " is not an operation with an op, an object and a uid."
    }
    Set op = operation.op, object = operation.object, uid = operation.uid
    Set label = ..Label(place, op, object, uid)
    If (op '= "set") && (op '= "create") && (op '= "delete") Quit label _ ": the op is not set, create or delete."
    If '$Match(object, "^[A-Za-z][A-Za-z0-9]*$") Quit label _ ": the object name is not a name."
    If uid = "" Quit label _ ": the uid is empty."
    If op = "create" {
        Set most = ##class(OcuDocket.Product.DataModel).UidLength(object)
        If $Length(uid) > most Quit label _ ": the uid is " _ $Length(uid) _ " characters long, and a " _ object _ " uid holds at most " _ most _ "."
    }
    Set exists = ..Exists(object, uid, .state, .error, .records)
    If error '= "" Quit label _ ": " _ error
    If op = "create" {
        If exists Quit label _ ": the row exists already."
        Set state(object, uid) = 1
    } ElseIf 'exists {
        Quit label _ ": the row does not exist."
    }
    If (op '= "delete") && (operation.%GetTypeOf("values") = "object") {
        Set refs = {"supplierId": "Supplier", "productId": "Product", "purchaseOrderId": "PurchaseOrder"}
        Set iterator = operation.values.%GetIterator(), missing = ""
        While iterator.%GetNext(.field, .value) {
            If 'refs.%IsDefined(field) || (operation.values.%GetTypeOf(field) '= "string") || (value = "") Continue
            Set target = refs.%Get(field)
            If ..Exists(target, value, .state, .error, .records) Continue
            Set missing = $Select(error '= "": error, 1: field _ " " _ value _ " names no " _ target _ " row.")
            Quit
        }
        If missing '= "" Quit label _ ": " _ missing
    }
    If op = "delete" {
        Set state(object, uid) = 0
        If object = "PurchaseOrder" Do ..MarkLinesGone(uid, .state, .records)
    }
    Quit ""
}

/// Whether the row of the object with the uid exists after the rows checked so far. A row the plan has not touched is read through
/// the data API (a not-found answer is no row), the answer is kept in state and the record in records. error holds the reason
/// when the row cannot be read at all; the answer is then 0.
ClassMethod Exists(object As %String, uid As %String, ByRef state, Output error As %String, ByRef records) As %Boolean [ Private ]
{
    Set error = ""
    If $Data(state(object, uid)) Quit state(object, uid)
    Set sc = ..Read(##class(OcuDocket.Product.DataApi).PathOf(object), uid, .record)
    If $$$ISERR(sc) && (##class(OcuDocket.Api.CodedError).CodeOf(sc) '= "not-found") {
        Set error = "the row cannot be read (" _ ..Reason(sc) _ ")."
        Quit 0
    }
    Set state(object, uid) = $$$ISOK(sc)
    If $$$ISOK(sc) Set records(object, uid) = record
    Quit state(object, uid)
}

/// Marks the lines of the purchase order as gone in state: a delete of an order deletes its lines. The lines are the order's
/// own list of lines in the data API's answer: the record the check fetched (records) when there is one, else the order read now.
ClassMethod MarkLinesGone(orderUid As %String, ByRef state, ByRef records) [ Private ]
{
    If $Data(records("PurchaseOrder", orderUid)) {
        Set order = records("PurchaseOrder", orderUid)
    } Else {
        Set sc = ..Read(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrder"), orderUid, .order)
        If $$$ISERR(sc) Quit
    }
    If order.%GetTypeOf("lineItems") '= "array" Quit
    Set iterator = order.lineItems.%GetIterator()
    While iterator.%GetNext(.index, .line) {
        Set state("PurchaseOrderLine", line.uid) = 0
    }
}

/// The text that names a row in a cause.
ClassMethod Label(place As %Integer, op As %String, object As %String, uid As %String) As %String [ Private ]
{
    Quit "Row " _ place _ " (" _ op _ " " _ object _ " " _ uid _ ")"
}

/// The reason a status failed: the code of a coded error, else the status text without its prefix (ERROR #n: in any language),
/// cut at the status's own first error code.
ClassMethod Reason(sc As %Status) As %String [ Private ]
{
    Set code = ##class(OcuDocket.Api.CodedError).CodeOf(sc)
    If code '= "" Quit code
    Set text = $System.Status.GetErrorText(sc)
    Set tag = " #" _ $Piece($System.Status.GetErrorCodes(sc), ",") _ ": "
    If $Piece(text, tag) '[ " " Set text = $Piece(text, tag, 2, *)
    Quit text
}

/// Writes one row: resolves its values first (a string that is not a decimal number for a property the product declares numeric
/// fails the row before any read, journal row or call), records its before-state and makes the one write call. Returns the
/// failure, or empty. records holds the records the check fetched, and touched each object and uid that a row written so far
/// named. A set, or a delete of anything but a purchase order, journals the record the check fetched when no earlier row
/// touched the uid; any other set or delete reads the record first, and a create reads none before its call and reads the
/// created record back after it (see Dropped).
ClassMethod WriteRow(run As %Integer, place As %Integer, operation As %DynamicObject, at As %String, ByRef records, ByRef touched) As %String [ Private ]
{
    Set op = operation.op, object = operation.object, uid = operation.uid
    Set label = ..Label(place, op, object, uid)
    Set sent = ..Resolved(operation, at, .malformed)
    If malformed '= "" Quit label _ ": " _ malformed _ " is not a decimal number, and the product holds it as a number."
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(object)
    Set reuse = ((op = "set") || (object '= "PurchaseOrder")) && '$Data(touched(object, uid)) && $Data(records(object, uid))
    Set touched(object, uid) = 1
    Set before = ""
    If op '= "create" {
        If reuse {
            Set record = records(object, uid)
        } Else {
            Set sc = ..Read(path, uid, .record)
            If $$$ISERR(sc) Quit label _ " cannot be read first: " _ ..Reason(sc)
        }
        Set before = {}
        Do before.%Set("record", record)
        If op = "set" {
            Set fields = []
            If operation.%GetTypeOf("values") = "object" {
                Set iterator = operation.values.%GetIterator()
                While iterator.%GetNext(.field) {
                    Do fields.%Push(field)
                }
            }
            Do before.%Set("fields", fields)
        } ElseIf object = "PurchaseOrder" {
            Set sc = ..LinesOf(record, .lines)
            If $$$ISERR(sc) Quit label _ " cannot read the lines of the order first: " _ ..Reason(sc)
            Do before.%Set("lines", lines)
        }
    }
    Set sc = ##class(OcuDocket.Store.Journal).Record(run, place, op, object, uid, before)
    If $$$ISERR(sc) Quit label _ " cannot be journaled: " _ ..Reason(sc)
    Set sc = ..Call(op, path, uid, sent)
    If $$$ISERR(sc) Quit label _ " failed: " _ ..Reason(sc)
    If op '= "create" Quit ""
    Set sc = ..Read(path, uid, .served)
    If $$$ISERR(sc) Quit label _ " could not be read back (" _ ..Reason(sc) _ ")."
    Set dropped = ..Dropped(sent, served)
    If dropped '= "" Quit label _ " was created without " _ dropped _ "."
    Quit ""
}

/// The fields, joined by a comma and a space, that a create sent with a value (not null and not an empty string) and that the
/// served record lacks (absent, null or an empty string), or empty when none is lacking. The values themselves are not compared.
ClassMethod Dropped(sent As %DynamicObject, served As %DynamicObject) As %String [ Private ]
{
    Set dropped = ""
    If '$IsObject(sent) Quit dropped
    Set iterator = sent.%GetIterator()
    While iterator.%GetNext(.field, .value) {
        Set sentType = sent.%GetTypeOf(field)
        If (sentType = "null") || ((sentType = "string") && (value = "")) Continue
        Set servedType = served.%GetTypeOf(field)
        If (servedType = "unassigned") || (servedType = "null") || ((servedType = "string") && (served.%Get(field) = "")) {
            Set dropped = dropped _ $Select(dropped = "": "", 1: ", ") _ field
        }
    }
    Quit dropped
}

/// The records of the lines of the purchase order whose record the data API served, as the data API serves each line, in lines.
ClassMethod LinesOf(order As %DynamicObject, Output lines As %DynamicArray) As %Status [ Private ]
{
    Set lines = []
    Set sc = $$$OK
    If order.%GetTypeOf("lineItems") '= "array" Quit sc
    Set path = ##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrderLine")
    Set iterator = order.lineItems.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .item) {
        Set sc = ..Read(path, item.uid, .line)
        If $$$ISOK(sc) Do lines.%Push(line)
    }
    Quit sc
}

/// The values of the operation as they are sent: a copy, in which each value equal to the string @now is the instant at, and each
/// decimal string (Decimal) whose property the product's class of the object declares as a number is that number: a plan holds no
/// float (AD-15), and the data API refuses a decimal string for a number property. malformed holds, joined by a comma and a space,
/// the properties whose value (after @now is resolved) is a string that is not a decimal number although the product declares the
/// property as a number; it is empty when there is none. A string for any other property is sent as it is.
ClassMethod Resolved(operation As %DynamicObject, at As %String, Output malformed As %String) As %DynamicObject [ Private ]
{
    Set malformed = ""
    If operation.%GetTypeOf("values") '= "object" Quit ""
    Set values = {}.%FromJSON(operation.values.%ToJSON())
    Kill names, numbers
    Set iterator = values.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        If values.%GetTypeOf(name) '= "string" Continue
        If value = "@now" Set names($Increment(names)) = name, value = at
        If '..IsNumber(operation.object, name) Continue
        If $Match(value, ..#Decimal) {
            Set numbers($Increment(numbers)) = name
        } Else {
            Set malformed = malformed _ $Select(malformed = "": "", 1: ", ") _ name
        }
    }
    For index = 1:1:+$Get(names) {
        Do values.%Set(names(index), at)
    }
    For index = 1:1:+$Get(numbers) {
        Do values.%Set(numbers(index), +values.%Get(numbers(index)), "number")
    }
    Quit values
}

/// Whether the product's class of the object (SC.Data.<object>) declares the property as a number: a %Numeric, %Float, %Double,
/// %Integer, %Decimal or %BigInt. An object or a property that the product's classes do not hold (a custom object's attribute is a string
/// unless its data type says otherwise) is not a number here. The answer is kept for the process by object and property.
ClassMethod IsNumber(object As %String, property As %String) As %Boolean [ Private ]
{
    If $Data(^||OcuDocket.Executor.Number(object, property)) Quit ^||OcuDocket.Executor.Number(object, property)
    Set definition = ##class(%Dictionary.CompiledProperty).%OpenId("SC.Data." _ object _ "||" _ property)
    Set number = 0
    If $IsObject(definition) {
        Set type = $Piece(definition.Type, ".", *)
        Set number = ((type = "Numeric") || (type = "Float") || (type = "Double") || (type = "Integer") || (type = "Decimal") || (type = "BigInt"))
    }
    Set ^||OcuDocket.Executor.Number(object, property) = number
    Quit number
}

/// The one write call of a row, and of a put-back: op is set (a PATCH of the values), create (a POST of the values with the uid)
/// or delete. A subclass may override it to fail a call.
ClassMethod Call(op As %String, path As %String, uid As %String, values As %DynamicObject = "") As %Status [ Private ]
{
    If op = "set" Quit ##class(OcuDocket.Product.DataApi).Update(path, uid, values)
    If op = "delete" Quit ##class(OcuDocket.Product.DataApi).Delete(path, uid)
    If op '= "create" Quit $$$ERROR($$$GeneralError, "The op " _ op _ " is not one the executor makes.")
    Set record = $Select($IsObject(values): {}.%FromJSON(values.%ToJSON()), 1: {})
    Do record.%Set("uid", uid)
    Quit ##class(OcuDocket.Product.DataApi).Create(path, record, .reply)
}

/// Puts back the rows of the run below the place, in reverse order, from the journal. Every row is tried, also after one fails.
/// Returns 1 when every call was made without a failure; detail names the rows that were not put back. A journal that cannot be
/// read (an error status or an exception) returns 0 before any call.
ClassMethod PutBack(run As %Integer, below As %Integer, Output detail As %String) As %Boolean [ Private ]
{
    Set detail = "", ok = 1
    Try {
        Set sc = ##class(OcuDocket.Store.Journal).Rows(run, below, .rows)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    If $$$ISERR(sc) {
        Set detail = "The journal of the run cannot be read: " _ ..Reason(sc)
        Quit 0
    }
    Set iterator = rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set failure = ""
        Try {
            Set failure = ..PutBackRow(row)
        } Catch exception {
            Set failure = ..Label(row.place, row.operation, row.object, row.uid) _ " raised " _ exception.DisplayString()
        }
        If failure '= "" Set ok = 0, detail = detail _ $Select(detail = "": "", 1: " ") _ failure
    }
    Quit ok
}

/// Puts one journal row back. A deleted order's lines are created again after it, each tried also after one fails. Returns the
/// failure, or empty.
ClassMethod PutBackRow(row As %DynamicObject) As %String [ Private ]
{
    Set op = row.operation, object = row.object, uid = row.uid
    Set label = ..Label(row.place, op, object, uid)
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(object)
    If op = "create" {
        Set sc = ..Call("delete", path, uid)
    } ElseIf op = "set" {
        Set sc = ..Call("set", path, uid, ..OldValues(row.before.record, row.before.fields))
    } Else {
        Set sc = ..Call("create", path, uid, ..Recreated(row.before.record))
        If $$$ISOK(sc) && (row.before.%GetTypeOf("lines") = "array") {
            Set linePath = ##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrderLine")
            Set iterator = row.before.lines.%GetIterator(), missing = ""
            While iterator.%GetNext(.index, .line) {
                Set lineStatus = ..Call("create", linePath, line.uid, ..Recreated(line))
                If $$$ISERR(lineStatus) Set sc = lineStatus, missing = missing _ " " _ line.uid
            }
            If missing '= "" Set label = label _ " (its lines" _ missing _ " were not created again)"
        }
    }
    Quit $Select($$$ISOK(sc): "", 1: label _ " was not put back: " _ ..Reason(sc))
}

/// The values that put the fields of a set back: each field with the value the record had, or null when it had none.
ClassMethod OldValues(record As %DynamicObject, fields As %DynamicArray) As %DynamicObject [ Private ]
{
    Set values = {}
    Set iterator = fields.%GetIterator()
    While iterator.%GetNext(.index, .field) {
        If record.%GetTypeOf(field) = "unassigned" {
            Do values.%Set(field, "", "null")
        } Else {
            Do values.%Set(field, record.%Get(field), record.%GetTypeOf(field))
        }
    }
    Quit values
}

/// The record as a create sends it: a copy without the fields the data API fills and without nested records (an order's lines).
ClassMethod Recreated(record As %DynamicObject) As %DynamicObject [ Private ]
{
    Set copy = {}.%FromJSON(record.%ToJSON())
    Set iterator = copy.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        If ((","_..#ReadOnlyFields_",") [ (","_name_",")) || ($IsObject(value)) Set names($Increment(names)) = name
    }
    For index = 1:1:+$Get(names) {
        Do copy.%Remove(names(index))
    }
    Quit copy
}

}
