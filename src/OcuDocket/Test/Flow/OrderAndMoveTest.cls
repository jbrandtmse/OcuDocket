/// Pins, on a stack (tier 2), order short parts' full order and move suppliers' recommended move approved after each other, over the
/// supplied dataset as of the as-of date ListsCase sets (Friday, December 11, 2026), with the steps 0, 1, 2a and 3 on. It extends
/// OcuDocket.Test.Flow.StepThreeCase with the kind move suppliers and order short parts left open, and writes no record of a
/// decision: each plan is asked of the instance at the moment it is applied (OrderShortPartsPlanTest.PlanOf and
/// MoveSuppliersPlanTest.PlanOf, DecisionPlanCase's bridge call of ocudocket_io.recompute:plan) and applied through the executor
/// (ExecutorFixture, with no fault switch set), the AD-22 form; the press, the gate and the issue flow are pinned by each kind's
/// own plan test and by tier 3. Every expected figure is read from expected/ at run time, and what the stack's tables decide is read
/// through the test-only Python function planted in ocudocket_io (ProbeSource): the parts the lateness check of move suppliers finds
/// newly short, the value left with the unreliable suppliers, the lines on order with the supplier the engine chooses and the
/// lines move-short moves. The first test applies the full order and then move-short (A), puts every row back and checks the fresh
/// state again, then applies move-short and then the full order (B), and asserts for each end state that no part is newly short,
/// that the value left is the move-short.after figure, that the lines on order with the chosen supplier are the same set in both
/// orders and hold every line of the fresh state's move-short plan, that the plan asked after the full order names the row uids it
/// named before it, and that every apply is done. The second test applies the full order and serves the move suppliers candidate
/// the way the recompute works it on the stack (ocudocket_io.recompute:run) through OcuDocket.Flow.Shape.ItemOf, and asserts that
/// the reason of move-short starts with the catalog's newly-short text rendered with the first part the probe finds newly short,
/// its units and its day, and holds the value it moves and the value on order as dollars (DW-655). Every row a test changes is put
/// back (MoveSuppliersPlanTest.Revert, from the before-records of Remember, and OrderShortPartsPlanTest.ClearCreated), read back,
/// and again after every test. The class saves ^OcuDocket.State and merges it back after the last test. STACK ONLY, NEVER A
/// DEVELOPMENT SLOT: it writes the orders and lines of the dataset and puts them back.
Class OcuDocket.Test.Flow.OrderAndMoveTest Extends OcuDocket.Test.Flow.StepThreeCase
{

Parameter Kind = "move-suppliers";

Parameter KindUid = "move-suppliers__all";

/// The step 3 decision the class leaves open besides its own kind.
Parameter OpenKinds = "order-short-parts";

/// The records of the real decisions that a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 order-short-parts__all move-suppliers__all chase-overdue-shipments__all";

/// The real step 2a decision that a recompute raises, kept quiet by each test.
Parameter OtherKind = "shipping-rule";

Parameter OtherUid = "shipping-rule__all";

/// The instant the plans are applied at.
Parameter At = "2026-12-11T10:20:30Z";

/// The test-only Python function, below the instance's package.
Parameter ProbeFile = "ocudocket_io/zz_across_probe.py";

/// The test-only Python function: the rules core run again on the tables of the dataset as the recompute reads them. It returns
/// newShort (the parts that move suppliers' lateness check finds newly short, as [{part, day, units}]), atRisk (the value on
/// order with the unreliable suppliers, move-suppliers.money-at-risk of the kind's figures), chosen (the uids of the lines on order
/// whose purchase order's supplier is the supplier the engine chooses) and moved (the uids of the lines that move-short moves). It
/// adds nothing to the engine.
XData ProbeSource [ MimeType = text/plain ]
{
    from ocudocket.engine import deliveries, ordering
    from ocudocket.kinds import move_suppliers, stop_buying
    from ocudocket_io import manifest, tables


    def rules(dataset_folder, steps, context, readings=None):
        read = tables.read(manifest.load(dataset_folder), tables._iris_query)
        worked = move_suppliers._worked(read, context)
        shipments = deliveries.supply_shipments(read)
        chosen = ordering.supplier_choice(deliveries.on_time_share(shipments, deliveries.suppliers(read)))
        orders = stop_buying._orders(read)
        lines = deliveries.on_order(deliveries.purchase_orders(read), deliveries.purchase_order_lines(read), shipments)
        return {
            "newShort": [] if worked is None else [{"part": one["part"], "day": one["day"], "units": int(one["units"])} for one in worked["lateness"]["new"]],
            "atRisk": move_suppliers.figures(read, context).get(move_suppliers.KIND + ".money-at-risk", "0.00"),
            "chosen": sorted(line["uid"] for line in lines if orders[line["order"]]["supplier"] == chosen),
            "moved": [] if worked is None else sorted(worked["moves"][move_suppliers.MOVE_SHORT]),
        }
}

/// Plants the function first, before the process calls Python (a process that loaded the package before the file appeared refuses
/// every later call), then ShippingRuleCase's preparation. A node notes the plant, and a node notes that ^OcuDocket.State was
/// copied (the copy may be empty), so that Unprepare takes the file away and puts the state back.
Method OnBeforeAllTests() As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit ##super()
    Kill ^||OrderAndMoveState
    Merge ^||OrderAndMoveState = ^OcuDocket.State
    Set ^||OrderAndMoveStateTaken = 1
    Set ^||OrderAndMovePlanted = 1
    Set sc = ##class(OcuDocket.Test.Rules.BridgeTest).WriteFile(..#ProbeFile, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ProbeSource", "", ""))
    If $$$ISERR(sc) {
        Do ..Unprepare()
        Quit sc
    }
    Set sc = ##super()
    If $$$ISERR(sc) || ('..Ready) {
        Set sc = $$$ADDSC(sc, ..Unprepare())
        Set ..Ready = 0
    }
    Quit sc
}

