/// Pins OcuDocket.Flow.Executor on a stack (tier 2): the product's data API and the dataset are needed. The tests make their own
/// zz-exec- rows (two orders with lines and two lots, on the dataset's first supplier, product and location) and delete every
/// zz-exec- row and journal row they leave. A test that stops changes saves ^OcuDocket.State first and merges it back after the
/// last test. The fault seam is OcuDocket.Test.Flow.ExecutorFixture, which counts the write calls, fails the ones listed in
/// ^OcuDocket.Test("executor","fail"), throws at the ones listed in ^OcuDocket.Test("executor","throw"), garbles the journal at
/// the ones listed in ^OcuDocket.Test("executor","garble"), sends and then fails the ones listed in
/// ^OcuDocket.Test("executor","commit"), fails the re-read of row k while ^OcuDocket.Test("executor","rereadFail") is set and
/// writes down every read of a product record while ^OcuDocket.Test("executor","countReads") is set, and serves a record without
/// the field that ^OcuDocket.Test("executor","drop", uid) names (or with it null or empty, by ^OcuDocket.Test("executor","dropAs")),
/// and fails the first read of a created uid that
/// ^OcuDocket.Test("executor","readFail", uid) names, and writes down the values of every write call as sent while
/// ^OcuDocket.Test("executor","recordSent") is set.
Class OcuDocket.Test.Flow.ExecutorTest Extends %UnitTest.TestCase
{

/// The start of every uid the tests make.
Parameter Prefix = "zz-exec-";

/// The instant a value @now becomes.
Parameter At = "2026-12-11T10:20:30Z";

/// The seconds the applied run of 172 rows may take: FR-10's 10 s for an Approve, less about 5 s for the product's
/// completeissueworkflow, leaves 5 s for the 344 calls of the applied run (172 checks read and 172 writes). The failed run is held
/// to this budget per call (Test172SetsAreAppliedAndPutBackEachWithinTheBudget). The reading is a true time with fractions
/// (Press.Since of a Clock.Ticks reading).
Parameter Seconds = 5;

Property Supplier As %String;

Property Product As %String;

Property Location As %String;

Method OnBeforeAllTests() As %Status
{
    Kill ^||ExecutorStateSaved
    Merge ^||ExecutorStateSaved = ^OcuDocket.State
    Set ..Supplier = ..First("Supplier"), ..Product = ..First("Product"), ..Location = ..First("Location")
    If (..Supplier = "") || (..Product = "") || (..Location = "") Quit $$$ERROR($$$GeneralError, "The dataset holds no supplier, product or location.")
    Do ..Clean()
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ..Clean()
    Kill ^OcuDocket.Test("executor")
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||ExecutorStateSaved
    Kill ^||ExecutorStateSaved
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
    Do ..Clean()
    Quit $$$OK
}

/// The uid of the first row of the object's table.
ClassMethod First(object As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data." _ object _ " ORDER BY uid")
    Quit $Select(result.%Next(): result.%GetData(1), 1: "")
}

/// Deletes every zz-exec- row of the three objects (lines first, an order takes its lines with it) and every journal row of them.
ClassMethod Clean()
{
    For object = "PurchaseOrderLine", "PurchaseOrder", "ProductInventory" {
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
}

/// The number of journal rows that name a zz-exec- uid.
ClassMethod JournalRows() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH ?", ..#Prefix)
    Do result.%Next()
    Quit result.%GetData(1)
}

/// Makes the record of the object.
Method Make(object As %String, record As %DynamicObject)
{
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf(object), record, .reply), "the test row " _ record.uid _ " is made")
}

/// The base rows: orders o1 (lines l1 and l3) and o2 (line l2), and the lots lot1 and lot2.
Method Build()
{
    Do ..Clean()
    Set p = ..#Prefix
    Do ..Make("PurchaseOrder", {"uid": (p _ "o1"), "supplierId": (..Supplier), "orderStatus": "open", "orderValue": 100})
    Do ..Make("PurchaseOrder", {"uid": (p _ "o2"), "supplierId": (..Supplier), "orderStatus": "open", "orderValue": 50})
    Do ..Make("PurchaseOrderLine", {"uid": (p _ "l1"), "purchaseOrderId": (p _ "o1"), "productId": (..Product), "lineNumber": "1", "status": "open", "quantity": 5, "value": 40, "requestedShipDate": "2026-12-11T00:00:00Z"})
    Do ..Make("PurchaseOrderLine", {"uid": (p _ "l3"), "purchaseOrderId": (p _ "o1"), "productId": (..Product), "lineNumber": "2", "status": "open", "quantity": 1, "value": 60})
    Do ..Make("PurchaseOrderLine", {"uid": (p _ "l2"), "purchaseOrderId": (p _ "o2"), "productId": (..Product), "lineNumber": "1", "status": "open", "quantity": 2, "value": 50})
    Do ..Make("ProductInventory", {"uid": (p _ "lot1"), "siteLocationId": (..Location), "productId": (..Product), "quantity": 3, "lotNumber": "A"})
    Do ..Make("ProductInventory", {"uid": (p _ "lot2"), "siteLocationId": (..Location), "productId": (..Product), "quantity": 4, "lotNumber": "B"})
}

/// The record of the object as text, whose keys are in order and hold their type and value, without the two times and without an
/// order's nested lines; absent when there is no such row.
ClassMethod Canon(object As %String, uid As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf(object), uid, .record)
    If $$$ISERR(sc) Quit "absent"
    Kill keys
    Set iterator = record.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        If (name = "recordCreatedTime") || (name = "lastUpdatedTime") || (name = "lineItems") Continue
        Set keys(name) = record.%GetTypeOf(name) _ ":" _ value
    }
    Set text = "", name = ""
    For {
        Set name = $Order(keys(name))
        If name = "" Quit
        Set text = text _ name _ "=" _ keys(name) _ ";"
    }
    Quit text
}

/// Every row the plans of the tests may touch, read through the data API.
ClassMethod Snapshot() As %String
{
    Set p = ..#Prefix, text = ""
    For pair = $ListBuild("PurchaseOrder", "o1"), $ListBuild("PurchaseOrder", "o2"), $ListBuild("PurchaseOrder", "onew"), $ListBuild("PurchaseOrderLine", "l1"), $ListBuild("PurchaseOrderLine", "l2"), $ListBuild("PurchaseOrderLine", "l3"), $ListBuild("PurchaseOrderLine", "lnew"), $ListBuild("ProductInventory", "lot1"), $ListBuild("ProductInventory", "lot2"), $ListBuild("ProductInventory", "lotnew") {
        Set text = text _ $List(pair, 1) _ " " _ $List(pair, 2) _ ": " _ ..Canon($List(pair, 1), p _ $List(pair, 2)) _ $Char(10)
    }
    Quit text
}

