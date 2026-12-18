/// The change journal: the before-state of each row of a change plan that the executor (OcuDocket.Flow.Executor) is applying,
/// so that it can put the rows back when a later row fails. This class is the one writer of the table. A plan is never stored:
/// a row holds a place, an operation, the object and uid it changed and the product's record as it was. A run's rows are cleared
/// when the run ends, except when the executor could not put them back, which is the only case that keeps them.
Class OcuDocket.Store.Journal Extends %Persistent
{

/// The number of the run (Start) that the row belongs to.
Property RunNumber As %Integer;

/// The place of the row in the plan, counted from 1.
Property RowPlace As %Integer;

/// set, create or delete.
Property Operation As %String(MAXLEN = 16);

/// The name of the product object the row changed (for example PurchaseOrderLine).
Property ObjectName As %String(MAXLEN = 128);

/// The uid of the record the row changed.
Property Uid As %String(MAXLEN = 256);

/// The before-state as JSON: empty for a create; for a set {"record": the record as the data API served it, "fields": the names
/// of the fields the set sends}; for a delete {"record": the record, "lines": the records of an order's lines, when the object
/// is an order}.
Property BeforeState As %Stream.GlobalCharacter;

Index RunIndex On (RunNumber, RowPlace) [ Unique ];

/// Starts a run and returns its number.
ClassMethod Start() As %Integer
{
    Quit $Increment(^OcuDocket.Store.JournalRun)
}

/// Writes the row of the run at the place. before is the before-state (a %DynamicAbstractObject), or empty for a create. The
/// JSON is written straight into the stream, so no string length limits it.
ClassMethod Record(run As %Integer, place As %Integer, operation As %String, objectName As %String, uid As %String, before As %DynamicAbstractObject = "") As %Status
{
    Set row = ..%New()
    Set row.RunNumber = run, row.RowPlace = place, row.Operation = operation, row.ObjectName = objectName, row.Uid = uid
    If $IsObject(before) Do before.%ToJSON(row.BeforeState)
    Quit row.%Save()
}

/// The rows of the run whose place is below the given place, in reverse place order, in rows: an array of objects with place,
/// operation, object, uid and before (the parsed before-state, or empty when the row has none).
ClassMethod Rows(run As %Integer, below As %Integer, Output rows As %DynamicArray) As %Status
{
    Set rows = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.Journal WHERE RunNumber = ? AND RowPlace < ? ORDER BY RowPlace DESC", run, below)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The journal cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set ids($Increment(ids)) = result.%GetData(1)
    }
    For index = 1:1:+$Get(ids) {
        Set row = ..%OpenId(ids(index))
        If '$IsObject(row) Return $$$ERROR($$$GeneralError, "The journal row " _ ids(index) _ " cannot be opened")
        Set before = ""
        If row.BeforeState.Size > 0 {
            Do row.BeforeState.Rewind()
            Set before = {}.%FromJSON(row.BeforeState)
        }
        Do rows.%Push({"place": (row.RowPlace), "operation": (row.Operation), "object": (row.ObjectName), "uid": (row.Uid), "before": (before)})
    }
    Quit $$$OK
}

/// Deletes every row of the run.
ClassMethod Clear(run As %Integer) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.Journal WHERE RunNumber = ?", run)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The journal cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set ids($Increment(ids)) = result.%GetData(1)
    }
    Set sc = $$$OK
    For index = 1:1:+$Get(ids) {
        Set deleted = ..%DeleteId(ids(index))
        If $$$ISERR(deleted) Set sc = deleted
    }
    Quit sc
}

}