/// The base's own teardown first, then takes away what the class planted and puts ^OcuDocket.State back. The status holds the base's
/// error and Unprepare's.
Method OnAfterAllTests() As %Status
{
    Set sc = ##super()
    Set restart = $$$OK
    If $Get(^||OrderAndMovePlanted) Set restart = ..Unprepare()
    Quit $$$ADDSC(sc, restart)
}

/// Removes the function and, when it was there, restarts the change item so that its job, which may have loaded the package while the
/// function was there, no longer holds it (a job that loaded other package files than the ones on disk refuses every later Python
/// call: the next class's Confirm or Approve would be refused), then puts ^OcuDocket.State back as OnBeforeAllTests found it, also
/// when it held no node. The status is an error when the file is still there after the delete, else the restart's.
ClassMethod Unprepare() As %Status
{
    Set sc = $$$OK
    Set path = ##class(%File).NormalizeFilename($SYSTEM.Util.ManagerDirectory() _ "python/" _ ..#ProbeFile)
    If ##class(%File).Exists(path) {
        Do ##class(%File).Delete(path)
        If ##class(%File).Exists(path) {
            Set sc = $$$ERROR($$$GeneralError, "The test-only function " _ path _ " could not be removed.")
        } Else {
            Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
        }
    }
    If $Get(^||OrderAndMoveStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||OrderAndMoveState
    }
    Kill ^||OrderAndMoveState, ^||OrderAndMoveStateTaken, ^||OrderAndMovePlanted
    Quit sc
}

/// The test nodes are empty and the real shipping rule decision is quiet, before each test (the other step 3 decisions and jobs
/// are StepThreeCase's).
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped")
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#OtherUid, ..#OtherKind)
    Quit sc
}

/// Puts every row the test changed back, also when it failed, then the base's own. The status is the put-back's error (PutBack), or
/// the base's.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ..Ready Set sc = ..PutBack()
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped")
    Set rest = ##super(testname)
    Quit $Select($$$ISERR(sc): sc, 1: rest)
}

/// Puts the rows that the applied plans changed back (MoveSuppliersPlanTest.Revert), then deletes the rows they created
/// (OrderShortPartsPlanTest.ClearCreated) and reads both back. While a noted row is not put back, nothing is deleted (an order
/// takes its lines with it, and a moved line may sit in a created order). The status is an error naming what is left.
ClassMethod PutBack() As %Status
{
    Do ##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).Revert()
    Set noted = ##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).Noted()
    If noted Quit $$$ERROR($$$GeneralError, noted _ " row(s) the plans changed could not be put back; the created rows are left as they are.")
    Do ##class(OcuDocket.Test.Flow.OrderShortPartsPlanTest).ClearCreated()
    Set left = ##class(OcuDocket.Test.Flow.OrderShortPartsPlanTest).CreatedCount("PurchaseOrder") + ##class(OcuDocket.Test.Flow.OrderShortPartsPlanTest).CreatedCount("PurchaseOrderLine")
    If left Quit $$$ERROR($$$GeneralError, left _ " created order(s) and line(s) are still there after the put-back.")
    Quit $$$OK
}

