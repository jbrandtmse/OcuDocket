/// Pins, on a stack (tier 2), that the executor puts back the rows it wrote when the product itself refuses a write partway, and
/// that the failure it reports names the row and carries no error number. The executor's own check passes the plan: it checks
/// types, the op, the object name, the uid length and the existence of the rows a uid or a reference names, never the length of a
/// value or a required field, so a well-formed value that the product's data API refuses fails only at the call (ExecutorTest makes
/// every other failure through the fault seam, which fails a call before it is sent).
///
/// The plan has three rows: a set of one existing purchase order, the create of a purchase order, and the create of a row whose
/// value the data API refuses. The value is the first of Candidate's numbers that a direct DataApi.Create refuses (the opening
/// probe, which also asserts that the refusal leaves no row): an OcuSetting whose settingValue is longer than its maxLength, a
/// purchase order line whose status is longer than its MAXLEN, and a purchase order line with no lineNumber, which is required.
/// ExecutorFixture applies the plan with no fault switch set. The test asserts that the apply answers an error, with the result
/// failed and a cause that starts "Row 3 (create " and holds no "ERROR #", that the fixture's calls are the three rows, then the
/// put-back of row 2, then of row 1, that every row reads as before (the set row in its canonical form, the creates absent), that
/// no journal row is left and that changes are not stopped. Every row the test writes has a uid that starts with zz-exref-, and the
/// teardown deletes them all and puts the set row back, read back. The class saves ^OcuDocket.State and merges it back after the
/// last test. STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes rows of the dataset and puts them back.
Class OcuDocket.Test.Flow.ExecutorProductRefusalTest Extends %UnitTest.TestCase
{

/// The start of every uid the test makes.
Parameter Prefix = "zz-exref-";

/// The instant a value @now becomes.
Parameter At = "2026-12-11T10:20:30Z";

/// The number of candidates for the refused value.
Parameter Candidates = 3;

/// The most characters the product's own classes allow in the text a candidate overfills, and one more.
Parameter SettingLength = 513;

Parameter StatusLength = 129;

Method OnBeforeAllTests() As %Status
{
    Kill ^||ExecutorRefusalState
    Merge ^||ExecutorRefusalState = ^OcuDocket.State
    Set ^||ExecutorRefusalStateTaken = 1
    Do ..Clean()
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ..Clean()
    Kill ^OcuDocket.Test("executor")
    If $Get(^||ExecutorRefusalStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||ExecutorRefusalState
    }
    Kill ^||ExecutorRefusalState, ^||ExecutorRefusalStateTaken
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test("executor")
    Kill ^OcuDocket.State("changesStopped")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test("executor")
    Kill ^OcuDocket.State("changesStopped")
    Quit ..Clean()
}

/// Deletes every zz-exref- row of the three objects (lines first, an order takes its lines with it) and every journal run that
/// names one, then puts the set row back from the values noted for it (MoveSuppliersPlanTest.Revert), and reads all of it back.
/// The status is an error when a zz-exref- row or journal row is still there or a noted row was not put back.
ClassMethod Clean() As %Status
{
    For object = "PurchaseOrderLine", "PurchaseOrder", "OcuSetting" {
        Kill ids
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data." _ object _ " WHERE uid %STARTSWITH ?", ..#Prefix)
        While result.%Next() {
            Set ids($Increment(ids)) = result.%GetData(1)
        }
        For index = 1:1:+$Get(ids) {
            Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(object), ids(index))
        }
    }
    Kill runs
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT DISTINCT RunNumber FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH ?", ..#Prefix)
    While result.%Next() {
        Set runs($Increment(runs)) = result.%GetData(1)
    }
    For index = 1:1:+$Get(runs) {
        Do ##class(OcuDocket.Store.Journal).Clear(runs(index))
    }
    Do ##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).Revert()
    Set left = 0
    For object = "PurchaseOrderLine", "PurchaseOrder", "OcuSetting" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data." _ object _ " WHERE uid %STARTSWITH ?", ..#Prefix)
        If result.%Next() Set left = left + result.%GetData(1)
    }
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH ?", ..#Prefix)
    If result.%Next() Set left = left + result.%GetData(1)
    Set noted = ##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).Noted()
    If left || noted Quit $$$ERROR($$$GeneralError, "After the clean-up " _ left _ " row(s) of the test are still there and " _ noted _ " noted row(s) were not put back.")
    Quit $$$OK
}

/// The number of journal rows of the whole journal.
ClassMethod JournalRows() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Journal")
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The number of journal rows that name the uid.
ClassMethod JournalRowsOf(uid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Journal WHERE Uid = ?", uid)
    Do result.%Next()
    Quit result.%GetData(1)
}

/// A text of the number of characters.
ClassMethod Long(length As %Integer) As %String
{
    Quit $Translate($Justify("", length), " ", "v")
}