/// Applies the plan through the class, with the instant of the tests.
Method Apply(class As %String, plan As %DynamicObject, Output result As %String, Output cause As %String) As %Status
{
    Quit $ClassMethod(class, "Apply", plan, ..#At, .result, .cause)
}

/// The write calls the fixture recorded, as "op uid" joined by commas.
ClassMethod Calls() As %String
{
    Set text = "", number = 0
    For {
        Set number = $Order(^OcuDocket.Test("executor", "calls", number))
        If number = "" Quit
        Set text = text _ $Select(text = "": "", 1: ",") _ $List(^OcuDocket.Test("executor", "calls", number), 1) _ " " _ $List(^OcuDocket.Test("executor", "calls", number), 2)
    }
    Quit text
}

/// The plan of ten rows: a set, a create and a delete on each of the three objects, then a second set of a line so that a failure
/// of row 10 puts the deleted lot of row 9 back. Row 5 deletes an order that holds a line, row 3 sets one field to a new value,
/// one that had a value to none and one that had none to a value, and row 4 names the order that row 2 creates.
Method TenPlan() As %DynamicObject
{
    Set p = ..#Prefix
    Set ops = []
    Do ops.%Push({"op": "set", "object": "PurchaseOrder", "uid": (p _ "o1"), "values": {"orderStatus": "changed"}})
    Do ops.%Push({"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open"}})
    Do ops.%Push({"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "cancelled", "requestedShipDate": null, "type": "x"}})
    Do ops.%Push({"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "1", "status": "open"}})
    Do ops.%Push({"op": "delete", "object": "PurchaseOrder", "uid": (p _ "o2")})
    Do ops.%Push({"op": "delete", "object": "PurchaseOrderLine", "uid": (p _ "l3")})
    Do ops.%Push({"op": "set", "object": "ProductInventory", "uid": (p _ "lot1"), "values": {"quantity": 9, "lotNumber": null}})
    Do ops.%Push({"op": "create", "object": "ProductInventory", "uid": (p _ "lotnew"), "values": {"siteLocationId": (..Location), "productId": (..Product), "quantity": 1}})
    Do ops.%Push({"op": "delete", "object": "ProductInventory", "uid": (p _ "lot2")})
    Do ops.%Push({"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"quantity": 6}})
    Quit {"operations": (ops)}
}

/// The calls the ten rows make when row failAt fails: the calls of rows 1 to failAt in order, then the calls that put rows
/// failAt-1 to 1 back, in reverse order. A deleted order is created again, and then its line. With andK 1 the product committed
/// the call of row failAt before it answered the error, so the put-back starts with row failAt itself.
ClassMethod TenCalls(failAt As %Integer, andK As %Boolean = 0) As %String
{
    Set p = ..#Prefix
    Set forward(1) = "set " _ p _ "o1", forward(2) = "create " _ p _ "onew", forward(3) = "set " _ p _ "l1"
    Set forward(4) = "create " _ p _ "lnew", forward(5) = "delete " _ p _ "o2", forward(6) = "delete " _ p _ "l3"
    Set forward(7) = "set " _ p _ "lot1", forward(8) = "create " _ p _ "lotnew", forward(9) = "delete " _ p _ "lot2"
    Set forward(10) = "set " _ p _ "l1"
    Set back(1) = "set " _ p _ "o1", back(2) = "delete " _ p _ "onew", back(3) = "set " _ p _ "l1"
    Set back(4) = "delete " _ p _ "lnew", back(5) = "create " _ p _ "o2,create " _ p _ "l2", back(6) = "create " _ p _ "l3"
    Set back(7) = "set " _ p _ "lot1", back(8) = "delete " _ p _ "lotnew", back(9) = "create " _ p _ "lot2", back(10) = "set " _ p _ "l1"
    Set text = ""
    For row = 1:1:failAt {
        Set text = text _ $Select(text = "": "", 1: ",") _ forward(row)
    }
    For row = failAt - $Select(andK: 0, 1: 1):-1:1 {
        Set text = text _ "," _ back(row)
    }
    Quit text
}

/// A plan of one create of the object with the values, whose uid is the prefix and name.
Method OneCreate(object As %String, name As %String, values As %DynamicObject) As %DynamicObject
{
    Quit {"operations": [{"op": "create", "object": (object), "uid": (..#Prefix _ name), "values": (values)}]}
}

Method TestAPlanIsAppliedRowByRowAndNowBecomesTheInstant()
{
    Do ..Build()
    Set p = ..#Prefix
    Set ops = []
    Do ops.%Push({"op": "set", "object": "PurchaseOrder", "uid": (p _ "o1"), "values": {"orderStatus": "approved", "changeOrderDate": "@now"}})
    Do ops.%Push({"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "hl"), "values": {"purchaseOrderId": (p _ "o1"), "productId": (..Product), "lineNumber": "9", "status": "open", "quantity": 2, "value": 10, "requestedShipDate": "@now"}})
    Do ops.%Push({"op": "delete", "object": "PurchaseOrderLine", "uid": (p _ "l3")})
    Do ops.%Push({"op": "set", "object": "ProductInventory", "uid": (p _ "lot1"), "values": {"quantity": 7, "storageDate": "@now"}})
    Do ops.%Push({"op": "create", "object": "ProductInventory", "uid": (p _ "hlot"), "values": {"siteLocationId": (..Location), "productId": (..Product), "quantity": 8}})
    Do ops.%Push({"op": "delete", "object": "ProductInventory", "uid": (p _ "lot2")})
    Do ops.%Push({"op": "delete", "object": "PurchaseOrder", "uid": (p _ "o2")})
    Set sc = ..Apply("OcuDocket.Flow.Executor", {"operations": (ops)}, .result, .cause)
    Do $$$AssertStatusOK(sc, "the plan is applied")
    Do $$$AssertEquals(result, "done", "the result is done")
    Do $$$AssertEquals(cause, "", "with no cause")
    Do ##class(OcuDocket.Product.DataApi).Get("purchaseorders", p _ "o1", .order)
    Do $$$AssertEquals(order.orderStatus, "approved", "the order's status is as planned")
    Do $$$AssertEquals(order.changeOrderDate, ..#At, "@now reads back as the instant given")
    Do $$$AssertEquals(order.orderValue, 100, "the order's value is as it was, although a line was deleted")
    Do ##class(OcuDocket.Product.DataApi).Get("purchaseorderlines", p _ "hl", .line)
    Do $$$AssertEquals(line.requestedShipDate, ..#At, "@now of a create reads back as the instant")
    Do $$$AssertEquals(line.value, 10, "a number is sent as a number")
    Do $$$AssertEquals(..Canon("PurchaseOrderLine", p _ "l3"), "absent", "the deleted line is gone")
    Do ##class(OcuDocket.Product.DataApi).Get("productinventories", p _ "lot1", .lot)
    Do $$$AssertEquals(lot.quantity, 7, "the lot's quantity is as planned")
    Do $$$AssertEquals(lot.storageDate, ..#At, "@now of a set on a lot reads back as the instant")
    Do $$$AssertNotEquals(..Canon("ProductInventory", p _ "hlot"), "absent", "the created lot is there")
    Do $$$AssertEquals(..Canon("ProductInventory", p _ "lot2"), "absent", "the deleted lot is gone")
    Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "o2"), "absent", "the deleted order is gone")
    Do $$$AssertEquals(..Canon("PurchaseOrderLine", p _ "l2"), "absent", "and so is its line")
    Do $$$AssertEquals(..JournalRows(), 0, "the run's journal rows are gone")
}

Method TestAReferenceThatNamesNoRowIsRefusedBeforeAnyCall()
{
    Do ..Build()
    Set p = ..#Prefix
    Set before = ..Snapshot()
    For case = 1:1:3 {
        If case = 1 Set plan = ..OneCreate("PurchaseOrder", "bad", {"supplierId": "zz-exec-no-supplier"}), field = "supplierId"
        If case = 2 Set plan = ..OneCreate("PurchaseOrderLine", "bad", {"purchaseOrderId": (p _ "o1"), "productId": "zz-exec-no-product", "lineNumber": "1"}), field = "productId"
        If case = 3 Set plan = ..OneCreate("PurchaseOrderLine", "bad", {"purchaseOrderId": "zz-exec-no-order", "productId": (..Product), "lineNumber": "1"}), field = "purchaseOrderId"
        Kill ^OcuDocket.Test("executor")
        Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
        Do $$$AssertStatusNotOK(sc, field _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", field _ ": the result is failed")
        Do $$$AssertEquals(..Calls(), "", field _ ": no call is made")
        Do $$$AssertTrue(cause [ "Row 1", field _ ": the cause names the place")
        Do $$$AssertTrue(cause [ field, field _ ": the cause names the field")
        Do $$$AssertTrue(cause [ (p _ "bad"), field _ ": the cause names the uid")
        Do $$$AssertEquals(..Snapshot(), before, field _ ": every row reads back unchanged")
    }
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier)}}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "1"}}]}
    Do $$$AssertStatusOK(..Apply("OcuDocket.Flow.Executor", plan, .result, .cause), "a reference to a create earlier in the plan is no refusal")
    Do $$$AssertEquals(result, "done", "and the plan is applied")
}

Method TestARowThatIsMissingOrExistsAlreadyIsRefusedBeforeAnyCall()
{
    Do ..Build()
    Set p = ..#Prefix
    Set before = ..Snapshot()
    For case = 1:1:5 {
        If case = 1 Set plan = {"operations": [{"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "none"), "values": {"status": "x"}}]}, uid = p _ "none", place = "Row 2"
        If case = 2 Set plan = {"operations": [{"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}, {"op": "delete", "object": "ProductInventory", "uid": (p _ "none")}]}, uid = p _ "none", place = "Row 2"
        If case = 3 Set plan = {"operations": [{"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}, {"op": "create", "object": "PurchaseOrder", "uid": (p _ "o1"), "values": {"supplierId": (..Supplier)}}]}, uid = p _ "o1", place = "Row 2"
        If case = 4 Set plan = {"operations": [{"op": "delete", "object": "PurchaseOrder", "uid": (p _ "o1")}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}]}, uid = p _ "l1", place = "Row 2"
        If case = 5 Set plan = {"operations": [{"op": "delete", "object": "PurchaseOrder", "uid": (p _ "o2")}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "o2"), "productId": (..Product), "lineNumber": "9"}}]}, uid = p _ "o2", place = "Row 2"
        Kill ^OcuDocket.Test("executor")
        Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
        Do $$$AssertStatusNotOK(sc, "case " _ case _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", "case " _ case _ ": the result is failed")
        Do $$$AssertEquals(..Calls(), "", "case " _ case _ ": no call is made")
        Do $$$AssertTrue((cause [ place) && (cause [ uid), "case " _ case _ ": the cause names the place and the uid")
        Do $$$AssertEquals(..Snapshot(), before, "case " _ case _ ": every row reads back unchanged")
    }
}

/// A plan that is not a list of well formed rows is refused before any call: no list of operations, a row that is no operation,
/// an unknown op, an object name that is no name, and an empty uid.
Method TestAMalformedPlanIsRefusedBeforeAnyCall()
{
    Do ..Build()
    Set p = ..#Prefix
    Set before = ..Snapshot()
    For case = 1:1:5 {
        If case = 1 Set plan = {"rows": []}, text = "no list of operations"
        If case = 2 Set plan = {"operations": [{"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}, "x"]}, text = "Row 2 is not an operation"
        If case = 3 Set plan = {"operations": [{"op": "update", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}]}, text = "the op is not set, create or delete"
        If case = 4 Set plan = {"operations": [{"op": "set", "object": "Purchase/Order", "uid": (p _ "o1"), "values": {"status": "x"}}]}, text = "the object name is not a name"
        If case = 5 Set plan = {"operations": [{"op": "set", "object": "PurchaseOrderLine", "uid": "", "values": {"status": "x"}}]}, text = "the uid is empty"
        Kill ^OcuDocket.Test("executor")
        Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
        Do $$$AssertStatusNotOK(sc, "case " _ case _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", "case " _ case _ ": the result is failed")
        Do $$$AssertEquals(..Calls(), "", "case " _ case _ ": no call is made")
        Do $$$AssertTrue(cause [ text, "case " _ case _ ": the cause says " _ text _ " (" _ cause _ ")")
        Do $$$AssertNotTrue(cause [ "ERROR #", "case " _ case _ ": the cause holds no translated error prefix")
        Do $$$AssertEquals(..Snapshot(), before, "case " _ case _ ": every row reads back unchanged")
    }
}

Method TestWhenTheCallOfRowKFailsTheRowsBeforeItArePutBackInReverseOrder()
{
    Set rows = 10
    For failAt = 1:1:rows {
        Do ..Build()
        Set before = ..Snapshot()
        Kill ^OcuDocket.Test("executor")
        Set ^OcuDocket.Test("executor", "fail", failAt) = 1
        Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..TenPlan(), .result, .cause)
        Do $$$AssertStatusNotOK(sc, "row " _ failAt _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", "row " _ failAt _ ": the result is failed")
        Do $$$AssertEquals(..Calls(), ..TenCalls(failAt), "row " _ failAt _ ": the calls are the rows, then the put-back in reverse order")
        Do $$$AssertTrue(cause [ ("Row " _ failAt), "row " _ failAt _ ": the cause names the place")
        Do $$$AssertNotTrue(cause [ "ERROR #", "row " _ failAt _ ": the cause holds no translated error prefix (" _ cause _ ")")
        If ..Snapshot() '= before {
            Do $$$AssertFailure("row " _ failAt _ ": a row reads back changed")
            Do $$$LogMessage("before: " _ before _ " after: " _ ..Snapshot())
        } Else {
            Do $$$AssertSuccess("row " _ failAt _ ": every row reads back as it was")
        }
        Do $$$AssertEquals(..JournalRows(), 0, "row " _ failAt _ ": the journal rows are cleared")
        Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "row " _ failAt _ ": changes are not stopped")
    }
}

/// DW-441: the product commits the call of row k and answers an error. The executor reads row k again, finds it changed, and puts
/// rows k to 1 back; the fail switch (the call was not sent) is the test above.
Method TestACallTheProductCommittedBeforeItAnsweredAnErrorIsPutBackWithTheRowsBeforeIt()
{
    Set rows = 10
    For failAt = 1:1:rows {
        Do ..Build()
        Set before = ..Snapshot()
        Kill ^OcuDocket.Test("executor")
        Set ^OcuDocket.Test("executor", "commit", failAt) = 1
        Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..TenPlan(), .result, .cause)
        Do $$$AssertStatusNotOK(sc, "row " _ failAt _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", "row " _ failAt _ ": the result is failed")
        Do $$$AssertEquals(..Calls(), ..TenCalls(failAt, 1), "row " _ failAt _ ": the calls are the rows, the put-back of row k, then rows k-1 to 1 in reverse order")
        Do $$$AssertTrue(cause [ ("Row " _ failAt), "row " _ failAt _ ": the cause names the place")
        If ..Snapshot() '= before {
            Do $$$AssertFailure("row " _ failAt _ ": a row reads back changed")
            Do $$$LogMessage("before: " _ before _ " after: " _ ..Snapshot())
        } Else {
            Do $$$AssertSuccess("row " _ failAt _ ": every row reads back as it was")
        }
        Do $$$AssertEquals(..JournalRows(), 0, "row " _ failAt _ ": the journal rows are cleared")
        Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "row " _ failAt _ ": changes are not stopped")
    }
}

/// DW-441: a re-read of row k that fails leaves the state of the row unknown, so no row is put back, changes are stopped and the
/// journal keeps the run.
Method TestARowThatCannotBeReadAgainAfterItsCallFailedStopsChangesAndKeepsTheJournal()
{
    Do ..Build()
    Set ^OcuDocket.Test("executor", "commit", 3) = 1, ^OcuDocket.Test("executor", "rereadFail") = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..TenPlan(), .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "not-put-back", "the result is not-put-back")
    Set p = ..#Prefix
    Do $$$AssertEquals(..Calls(), "set " _ p _ "o1,create " _ p _ "onew,set " _ p _ "l1", "the calls are rows 1 to 3 and no put-back call")
    Do $$$AssertTrue(cause [ "could not be read again", "the cause says that the row could not be read again (" _ cause _ ")")
    Do $$$AssertTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are stopped")
    Do $$$AssertEquals(..JournalRows(), 3, "the run's journal rows are kept")
}

/// DW-441: the comparison of a set's before-state with its re-read counts an absent field and null as equal, a value of another
/// type or text as different, and a nested object or array by its content, not by its reference.
Method TestTheComparisonOfARowReadAgainWorksFieldByField()
{
    Set fixture = "OcuDocket.Test.Flow.ExecutorCompare"
    Set fields = ["a", "b", "c", "d"]
    Set before = {"a": 1, "b": {"x": [1, 2]}, "c": [1, {"y": 2}], "d": null}
    Set same = {"a": 1, "b": {"x": [1, 2]}, "c": [1, {"y": 2}]}
    Do $$$AssertEquals($ClassMethod(fixture, "DifferenceOf", before, same, fields), 0, "equal values, equal nested values, and null against an absent field do not differ")
    Do $$$AssertEquals($ClassMethod(fixture, "DifferenceOf", before, {"a": 2, "b": {"x": [1, 2]}, "c": [1, {"y": 2}]}, fields), 1, "a changed scalar differs")
    Do $$$AssertEquals($ClassMethod(fixture, "DifferenceOf", before, {"a": 1, "b": {"x": [1, 3]}, "c": [1, {"y": 2}]}, fields), 1, "a changed nested object differs")
    Do $$$AssertEquals($ClassMethod(fixture, "DifferenceOf", before, {"a": 1, "b": {"x": [1, 2]}, "c": [1, {"y": 3}], "d": null}, fields), 1, "a changed nested array differs")
    Do $$$AssertEquals($ClassMethod(fixture, "DifferenceOf", before, {"a": 1, "b": {"x": [1, 2]}, "c": [1, {"y": 2}], "d": "text"}, fields), 1, "text against null differs")
    Do $$$AssertEquals($ClassMethod(fixture, "DifferenceOf", before, {"a": "1", "b": {"x": [1, 2]}, "c": [1, {"y": 2}]}, fields), 1, "a value of another type differs, also when its text is the same")
}

/// DW-441: a call that failed unsent changes nothing, so its row is read again and not put back (the calls are as before).
Method TestARowWhoseCallFailedUnsentIsReadAgainAndNotPutBack()
{
    Do ..Build()
    Set before = ..Snapshot()
    Set ^OcuDocket.Test("executor", "fail", 3) = 1, ^OcuDocket.Test("executor", "rereadFail") = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..TenPlan(), .result, .cause)
    Do $$$AssertEquals(result, "not-put-back", "with its re-read failing too, the result is not-put-back")
    Kill ^OcuDocket.Test("executor"), ^OcuDocket.State("changesStopped")
    Do ..Build()
    Set ^OcuDocket.Test("executor", "fail", 3) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..TenPlan(), .result, .cause)
    Do $$$AssertEquals(result, "failed", "with a working re-read, the result is failed")
    Do $$$AssertEquals(..Calls(), ..TenCalls(3), "the calls are rows 1 to 3 and the put-back of rows 2 and 1 only")
    Do $$$AssertEquals(..Snapshot(), before, "every row reads back as before")
}

Method TestAFailedPutBackStopsChangesAndKeepsTheJournalRows()
{
    Do ..Build()
    Set p = ..#Prefix
    Set before = ..Snapshot()
    Set plan = {"operations": [{"op": "set", "object": "PurchaseOrder", "uid": (p _ "o1"), "values": {"orderStatus": "changed"}}, {"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier)}}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}]}
    Set ^OcuDocket.Test("executor", "fail", 3) = 1, ^OcuDocket.Test("executor", "fail", 4) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "not-put-back", "the result is not-put-back")
    Do $$$AssertEquals(..Calls(), "set " _ p _ "o1,create " _ p _ "onew,set " _ p _ "l1,delete " _ p _ "onew,set " _ p _ "o1", "the put-back goes on with row 1 after row 2 failed")
    Do $$$AssertTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are stopped")
    Do $$$AssertEquals(..JournalRows(), 3, "the run's journal rows are kept")
    Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "o1"), $Piece($Piece(before, "PurchaseOrder o1: ", 2), $Char(10), 1), "row 1 is put back")
    Do $$$AssertNotEquals(..Canon("PurchaseOrder", p _ "onew"), "absent", "row 2, whose put-back failed, is still there")
}

Method TestAnExceptionInTheApplyOfRowKPutsTheRowsBeforeItBack()
{
    Set rows = 10
    For throwAt = 1:1:rows {
        Do ..Build()
        Set before = ..Snapshot()
        Kill ^OcuDocket.Test("executor")
        Set ^OcuDocket.Test("executor", "throw", throwAt) = 1
        Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..TenPlan(), .result, .cause)
        Do $$$AssertStatusNotOK(sc, "row " _ throwAt _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", "row " _ throwAt _ ": the result is failed")
        Do $$$AssertEquals(..Calls(), ..TenCalls(throwAt), "row " _ throwAt _ ": the calls are the rows, then the put-back in reverse order")
        Do $$$AssertTrue(cause [ ("Row " _ throwAt _ " raised"), "row " _ throwAt _ ": the cause names the place and says raised (" _ cause _ ")")
        Do $$$AssertTrue(cause [ "is made to throw", "row " _ throwAt _ ": the cause holds the exception text")
        If ..Snapshot() '= before {
            Do $$$AssertFailure("row " _ throwAt _ ": a row reads back changed")
            Do $$$LogMessage("before: " _ before _ " after: " _ ..Snapshot())
        } Else {
            Do $$$AssertSuccess("row " _ throwAt _ ": every row reads back as it was")
        }
        Do $$$AssertEquals(..JournalRows(), 0, "row " _ throwAt _ ": the journal rows are cleared")
        Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "row " _ throwAt _ ": changes are not stopped")
    }
}

Method TestAnExceptionInAPutBackStopsChangesAndKeepsTheJournalRows()
{
    Do ..Build()
    Set p = ..#Prefix
    Set before = ..Snapshot()
    Set plan = {"operations": [{"op": "set", "object": "PurchaseOrder", "uid": (p _ "o1"), "values": {"orderStatus": "changed"}}, {"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier)}}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}]}
    Set ^OcuDocket.Test("executor", "fail", 3) = 1, ^OcuDocket.Test("executor", "throw", 4) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "not-put-back", "the result is not-put-back")
    Do $$$AssertEquals(..Calls(), "set " _ p _ "o1,create " _ p _ "onew,set " _ p _ "l1,delete " _ p _ "onew,set " _ p _ "o1", "the put-back goes on with row 1 after the put-back of row 2 threw")
    Do $$$AssertTrue(cause [ "Row 3", "the cause names the failed row")
    Do $$$AssertTrue(cause [ ("Row 2 (create PurchaseOrder " _ p _ "onew) raised"), "the cause names the row whose put-back threw (" _ cause _ ")")
    Do $$$AssertTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are stopped")
    Do $$$AssertEquals(..JournalRows(), 3, "the run's journal rows are kept")
    Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "o1"), $Piece($Piece(before, "PurchaseOrder o1: ", 2), $Char(10), 1), "row 1 is put back")
    Do $$$AssertNotEquals(..Canon("PurchaseOrder", p _ "onew"), "absent", "row 2, whose put-back threw, is still there")
}

/// A journal row that cannot be read when the put-back starts ends the run not-put-back, before any put-back call.
Method TestAJournalThatCannotBeReadStopsChangesBeforeAnyPutBackCall()
{
    Do ..Build()
    Set p = ..#Prefix
    Set plan = {"operations": [{"op": "set", "object": "PurchaseOrder", "uid": (p _ "o1"), "values": {"orderStatus": "changed"}}, {"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier)}}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "x"}}]}
    Set ^OcuDocket.Test("executor", "garble", 3) = 1, ^OcuDocket.Test("executor", "fail", 3) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "not-put-back", "the result is not-put-back")
    Do $$$AssertEquals(..Calls(), "set " _ p _ "o1,create " _ p _ "onew,set " _ p _ "l1", "no put-back call is made")
    Do $$$AssertTrue(cause [ "The journal of the run cannot be read", "the cause says so (" _ cause _ ")")
    Do $$$AssertTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are stopped")
    Do $$$AssertEquals(..JournalRows(), 3, "the run's journal rows are kept")
}

/// The put-back of a deleted order with two lines goes on with its second line after the first one fails.
Method TestThePutBackOfADeletedOrderTriesEveryLine()
{
    Do ..Build()
    Set p = ..#Prefix
    Set plan = {"operations": [{"op": "delete", "object": "PurchaseOrder", "uid": (p _ "o1")}, {"op": "set", "object": "ProductInventory", "uid": (p _ "lot1"), "values": {"quantity": 2}}]}
    Set ^OcuDocket.Test("executor", "fail", 2) = 1, ^OcuDocket.Test("executor", "fail", 4) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertEquals(result, "not-put-back", "the result is not-put-back")
    Set calls = ..Calls()
    Do $$$AssertEquals($Length(calls, ","), 5, "the order and both lines are created again (" _ calls _ ")")
    Set failed = $Piece($Piece(calls, ",", 4), " ", 2), other = $Piece($Piece(calls, ",", 5), " ", 2)
    Do $$$AssertTrue(cause [ ("its lines " _ failed _ " were not created again"), "the cause names the line not created again (" _ cause _ ")")
    Do $$$AssertNotEquals(..Canon("PurchaseOrder", p _ "o1"), "absent", "the order is back")
    Do $$$AssertNotEquals(..Canon("PurchaseOrderLine", other), "absent", "and so is its other line")
}

Method TestNoCallIsMadeWhileChangesAreStopped()
{
    Do ..Build()
    Set before = ..Snapshot()
    Do ##class(OcuDocket.Store.State).StopChanges()
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..TenPlan(), .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "changes-stopped", "it is the coded error changes-stopped")
    Do $$$AssertEquals(result, "refused", "the result is refused")
    Do $$$AssertEquals(..Calls(), "", "no call is made")
    Do $$$AssertEquals(..Snapshot(), before, "every row reads back unchanged")
    Do $$$AssertEquals(..JournalRows(), 0, "no journal row is written")
}

Method TestACreatedUidLongerThanTheObjectsLimitIsRefusedNotCut()
{
    Do ..Build()
    Set dataModel = "OcuDocket.Product.DataModel"
    Do $$$AssertEquals($ClassMethod(dataModel, "UidLength", "PurchaseOrderLine"), 128, "a line's uid holds 128 characters")
    Do $$$AssertEquals($ClassMethod(dataModel, "UidLength", "PurchaseOrder"), 256, "an order's uid holds 256")
    Do $$$AssertEquals($ClassMethod(dataModel, "UidLength", "ProductInventory"), 256, "a lot's uid holds 256")
    Do $$$AssertEquals($ClassMethod(dataModel, "UidLength", "OcuSetting"), 50, "a custom object's uid holds 50")
    Set p = ..#Prefix
    Set uid128 = p _ $Justify("", 128 - $Length(p)), uid128 = $Translate(uid128, " ", "x")
    Set uid129 = uid128 _ "y"
    Set values = {"purchaseOrderId": (p _ "o1"), "productId": (..Product), "lineNumber": "1"}
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrderLine", "uid": (uid129), "values": (values)}]}
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "a uid of 129 characters on a line is refused")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Do $$$AssertEquals(..Calls(), "", "no call is made")
    Do $$$AssertTrue((cause [ uid129) && (cause [ "PurchaseOrderLine") && (cause [ "129") && (cause [ "128"), "the cause names the uid, the object and both lengths")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.DataApi).Get("purchaseorderlines", uid128, .none), "and no row of 128 characters was made")
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrderLine", "uid": (uid128), "values": (values)}]}
    Set sc = ..Apply("OcuDocket.Flow.Executor", plan, .result, .cause)
    Do $$$AssertStatusOK(sc, "a uid of 128 characters on a line is applied")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get("purchaseorderlines", uid128, .line), "and the row is there")
    Do $$$AssertEquals(line.uid, uid128, "with the whole uid")
    Set uid55 = p _ $Translate($Justify("", 55 - $Length(p)), " ", "z")
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrderLine", "uid": (uid55), "values": (values)}]}
    Do $$$AssertStatusOK(..Apply("OcuDocket.Flow.Executor", plan, .result, .cause), "a created uid of 55 characters on a line is applied")
    Set plan = {"operations": [{"op": "create", "object": "OcuSetting", "uid": (p _ $Translate($Justify("", 51 - $Length(p)), " ", "s")), "values": {"settingValue": "1"}}]}
    Kill ^OcuDocket.Test("executor")
    Set ^OcuDocket.Test("executor", "fail", 1) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "a uid of 51 characters on a custom object is refused")
    Do $$$AssertEquals(..Calls(), "", "with no call (a call would fail by the seam and write nothing)")
    Do $$$AssertTrue((cause [ "OcuSetting") && (cause [ "51") && (cause [ "50"), "naming the object and both lengths")
}

Method TestTheSamePlanIsAppliedAfterAFailedRun()
{
    Do ..Build()
    Set p = ..#Prefix
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier)}}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "1"}}]}
    Set ^OcuDocket.Test("executor", "fail", 2) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertEquals(result, "failed", "the first run fails")
    Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "onew"), "absent", "and leaves no created row behind")
    Kill ^OcuDocket.Test("executor")
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusOK(sc, "the same plan is applied")
    Do $$$AssertEquals(result, "done", "it is done")
    Do $$$AssertNotEquals(..Canon("PurchaseOrderLine", p _ "lnew"), "absent", "and the created line is there")
}

/// A created row that the data API serves without a field the create sent with a value (absent, null or an empty string) fails that
/// row: the row and every row before it are deleted in reverse order, the journal is empty and changes are not stopped. A field sent
/// null or empty is no such field.
Method TestACreatedRowThatComesBackWithoutAFieldItSentFailsAndEveryCreateIsDeleted()
{
    Do ..Build()
    Set p = ..#Prefix
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open", "shipToLocationId": ""}}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "1", "status": "open", "quantity": 3, "value": 12, "requestedShipDate": null}}]}
    Set before = ..Snapshot()
    Set ^OcuDocket.Test("executor", "drop", p _ "lnew") = "value"
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Do $$$AssertTrue((cause [ "Row 2") && (cause [ (p _ "lnew")) && (cause [ "created without value"), "the cause names the line and the field (" _ cause _ ")")
    Do $$$AssertEquals(..Calls(), "create " _ p _ "onew,create " _ p _ "lnew,delete " _ p _ "lnew,delete " _ p _ "onew", "both creates are deleted in reverse order")
    Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "onew"), "absent", "the created order is gone")
    Do $$$AssertEquals(..Canon("PurchaseOrderLine", p _ "lnew"), "absent", "the created line is gone")
    Do $$$AssertEquals(..Snapshot(), before, "every row reads back as it was")
    Do $$$AssertEquals(..JournalRows(), 0, "the journal is empty")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are not stopped")
    Kill ^OcuDocket.Test("executor")
    Set ^OcuDocket.Test("executor", "drop", p _ "lnew") = "lineNumber"
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertEquals(result, "failed", "a dropped field of any name fails the row")
    Do $$$AssertTrue(cause [ "created without lineNumber", "the cause names that field")
    For as = "null", "empty" {
        Kill ^OcuDocket.Test("executor")
        Set ^OcuDocket.Test("executor", "dropAs") = as
        Set ^OcuDocket.Test("executor", "drop", p _ "lnew") = "value"
        Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
        Do $$$AssertEquals(result, "failed", "a field served " _ as _ " fails the row")
        Do $$$AssertTrue((cause [ "Row 2") && (cause [ "created without value"), "the cause names the line and the field (" _ cause _ ")")
        Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "onew") _ "|" _ ..Canon("PurchaseOrderLine", p _ "lnew"), "absent|absent", "both creates are deleted")
    }
    Kill ^OcuDocket.Test("executor")
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusOK(sc, "the same plan with nothing dropped is applied, its fields sent null or empty included (" _ cause _ ")")
    Do $$$AssertEquals(result, "done", "it is done")
    Do $$$AssertNotEquals(..Canon("PurchaseOrderLine", p _ "lnew"), "absent", "and the created line is there")
}

/// A created row that cannot be read back fails that row: the row and every row before it are deleted in reverse order, the journal
/// is empty and changes are not stopped.
Method TestACreatedRowThatCannotBeReadBackFailsAndEveryCreateIsDeleted()
{
    Do ..Build()
    Set p = ..#Prefix
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open"}}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "1", "status": "open", "quantity": 3, "value": 12}}]}
    Set before = ..Snapshot()
    Set ^OcuDocket.Test("executor", "readFail", p _ "lnew") = 0
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Do $$$AssertTrue((cause [ "Row 2") && (cause [ (p _ "lnew")) && (cause [ "could not be read back"), "the cause names the line and the read (" _ cause _ ")")
    Do $$$AssertEquals(..Calls(), "create " _ p _ "onew,create " _ p _ "lnew,delete " _ p _ "lnew,delete " _ p _ "onew", "both creates are deleted in reverse order")
    Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "onew"), "absent", "the created order is gone")
    Do $$$AssertEquals(..Canon("PurchaseOrderLine", p _ "lnew"), "absent", "the created line is gone")
    Do $$$AssertEquals(..Snapshot(), before, "every row reads back as it was")
    Do $$$AssertEquals(..JournalRows(), 0, "the journal is empty")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are not stopped")
}

/// A decimal string for a property the product declares as a number is sent as that number (a plan holds no float, and the data API
/// refuses a decimal string for a number); a string property keeps its text, digits or not.
Method TestADecimalStringForANumberPropertyIsSentAsANumberAndAStringPropertyKeepsItsText()
{
    Do ..Build()
    Set p = ..#Prefix
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open", "orderValue": "9876.50"}}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "7", "status": "open", "quantity": 3, "value": "12.50"}}]}
    Set sc = ..Apply("OcuDocket.Flow.Executor", plan, .result, .cause)
    Do $$$AssertStatusOK(sc, "the plan is applied (" _ cause _ ")")
    Do $$$AssertEquals(result, "done", "it is done")
    Do ##class(OcuDocket.Product.DataApi).Get("purchaseorders", p _ "onew", .order)
    Do $$$AssertEquals(order.%GetTypeOf("orderValue") _ "|" _ order.orderValue, "number|9876.5", "the order's value reads back as a number")
    Do ##class(OcuDocket.Product.DataApi).Get("purchaseorderlines", p _ "lnew", .line)
    Do $$$AssertEquals(line.%GetTypeOf("value") _ "|" _ line.value, "number|12.5", "the line's value reads back as a number")
    Do $$$AssertEquals(line.%GetTypeOf("lineNumber") _ "|" _ line.lineNumber, "string|7", "a string property that holds digits keeps its text")
}

/// The type and text of each value the executor sent, by the fixture's recordSent switch: a decimal string is a number only for a
/// property the product declares numeric (on a create and on a set, whatever the object), and a string property that holds digits,
/// a date or a uid-like text stays a string.
Method TestOnlyAPropertyTheProductDeclaresNumericIsSentAsANumberOnACreateAndOnASetOfAnyObject()
{
    Do ..Build()
    Set p = ..#Prefix
    Set ^OcuDocket.Test("executor", "recordSent") = 1
    Set plan = {"operations": [{"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"value": "41.25", "quantity": "6", "lineNumber": "9", "requestedShipDate": "2026-12-14T00:00:00Z"}}, {"op": "set", "object": "ProductInventory", "uid": (p _ "lot1"), "values": {"quantity": "5", "lotNumber": "12345"}}, {"op": "create", "object": "PurchaseOrder", "uid": (p _ "onum"), "values": {"supplierId": (..Supplier), "orderStatus": "open", "orderValue": "-9876.50"}}]}
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusOK(sc, "the plan is applied (" _ cause _ ")")
    Do $$$AssertEquals(result, "done", "it is done")
    Set line = {}.%FromJSON(^OcuDocket.Test("executor", "sent", 1))
    Do $$$AssertEquals(line.%GetTypeOf("value") _ "|" _ line.value, "number|41.25", "a set of a numeric decimal property of a line is sent as a number")
    Do $$$AssertEquals(line.%GetTypeOf("quantity") _ "|" _ line.quantity, "number|6", "a set of a whole number text for a numeric property is sent as a number")
    Do $$$AssertEquals(line.%GetTypeOf("lineNumber") _ "|" _ line.lineNumber, "string|9", "a string property that holds digits stays a string on a set")
    Do $$$AssertEquals(line.%GetTypeOf("requestedShipDate") _ "|" _ line.requestedShipDate, "string|2026-12-14T00:00:00Z", "a date stays a string")
    Set lot = {}.%FromJSON(^OcuDocket.Test("executor", "sent", 2))
    Do $$$AssertEquals(lot.%GetTypeOf("quantity") _ "|" _ lot.quantity, "number|5", "a numeric property of another object is sent as a number too")
    Do $$$AssertEquals(lot.%GetTypeOf("lotNumber") _ "|" _ lot.lotNumber, "string|12345", "a string property of another object that holds digits stays a string")
    Set order = {}.%FromJSON(^OcuDocket.Test("executor", "sent", 3))
    Do $$$AssertEquals(order.%GetTypeOf("orderValue") _ "|" _ order.orderValue, "number|-9876.5", "a negative decimal of a create is sent as a number")
    Do $$$AssertEquals(order.%GetTypeOf("orderStatus") _ "|" _ order.orderStatus, "string|open", "a text stays a string")
    Do $$$AssertEquals(order.%GetTypeOf("supplierId") _ "|" _ order.supplierId, "string|" _ ..Supplier, "a key stays a string")
}

/// Applies the plan through the fixture with every call's values and every read written down and every re-read made to fail, and
/// asserts that the executor refused its row 2 before the row's read, journal row and call: the result is failed, the cause names
/// Row 2, the uid of the row and the field and says "not a decimal number" (and holds no ERROR # prefix), the calls are the create
/// of the order and its delete, exactly two calls were sent, the first holds orderValue as a number, no sent text holds the field,
/// the refused row was read once (by the check), every row reads as before, the journal is empty and changes are not stopped (a
/// row journaled before its refusal would be re-read, and the failed re-read would stop changes).
Method AssertRowTwoRefused(plan As %DynamicObject, uid As %String, field As %String, what As %String)
{
    Set p = ..#Prefix
    Kill ^OcuDocket.Test("executor")
    Set ^OcuDocket.Test("executor", "recordSent") = 1
    Set ^OcuDocket.Test("executor", "countReads") = 1
    Set ^OcuDocket.Test("executor", "rereadFail") = 1
    Set before = ..Snapshot()
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, what _ ": the status is an error")
    Do $$$AssertEquals(result, "failed", what _ ": the result is failed")
    Do $$$AssertTrue((cause [ "Row 2") && (cause [ uid) && (cause [ field) && (cause [ "not a decimal number"), what _ ": the cause names the row, the uid and the field (" _ cause _ ")")
    Do $$$AssertNotTrue(cause [ "ERROR #", what _ ": the cause holds no ERROR # prefix")
    Do $$$AssertEquals(..Calls(), "create " _ p _ "onew,delete " _ p _ "onew", what _ ": no call is made for row 2, and row 1 is deleted")
    Set sent = 0, count = 0, text = ""
    For {
        Set sent = $Order(^OcuDocket.Test("executor", "sent", sent))
        If sent = "" Quit
        Set count = count + 1, text = text _ ^OcuDocket.Test("executor", "sent", sent)
    }
    Do $$$AssertEquals(count, 2, what _ ": two calls are sent")
    Set first = {}.%FromJSON($Get(^OcuDocket.Test("executor", "sent", 1), "{}"))
    Do $$$AssertEquals(first.%GetTypeOf("orderValue") _ "|" _ first.orderValue, "number|100", what _ ": row 1 sent orderValue as a number")
    Do $$$AssertNotTrue(text [ ("""" _ field _ """"), what _ ": nothing of row 2 is sent")
    Do $$$AssertEquals(..ReadsOf($Extract(uid, $Length(p) + 1, *)), 1, what _ ": the refused row is read once, by the check, and not again")
    Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "onew"), "absent", what _ ": the created order is gone")
    Do $$$AssertEquals(..Snapshot(), before, what _ ": every row reads as it did")
    Do $$$AssertEquals(..JournalRows(), 0, what _ ": the journal is empty")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), what _ ": changes are not stopped")
}

/// A string that is not a decimal number for a property the product declares numeric is refused by its row before the row's read,
/// journal row and call: the rows before it are put back in reverse order and the result is failed, on a set (nine malformed texts,
/// and @now, whose instant is no decimal) and on a create. The same text for a property the product holds as a string is sent as it is.
Method TestAStringThatIsNotADecimalForANumericPropertyIsRefusedBeforeItsCallAndTheRowsBeforeItArePutBack()
{
    Set p = ..#Prefix
    Set texts = $ListBuild("1e5", "12.3.4", "", " 5", "5.", ".5", "+5", "1,000", "NaN")
    For index = 1:1:$ListLength(texts) {
        Set text = $List(texts, index)
        Do ..Build()
        Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open", "orderValue": "100.00"}}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"value": (text)}}]}
        Do ..AssertRowTwoRefused(plan, p _ "l1", "value", "set value """ _ text _ """")
    }
    Do ..Build()
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open", "orderValue": "100.00"}}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "1", "status": "open", "quantity": "12.3.4"}}]}
    Do ..AssertRowTwoRefused(plan, p _ "lnew", "quantity", "create quantity ""12.3.4""")
    Do ..Build()
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open", "orderValue": "100.00"}}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"value": "@now"}}]}
    Do ..AssertRowTwoRefused(plan, p _ "l1", "value", "set value @now")
    Do ..Build()
    Kill ^OcuDocket.Test("executor")
    Set ^OcuDocket.Test("executor", "recordSent") = 1
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open", "orderValue": "100.00"}}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "1e5", "status": "open", "quantity": 3, "value": "12.50"}}]}
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusOK(sc, "a string property that holds a text that is no decimal does not refuse the row (" _ cause _ ")")
    Do $$$AssertEquals(result, "done", "it is done")
    Set line = {}.%FromJSON($Get(^OcuDocket.Test("executor", "sent", 2), "{}"))
    Do $$$AssertEquals(line.%GetTypeOf("lineNumber") _ "|" _ line.lineNumber, "string|1e5", "the string property is sent as the string")
    Do $$$AssertEquals(line.%GetTypeOf("value") _ "|" _ line.value, "number|12.5", "a decimal string of a numeric property is still sent as a number")
}

/// A string that is not a decimal number on row 3 is refused before its read, journal row and call (it is read once, by the check,
/// and a re-read is made to fail), and the two creates before it are put back in reverse order (the line, then the order); a row
/// with two such fields names both of them.
Method TestARefusedRowAfterTwoWritesPutsBackBothInReverseOrderAndNamesEveryRefusedField()
{
    Set p = ..#Prefix
    Do ..Build()
    Kill ^OcuDocket.Test("executor")
    Set ^OcuDocket.Test("executor", "recordSent") = 1
    Set ^OcuDocket.Test("executor", "countReads") = 1
    Set ^OcuDocket.Test("executor", "rereadFail") = 1
    Set before = ..Snapshot()
    Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": (p _ "onew"), "values": {"supplierId": (..Supplier), "orderStatus": "open", "orderValue": "100.00"}}, {"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "onew"), "productId": (..Product), "lineNumber": "1", "status": "open", "quantity": 3}}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"value": "1e5", "quantity": "12.3.4"}}]}
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Do $$$AssertTrue((cause [ "Row 3") && (cause [ (p _ "l1")) && (cause [ "value, quantity") && (cause [ "not a decimal number"), "the cause names the row, the uid and both fields (" _ cause _ ")")
    Do $$$AssertEquals(..Calls(), "create " _ p _ "onew,create " _ p _ "lnew,delete " _ p _ "lnew,delete " _ p _ "onew", "no call is made for row 3, and the two creates are deleted in reverse order")
    Do $$$AssertEquals(..ReadsOf("l1"), 1, "the refused row is read once, by the check, and not again")
    Do $$$AssertEquals(..Snapshot(), before, "every row reads as it did")
    Do $$$AssertEquals(..JournalRows(), 0, "the journal is empty")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are not stopped")
}

/// Makes the order zz-exec-b172 with 172 lines that are open, and answers its uid.
Method Build172() As %String
{
    Set p = ..#Prefix
    Do ..Make("PurchaseOrder", {"uid": (p _ "b172"), "supplierId": (..Supplier), "orderStatus": "open"})
    For number = 1:1:172 {
        Set line = {"uid": (p _ "b172-" _ number), "purchaseOrderId": (p _ "b172"), "productId": (..Product), "status": "open"}
        Do line.%Set("lineNumber", number, "string")
        If $$$ISERR(##class(OcuDocket.Product.DataApi).Create("purchaseorderlines", line, .reply)) Set refused = $Get(refused) + 1
    }
    Do $$$AssertEquals(+$Get(refused), 0, "the 172 lines are made")
    Quit p _ "b172"
}

/// The number of lines of the order with the status.
ClassMethod LinesWith(order As %String, status As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.PurchaseOrderLine WHERE purchaseOrderId = ? AND status = ?", order, status)
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The plan that sets the status of the 172 lines of the order.
ClassMethod SetsOf(order As %String, status As %String) As %DynamicObject
{
    Set ops = []
    For number = 1:1:172 {
        Do ops.%Push({"op": "set", "object": "PurchaseOrderLine", "uid": (order _ "-" _ number), "values": {"status": (status)}})
    }
    Quit {"operations": (ops)}
}

/// The applied run of 172 sets keeps FR-10's bound, Seconds (5 s). The failed run (call 172 fails, 171 sets are put back) has no
/// bound of its own in FR-10, which binds an Approve that succeeds: it makes the calls of its work model, 173 reads (172 checks,
/// one per row, and the re-read of the failed row, which Reread sends through Read) and 343 write calls (172 sets, the last
/// failed, and 171 put-backs), and its budget is the applied run's budget per call times the calls it counted, Seconds * (reads +
/// calls) / 344 = 7.5 s at the model counts. A run that makes more calls fails the count assert whatever the speed of the runner.
/// The hosted runs 48648929024, 48693836998 and 48951703566 measured 5.196, 5.149 and
/// 5.347 s for the failed run, which is 10.0 to 10.4 ms per call against a budget of 14.5 ms per call. At 0.6 CPU the failed run
/// measured 4.02 to 4.30 s, and at 0.4 CPU 6.28 to 6.70 s. The cost is the data API's per-call time, not a wait. The demo host's
/// 5 s for both runs is demo/executor-timing.sh's own check. The two log lines are read by that script and keep their text; the
/// third line holds the measured values and the budget.
Method Test172SetsAreAppliedAndPutBackEachWithinTheBudget()
{
    Do $$$AssertEquals(..#Seconds, 5, "the budget is 5 s (Story 10.1), with no allowance for CI")
    Set order = ..Build172()
    Set started = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ..Apply("OcuDocket.Flow.Executor", ..SetsOf(order, "cancelled"), .result, .cause)
    Set applied = ##class(OcuDocket.Flow.Press).Since(started)
    Do $$$LogMessage("172 sets applied in " _ $FNumber(applied, "", 3) _ " s")
    Do $$$AssertStatusOK(sc, "172 sets are applied")
    Do $$$AssertEquals(..LinesWith(order, "cancelled"), 172, "every line reads back as planned")
    Do $$$AssertTrue(applied < ..#Seconds, "the run took " _ $FNumber(applied, "", 3) _ " s, under " _ ..#Seconds _ " s")
    Set ^OcuDocket.Test("executor", "fail", 172) = 1
    Set ^OcuDocket.Test("executor", "countReads") = 1
    Set started = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..SetsOf(order, "closed"), .result, .cause)
    Set putBack = ##class(OcuDocket.Flow.Press).Since(started)
    Do $$$LogMessage("172 sets failing on the last row, 171 put back, in " _ $FNumber(putBack, "", 3) _ " s")
    Do $$$AssertStatusNotOK(sc, "the run that fails on its last row gives an error")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Do $$$AssertEquals(..LinesWith(order, "cancelled"), 172, "every line is put back to its status before the run")
    Do $$$AssertEquals(..LinesWith(order, "closed"), 0, "none holds the planned status")
    Set reads = $Get(^OcuDocket.Test("executor", "reads"), 0), calls = $Get(^OcuDocket.Test("executor", "calls"), 0)
    Do $$$AssertTrue((reads = 173) && (calls = 343), "the failed run made " _ reads _ " reads and " _ calls _ " write calls, as its work model does: 173 (172 checks and the re-read of the failed row) and 343")
    Set budget = ..#Seconds * (reads + calls) / (2 * 172)
    Do $$$LogMessage("executor_172_applied_seconds=" _ $FNumber(applied, "", 3) _ " executor_172_putback_seconds=" _ $FNumber(putBack, "", 3) _ " executor_172_putback_budget_seconds=" _ $FNumber(budget, "", 3))
    Do $$$AssertTrue(putBack < budget, "the failed run with its put-back took " _ $FNumber(putBack, "", 3) _ " s, under its budget of " _ $FNumber(budget, "", 3) _ " s for " _ (reads + calls) _ " calls")
}

/// The number of reads the fixture wrote down of the object's uid (the name after the prefix).
ClassMethod ReadsOf(name As %String) As %Integer
{
    Set count = 0, number = ""
    For {
        Set number = $Order(^OcuDocket.Test("executor", "reads", number))
        If number = "" Quit
        If $List(^OcuDocket.Test("executor", "reads", number), 2) = (..#Prefix _ name) Set count = count + 1
    }
    Quit count
}

/// A row journals the record its check fetched, so it costs no read of its own: o1, lot1 and l3 are read once, in the check. l1 is
/// set again by row 10, so it is read a second time just before that row, and the order o2 that row 5 deletes is read again just
/// before its call, so that its lines are current.
Method TestARowIsReadOnceUnlessAnEarlierRowOfThePlanTouchedItsUid()
{
    Do ..Build()
    Set ^OcuDocket.Test("executor", "countReads") = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", ..TenPlan(), .result, .cause)
    Do $$$AssertStatusOK(sc, "the plan is applied")
    Do $$$AssertEquals(result, "done", "the result is done")
    Do $$$AssertEquals(..ReadsOf("o1"), 1, "o1 is read once")
    Do $$$AssertEquals(..ReadsOf("lot1"), 1, "lot1 is read once")
    Do $$$AssertEquals(..ReadsOf("l3"), 1, "l3 is read once")
    Do $$$AssertEquals(..ReadsOf("l1"), 2, "l1 is read twice: in the check and before the row that sets it again")
    Do $$$AssertEquals(..ReadsOf("o2"), 2, "the order that is deleted is read in the check and again before its call")
}

/// A row that sets a uid an earlier row of the plan set journals the uid as that row left it, so the put-back of the second row
/// finds nothing to put back (the re-read is as its before-state) and only the first row is put back.
Method TestTheSecondSetOfAUidJournalsTheRowAsTheFirstSetLeftIt()
{
    Do ..Build()
    Set p = ..#Prefix
    Set before = ..Snapshot()
    Set plan = {"operations": [{"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "cancelled"}}, {"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"status": "closed"}}]}
    Set ^OcuDocket.Test("executor", "fail", 2) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", plan, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Do $$$AssertEquals(..Calls(), "set " _ p _ "l1,set " _ p _ "l1,set " _ p _ "l1", "the calls are the two sets and the put-back of the first row")
    Do $$$AssertEquals(..Snapshot(), before, "every row reads back as before")
}

/// DW-473, measured on a stack: a write of one row leaves the own fields of an order and its lines as they were, so a record the
/// check fetched is still the before-state of the first row that writes it. Part one pins that product fact with plain data API
/// calls, both ways: a set, a create and a delete of its lines leave the order's own fields as they were, and a set of the order
/// leaves its lines as they were. Part two runs lines first and then the order through the executor, with the last row failing, and
/// every row must read back as before; it is a scenario run, which on this product passes whether a before-state is reused or read
/// again, so part one is the pin.
Method TestALineRowLeavesItsOrdersOwnFieldsSoTheOrderRowsBeforeStateIsNotStale()
{
    Do ..Build()
    Set p = ..#Prefix
    Set orderBefore = ..Canon("PurchaseOrder", p _ "o1")
    Do $$$AssertNotEquals(orderBefore, "absent", "the order is there")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update("purchaseorderlines", p _ "l1", {"value": 41, "quantity": 6, "status": "cancelled"}), "a line is set")
    Do ..Make("PurchaseOrderLine", {"uid": (p _ "lnew"), "purchaseOrderId": (p _ "o1"), "productId": (..Product), "lineNumber": "3", "status": "open", "quantity": 1, "value": 5})
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Delete("purchaseorderlines", p _ "l3"), "a line is deleted")
    Do $$$AssertEquals(..Canon("PurchaseOrder", p _ "o1"), orderBefore, "a set, a create and a delete of its lines leave the order's own fields as they were")
    Set linesBefore = ..Canon("PurchaseOrderLine", p _ "l1") _ $Char(10) _ ..Canon("PurchaseOrderLine", p _ "lnew")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update("purchaseorders", p _ "o1", {"orderStatus": "changed", "orderValue": 7}), "the order is set")
    Do $$$AssertEquals(..Canon("PurchaseOrderLine", p _ "l1") _ $Char(10) _ ..Canon("PurchaseOrderLine", p _ "lnew"), linesBefore, "a set of the order leaves its lines as they were")
    Do ..Build()
    Set before = ..Snapshot()
    Set ops = []
    Do ops.%Push({"op": "set", "object": "PurchaseOrderLine", "uid": (p _ "l1"), "values": {"value": 41, "quantity": 6}})
    Do ops.%Push({"op": "create", "object": "PurchaseOrderLine", "uid": (p _ "lnew"), "values": {"purchaseOrderId": (p _ "o1"), "productId": (..Product), "lineNumber": "3", "status": "open", "quantity": 1, "value": 5}})
    Do ops.%Push({"op": "delete", "object": "PurchaseOrderLine", "uid": (p _ "l3")})
    Do ops.%Push({"op": "set", "object": "PurchaseOrder", "uid": (p _ "o1"), "values": {"orderStatus": "changed", "orderValue": 7}})
    Do ops.%Push({"op": "set", "object": "ProductInventory", "uid": (p _ "lot1"), "values": {"quantity": 9}})
    Set ^OcuDocket.Test("executor", "fail", 5) = 1
    Set sc = ..Apply("OcuDocket.Test.Flow.ExecutorFixture", {"operations": (ops)}, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Do $$$AssertEquals(..Calls(), "set " _ p _ "l1,create " _ p _ "lnew,delete " _ p _ "l3,set " _ p _ "o1,set " _ p _ "lot1,set " _ p _ "o1,create " _ p _ "l3,delete " _ p _ "lnew,set " _ p _ "l1", "the calls are the five rows and the put-back of rows 4 to 1")
    Do $$$AssertEquals(..Snapshot(), before, "every row, the order's status and value included, reads back as before")
}

Method TestApplyIsTheExecutorsOnlyPublicMethod()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT Name FROM %Dictionary.CompiledMethod WHERE parent = 'OcuDocket.Flow.Executor' AND Origin = 'OcuDocket.Flow.Executor' AND Private = 0 ORDER BY Name")
    Set names = ""
    While result.%Next() {
        Set names = names _ $Select(names = "": "", 1: ",") _ result.%GetData(1)
    }
    Do $$$AssertEquals(names, "Apply", "Apply is the one public method the class declares")
    Set fixture = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM %Dictionary.CompiledMethod WHERE parent = 'OcuDocket.Test.Flow.ExecutorFixture' AND Origin = 'OcuDocket.Test.Flow.ExecutorFixture' AND Private = 0")
    Do fixture.%Next()
    Do $$$AssertEquals(fixture.%GetData(1), 0, "the fixture adds no public method")
}

}