/// The figure of the kind's file: move-suppliers.<name> (MoveSuppliersListTest's).
ClassMethod Figure(name As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Figure(name)
}

/// A money figure as the screen writes it (MoveSuppliersListTest's).
ClassMethod Dollars(value As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Dollars(value)
}

/// The probe's answer for the tables the stack holds now, as the instance's context gives them.
ClassMethod Probe(Output answer As %DynamicObject) As %Status
{
    Set answer = ""
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit sc
    Quit ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.zz_across_probe:rules", ##class(OcuDocket.Flow.Recompute).Arguments(context), .answer)
}

/// The elements of the array of texts, joined by a space.
ClassMethod Joined(array As %DynamicArray) As %String
{
    Set text = ""
    Set iterator = array.%GetIterator()
    While iterator.%GetNext(.index, .value) {
        Set text = text _ $Select(text = "": "", 1: " ") _ value
    }
    Quit text
}

/// The uids of the rows of the plan, in order, joined by a space.
ClassMethod UidsOf(plan As %DynamicObject) As %String
{
    Set text = ""
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set text = text _ $Select(text = "": "", 1: " ") _ row.uid
    }
    Quit text
}

/// The number of uids of wanted that chosen does not hold.
ClassMethod Missing(chosen As %DynamicArray, wanted As %DynamicArray) As %Integer
{
    Kill have
    Set iterator = chosen.%GetIterator()
    While iterator.%GetNext(.index, .uid) {
        Set have(uid) = 1
    }
    Set missing = 0
    Set iterator = wanted.%GetIterator()
    While iterator.%GetNext(.index, .uid) {
        If '$Data(have(uid)) Set missing = missing + 1
    }
    Quit missing
}

/// Asks the class's plan of the option now, notes its rows for the put-back (MoveSuppliersPlanTest.Remember) and applies it through
/// the executor fixture with no fault switch set. The plan is empty when it was not asked. The asserts say that the plan is
/// returned and that the apply is done.
Method ApplyNow(class As %String, option As %String, label As %String, Output plan As %DynamicObject)
{
    Set plan = ""
    Set sc = $ClassMethod(class, "PlanOf", option, .answer)
    If '$$$AssertStatusOK(sc, label _ ": the instance works the plan of " _ option) Quit
    If '$$$AssertTrue(answer.found, label _ ": the plug-in returns the decision") Quit
    Set plan = answer.plan
    Do ##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).Remember(plan)
    Kill ^OcuDocket.Test("executor")
    Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(plan, ..#At, .result, .cause)
    Do $$$AssertStatusOK(sc, label _ ": the executor applies the plan of " _ option _ $Select($$$ISOK(sc): "", 1: " (" _ $Get(cause) _ ")"))
    Do $$$AssertEquals($Get(result), "done", label _ ": the apply is done")
}

/// Asserts that each step 3 uid of QuietFixture.StepThreeUids whose kind the class does not leave open reads withdrawn while the
/// test runs, and that the ones it leaves open hold no record (the test raises none).
Method AssertQuiet()
{
    Set open = " " _ ..#Kind _ " " _ ..#OpenKinds _ " "
    Set uids = $Parameter("OcuDocket.Test.Flow.QuietFixture", "StepThreeUids")
    For place = 1:1:$Length(uids, " ") {
        Set uid = $Piece(uids, " ", place)
        Set quiet = (open '[ (" " _ $Piece(uid, "__", 1) _ " "))
        Do $$$AssertEquals(..StateOf(uid), $Select(quiet: "withdrawn", 1: ""), uid _ $Select(quiet: " is quiet", 1: " is left open and holds no record"))
    }
}

/// Asserts what every state that has the move applied holds: no part is newly short and the value left with the unreliable
/// suppliers is the move-short.after figure of the kind's file.
Method AssertMoved(state As %DynamicObject, label As %String)
{
    Do $$$AssertEquals(state.newShort.%Size(), 0, label _ ": the lateness check finds no newly short part")
    Do $$$AssertEquals(state.atRisk, ..Figure("move-short.after"), label _ ": the value left with the unreliable suppliers is move-short.after")
}

/// Puts the rows back and asserts, as read back, that the fresh state is back: every row of the fresh move-short plan reads as it
/// did, no row of the full order is left, the probe reads what it read, and the plan of move-short names the same row uids.
Method AssertFresh(label As %String, plan As %DynamicObject, ByRef canons, freshChosen As %String, freshUids As %String)
{
    Do $$$AssertStatusOK(..PutBack(), label _ ": every row is put back, and no created row is left")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).Differing(plan, .canons), 0, label _ ": every row the plan of move-short names reads as it did")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.OrderShortPartsPlanTest).CreatedCount("PurchaseOrder") _ "|" _ ##class(OcuDocket.Test.Flow.OrderShortPartsPlanTest).CreatedCount("PurchaseOrderLine"), "0|0", label _ ": no row of the full order is left")
    Set sc = ..Probe(.state)
    If '$$$AssertStatusOK(sc, label _ ": the probe works the tables") Quit
    Do $$$AssertEquals(state.newShort.%Size() _ "|" _ state.atRisk _ "|" _ ..Joined(state.chosen), "0|" _ ..Figure("money-at-risk") _ "|" _ freshChosen, label _ ": the probe reads what it read on the fresh state")
    Set sc = ##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).PlanOf("move-short", .answer)
    If $$$AssertStatusOK(sc, label _ ": the instance works the plan of move-short") && $$$AssertTrue(answer.found, label _ ": the plug-in returns the decision") {
        Do $$$AssertEquals(..UidsOf(answer.plan), freshUids, label _ ": the plan of move-short names the row uids it named on the fresh state")
    }
}

