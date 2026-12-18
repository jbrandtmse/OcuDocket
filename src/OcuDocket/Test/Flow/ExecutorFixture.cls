/// A test helper, not a test: the executor with a fault seam. Call counts every write call from 1, across the apply and the
/// put-back, writes each call's op and uid to ^OcuDocket.Test("executor","calls", number) as a $ListBuild, and fails the call
/// whose number is a subscript of ^OcuDocket.Test("executor","fail") without sending it, and throws an exception (rather than
/// returning a status) at the call whose number is a subscript of ^OcuDocket.Test("executor","throw"), also without sending it.
/// At a call whose number is a subscript of ^OcuDocket.Test("executor","garble") it first overwrites the before-state of the
/// first row of the latest journal run with text that is not JSON, so that a put-back cannot read the journal. At a call whose
/// number is a subscript of ^OcuDocket.Test("executor","commit") it sends the call to the product and then answers an error, as a
/// product does that commits a change and answers with a failure. While ^OcuDocket.Test("executor","rereadFail") is set, the
/// executor's re-read of row k (Reread) fails. While ^OcuDocket.Test("executor","countReads") is set, every read of a product
/// record (Read) is written to ^OcuDocket.Test("executor","reads", number) as a $ListBuild of the path and the uid; the read itself
/// is the executor's own. While ^OcuDocket.Test("executor","drop", uid) holds a field name, a read of that uid serves the record
/// without that field, as a data API does that drops a field it does not know, or with that field null or an empty string while
/// ^OcuDocket.Test("executor","dropAs") is "null" or "empty". While ^OcuDocket.Test("executor","readFail", uid) is
/// set to 0, the first read of that uid after a create of it succeeded fails and the node is killed, as a data API does that
/// cannot serve a row it has just created. While ^OcuDocket.Test("executor","recordSent") is set, every write call writes the values
/// it is given (as the executor resolved them) to ^OcuDocket.Test("executor","sent", number) as JSON text, so a test can read the
/// type each value was sent as. Every other call goes to the executor's own Call. The tests that use it kill the nodes.
Class OcuDocket.Test.Flow.ExecutorFixture Extends OcuDocket.Flow.Executor
{

ClassMethod Call(op As %String, path As %String, uid As %String, values As %DynamicObject = "") As %Status [ Private ]
{
    Set number = $Increment(^OcuDocket.Test("executor", "calls"))
    Set ^OcuDocket.Test("executor", "calls", number) = $ListBuild(op, uid)
    If $Data(^OcuDocket.Test("executor", "recordSent")) Set ^OcuDocket.Test("executor", "sent", number) = $Select($IsObject(values): values.%ToJSON(), 1: "")
    If $Data(^OcuDocket.Test("executor", "garble", number)) Do ..Garble()
    If $Data(^OcuDocket.Test("executor", "throw", number)) Throw ##class(%Exception.General).%New("FixtureThrow", 5001, , "The call " _ number _ " is made to throw.")
    If $Data(^OcuDocket.Test("executor", "fail", number)) Quit $$$ERROR($$$GeneralError, "The call " _ number _ " is made to fail.")
    If $Data(^OcuDocket.Test("executor", "commit", number)) {
        Set sent = ##super(op, path, uid, values)
        If $$$ISERR(sent) Quit sent
        Quit $$$ERROR($$$GeneralError, "The call " _ number _ " is made to fail after it was sent.")
    }
    Set sc = ##super(op, path, uid, values)
    If $$$ISOK(sc) && (op = "create") && $Data(^OcuDocket.Test("executor", "readFail", uid)) Set ^OcuDocket.Test("executor", "readFail", uid) = 1
    Quit sc
}

/// The executor's re-read of row k, which fails while the switch rereadFail is set.
ClassMethod Reread(path As %String, uid As %String, Output record As %DynamicObject) As %Status [ Private ]
{
    If $Data(^OcuDocket.Test("executor", "rereadFail")) Quit $$$ERROR($$$GeneralError, "The re-read of " _ uid _ " is made to fail.")
    Quit ##super(path, uid, .record)
}

/// The executor's read of a product record, which is written down while the switch countReads is set, which fails once for a uid
/// that the switch readFail names after its create, and which drops the field that the switch drop names for the uid (serves it
/// null or empty when the switch dropAs says so).
ClassMethod Read(path As %String, uid As %String, Output record As %DynamicObject) As %Status [ Private ]
{
    If $Data(^OcuDocket.Test("executor", "countReads")) {
        Set number = $Increment(^OcuDocket.Test("executor", "reads"))
        Set ^OcuDocket.Test("executor", "reads", number) = $ListBuild(path, uid)
    }
    If $Get(^OcuDocket.Test("executor", "readFail", uid)) {
        Kill ^OcuDocket.Test("executor", "readFail", uid)
        Quit $$$ERROR($$$GeneralError, "The read of " _ uid _ " is made to fail.")
    }
    Set sc = ##super(path, uid, .record)
    If $$$ISOK(sc) && $Data(^OcuDocket.Test("executor", "drop", uid)) {
        Set field = ^OcuDocket.Test("executor", "drop", uid), as = $Get(^OcuDocket.Test("executor", "dropAs"))
        If as = "null" {
            Do record.%Set(field, "", "null")
        } ElseIf as = "empty" {
            Do record.%Set(field, "")
        } Else {
            Do record.%Remove(field)
        }
    }
    Quit sc
}

/// Overwrites the before-state of the first row of the latest journal run with text that is not JSON.
ClassMethod Garble() [ Private ]
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 %ID FROM OcuDocket_Store.Journal WHERE RowPlace = 1 ORDER BY RunNumber DESC")
    If 'result.%Next() Quit
    Set row = ##class(OcuDocket.Store.Journal).%OpenId(result.%GetData(1))
    Do row.BeforeState.Clear()
    Do row.BeforeState.Write("{not json")
    Do row.%Save()
}

}
