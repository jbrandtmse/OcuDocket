/// Pins the job remove-expired-stock (step 2a) on an installed instance of a stack (tier 2): the plan asked through
/// ocudocket_io.recompute:plan, as OcuDocket.Flow.Confirm.Recheck asks, over the installed tables, and the executor's put-back of
/// that plan when a call fails. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches step 2a on in ^OcuDocket.Config("steps") for the
/// run and puts the step list back when the class ends, and its failing runs set lots to quantity 0 and back through the executor's
/// fault seam (OcuDocket.Test.Flow.ExecutorFixture), whose nodes ^OcuDocket.Test("executor") it kills. The figures are those of
/// expected/<dataset>/<as-of>/remove-expired-stock.json for the install's dataset and as-of date, read from the file.
Class OcuDocket.Test.Flow.RemoveExpiredStockTest Extends %UnitTest.TestCase
{

/// The instant a value @now becomes.
Parameter At = "2026-12-11T10:20:30Z";

/// The job's kind, its owner of figures and its candidate subject.
Parameter Kind = "remove-expired-stock";

/// Whether the install's step list was set, and what it held, before the class ran.
Property StepsData As %Integer;

Property StepsText As %String;

Method OnBeforeAllTests() As %Status
{
    Set ..StepsData = $Data(^OcuDocket.Config("steps"))
    Set ..StepsText = $Get(^OcuDocket.Config("steps"))
    If (" " _ ..StepsText _ " ") '[ " 2a " {
        Set ^OcuDocket.Config("steps") = $Select(..StepsText = "": "0", 1: ..StepsText) _ " 2a"
    }
    Kill ^OcuDocket.Test("executor")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Kill ^OcuDocket.Test("executor")
    Kill ^OcuDocket.State("changesStopped")
    If ..StepsData {
        Set ^OcuDocket.Config("steps") = ..StepsText
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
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
    Quit $$$OK
}

/// The figures of the job's expected file for the install's dataset and as-of date, as an object, or empty when the install's
/// date has no file.
ClassMethod Figures() As %DynamicObject
{
    Set context = ""
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit ""
    Set path = ##class(OcuDocket.Core.Config).PackageFolder() _ "expected/" _ context.Dataset _ "/" _ context.AsOf _ "/" _ ..#Kind _ ".json"
    If '##class(%File).Exists(path) Quit ""
    Set file = ##class(%Stream.FileCharacter).%New()
    Set sc = file.LinkToFile(path)
    If $$$ISERR(sc) Quit ""
    Quit {}.%FromJSON(file).figures
}

/// The plan of the job, asked as Flow.Confirm.Recheck asks it: ocudocket_io.recompute:plan over the installed tables, with the kind,
/// the subject all and no option. The answer is {found, amount, plan}.
ClassMethod Plan(Output answer As %DynamicObject) As %Status
{
    Set answer = ""
    Set context = ""
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit sc
    Set args = ##class(OcuDocket.Flow.Recompute).Arguments(context)
    Do args.%Push(..#Kind)
    Do args.%Push("all")
    Do args.%Push("", "null")
    Quit ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan", args, .answer)
}

/// The uids of the lots whose part's category is Packaging, in packaging(uid).
ClassMethod PackagingLots(Output packaging As %String)
{
    Kill packaging
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT uid FROM SC_Data.ProductInventory WHERE productId IN (SELECT uid FROM SC_Data.Product WHERE productCategory = ?)", "Packaging")
    While result.%Next() {
        Set packaging(result.%GetData(1)) = 1
    }
}

/// The uids of the planned lots whose quantity the data API does not read as above 0 (or cannot read), separated by spaces; empty
/// when the data API reads every planned lot in stock.
ClassMethod LotsNotInStock(operations As %DynamicArray) As %String
{
    Set text = ""
    For index = 0:1:operations.%Size() - 1 {
        Set uid = operations.%Get(index).uid
        Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("ProductInventory"), uid, .record)
        If $$$ISERR(sc) || '(+record.quantity > 0) Set text = text _ $Select(text = "": "", 1: " ") _ uid
    }
    Quit text
}

/// The record of the lot as text: its keys in order, each with its type and value, without the two times; absent when there is no
/// such row.
ClassMethod Canon(uid As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("ProductInventory"), uid, .record)
    If $$$ISERR(sc) Quit "absent"
    Kill keys
    Set iterator = record.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        If (name = "recordCreatedTime") || (name = "lastUpdatedTime") Continue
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

/// Every record that the plan may touch or leave alone, as text: the lot of each operation and every packaging lot.
ClassMethod Snapshot(operations As %DynamicArray) As %String
{
    Kill uids
    Do ..PackagingLots(.uids)
    For index = 0:1:operations.%Size() - 1 {
        Set uids(operations.%Get(index).uid) = 1
    }
    Set text = "", uid = ""
    For {
        Set uid = $Order(uids(uid))
        If uid = "" Quit
        Set text = text _ uid _ ": " _ ..Canon(uid) _ $Char(10)
    }
    Quit text
}

Method TestThePlanSetsEachRemovedLotToQuantity0AndNoPackagingLot()
{
    Set figures = ..Figures()
    If '$$$AssertTrue($IsObject(figures), "the install's dataset and as-of date have an expected file of the job") Quit
    Set sc = ..Plan(.answer)
    If '$$$AssertStatusOK(sc, "the plan is asked") Quit
    Do $$$AssertTrue(answer.found, "the job is found")
    Do $$$AssertEquals(answer.amount, figures.%Get("removed.value"), "the amount the plan gives is the removed value of the file")
    Set operations = answer.plan.operations
    Do $$$AssertEquals(operations.%Size(), figures.%Get("removed.lots"), "the plan has one row for each removed lot of the file (fewer when an earlier Confirm on this stack set lots to 0: reset the stack)")
    Set empty = ..LotsNotInStock(operations)
    If empty '= "" Do $$$LogMessage("lots not in stock: " _ empty)
    If '$$$AssertTrue(empty = "", "every planned lot reads a quantity above 0 through the data API before the plan acts") Quit
    Do ..PackagingLots(.packaging)
    Do $$$AssertTrue($Data(packaging) > 0, "the dataset has a packaging lot")
    Kill seen
    Set bad = 0, onPackaging = 0
    For index = 0:1:operations.%Size() - 1 {
        Set operation = operations.%Get(index)
        If (operation.op '= "set") || (operation.object '= "ProductInventory") || (operation.values.%GetTypeOf("quantity") '= "number") || (+operation.values.quantity '= 0) || (operation.values.%Size() '= 1) Set bad = bad + 1
        If $Data(packaging(operation.uid)) Set onPackaging = onPackaging + 1
        Set seen(operation.uid) = 1
    }
    Do $$$AssertEquals(bad, 0, "every row is a set of ProductInventory with the quantity 0 and nothing else")
    Do $$$AssertEquals(onPackaging, 0, "no row is for a packaging lot")
    Set count = 0, uid = ""
    For {
        Set uid = $Order(seen(uid))
        If uid = "" Quit
        Set count = count + 1
    }
    Do $$$AssertEquals(count, operations.%Size(), "no lot is named twice")
    Do $$$AssertEquals(answer.plan.logRecord.removed.%Size(), operations.%Size(), "the log record lists the removed lots")
}

/// A failure at call 4 and at the last call: the executor answers failed and every lot of the plan and every packaging lot reads
/// back as before, with a call for each row and for each put-back.
Method TestAFailureAtCall4AndAtTheLastCallPutsEveryLotBack()
{
    Set figures = ..Figures()
    If '$$$AssertTrue($IsObject(figures), "the install's dataset and as-of date have an expected file of the job") Quit
    Set sc = ..Plan(.answer)
    If '$$$AssertStatusOK(sc, "the plan is asked") Quit
    Set plan = answer.plan
    Set last = plan.operations.%Size()
    If '$$$AssertEquals(last, figures.%Get("removed.lots"), "the plan has one row for each removed lot of the file (fewer when an earlier Confirm on this stack set lots to 0: reset the stack)") Quit
    If '$$$AssertTrue(last >= 4, "the plan has at least 4 rows") Quit
    Set empty = ..LotsNotInStock(plan.operations)
    If empty '= "" Do $$$LogMessage("lots not in stock: " _ empty)
    If '$$$AssertTrue(empty = "", "every planned lot reads a quantity above 0 through the data API before the plan acts") Quit
    Set before = ..Snapshot(plan.operations)
    For failAt = 4, last {
        Kill ^OcuDocket.Test("executor")
        Set ^OcuDocket.Test("executor", "fail", failAt) = 1
        Set sc = $ClassMethod("OcuDocket.Test.Flow.ExecutorFixture", "Apply", plan, ..#At, .result, .cause)
        Do $$$AssertStatusNotOK(sc, "call " _ failAt _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", "call " _ failAt _ ": the result is failed")
        Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), failAt + failAt - 1, "call " _ failAt _ ": the calls are the rows, then the put-back of the rows before it")
        Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "call " _ failAt _ ": changes are not stopped")
        Set after = ..Snapshot(plan.operations)
        If after '= before {
            Do $$$AssertFailure("call " _ failAt _ ": a lot reads back changed")
            Do $$$LogMessage("before: " _ before _ " after: " _ after)
        } Else {
            Do $$$AssertSuccess("call " _ failAt _ ": every lot reads back as it was")
        }
    }
}

}