Method TestBothOrdersOfApprovalEndWithTheSameLinesWithTheChosenSupplierTheSameValueLeftAndNoNewShortPart()
{
    If '..Guard() Quit
    Do ..AssertQuiet()
    Set orderClass = "OcuDocket.Test.Flow.OrderShortPartsPlanTest", moveClass = "OcuDocket.Test.Flow.MoveSuppliersPlanTest"
    Set sc = ..Probe(.fresh)
    If '$$$AssertStatusOK(sc, "F: the probe works the tables") Quit
    Do $$$AssertEquals(fresh.newShort.%Size() _ "|" _ fresh.atRisk, "0|" _ ..Figure("money-at-risk"), "F: no part is newly short, and the value on order with the unreliable suppliers is the money at risk of the file")
    Do $$$AssertTrue(fresh.moved.%Size() > 0, "F: move-short moves lines")
    Set freshChosen = ..Joined(fresh.chosen)
    Set sc = $ClassMethod(moveClass, "PlanOf", "move-short", .answer)
    If '$$$AssertStatusOK(sc, "F: the instance works the plan of move-short") Quit
    If '$$$AssertTrue(answer.found, "F: the plug-in returns the decision") Quit
    Set freshPlan = answer.plan, freshUids = ..UidsOf(freshPlan)
    Do ##class(OcuDocket.Test.Flow.MoveSuppliersPlanTest).Canons(freshPlan, .canons)

    Do ..ApplyNow(orderClass, "full-order", "A1", .created)
    Set sc = ..Probe(.afterOrder)
    If $$$AssertStatusOK(sc, "A1: the probe works the tables") {
        Do $$$AssertTrue(afterOrder.newShort.%Size() > 0, "A1: the lateness check finds a newly short part after the full order")
    }
    Do ..ApplyNow(moveClass, "move-short", "A2", .moved)
    Do $$$AssertEquals($Select($IsObject(moved): ..UidsOf(moved), 1: ""), freshUids, "A2: the plan of move-short asked after the full order names the row uids of the fresh state")
    Set sc = ..Probe(.orderThenMove)
    Set orderFirst = ""
    If $$$AssertStatusOK(sc, "A2: the probe works the tables") {
        Do ..AssertMoved(orderThenMove, "A2")
        Set orderFirst = ..Joined(orderThenMove.chosen)
        Do $$$AssertEquals(..Missing(orderThenMove.chosen, fresh.moved), 0, "A2: the lines with the chosen supplier hold every line of the fresh move-short plan")
    }
    Do ..AssertFresh("after A", freshPlan, .canons, freshChosen, freshUids)

    Do ..ApplyNow(moveClass, "move-short", "B1", .movedFirst)
    Set sc = ..Probe(.onlyMoved)
    If $$$AssertStatusOK(sc, "B1: the probe works the tables") {
        Do ..AssertMoved(onlyMoved, "B1")
    }
    Do ..ApplyNow(orderClass, "full-order", "B2", .orderedAfter)
    Set sc = ..Probe(.moveThenOrder)
    Set moveFirst = ""
    If $$$AssertStatusOK(sc, "B2: the probe works the tables") {
        Do ..AssertMoved(moveThenOrder, "B2")
        Set moveFirst = ..Joined(moveThenOrder.chosen)
        Do $$$AssertEquals(..Missing(moveThenOrder.chosen, fresh.moved), 0, "B2: the lines with the chosen supplier hold every line of the fresh move-short plan")
    }
    Do $$$AssertTrue((orderFirst '= "") && (orderFirst = moveFirst), "the lines on order with the chosen supplier are the same set in both orders")
    Do ..AssertFresh("after B", freshPlan, .canons, freshChosen, freshUids)
}

Method TestInTheFullOrderFirstStateTheReasonOfMoveShortServedByTheShapeNamesTheNewlyShortPartItsUnitsAndDay()
{
    If '..Guard() Quit
    Do ..AssertQuiet()
    Do ..ApplyNow("OcuDocket.Test.Flow.OrderShortPartsPlanTest", "full-order", "A1", .plan)
    If '$IsObject(plan) Quit
    Set sc = ..Probe(.state)
    If '$$$AssertStatusOK(sc, "A1: the probe works the tables") Quit
    If '$$$AssertTrue(state.newShort.%Size() > 0, "A1: the lateness check finds a newly short part") Quit
    Set first = state.newShort.%Get(0)
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If '$$$AssertStatusOK(sc, "a context is loaded from the instance") Quit
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:run", ##class(OcuDocket.Flow.Recompute).Arguments(context), .result)
    If '$$$AssertStatusOK(sc, "the instance works the recompute") Quit
    Set candidate = ""
    Set iterator = result.candidates.%GetIterator()
    While iterator.%GetNext(.index, .each) {
        If each.uid = ..#KindUid Set candidate = each
    }
    If '$$$AssertTrue($IsObject(candidate), "the recompute returns the move suppliers candidate") Quit
    Set row = {"uid": (candidate.uid), "kind": (candidate.kind), "subject": (candidate.subject), "state": "open", "issueUid": "", "listedAt": ""}
    Do row.%Set("detail", candidate.fields.detail, "string")
    Set item = ""
    Try {
        Set item = ##class(OcuDocket.Flow.Shape).ItemOf(row, context)
    } Catch ex {
        Do $$$AssertTrue(0, "the shape serves the candidate: " _ ex.DisplayString())
    }
    If '$$$AssertTrue($IsObject(item), "the shape serves the candidate as an item") Quit
    Set option = ..OptionOf(item, "move-short")
    If '$$$AssertTrue($IsObject(option), "the item holds move-short") Quit
    Set words = ..Text(..#Kind _ "." _ $ZConvert(first.part, "L") _ $Select(first.units = 1: ".one", 1: ".many"))
    Set wanted = ##class(OcuDocket.Text.Renderer).Render(..#Kind _ ".reason.newly-short", {"newUnits": (##class(OcuDocket.Text.Formatter).Number(first.units)), "newPart": (words), "newDay": (##class(OcuDocket.Text.Formatter).Date(first.day))})
    Do $$$AssertTrue(wanted '= "", "the catalog's newly-short text renders: " _ wanted)
    Do $$$AssertEquals($Extract(option.reason, 1, $Length(wanted)), wanted, "the reason of move-short starts with the newly-short text: " _ option.reason)
    Do $$$AssertTrue(option.reason [ ..Dollars(..Figure("move-short.value")), "the reason holds the value move-short moves")
    Do $$$AssertTrue(option.reason [ ..Dollars(..Figure("money-at-risk")), "and the value on order with the unreliable suppliers")
}

}
