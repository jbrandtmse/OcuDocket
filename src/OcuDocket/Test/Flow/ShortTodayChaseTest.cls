/// Pins that, with no shipment chased yet, the chase of the short today decision is the set of shipments its rows flag overdue
/// (DW-608), on a stack, as of Monday, December 14, 2026 (the as-of of a context loaded from the instance, set on that object
/// alone: no configuration changes). The first test writes nothing. It asks the instance, through the bridge as
/// OcuDocket.Flow.Lists and OcuDocket.Flow.Approve do (ocudocket_io.recompute:rows and :plan), for the rows of the decision of the
/// part ShortTodayListTest.FirstPart names and for the plan of each option, with the steps 0, 1, 2a and 3 on. It maps the uid of
/// each operation of each plan, by constant SQL over SC_Data.SupplyShipment, SC_Data.Supplier and SC_Data.SupplyShipmentLine, to
/// (supplier name, ship date, units of the part), and asserts that those, as a multiset, equal the rows whose arrival cell is the
/// key short-today.row.overdue, and that their number is the overdue.shipments figure of expected/ for that date. The figures are
/// read from expected/ and none is copied here. The second test writes: it applies the plan of the by-revenue option through the
/// executor (ExecutorFixture, no fault switch set) as of the same date and asserts that exactly the shipments that a test-only
/// Python function (ProbeSource, planted in ocudocket_io before any Python runs and removed after the class, which then restarts
/// the change item) marks overdue carry a chased time, read by SQL and by the data API, each the instant of the apply, as many as
/// the chased.shipments figure and as many units as the chased.units figure; every mark is put back to null and read back, also
/// when the test fails, and changes are not stopped after the apply. The class saves ^OcuDocket.State and merges it back after the
/// last test. The write of the chase through the press is pinned by ShortTodayPlanTest at its own as-of date.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: the instance holds the dataset the install loaded, and the second test writes the chased
/// time of shipments.
Class OcuDocket.Test.Flow.ShortTodayChaseTest Extends %UnitTest.TestCase
{

/// The as-of date of the context.
Parameter AsOf = "2026-12-14";

/// The kind of the decision.
Parameter Kind = "short-today";

/// The catalog key of the arrival cell of an overdue shipment.
Parameter OverdueKey = "short-today.row.overdue";

/// The owner of the expected file of the kind.
Parameter Owner = "short-today";

/// The test-only Python function, below the instance's package.
Parameter ProbeFile = "ocudocket_io/zz_overdue_probe.py";

/// The instant the plan is applied at.
Parameter At = "2026-12-14T10:20:30Z";

/// The test-only Python function: the shipments on the way that carry the part and that the one overdue rule
/// (ocudocket.engine.deliveries.is_overdue) marks as of the context's as-of date, read from the tables of the dataset as the
/// recompute reads them, and the units of the part on them. It adds nothing to the engine.
XData ProbeSource [ MimeType = text/plain ]
{
    from decimal import Decimal

    from ocudocket.engine import deliveries
    from ocudocket_io import manifest, tables


    def overdue(dataset_folder, steps, context, readings, part):
        read = tables.read(manifest.load(dataset_folder), tables._iris_query)
        shipments = deliveries.supply_shipments(read)
        longest = deliveries.longest_delivery_days(shipments)
        found = [
            shipment
            for shipment in deliveries.on_the_way(shipments)
            if any(line["part"] == part and line["units"] > 0 for line in shipment["lines"]) and deliveries.is_overdue(shipment, context["asOf"], longest)
        ]
        units = sum((line["units"] for shipment in found for line in shipment["lines"] if line["part"] == part), Decimal(0))
        return {"uids": sorted(shipment["uid"] for shipment in found), "units": int(units)}
}

/// Copies ^OcuDocket.State (a node notes the copy, which may be empty), then plants the function before any Python runs in the
/// process (a process that loaded the package before the file appeared refuses every later call). A node notes the plant, so that
/// OnAfterAllTests takes the file away and puts the state back.
Method OnBeforeAllTests() As %Status
{
    Kill ^||ShortTodayChaseState
    Merge ^||ShortTodayChaseState = ^OcuDocket.State
    Set ^||ShortTodayChaseStateTaken = 1
    Set ^||ShortTodayChasePlanted = 1
    Set sc = ##class(OcuDocket.Test.Rules.BridgeTest).WriteFile(..#ProbeFile, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ProbeSource", "", ""))
    If $$$ISERR(sc) Do ..Unprepare()
    Quit sc
}

/// Takes away the function, puts every chased mark back and puts ^OcuDocket.State back as OnBeforeAllTests found it. The status is
/// Unprepare's.
Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Flow.ChaseOverdueShipmentsCase).ClearChased()
    Quit ..Unprepare()
}