/// Candidate number, for a plan whose row 2 creates the order: the object and the uid of the row that the data API may refuse, and
/// the values that make it well-formed to the executor's check. Number 1 is an OcuSetting whose value is longer than its
/// maxLength, number 2 a purchase order line whose status is longer than its MAXLEN, and number 3 a purchase order line with no
/// lineNumber.
ClassMethod Candidate(number As %Integer, order As %String, product As %String, Output object As %String, Output uid As %String, Output values As %DynamicObject)
{
    If number = 1 {
        Set object = "OcuSetting", uid = ..#Prefix _ "s3"
        Set values = {"settingValue": (..Long(..#SettingLength))}
    } Else {
        Set object = "PurchaseOrderLine", uid = ..#Prefix _ "l3"
        Set values = {"purchaseOrderId": (order), "productId": (product), "status": "open"}
        If number = 2 {
            Do values.%Set("lineNumber", "1")
            Do values.%Set("status", ..Long(..#StatusLength))
        }
    }
}

/// Whether a direct create of the candidate is refused with no row left. The order that the candidate names is made first and
/// deleted after, through the data API. The number of the candidate, its answer and the row's canon are noted in found.
Method Refuses(number As %Integer, order As %String, supplier As %String, product As %String, Output found As %String) As %Boolean
{
    Do ..Candidate(number, order, product, .object, .uid, .values)
    Set api = "OcuDocket.Product.DataApi"
    Do $ClassMethod(api, "Create", $ClassMethod(api, "PathOf", "PurchaseOrder"), {"uid": (order), "supplierId": (supplier), "orderStatus": "open"}, .made)
    Set record = {"uid": (uid)}
    Set iterator = values.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        Do record.%Set(name, value)
    }
    Set sc = $ClassMethod(api, "Create", $ClassMethod(api, "PathOf", object), record, .reply)
    Set canon = ##class(OcuDocket.Test.Flow.ExecutorTest).Canon(object, uid)
    Do $ClassMethod(api, "Delete", $ClassMethod(api, "PathOf", object), uid)
    Do $ClassMethod(api, "Delete", $ClassMethod(api, "PathOf", "PurchaseOrder"), order)
    Set found = "candidate " _ number _ " (" _ object _ " " _ uid _ "): the data API answers " _ $Select($$$ISOK(sc): "OK", 1: "an error") _ " and the row reads " _ $Select(canon = "absent": "absent", 1: "present")
    Quit $$$ISERR(sc) && (canon = "absent")
}

Method TestAValueTheProductRefusesPartwayPutsBackTheRowsBeforeItAndTheFailureNamesTheRow()
{
    Set p = ..#Prefix
    Set orderUid = p _ "o2"
    Set set = ##class(OcuDocket.Test.Flow.ExecutorTest).First("PurchaseOrder")
    Set supplier = ##class(OcuDocket.Test.Flow.ExecutorTest).First("Supplier")
    Set product = ##class(OcuDocket.Test.Flow.ExecutorTest).First("Product")
    If '$$$AssertTrue((set '= "") && (supplier '= "") && (product '= ""), "the dataset holds an order, a supplier and a part") Quit
    Do $$$AssertEquals(..JournalRowsOf(set) _ "|" _ ##class(OcuDocket.Test.Flow.ExecutorTest).Canon("PurchaseOrder", orderUid), "0|absent", "the test starts with no journal row of the set row and no row of its own")
    Set before = ..JournalRows()
    Set refused = 0, answers = ""
    For number = 1:1:..#Candidates {
        If ..Refuses(number, orderUid, supplier, product, .found) {
            Set refused = number
            Do $$$LogMessage("the product refused " _ found)
            Quit
        }
        Set answers = answers _ $Select(answers = "": "", 1: "; ") _ found
    }
    If '$$$AssertTrue(refused > 0, "the opening probe sees the product refuse a well-formed value: " _ answers) Quit
    Do ..Candidate(refused, orderUid, product, .object, .uid, .values)
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ExecutorTest).Canon("PurchaseOrder", orderUid), "absent", "the probes' order is gone, so row 2 creates it")
    Set plan = {"operations": []}
    Do plan.operations.%Push({"op": "set", "object": "PurchaseOrder", "uid": (set), "values": {"orderStatus": (p _ "changed")}})
    Do plan.operations.%Push({"op": "create", "object": "PurchaseOrder", "uid": (orderUid), "values": {"supplierId": (supplier), "orderStatus": "open"}})
    Do plan.operations.%Push({"op": "create", "object": (object), "uid": (uid), "values": (values)})
    Do ##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).Remember(plan)
    Set canon = ##class(OcuDocket.Test.Flow.ExecutorTest).Canon("PurchaseOrder", set)
    Do $$$AssertNotEquals(canon, "absent", "the set row reads")
    Kill ^OcuDocket.Test("executor")
    Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(plan, ..#At, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the apply answers an error")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Set head = "Row 3 (create "
    Do $$$AssertEquals($Extract(cause, 1, $Length(head)), head, "the cause names row 3 and its op: " _ cause)
    Do $$$AssertTrue(cause '[ "ERROR #", "the cause carries no error number: " _ cause)
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ExecutorTest).Calls(), "set " _ set _ ",create " _ orderUid _ ",create " _ uid _ ",delete " _ orderUid _ ",set " _ set, "the calls are rows 1, 2 and 3, then the put-back of row 2 and of row 1")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ExecutorTest).Canon("PurchaseOrder", set), canon, "the set row reads as it did before, in its canonical form")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ExecutorTest).Canon("PurchaseOrder", orderUid), "absent", "the created order is absent")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ExecutorTest).Canon(object, uid), "absent", "the row the product refused is absent")
    Do $$$AssertEquals(..JournalRows() _ "|" _ ..JournalRowsOf(set), before _ "|0", "no journal row is left")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are not stopped")
}

}