/// Puts the executor's nodes and a stop of changes away before each test, and the nodes, the stop and every chased mark after it,
/// so that no test sees another's.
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
    Do ##class(OcuDocket.Test.Flow.ChaseOverdueShipmentsCase).ClearChased()
    If ##class(OcuDocket.Test.Flow.ChaseOverdueShipmentsCase).ChasedCount() '= 0 Quit $$$ERROR($$$GeneralError, "A shipment still holds a chased time after the test.")
    Quit $$$OK
}

/// Puts ^OcuDocket.State back, when the class copied it, and removes the function, when the class planted it. When the file was
/// there it then restarts the change item, so that its job, which may have loaded the package while the file was there (any command
/// that reached it during the class), no longer holds it: a job that loaded other package files than the ones on disk refuses every
/// later Python call, and the next class's Confirm or Approve would be refused. The status is an error when the file is still there
/// after the delete, else the restart's.
ClassMethod Unprepare() As %Status
{
    If $Get(^||ShortTodayChaseStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||ShortTodayChaseState
    }
    Kill ^||ShortTodayChaseState, ^||ShortTodayChaseStateTaken
    If '$Get(^||ShortTodayChasePlanted) Quit $$$OK
    Kill ^||ShortTodayChasePlanted
    Set path = ##class(%File).NormalizeFilename($SYSTEM.Util.ManagerDirectory() _ "python/" _ ..#ProbeFile)
    If '##class(%File).Exists(path) Quit $$$OK
    Do ##class(%File).Delete(path)
    If ##class(%File).Exists(path) Quit $$$ERROR($$$GeneralError, "The test-only function " _ path _ " could not be removed.")
    Quit ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
}

Method TestTheChaseOfEachOptionIsTheRowsFlaggedOverdue()
{
    Set part = ##class(OcuDocket.Test.Flow.ShortTodayListTest).FirstPart()
    If '$$$AssertTrue(part '= "", "the step 3 engine file names the part short today") Quit
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If '$$$AssertStatusOK(sc, "a context is loaded from the instance") Quit
    Set context.AsOf = ..#AsOf
    Set expectedCount = ..Figure(part, "overdue.shipments")
    Do $$$AssertTrue(expectedCount > 0, "expected/ names overdue shipments as of " _ ..#AsOf)

    Set args = ..ArgumentsOf(context)
    Do args.%Push(..#Kind)
    Do args.%Push(part)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:rows", args, .rowsAnswer)
    If '$$$AssertStatusOK(sc, "the instance works the rows") Quit
    If '$$$AssertTrue(rowsAnswer.found, "the plug-in returns the decision") Quit
    Kill flagged
    Set flaggedCount = 0, listed = 0
    Set iterator = rowsAnswer.rows.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If row.kind '= "row" Continue
        Set listed = listed + 1
        If row.cells.%Get(3).%Get("key") '= ..#OverdueKey Continue
        Set key = row.cells.%Get(0).text _ "|" _ row.cells.%Get(1).date _ "|" _ row.cells.%Get(2).count
        Set flagged(key) = $Get(flagged(key)) + 1
        Set flaggedCount = flaggedCount + 1
    }
    Do $$$AssertTrue(listed > flaggedCount, "a shipment on the way is listed that is not flagged overdue")
    Do $$$AssertEquals(flaggedCount, expectedCount, "the rows flag the overdue.shipments figure of expected/")

    For option = "by-revenue", "oldest-first" {
        Set args = ..ArgumentsOf(context)
        Do args.%Push(..#Kind)
        Do args.%Push(part)
        Do args.%Push(option)
        Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan", args, .planAnswer)
        If '$$$AssertStatusOK(sc, option _ ": the instance works the plan") Continue
        If '$$$AssertTrue(planAnswer.found, option _ ": the plug-in returns the decision") Continue
        Kill chased
        Set chasedCount = 0
        Set inner = planAnswer.plan.operations.%GetIterator()
        While inner.%GetNext(.place, .operation) {
            Set key = ..KeyOf(operation.uid, part)
            If '$$$AssertTrue(key '= "", option _ ": the operation names a shipment of the part on the way (" _ operation.uid _ ")") Continue
            Set chased(key) = $Get(chased(key)) + 1
            Set chasedCount = chasedCount + 1
        }
        Do $$$AssertEquals(chasedCount, expectedCount, option _ ": the plan chases the overdue.shipments figure of expected/")
        Do $$$AssertEquals(chasedCount, flaggedCount, option _ ": the plan chases as many shipments as the rows flag")
        Set key = ""
        For {
            Set key = $Order(flagged(key))
            If key = "" Quit
            Do $$$AssertEquals($Get(chased(key)), flagged(key), option _ ": the plan chases the flagged shipment " _ key)
        }
        Set key = ""
        For {
            Set key = $Order(chased(key))
            If key = "" Quit
            Do $$$AssertEquals($Get(flagged(key)), chased(key), option _ ": the chased shipment " _ key _ " is flagged")
        }
    }
}

Method TestAnAppliedPlanMarksExactlyTheOverdueShipmentsChased()
{
    Set chase = "OcuDocket.Test.Flow.ChaseOverdueShipmentsCase"
    Set part = ##class(OcuDocket.Test.Flow.ShortTodayListTest).FirstPart()
    If '$$$AssertTrue(part '= "", "the step 3 engine file names the part short today") Quit
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If '$$$AssertStatusOK(sc, "a context is loaded from the instance") Quit
    Set context.AsOf = ..#AsOf
    Set args = ..ArgumentsOf(context)
    Do args.%Push(part)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.zz_overdue_probe:overdue", args, .probe)
    If '$$$AssertStatusOK(sc, "the probe works the overdue shipments of the part") Quit
    Set count = ..Figure(part, "chased.shipments"), units = ..Figure(part, "chased.units")
    Do $$$AssertTrue(count > 0, "expected/ names chased shipments as of " _ ..#AsOf)
    Do $$$AssertEquals(probe.uids.%Size(), count, "the probe marks the chased.shipments figure of expected/ overdue")
    Do $$$AssertEquals(probe.units, units, "and holds the chased.units figure of expected/")
    Set args = ..ArgumentsOf(context)
    Do args.%Push(..#Kind)
    Do args.%Push(part)
    Do args.%Push("by-revenue")
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan", args, .planAnswer)
    If '$$$AssertStatusOK(sc, "the instance works the plan of by-revenue") Quit
    If '$$$AssertTrue(planAnswer.found, "the plug-in returns the decision") Quit
    Do $$$AssertEquals($ClassMethod(chase, "ChasedCount"), 0, "no shipment is chased before the plan is applied")
    Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(planAnswer.plan, ..#At, .result, .cause)
    Do $$$AssertStatusOK(sc, "the executor applies the plan" _ $Select($$$ISOK(sc): "", 1: " (" _ $Get(cause) _ ")"))
    Do $$$AssertEquals(result, "done", "the apply is done")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are not stopped")
    Kill wanted
    Set iterator = probe.uids.%GetIterator()
    While iterator.%GetNext(.index, .uid) {
        Set wanted(uid) = 1
    }
    Kill marked
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL")
    While rows.%Next() {
        Set marked(rows.%GetData(1)) = 1
    }
    Set uid = "", differs = 0, total = 0
    For {
        Set uid = $Order(marked(uid))
        If uid = "" Quit
        Set total = total + 1
        If '$Data(wanted(uid)) Set differs = differs + 1
    }
    Do $$$AssertEquals(total, count, "as many shipments carry a chased time as the chased.shipments figure")
    Do $$$AssertEquals(differs, 0, "and every one of them is a shipment the overdue rule marks")
    Set iterator = probe.uids.%GetIterator()
    While iterator.%GetNext(.index, .uid) {
        Do $$$AssertEquals($ClassMethod(chase, "ChasedSql", uid) _ "|" _ $ClassMethod(chase, "ChasedOf", uid), ..#At _ "|" _ ..#At, uid _ " holds the instant of the apply, as SQL and the data API read it")
    }
    Do $ClassMethod(chase, "ClearChased")
    Do $$$AssertEquals($ClassMethod(chase, "ChasedCount"), 0, "every mark is put back")
    Do $$$AssertEquals($ClassMethod(chase, "ChasedSql", probe.uids.%Get(0)) _ "|" _ $ClassMethod(chase, "ChasedOf", probe.uids.%Get(0)), "|", "and read back as none, by SQL and by the data API")
}

/// The arguments of a call of the bridge for the context: the dataset folder, the steps 0, 1, 2a and 3 (the instance's configuration
/// is not changed), the context and the readings. The kind and the subject follow.
ClassMethod ArgumentsOf(context As OcuDocket.Core.Context) As %DynamicArray
{
    Set args = ##class(OcuDocket.Flow.Recompute).Arguments(context)
    Do args.%Set(1, ["0", "1", "2a", "3"])
    Quit args
}

/// The figure of the kind's expected file as of the date of the class, for the part: short-today.<part in lower case>.<name>.
ClassMethod Figure(part As %String, name As %String) As %String
{
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(##class(OcuDocket.Core.Config).Dataset())
    Do args.%Push(..#AsOf)
    Do args.%Push([(..#Owner)])
    $$$ThrowOnError(##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found))
    Quit found.%Get(0).figures.%Get(..#Kind _ "." _ $ZConvert(part, "L") _ "." _ name)
}

/// The identity of a shipment as a row shows it, supplier name|ship date|units of the part, from the tables of the instance, or empty
/// when the shipment is not in them or carries none of the part.
ClassMethod KeyOf(uid As %String, part As %String) As %String
{
    Set found = ""
    Set statement = ##class(%SQL.Statement).%New()
    Set statement.%SelectMode = 1
    $$$ThrowOnError(statement.%Prepare("SELECT s.actualShipDate, p.name FROM SC_Data.SupplyShipment s LEFT JOIN SC_Data.Supplier p ON p.uid = s.supplierId WHERE s.uid = ?"))
    Set result = statement.%Execute(uid)
    $$$ThrowSQLIfError(result.%SQLCODE, result.%Message)
    If result.%Next() {
        Set shipped = $Extract(result.%GetData(1), 1, 10), supplier = result.%GetData(2)
        Set lines = ##class(%SQL.Statement).%New()
        $$$ThrowOnError(lines.%Prepare("SELECT SUM(quantityShipped) FROM SC_Data.SupplyShipmentLine WHERE supplyShipmentId = ? AND productId = ?"))
        Set sum = lines.%Execute(uid, part)
        $$$ThrowSQLIfError(sum.%SQLCODE, sum.%Message)
        If sum.%Next() {
            Set units = +sum.%GetData(1)
            If units > 0 Set found = supplier _ "|" _ shipped _ "|" _ units
        }
    }
    Quit found
}

}
