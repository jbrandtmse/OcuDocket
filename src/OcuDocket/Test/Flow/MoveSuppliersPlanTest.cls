/// Pins the plan of the move suppliers decision (kind move-suppliers, python/ocudocket/kinds/move_suppliers.py) and its Approve on a
/// stack, over the real plug-in and the supplied dataset the install loaded, as of the date ListsCase sets (Friday, December 11,
/// 2026), with the steps 0, 1, 2a and 3 on (the declarations run after them, so that the kind's issue KPI and the setting's record
/// exist). It extends OcuDocket.Test.Flow.DecisionPlanCase (the plan, press and approve helpers it shares with StopBuyingPlanTest and
/// ShortTodayPlanTest) with the kind set to move suppliers, writes the decision's record (Raise) and puts everything back, as
/// MoveSuppliersListTest does, whose figures, texts and dollars it reads (the figures are those of expected/). The other decisions
/// that the same recompute raises are kept quiet (QuietUids). The tests: (a) the plan of each option, asked of the instance, holds
/// the operations of the story (the order rows first, then the line rows, each naming a row the data API holds, and no line row
/// leaves its order under a changed supplier); (b) an Approve of move-short is applied, every sent value reads back through the data
/// API and through SQL, over every purchase order line (one SQL snapshot before and after) only the lines of the orders the plan
/// names and the lines it names changed supplier and order, and the parts, quantities, statuses, values, line numbers and effective
/// dates did not, the instance then plans move-all with the amount of move-short.after, the entry is done with the result sentence
/// and the effect line before and after, and the candidate is settled and stays settled after a recompute; (c) an Approve of
/// move-short whose call 9 fails, and one whose call 9 commits and is then answered with an error, are failed with every row back as
/// it was (the data API and SQL), the journal as it was, changes not stopped, the entry failed and the candidate failed with the
/// cause action; (d) the move-all plan through the executor fixture with a fault at its middle row and at its last row leaves all
/// 50 orders as they were; (e) the served decision asks first for move-all, with its agree label, and not for move-short, and an
/// Approve of move-all is applied and leaves no decision for the instance to plan; (f) an Approve of keep calls no executor and
/// says that nothing was changed, and one whose decision the plug-in no longer returns fails like any option and moves nothing
/// (DecisionPlanCase.ApproveGone); (g) a press whose amount shown differs, and one whose plan the plug-in refuses because a line has
/// no order to go to, fail with no executor call and no changed row; (h) a row of the plan that names a supplier or an order the
/// product does not hold is refused before any call. (i) an Approve of either option leaves every
/// supplier's delivery record alone (DW-628): with the product's own synchronization (SC.Core.Tasks.SynchCube) run before the
/// baseline and again after the Approve, the tile and the values of the on-time KPI (OnTimeTest.Tile and Values) and the product's
/// own SupplyShipmentCube read the same, every shipment and every shipment line is the same row (by uid, over every column), as
/// supplied and with one shipment on the way, of an order the plan changes, recorded as delivered first (its arrival is put back to
/// null). The cube is read only through cells that hold no wall clock: each supplier's shipments on the way and delivered, and its
/// delivered shipments by status against the requested arrival. The status of a shipment with no arrival is measured against the
/// current time, so no cell compared here holds such a row. The product's synchronization takes the delivered shipment into the
/// cube as one fewer on the way, one more delivered and one more delivered on time for its supplier, and every other cell the same
/// (ProductCube, Bumped); (j) a press leaves no analysis of the decision's issue uncompleted before or after the Approve (Press ends the
/// analysis, DecisionPlanCase). The Approve is a test-only subclass of OcuDocket.Flow.Approve (CommandSource) that names
/// the two fixtures and does not wait for a product issue (the issue's analysis has ended before the press) and asks the plug-in for a subject it does not return while the switch ^OcuDocket.Test("gone") is set. Every row a test changes
/// is put back by the test (Revert, from the before-records of Remember) and read back, and again by the class's own clean-up. STACK ONLY, NEVER A DEVELOPMENT SLOT: it
/// writes the decision's record, press records and log entries, and applies plans to the orders and lines of the dataset. The class
/// ends with ^OcuDocket.State as it found it, an empty one included.
Class OcuDocket.Test.Flow.MoveSuppliersPlanTest Extends OcuDocket.Test.Flow.DecisionPlanCase
{

Parameter Kind = "move-suppliers";

Parameter KindUid = "move-suppliers__all";

/// The steps that are on while a test runs.
Parameter Steps = "0 1 2a 3";

/// A class that does not assert on the stop buying decision keeps it quiet.
Parameter QuietStopBuying As BOOLEAN = 1;

/// The test-only command: Approve with the fixtures below.
Parameter Command = "OcuDocket.Test.Flow.ZzMoveSuppliersCommand";

/// The records of the real decisions that a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 order-short-parts__all move-suppliers__all";

/// The uids of the other decisions that the same recompute raises, each kept quiet by every test (a QuietFixture record, its kind
/// being the part of the uid before the two underscores). DecisionPlanCase also quiets every other step 3 decision and job
/// (QuietFixture.StepThreeUids, where a later step 3 kind is one more entry).
Parameter QuietUids = "shipping-rule__all short-today__PART001 order-short-parts__all";

/// The person the tests press as.
Parameter Who = "Zz MoveSuppliers Sam";

/// The instant the plans are applied at.
Parameter At = "2026-12-11T10:20:30Z";

/// The number of rows of the plan of move-short, of which the first six are orders; and of move-all, which are all orders.
Parameter ShortRows = 12;

Parameter ShortOrders = 6;

Parameter AllRows = 50;

/// The call that the fault tests make fail.
Parameter FaultCall = 9;

/// The supplier shipments and shipment lines of the supplied dataset.
Parameter Shipments = 1777;

Parameter ShipmentLines = 2786;

/// Approve with the executor's fault seam, the candidate writer's fault seam and no wait for a product issue (the issue's
/// analysis has ended before the press: DecisionPlanCase.Press ends it, and its issue is closed), and a Recheck that asks the plug-in
/// for a subject it does not return while the switch ^OcuDocket.Test("gone") is set (DecisionPlanCase.GoneOf).
XData CommandSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Approve
    {
    Parameter Step = "@STEP@";
    Parameter Executor = "OcuDocket.Test.Flow.ExecutorFixture";
    Parameter Writer = "OcuDocket.Test.Flow.WriterFixture";
    Method AwaitAction(issueUid As %String)
    {
    }
    Method Recheck(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, record As %DynamicObject, Output item As %DynamicObject, Output option As %DynamicObject, Output plan As %DynamicObject, Output recordOfPlan As %DynamicObject) As %String
    {
        Quit ##super(context, press, ##class(OcuDocket.Test.Flow.DecisionPlanCase).GoneOf(record), .item, .option, .plan, .recordOfPlan)
    }
    }
}

/// Notes whether the product holds the kind's issue KPI and the setting's record, then ShippingRuleCase's preparation, then runs the
/// declarations with the steps on, then the command class. A flag notes that ^OcuDocket.State was copied (the copy may be empty), so
/// that Unprepare puts it back.
Method OnBeforeAllTests() As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit ##super()
    Kill ^||MoveSuppliersPlanState, ^||MoveSuppliersPlanKpi, ^||MoveSuppliersPlanSetting, ^||MoveSuppliersPlanBefore
    Merge ^||MoveSuppliersPlanState = ^OcuDocket.State
    Set ^||MoveSuppliersPlanStateTaken = 1
    Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.MoveSuppliersKpi).KpiNameOf())
    If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||MoveSuppliersPlanKpi = 1
    If ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Setting() = "<not-found>" Set ^||MoveSuppliersPlanSetting = 1
    Set sc = ##super()
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    If $$$ISOK(sc) && ..Ready {
        Set fixture = "OcuDocket.Test.Core.ClassFixture"
        Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a"))
    }
    If $$$ISERR(sc) || ('..Ready) {
        Do ..Clean()
        Do ..Restore()
        Do ..Unprepare()
        Set ..Ready = 0
    }
    Quit sc
}

/// ShippingRuleCase's own teardown first, then takes away what the class made and puts ^OcuDocket.State back as the class found it.
Method OnAfterAllTests() As %Status
{
    Set sc = ##super()
    Do ..Unprepare()
    Quit sc
}

/// Removes the command class and puts ^OcuDocket.State back as OnBeforeAllTests found it, also when it held no node.
ClassMethod Unprepare()
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Command)
    If $Get(^||MoveSuppliersPlanStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||MoveSuppliersPlanState
    }
    Kill ^||MoveSuppliersPlanState, ^||MoveSuppliersPlanStateTaken
}

/// Removes the kind's issue KPI and the setting's record only when the product did not hold them before the class ran, then
/// ShippingRuleCase's restore.
ClassMethod Restore()
{
    If $Get(^||MoveSuppliersPlanKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.MoveSuppliersKpi).KpiNameOf())
    If $Get(^||MoveSuppliersPlanSetting) Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Test.Flow.MoveSuppliersListTest).SettingPath(), "unreliable-share")
    Kill ^||MoveSuppliersPlanKpi, ^||MoveSuppliersPlanSetting
    Do ##super()
}

/// The test nodes are empty and the other real decisions are quiet, before each test; the reconciles the test queues are counted from
/// here (OnAfterOneTest settles them).
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test
    Set ^||MoveSuppliersPlanMark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set sc = ##super(testname)
    If $$$ISERR(sc) || '..Ready Quit sc
    For place = 1:1:$Length(..#QuietUids, " ") {
        Set uid = $Piece(..#QuietUids, " ", place)
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(uid, $Piece(uid, "__", 1))
    }
    Quit sc
}

/// Waits for the reconciles the test queued (each applied Approve queues one), so that the next test starts with an idle change
/// item, then ShippingRuleCase's own.
Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(+$Get(^||MoveSuppliersPlanMark))
    Kill ^||MoveSuppliersPlanMark
    Quit ##super(testname)
}

/// ShippingRuleCase's clean, the issues of the kind's KPI, the rows a test changed put back from the before-records (Revert), and the
/// press records, the log entries and the action nodes the Approve of a test left.
ClassMethod Clean()
{
    Do ##super()
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.MoveSuppliersKpi).KpiNameOf())
    Do ..Revert()
    Kill ^||MoveSuppliersPlanSnap
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who %STARTSWITH ?", "Zz MoveSuppliers")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who %STARTSWITH ?", "Zz MoveSuppliers")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// The supplier the lines go to, from the step 3 engine file.
ClassMethod Chosen() As %String
{
    Quit ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Figures("step-3-engine").%Get("supplier-choice.supplier")
}

/// The figure of the kind's file: move-suppliers.<name>.
ClassMethod Figure(name As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Figure(name)
}

/// A money as the screen writes it.
ClassMethod Dollars(value As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Dollars(value)
}

/// The catalog's text of the key.
ClassMethod Text(key As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Text(key)
}

/// The name of the supplier the lines go to, as the catalog holds it.
ClassMethod ChosenName() As %String
{
    Quit ..Text("move-suppliers." _ $ZConvert(..Chosen(), "L") _ ".name")
}

/// The result sentence of the option, as the catalog says it for the figures of the files: the lines, units and value moved and the
/// supplier that is now the supplier.
ClassMethod Sentence(optionId As %String) As %String
{
    Set lines = ..Figure(optionId _ ".lines")
    Quit "You moved " _ lines _ $Select(lines = 1: " line", 1: " lines") _ ": " _ $FNumber(..Figure(optionId _ ".units"), ",") _ " units, " _ ..Dollars(..Figure(optionId _ ".value")) _ ". " _ ..ChosenName() _ " is now the supplier."
}

/// The number of rows the change journal holds (StopBuyingPlanTest's).
ClassMethod JournalRows() As %Integer
{
    Quit ##class(OcuDocket.Test.Flow.StopBuyingPlanTest).JournalRows()
}

/// The record of each row the plan sets, as the data API holds it now, in canons by place (StopBuyingPlanTest's).
ClassMethod Canons(plan As %DynamicObject, Output canons, Output missing As %Integer)
{
    Do ##class(OcuDocket.Test.Flow.StopBuyingPlanTest).Canons(plan, .canons, .missing)
}

/// The number of rows of the plan whose record now differs from the canons read before (StopBuyingPlanTest's).
ClassMethod Differing(plan As %DynamicObject, ByRef before) As %Integer
{
    Quit ##class(OcuDocket.Test.Flow.StopBuyingPlanTest).Differing(plan, .before)
}

/// Notes, for each row the plan sets, the value of each field the row sends as the data API holds it now (an empty text for a field
/// that is null or not there), unless the row's field is already noted. Revert puts the noted values back.
ClassMethod Remember(plan As %DynamicObject)
{
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.place, .row) {
        Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf(row.object), row.uid, .record)
        If $$$ISERR(sc) Continue
        Set names = row.values.%GetIterator()
        While names.%GetNext(.name, .sent) {
            If $Data(^||MoveSuppliersPlanBefore(row.object, row.uid, name)) Continue
            Set ^||MoveSuppliersPlanBefore(row.object, row.uid, name) = $Case(record.%GetTypeOf(name), "null": "", "unassigned": "", : record.%Get(name))
        }
    }
}

/// Puts every noted field back through the data API (an empty text as null) and forgets the rows it put back.
ClassMethod Revert()
{
    Set object = ""
    For {
        Set object = $Order(^||MoveSuppliersPlanBefore(object))
        If object = "" Quit
        Set uid = ""
        For {
            Set uid = $Order(^||MoveSuppliersPlanBefore(object, uid))
            If uid = "" Quit
            Set changes = {}
            Set field = ""
            For {
                Set field = $Order(^||MoveSuppliersPlanBefore(object, uid, field), 1, value)
                If field = "" Quit
                If value = "" {
                    Do changes.%Set(field, "", "null")
                } Else {
                    Do changes.%Set(field, value, "string")
                }
            }
            Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf(object), uid, changes)
            If $$$ISOK(sc) Kill ^||MoveSuppliersPlanBefore(object, uid)
        }
    }
}

/// The number of noted rows that Revert has not put back.
ClassMethod Noted() As %Integer
{
    Set count = 0, object = ""
    For {
        Set object = $Order(^||MoveSuppliersPlanBefore(object))
        If object = "" Quit
        Set uid = ""
        For {
            Set uid = $Order(^||MoveSuppliersPlanBefore(object, uid))
            If uid = "" Quit
            Set count = count + 1
        }
    }
    Quit count
}

/// The values the row of the object holds as SQL reads them: the supplier of an order, the order of a line and the date part of the
/// two requested dates of a line. An empty object when there is no row.
ClassMethod SqlValues(object As %String, uid As %String) As %DynamicObject
{
    Set found = {}
    If object = "PurchaseOrder" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT supplierId FROM SC_Data.PurchaseOrder WHERE uid = ?", uid)
        If result.%Next() Do found.%Set("supplierId", result.%GetData(1))
    } Else {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT purchaseOrderId, requestedShipDate, requestedDeliveryDate FROM SC_Data.PurchaseOrderLine WHERE uid = ?", uid)
        If result.%Next() {
            Do found.%Set("purchaseOrderId", result.%GetData(1))
            Do found.%Set("requestedShipDate", $Extract(result.%GetData(2), 1, 10))
            Do found.%Set("requestedDeliveryDate", $Extract(result.%GetData(3), 1, 10))
        }
    }
    Quit found
}

/// The number of values the plan sends that the data API does not read back as sent (viaApi) and that SQL does not read back as
/// sent (viaSql, a date compared by its date part), and the number of values it sends (sent).
ClassMethod Mismatches(plan As %DynamicObject, Output viaApi As %Integer, Output viaSql As %Integer, Output sent As %Integer)
{
    Set viaApi = 0, viaSql = 0, sent = 0
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.place, .row) {
        Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf(row.object), row.uid, .record)
        Set sql = ..SqlValues(row.object, row.uid)
        Set names = row.values.%GetIterator()
        While names.%GetNext(.name, .value) {
            Set sent = sent + 1
            Set date = (name [ "Date")
            Set got = $Select($$$ISOK(sc): record.%Get(name), 1: "(absent)")
            If $Select(date: $Extract(got, 1, 19), 1: got) '= $Select(date: $Extract(value, 1, 19), 1: value) Set viaApi = viaApi + 1
            If sql.%Get(name) '= $Select(date: $Extract(value, 1, 10), 1: value) Set viaSql = viaSql + 1
        }
    }
}

/// Reads every purchase order line with its order into ^||MoveSuppliersPlanSnap(phase, ...) by one constant SQL statement: the order
/// and the supplier of the line, and the rest (part, quantity, status, line number, value and the two requested dates that the line
/// has, its own else its order's, as the date part). The number of lines read.
ClassMethod Snapshot(phase As %String) As %Integer
{
    Kill ^||MoveSuppliersPlanSnap(phase)
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT l.uid, l.purchaseOrderId, o.supplierId, l.productId, l.quantity, l.status, l.lineNumber, l.value, l.requestedShipDate, l.requestedDeliveryDate, o.requestedShipDate, o.requestedDeliveryDate FROM SC_Data.PurchaseOrderLine AS l JOIN SC_Data.PurchaseOrder AS o ON l.purchaseOrderId = o.uid")
    Set count = 0
    While result.%Next() {
        Set ship = $Select(result.%GetData(9) '= "": result.%GetData(9), 1: result.%GetData(11))
        Set delivery = $Select(result.%GetData(10) '= "": result.%GetData(10), 1: result.%GetData(12))
        Set uid = result.%GetData(1)
        Set ^||MoveSuppliersPlanSnap(phase, "own", uid) = result.%GetData(2) _ "|" _ result.%GetData(3)
        Set ^||MoveSuppliersPlanSnap(phase, "rest", uid) = result.%GetData(4) _ "|" _ result.%GetData(5) _ "|" _ result.%GetData(6) _ "|" _ result.%GetData(7) _ "|" _ result.%GetData(8) _ "|" _ $Extract(ship, 1, 10) _ "|" _ $Extract(delivery, 1, 10)
        Set count = count + 1
    }
    Quit count
}

/// The uids of the lines that the plan changes the supplier of: the lines of every order it sets, and the lines it sets, as
/// named(uid). Worked before the plan is applied.
ClassMethod Named(plan As %DynamicObject, Output named)
{
    Kill named
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.place, .row) {
        If row.object = "PurchaseOrderLine" {
            Set named(row.uid) = 1
            Continue
        }
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.PurchaseOrderLine WHERE purchaseOrderId = ?", row.uid)
        While result.%Next() {
            Set named(result.%GetData(1)) = 1
        }
    }
}

/// The lines whose order or supplier differs between the snapshots of the two phases (changed), the number of lines that are not
/// named but changed (outside), the number of lines whose part, quantity, status, line number, value or effective dates differ
/// (others) and the number of changed lines whose supplier is not the chosen one (notChosen). The number of lines that changed.
ClassMethod Compared(ByRef named, Output outside As %Integer, Output others As %Integer, Output notChosen As %Integer) As %Integer
{
    Set changed = 0, outside = 0, others = 0, notChosen = 0
    Set uid = ""
    For {
        Set uid = $Order(^||MoveSuppliersPlanSnap("before", "own", uid))
        If uid = "" Quit
        If $Get(^||MoveSuppliersPlanSnap("after", "rest", uid)) '= ^||MoveSuppliersPlanSnap("before", "rest", uid) Set others = others + 1
        If $Get(^||MoveSuppliersPlanSnap("after", "own", uid)) = ^||MoveSuppliersPlanSnap("before", "own", uid) Continue
        Set changed = changed + 1
        If '$Data(named(uid)) Set outside = outside + 1
        If $Piece($Get(^||MoveSuppliersPlanSnap("after", "own", uid)), "|", 2) '= ..Chosen() Set notChosen = notChosen + 1
    }
    Quit changed
}

/// The number of purchase order lines of the dataset.
ClassMethod LineCount() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.PurchaseOrderLine")
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The order a line is in, as SQL reads it.
ClassMethod OrderOf(line As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT purchaseOrderId FROM SC_Data.PurchaseOrderLine WHERE uid = ?", line)
    If 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// The supplier of an order, as SQL reads it.
ClassMethod SupplierOf(order As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT supplierId FROM SC_Data.PurchaseOrder WHERE uid = ?", order)
    If 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// The plan of the option as the instance gives it, remembered for Revert, with its canons and the snapshot before it is applied.
/// The plan is the answer's plan. The status is an error when the instance gives none.
Method Prepare(option As %String, Output plan As %DynamicObject, Output before, Output named) As %Status
{
    Set sc = ..PlanOf(option, .answer)
    If $$$ISERR(sc) Quit sc
    If 'answer.found Quit $$$ERROR($$$GeneralError, "The instance returns no decision for the plan of " _ option _ ".")
    Set plan = answer.plan
    Do ..Remember(plan)
    Do ..Canons(plan, .before, .missing)
    Do ..Snapshot("before")
    Do ..Named(plan, .named)
    If missing Quit $$$ERROR($$$GeneralError, missing _ " rows of the plan are not in the data API.")
    Quit $$$OK
}

Method TestThePlanOfEachOptionHoldsTheOperationsOfTheStory()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..PlanOf("move-short", .answer), "the instance works the plan of move-short")
    If '$$$AssertTrue(answer.found, "the plug-in returns the decision") Quit
    Set operations = answer.plan.operations
    Do $$$AssertEquals(answer.amount, ..Figure("move-short.value"), "the amount is the value move-short moves")
    Do $$$AssertEquals(operations.%Size(), ..#ShortRows, "move-short: one row for each order that changes supplier and each line that moves to another order")
    Do $$$AssertEquals(answer.plan.%GetTypeOf("logRecord"), "null", "no log record")
    Set wrong = 0, orders = 0, lines = 0, late = 0, missing = 0, turned = 0, elsewhere = 0, kept = 0
    Kill changed
    Set iterator = operations.%GetIterator()
    While iterator.%GetNext(.place, .row) {
        If row.op '= "set" Set wrong = wrong + 1
        If ##class(OcuDocket.Test.Flow.ExecutorTest).Canon(row.object, row.uid) = "absent" Set missing = missing + 1
        If row.object = "PurchaseOrder" {
            Set orders = orders + 1
            If lines Set late = late + 1
            Set changed(row.uid) = 1
            If row.values.%ToJSON() '= ("{""supplierId"":""" _ ..Chosen() _ """}") Set wrong = wrong + 1
            If ..SupplierOf(row.uid) = ..Chosen() Set kept = kept + 1
        } ElseIf row.object = "PurchaseOrderLine" {
            Set lines = lines + 1
            Set names = ""
            Set values = row.values.%GetIterator()
            While values.%GetNext(.name, .value) {
                Set names = names _ name _ ","
            }
            If names '= "purchaseOrderId,requestedShipDate,requestedDeliveryDate," Set wrong = wrong + 1
            If $Extract(row.values.requestedShipDate, 11, *) '= "T00:00:00Z" Set wrong = wrong + 1
            If ..SupplierOf(row.values.purchaseOrderId) '= ..Chosen() Set elsewhere = elsewhere + 1
            Set order = ..OrderOf(row.uid)
            If order = row.values.purchaseOrderId Set turned = turned + 1
            Set lineOrders(order) = 1
        } Else {
            Set wrong = wrong + 1
        }
    }
    Set held = 0, order = ""
    For {
        Set order = $Order(lineOrders(order))
        If order = "" Quit
        If $Data(changed(order)) Set held = held + 1
    }
    Do $$$AssertEquals(wrong, 0, "every row is a set with the values of the story: the supplier for an order, the order and the two dates for a line")
    Do $$$AssertEquals(orders _ "|" _ lines, ..#ShortOrders _ "|" _ (..#ShortRows - ..#ShortOrders), "the order rows, then the line rows")
    Do $$$AssertEquals(late, 0, "the order rows come before the line rows")
    Do $$$AssertEquals(missing, 0, "every row names a row the data API holds")
    Do $$$AssertEquals(kept, 0, "no order of the plan has the chosen supplier already")
    Do $$$AssertEquals(elsewhere, 0, "every line goes to an order of the chosen supplier")
    Do $$$AssertEquals(turned, 0, "no line goes to the order it is in")
    Do $$$AssertEquals(held, 0, "no line leaves an order whose supplier the plan changes: an order with a moved line and a staying line keeps its supplier")
    Do $$$AssertStatusOK(..PlanOf("move-all", .all), "the instance works the plan of move-all")
    Do $$$AssertEquals(all.amount, ..Figure("move-all.value"), "move-all's amount is the value it moves")
    Set total = all.plan.operations.%Size(), wrong = 0
    Set iterator = all.plan.operations.%GetIterator()
    While iterator.%GetNext(.place, .row) {
        If (row.op '= "set") || (row.object '= "PurchaseOrder") || (row.values.%ToJSON() '= ("{""supplierId"":""" _ ..Chosen() _ """}")) Set wrong = wrong + 1
    }
    Do $$$AssertEquals(total _ "|" _ wrong, ..#AllRows _ "|0", "move-all: one set of the supplier for each of the orders and nothing else")
    Do $$$AssertStatusOK(..PlanOf("keep", .keep), "the instance works the plan of keep")
    Do $$$AssertEquals(keep.plan.operations.%Size() _ "|" _ keep.plan.%GetTypeOf("logRecord"), "0|null", "keep has no row and no log record")
}

Method TestAnApproveOfMoveShortChangesOnlyTheNamedOrdersAndLinesAndIsPutBack()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-short", .plan, .before, .named), "the plan of move-short is worked and its rows are noted")
    Set journal = ..JournalRows(), entries = ..Entries(), lines = ..LineCount()
    Set id = ..Press("move-short", .amount)
    Do $$$AssertEquals(amount, ..Figure("move-short.value"), "the press shows the value move-short moves")
    Set outcome = ..Approve("move-short", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), ..#ShortRows, "the executor made one call for each row of the plan")
    Do ..Mismatches(plan, .viaApi, .viaSql, .sent)
    Do $$$AssertTrue(sent > ..#ShortRows, "the plan sends values: " _ sent)
    Do $$$AssertEquals(viaApi, 0, "every sent value reads back through the data API")
    Do $$$AssertEquals(viaSql, 0, "and through SQL")
    Do $$$AssertEquals(..Snapshot("after"), lines, "the same lines read after the Approve")
    Set changed = ..Compared(.named, .outside, .others, .notChosen)
    Do $$$AssertEquals(outside, 0, "no line changed supplier or order that the plan does not name")
    Do $$$AssertEquals(others, 0, "no line changed its part, quantity, status, value, line number or effective requested dates")
    Do $$$AssertEquals(notChosen, 0, "every line that changed has the chosen supplier")
    Set count = 0, name = ""
    For {
        Set name = $Order(named(name))
        If name = "" Quit
        Set count = count + 1
    }
    Do $$$AssertEquals(changed, count, "every line the plan names changed")
    Do $$$AssertEquals(..Differing(plan, .before), ..#ShortRows, "every row of the plan reads differently")
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
    Set entry = ..Newest()
    If $$$AssertTrue($IsObject(entry), "the log holds an entry") {
        Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ ..Sentence("move-short"), "a done entry whose effect is the result sentence")
        Do $$$AssertEquals(entry.figures.%Size() _ "|" _ entry.figures.%Get(0).name, "1|" _ ..Text("move-suppliers.effect.on-order"), "one effect line, the value on order with unreliable suppliers")
        Do $$$AssertEquals(entry.figures.%Get(0).before.value _ "|" _ entry.figures.%Get(0).after.value, ..Figure("money-at-risk") _ "|" _ ..Figure("move-short.after"), "from the money at risk to move-short.after")
    }
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Do $$$AssertEquals(..Record(id).Sentence, ..Sentence("move-short"), "the press says the result sentence")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the candidate is settled")
    Do $$$AssertStatusOK(..PlanOf("move-all", .all), "the instance works the plan of move-all with the lines moved")
    Do $$$AssertTrue(all.found, "the decision is still returned: the lines of the other suppliers' orders are still there")
    Do $$$AssertEquals(all.amount, ..Figure("move-short.after"), "its amount is move-short.after, the value still on order with unreliable suppliers")
    Do $$$AssertStatusOK(..Recompute(), "a later recompute")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the decision stays settled")
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "every noted row was put back")
    Do $$$AssertEquals(..Differing(plan, .before), 0, "every row of the plan reads as before through the data API")
    Do ..AssertNoSentValue(plan, "after the put-back")
    Do $$$AssertEquals(..Snapshot("after"), lines, "the same lines read after the put-back")
    Do $$$AssertEquals(..Compared(.named, .outside, .others, .notChosen) + others, 0, "SQL reads every line as before")
}

/// Asserts that no row of the plan holds a value the plan sends, through the data API and through SQL. Snapshot compares the dates a
/// line has, its own else its order's, so it does not see a date that a put-back left on the line; this does.
Method AssertNoSentValue(plan As %DynamicObject, label As %String)
{
    Do ..Mismatches(plan, .viaApi, .viaSql, .sent)
    Do $$$AssertEquals(viaApi _ "|" _ viaSql, sent _ "|" _ sent, label _ ": no sent supplier, order or date is left on a row, through the data API and SQL")
}

/// Runs the product's own synchronization of its cubes (SC.Core.Tasks.SynchCube, a step of its minute task, through
/// Test.Product.ProductTasks), the one that updates SupplyShipmentCube. The status is the task's.
ClassMethod Synch() As %Status
{
    Quit ##class(OcuDocket.Test.Product.ProductTasks).Synch()
}

/// The counts of the product's own SupplyShipmentCube that hold no wall clock, as one text of cells in cube order. The first part
/// has, for each supplier name, the cells <name>/InTransit and <name>/Delivered (the shipments with no arrival and with one, by
/// [actualTimeOfArrival].[H1].[value]). The second has, for each supplier name, the cells <name>/Delivered.Early, .OnTime and .Late
/// (the delivered shipments by [actualVsRequestedDelivery].[H1].[status], two stored times). The status of a shipment with no arrival
/// is measured against the current time, so it is not read. suppliers is the number of suppliers read by the first part. An empty
/// text when the cube cannot be read, or when the second part does not read as many suppliers as the first (an empty axis counts
/// as one row).
ClassMethod ProductCube(Output suppliers As %Integer) As %String
{
    Set suppliers = 0
    Set arrivals = ..CubeCells("SELECT NON EMPTY [actualTimeOfArrival].[H1].[value].Members ON 0, NON EMPTY [supplier].[H1].[name].Members ON 1 FROM [SupplyShipmentCube]", "", .suppliers)
    Set delivered = ..CubeCells("SELECT NON EMPTY [actualVsRequestedDelivery].[H1].[status].Members ON 0, NON EMPTY [supplier].[H1].[name].Members ON 1 FROM [SupplyShipmentCube] WHERE [actualTimeOfArrival].[H1].[value].&[Delivered]", "Delivered.", .rows)
    If (arrivals = "") || (delivered = "") || (rows '= suppliers) Quit ""
    Quit arrivals _ delivered
}

/// The cells of one MDX query (members of a level on the columns, supplier names on the rows) as <name>/<prefix><column>=<value>;
/// in cube order; rows is the number of rows. An empty text when the query fails.
ClassMethod CubeCells(mdx As %String, prefix As %String, Output rows As %Integer) As %String
{
    Set text = "", rows = 0
    Set result = ##class(%DeepSee.ResultSet).%New()
    Set sc = result.%PrepareMDX(mdx)
    If $$$ISOK(sc) Set sc = result.%Execute()
    If $$$ISERR(sc) Quit ""
    Set rows = result.%GetRowCount()
    For row = 1:1:rows {
        Do result.%GetOrdinalLabel(.supplier, 2, row)
        For column = 1:1:result.%GetColumnCount() {
            Do result.%GetOrdinalLabel(.state, 1, column)
            Set text = text _ ..LabelText(.supplier) _ "/" _ prefix _ ..LabelText(.state) _ "=" _ result.%GetOrdinalValue(column, row) _ ";"
        }
    }
    Quit text
}

/// The text of ProductCube as it reads once one shipment on the way of the supplier with the name is delivered on time: that
/// supplier's InTransit cell one less, its Delivered cell one more and its Delivered.OnTime cell one more, every other cell as it
/// was. An empty cell counts as 0, and a zero result is written as an empty cell, as the cube reads it. An empty text when the
/// text holds no such cell.
ClassMethod Bumped(text As %String, name As %String) As %String
{
    Set text = ..Bump(text, name _ "/InTransit=", -1)
    Set text = ..Bump(text, name _ "/Delivered=", 1)
    Quit ..Bump(text, name _ "/Delivered.OnTime=", 1)
}

/// The text with the value of the cell that starts with key (at the start of the text or after a semicolon) changed by the
/// amount; an empty text when there is no such cell.
ClassMethod Bump(text As %String, key As %String, by As %Integer) As %String
{
    Set whole = ";" _ text, start = $Find(whole, ";" _ key)
    If 'start Quit ""
    Set stop = $Find(whole, ";", start)
    If 'stop Quit ""
    Set count = +$Extract(whole, start, stop - 2) + by
    Quit $Extract(whole, 2, start - 1) _ $Select(count = 0: "", 1: count) _ $Extract(whole, stop - 1, $Length(whole))
}

/// The label that %GetOrdinalLabel gives as an array of levels, as one text: the levels joined by a dot.
ClassMethod LabelText(ByRef label) As %String
{
    Set text = $Get(label), place = ""
    For {
        Set place = $Order(label(place), 1, level)
        If place = "" Quit
        Set text = text _ $Select(text = "": "", 1: ".") _ level
    }
    Quit text
}

/// The number of on-time figures that differ from the engine owner's file (OnTimeTest.Engine) as the tile and the KPI values give
/// them: for each supplier the two counts of its tile row and the two values of the KPI read, with one on time and one delivered
/// more for the supplier whose uid is bumped (empty for none). checked is the number of figures compared; -1 when the file, the tile
/// or the values cannot be read.
ClassMethod CountsOff(bumped As %String, Output checked As %Integer) As %Integer
{
    Set checked = 0, off = 0
    Set engine = ##class(OcuDocket.Test.BI.OnTimeTest).Engine()
    Set tile = ##class(OcuDocket.Test.BI.OnTimeTest).Tile()
    Set values = ##class(OcuDocket.Test.BI.OnTimeTest).Values()
    Set suppliers = ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers()
    Set onTime = values.%Get("OcuOnTime|supplier"), delivered = values.%Get("OcuOnTimeDelivered|supplier")
    If (engine.%Size() = 0) || '$IsObject(tile) || '$IsObject(onTime) || '$IsObject(delivered) Quit -1
    For i = 0:1:onTime.%Size() - 1 {
        Set onTimeOf(onTime.%Get(i).label) = onTime.%Get(i).value
    }
    For i = 0:1:delivered.%Size() - 1 {
        Set deliveredOf(delivered.%Get(i).label) = delivered.%Get(i).value
    }
    For i = 0:1:suppliers.%Size() - 1 {
        Set uid = suppliers.%Get(i).uid, key = "on-time." _ $ZConvert(uid, "L")
        Set more = (bumped '= "") && ($ZConvert(uid, "L") = $ZConvert(bumped, "L"))
        Set expectOn = engine.%Get(key _ ".on-time") + more, expectAll = engine.%Get(key _ ".delivered") + more
        Set row = tile.rows.%Get(i)
        Set checked = checked + 4
        If +row.counts.count.value '= expectOn Set off = off + 1
        If +row.counts.total.value '= expectAll Set off = off + 1
        If +$Get(onTimeOf(uid)) '= expectOn Set off = off + 1
        If +$Get(deliveredOf(uid)) '= expectAll Set off = off + 1
    }
    Quit off
}

/// Reads every supply shipment (kind shipment) or every supply shipment line (kind line) into ^||MoveSuppliersPlanRows(phase, kind,
/// uid) by one constant SELECT * statement: all the columns of the row, in one text. The number of rows read.
ClassMethod Fill(phase As %String, kind As %String) As %Integer
{
    Kill ^||MoveSuppliersPlanRows(phase, kind)
    If kind = "shipment" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT * FROM SC_Data.SupplyShipment")
    } Else {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT * FROM SC_Data.SupplyShipmentLine")
    }
    Set columns = result.%GetMetadata().columnCount, count = 0
    While result.%Next() {
        Set text = ""
        For column = 1:1:columns {
            Set text = text _ result.%GetData(column) _ $Char(1)
        }
        Set ^||MoveSuppliersPlanRows(phase, kind, result.%Get("uid")) = text
        Set count = count + 1
    }
    Quit count
}

/// The number of rows of the kind that differ between the two phases of Fill: a row whose columns differ, and a row that only one
/// phase holds.
ClassMethod Moved(kind As %String) As %Integer
{
    Set moved = 0, uid = ""
    For {
        Set uid = $Order(^||MoveSuppliersPlanRows("before", kind, uid), 1, was)
        If uid = "" Quit
        If $Get(^||MoveSuppliersPlanRows("after", kind, uid), $Char(2)) '= was Set moved = moved + 1
    }
    Set uid = ""
    For {
        Set uid = $Order(^||MoveSuppliersPlanRows("after", kind, uid))
        If uid = "" Quit
        If '$Data(^||MoveSuppliersPlanRows("before", kind, uid)) Set moved = moved + 1
    }
    Quit moved
}

/// Records, as delivered, one shipment that is on the way (no arrival) and has a requested arrival, of an order the plan sets, with
/// the requested arrival as its arrival, so that it counts as delivered on time. The shipment's arrival is noted for Revert (null).
/// The uid of the shipment is in shipment; the answer is its supplier, or an empty string when there is no such shipment or the
/// write failed.
ClassMethod DeliverOne(plan As %DynamicObject, Output shipment As %String) As %String
{
    Set shipment = "", supplier = "", requested = ""
    Set iterator = plan.operations.%GetIterator()
    While (shipment = "") && iterator.%GetNext(.place, .row) {
        If row.object '= "PurchaseOrder" Continue
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 s.uid, s.supplierId, s.requestedTimeOfArrival FROM SC_Data.SupplyShipment AS s WHERE s.actualTimeOfArrival IS NULL AND s.requestedTimeOfArrival IS NOT NULL AND s.uid IN (SELECT l.supplyShipmentId FROM SC_Data.SupplyShipmentLine AS l WHERE l.purchaseOrderId = ?) ORDER BY s.uid", row.uid)
        If result.%Next() Set shipment = result.%GetData(1), supplier = result.%GetData(2), requested = result.%GetData(3)
    }
    If shipment = "" Quit ""
    Set ^||MoveSuppliersPlanBefore("SupplyShipment", shipment, "actualTimeOfArrival") = ""
    Set arrival = $Translate($Extract(requested, 1, 19), " ", "T") _ "Z"
    Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"), shipment, {"actualTimeOfArrival": (arrival)})
    If $$$ISERR(sc) || (..ArrivalOf(shipment) = "") Quit ""
    Quit supplier
}

/// The arrival of the shipment as SQL reads it, or an empty string when it has none.
ClassMethod ArrivalOf(shipment As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT actualTimeOfArrival FROM SC_Data.SupplyShipment WHERE uid = ?", shipment)
    If 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// The on-time check of an Approve (DW-628): the plan of the option is worked, the instance's counts of each supplier are read as
/// supplied (or with one shipment recorded as delivered when delivered is 1: one more on time and delivered for its supplier),
/// every shipment and shipment line is read, the option is approved, and after the product's synchronization the tile, the KPI
/// values and the product's cube read as before and no shipment and no shipment line differs. When delivered is 1, the product's
/// cube read after the delivery is the one read before it with exactly the cells Bumped changes for the shipment's supplier (its
/// name from SC_Data.Supplier); a red logs both texts. Both cube texts must not be empty. Every row it changed is put back.
Method OnTimeCase(option As %String, delivered As %Boolean)
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare(option, .plan, .before, .named), "the plan of " _ option _ " is worked and its rows are noted")
    Set bumped = "", cubeSupplied = "", name = ""
    If delivered {
        Do $$$AssertStatusOK(..Synch(), "the product's synchronization runs over the supplied shipments")
        Set cubeSupplied = ..ProductCube()
        Set bumped = ..DeliverOne(plan, .shipment)
        If '$$$AssertTrue(bumped '= "", "a shipment on the way of an order the plan changes is recorded as delivered") Quit
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT name FROM SC_Data.Supplier WHERE uid = ?", bumped)
        If result.%Next() Set name = result.%GetData(1)
        Do $$$AssertTrue(name '= "", "the supplier of the delivered shipment has a name")
        Do $$$AssertTrue(cubeSupplied '= "", "the product's shipment cube is read before the delivery")
    }
    Do $$$AssertStatusOK(..Recompute(), "the recompute builds the on-time cube over the shipments as they are")
    Do $$$AssertStatusOK(..Synch(), "the product's synchronization runs before the baseline")
    Set tileBefore = ##class(OcuDocket.Test.BI.OnTimeTest).Tile().%ToJSON()
    Set valuesBefore = ##class(OcuDocket.Test.BI.OnTimeTest).Values().%ToJSON()
    Set cubeBefore = ..ProductCube(.read)
    Do $$$AssertEquals(read, ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers().%Size(), "the product's shipment cube is read: counts for every supplier")
    Do $$$AssertTrue(cubeBefore '= "", "the product's shipment cube text is read")
    If delivered {
        Set expected = ..Bumped(cubeSupplied, name)
        If '$$$AssertEquals(cubeBefore, expected, "the product's synchronization took the delivered shipment into its cube: one fewer on the way, one more delivered, on time, for " _ name) Do $$$LogMessage("the product's shipment cube reads " _ cubeBefore _ " and was expected to read " _ $Select(expected = "": "(no InTransit, Delivered or Delivered.OnTime cell of " _ name _ " to change)", 1: expected))
    }
    Set off = ..CountsOff(bumped, .checked)
    Do $$$AssertEquals(checked, 4 * ##class(OcuDocket.Test.BI.OnTimeTest).Suppliers().%Size(), "the two counts of every supplier are read from the tile and from the KPI values")
    Do $$$AssertEquals(off, 0, "the baseline counts are the engine owner's" _ $Select(bumped = "": "", 1: ", with one more delivered on time for " _ bumped))
    Do $$$AssertEquals(..Fill("before", "shipment") _ "|" _ ..Fill("before", "line"), ..#Shipments _ "|" _ ..#ShipmentLines, "every shipment and every shipment line is read")
    Set rows = plan.operations.%Size()
    Set id = ..Press(option, .amount)
    Set outcome = ..Approve(option, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals(..Differing(plan, .before), rows, "every row of the plan reads differently")
    Do $$$AssertStatusOK(..Recompute(), "the recompute builds the on-time cube again")
    Do $$$AssertStatusOK(..Synch(), "the product's synchronization runs after the Approve")
    Do $$$AssertTrue(##class(OcuDocket.Test.BI.OnTimeTest).Tile().%ToJSON() = tileBefore, "the tile reads as before")
    Do $$$AssertTrue(##class(OcuDocket.Test.BI.OnTimeTest).Values().%ToJSON() = valuesBefore, "the on-time KPI values read as before")
    Do $$$AssertTrue(..ProductCube() = cubeBefore, "the product's shipment cube reads as before")
    Do $$$AssertEquals(..CountsOff(bumped, .checked), 0, "every supplier's counts are still the baseline's")
    Do $$$AssertEquals(..Fill("after", "shipment") _ "|" _ ..Fill("after", "line"), ..#Shipments _ "|" _ ..#ShipmentLines, "the same shipments and shipment lines are read")
    Do $$$AssertEquals(..Moved("shipment"), 0, "no shipment differs, in any column")
    Do $$$AssertEquals(..Moved("line"), 0, "no shipment line differs, in any column")
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "every noted row was put back")
    Do $$$AssertEquals(..Differing(plan, .before), 0, "every row of the plan reads as before through the data API")
    If delivered {
        Do $$$AssertEquals(..ArrivalOf(shipment), "", "the arrival of the shipment is null again")
        Do $$$AssertStatusOK(..Recompute(), "the recompute builds the on-time cube over the put-back shipments")
        Do $$$AssertStatusOK(..Synch(), "the product's synchronization runs over the put-back shipments")
    }
    Kill ^||MoveSuppliersPlanRows
}

Method TestAnApproveOfMoveShortLeavesEverySuppliersDeliveryRecordAlone()
{
    Do ..OnTimeCase("move-short", 0)
}

Method TestAnApproveOfMoveAllLeavesEverySuppliersDeliveryRecordAlone()
{
    Do ..OnTimeCase("move-all", 0)
}

Method TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier()
{
    Do ..OnTimeCase("move-short", 1)
}

Method TestAnApproveOfMoveAllLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier()
{
    Do ..OnTimeCase("move-all", 1)
}

/// DW-597: a press leaves no analysis of the decision's issue uncompleted. The record is listed only once the analysis of its issue
/// is ready, and Press ends that analysis and closes the issue before the Approve (DecisionPlanCase). The test lists the record
/// first and asserts that an analysis of its issue is uncompleted then (a press with nothing to end proves nothing), that none is
/// after the press, and that none is once the reconcile that the Approve queued has run. With the record listed before its analysis
/// is ready, the press fails on the ready assertion, and with Press not ending the analysis the count after the press is not 0.
Method TestAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheApprove()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-short", .plan, .before, .named), "the plan of move-short is worked and its rows are noted")
    Do $$$AssertStatusOK(..Raise(), "the decision's record is written and listed")
    Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
    Do $$$AssertTrue(..Uncompleted(issue) > 0, "an analysis of the decision's issue is uncompleted before the press: " _ issue)
    Set id = ..Press("move-short", .amount)
    Do $$$AssertEquals(..Uncompleted(issue), 0, "no analysis of the decision's issue is uncompleted before the Approve")
    Set outcome = ..Approve("move-short", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(+$Get(^||MoveSuppliersPlanMark)), "the reconcile that the Approve queued has run")
    Do $$$AssertEquals(..Uncompleted(issue), 0, "no analysis of the decision's issue is left uncompleted after the Approve and its reconcile")
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "every noted row was put back")
}

/// A move-short Approve whose call number fails (the call is not sent) or commits and is then answered with an error: it is failed,
/// every row reads as before through the data API and SQL, the journal is as it was and changes are not stopped. switch is fail or
/// commit.
Method FaultedApprove(switch As %String)
{
    Do $$$AssertStatusOK(..Prepare("move-short", .plan, .before, .named), "the plan of move-short is worked and its rows are noted")
    Set journal = ..JournalRows(), entries = ..Entries(), lines = ..LineCount()
    Set id = ..Press("move-short", .amount)
    Set ^OcuDocket.Test("executor", switch, ..#FaultCall) = 1
    Set outcome = ..Approve("move-short", id)
    Kill ^OcuDocket.Test("executor", switch)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", switch _ ": the Approve failed and changed 1")
    Do $$$AssertTrue(+$Get(^OcuDocket.Test("executor", "calls")) >= ..#FaultCall * 2 - 1, switch _ ": the executor applied rows up to the call " _ ..#FaultCall _ " and put them back: " _ $Get(^OcuDocket.Test("executor", "calls")) _ " calls")
    Do $$$AssertEquals(..Differing(plan, .before), 0, switch _ ": every row of the plan reads as before through the data API")
    Do ..AssertNoSentValue(plan, switch)
    Do $$$AssertEquals(..Snapshot("after"), lines, switch _ ": the same lines read")
    Do $$$AssertEquals(..Compared(.named, .outside, .others, .notChosen) + others, 0, switch _ ": SQL reads every line as before")
    Do $$$AssertEquals(..JournalRows(), journal, switch _ ": the journal is as it was")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), switch _ ": changes are not stopped")
    Set row = ..Row(..#KindUid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", switch _ ": the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, switch _ ": one entry was written")
    Set entry = ..Newest()
    If $$$AssertTrue($IsObject(entry), "the log holds an entry") Do $$$AssertEquals(entry.result, "failed", switch _ ": it is a failed entry")
    Do $$$AssertEquals(..Record(id).Outcome, "failed", switch _ ": the press is failed")
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, switch _ ": nothing is left to put back")
}

Method TestAnApproveOfMoveShortWhoseCall9FailsPutsEveryRowBack()
{
    If '..Guard() Quit
    Do ..FaultedApprove("fail")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), 2 * ..#FaultCall - 1, "the calls are the " _ ..#FaultCall _ " rows applied, the last made to fail, and the " _ (..#FaultCall - 1) _ " put back")
}

Method TestAnApproveOfMoveShortWhoseCall9CommitsAndIsAnsweredWithAnErrorPutsEveryRowBack()
{
    If '..Guard() Quit
    Do ..FaultedApprove("commit")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), 2 * ..#FaultCall, "the calls are the " _ ..#FaultCall _ " rows applied, the last committed, and the same " _ ..#FaultCall _ " put back")
}

Method TestAFaultAtTheMiddleAndAtTheLastRowOfTheMoveAllPlanPutsEveryOrderBack()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-all", .plan, .before, .named), "the plan of move-all is worked and its rows are noted")
    Set rows = plan.operations.%Size()
    Do $$$AssertEquals(rows, ..#AllRows, "the plan sets every order")
    Set journal = ..JournalRows(), lines = ..LineCount()
    For row = rows \ 2, rows {
        Kill ^OcuDocket.Test("executor")
        Set ^OcuDocket.Test("executor", "fail", row) = 1
        Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(plan, ..#At, .result, .cause)
        Do $$$AssertStatusNotOK(sc, "row " _ row _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", "row " _ row _ ": the result is failed")
        Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), 2 * row - 1, "row " _ row _ ": the calls are the " _ row _ " rows applied, the last made to fail, and the " _ (row - 1) _ " put back")
        Do $$$AssertEquals(..Differing(plan, .before), 0, "row " _ row _ ": every one of the " _ rows _ " orders reads as before")
        Do $$$AssertEquals(..Snapshot("after"), lines, "row " _ row _ ": the same lines read")
        Do $$$AssertEquals(..Compared(.named, .outside, .others, .notChosen) + others, 0, "row " _ row _ ": SQL reads every line as before")
        Do $$$AssertEquals(..JournalRows(), journal, "row " _ row _ ": the journal is as it was")
        Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "row " _ row _ ": changes are not stopped")
    }
    Kill ^OcuDocket.Test("executor")
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "nothing is left to put back")
}

Method TestTheServedDecisionAsksFirstForMoveAllAndAnApproveOfItIsApplied()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-all", .plan, .before, .named), "the plan of move-all is worked and its rows are noted")
    Set lines = ..LineCount()
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record, and it is listed")
    Set decision = ..Get("/v1/decisions/" _ ..#KindUid, .status).data
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set all = ..OptionOf(decision, "move-all")
    Set short = ..OptionOf(decision, "move-short")
    Do $$$AssertEquals(all.asksFirst _ "|" _ all.agreeLabel, "1|Agree to move " _ ..Dollars(..Figure("move-all.value")), "move-all asks first, with its agree label")
    Do $$$AssertEquals(short.asksFirst, 0, "move-short asks nothing")
    Do $$$AssertEquals(..OptionOf(decision, "keep").asksFirst, 0, "and neither does keep")
    Set id = ..Press("move-all", .amount)
    Do $$$AssertEquals(amount, ..Figure("move-all.value"), "the press shows the value move-all moves")
    Set outcome = ..Approve("move-all", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do ..Mismatches(plan, .viaApi, .viaSql, .sent)
    Do $$$AssertEquals(sent _ "|" _ viaApi _ "|" _ viaSql, ..#AllRows _ "|0|0", "every order reads back with the chosen supplier through the data API and SQL")
    Do $$$AssertStatusOK(..PlanOf("move-all", .later), "the instance works the plan again")
    Do $$$AssertNotTrue(later.found, "the decision is no longer returned: no line is on order with an unreliable supplier")
    Set entry = ..Newest()
    If $$$AssertTrue($IsObject(entry), "the log holds an entry") {
        Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ ..Sentence("move-all"), "a done entry whose effect is the result sentence")
        Do $$$AssertEquals(entry.figures.%Get(0).before.value _ "|" _ entry.figures.%Get(0).after.value, ..Figure("money-at-risk") _ "|" _ ..Figure("move-all.after"), "from the money at risk to move-all.after")
    }
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the candidate is settled")
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "every noted order was put back")
    Do $$$AssertEquals(..Differing(plan, .before), 0, "every order reads as before through the data API")
    Do $$$AssertEquals(..Snapshot("after"), lines, "the same lines read after the put-back")
    Do $$$AssertEquals(..Compared(.named, .outside, .others, .notChosen) + others, 0, "SQL reads every line as before")
}

Method TestAnApproveOfKeepCallsNoExecutorAndSaysNothingWasChanged()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-short", .plan, .before, .named), "the plan of move-short is worked, to name the rows")
    Set entries = ..Entries(), lines = ..LineCount()
    Set id = ..Press("keep", .amount)
    Do $$$AssertEquals(amount, "", "keeping has no amount")
    Set outcome = ..Approve("keep", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "a leave-as-is Approve with no operation calls no executor")
    Do $$$AssertEquals(..Differing(plan, .before), 0, "no row of the plan changed")
    Do $$$AssertEquals(..Snapshot("after"), lines, "the same lines read")
    Do $$$AssertEquals(..Compared(.named, .outside, .others, .notChosen) + others, 0, "SQL reads every line as before")
    Set entry = ..Newest()
    If $$$AssertTrue($IsObject(entry), "the log holds an entry") Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ ..Text("log.effect.nothing-changed"), "a done entry that says that nothing was changed")
    Do $$$AssertEquals(..Entries(), entries + 1, "one log entry was written")
    Do $$$AssertEquals(..Record(id).Sentence, ..Text("move-suppliers.option.keep.name"), "the press says the option's name (keep has no result sentence)")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the decision is settled")
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "nothing is left to put back")
}

Method TestAnApproveOfKeepWhoseDecisionThePlugInNoLongerReturnsFailsAndMovesNothing()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-short", .plan, .before, .named), "the plan of move-short is worked, to name the rows")
    Set lines = ..LineCount()
    Do ..ApproveGone("keep")
    Do $$$AssertEquals(..Differing(plan, .before), 0, "no row of the plan changed")
    Do $$$AssertEquals(..Snapshot("after"), lines, "the same lines read")
    Do $$$AssertEquals(..Compared(.named, .outside, .others, .notChosen) + others, 0, "SQL reads every line as before")
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "nothing is left to put back")
}

Method TestAPressWhoseAmountShownDiffersFailsWithNoExecutorCallAndNoChangedRow()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-short", .plan, .before, .named), "the plan of move-short is worked and its rows are noted")
    Set journal = ..JournalRows(), entries = ..Entries(), lines = ..LineCount()
    Set id = ..Press("move-short", .amount)
    Set press = ..Record(id)
    Set rests = {}.%FromJSON(press.RestsOn)
    Do rests.%Set("amountShown", "8233.01", "string")
    Set press.RestsOn = rests.%ToJSON()
    Do $$$AssertStatusOK(press.%Save(), "the press record names another amount than the decision gives the option now")
    // While this process holds the object, %OpenId answers with it and not with the record as the change item ends it.
    Kill press
    Set outcome = ..Approve("move-short", id)
    Do ..AssertFailedWithNoCall(outcome, plan, .before, .named, id, journal, entries, lines)
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "nothing is left to put back")
}

/// Asserts that an Approve failed before the executor ran: no call, every row of the plan and every line as before, the journal as
/// it was, the candidate failed with the cause action, one more entry, a failed one, and the press failed. journal, entries and lines
/// are the counts before the Approve.
Method AssertFailedWithNoCall(outcome As OcuDocket.Flow.Outcome, plan As %DynamicObject, ByRef before, ByRef named, id As %String, journal As %Integer, entries As %Integer, lines As %Integer)
{
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Approve failed and changed 1")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "the executor was not called")
    Do $$$AssertEquals(..Differing(plan, .before), 0, "no row of the plan changed")
    Do $$$AssertEquals(..Snapshot("after"), lines, "the same lines read")
    Do $$$AssertEquals(..Compared(.named, .outside, .others, .notChosen) + others, 0, "SQL reads every line as before")
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
    Set row = ..Row(..#KindUid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..Newest()
    If $$$AssertTrue($IsObject(entry), "the log holds an entry") Do $$$AssertEquals(entry.result, "failed", "it is a failed entry")
    Do $$$AssertEquals(..Record(id).Outcome, "failed", "the press is failed")
}

/// Sets every order of the chosen supplier with the status Open to PartialShip, each noted for Revert, so that a split line of an
/// open order has no order to go to. The number of orders set.
ClassMethod PartShipTargets() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.PurchaseOrder WHERE supplierId = ? AND orderStatus = ?", ..Chosen(), "Open")
    While result.%Next() {
        Set open(result.%GetData(1)) = 1
    }
    Set count = 0, uid = ""
    For {
        Set uid = $Order(open(uid))
        If uid = "" Quit
        Set ^||MoveSuppliersPlanBefore("PurchaseOrder", uid, "orderStatus") = "Open"
        Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("PurchaseOrder"), uid, {"orderStatus": "PartialShip"})
        If $$$ISOK(sc) Set count = count + 1
    }
    Quit count
}

Method TestAPressWhosePlanIsRefusedFailsWithNoExecutorCallAndNoChangedRow()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-short", .plan, .before, .named), "the plan of move-short is worked and its rows are noted")
    Do $$$AssertTrue(..PartShipTargets() > 0, "the open orders of the chosen supplier are set to part shipped")
    Do $$$AssertStatusNotOK(..PlanOf("move-short", .refused), "the plug-in refuses the plan: a split line has no order to go to")
    Set journal = ..JournalRows(), entries = ..Entries(), lines = ..LineCount()
    Set id = ..Press("move-short", .amount)
    Do $$$AssertEquals(amount, ..Figure("move-short.value"), "the decision is still served with the same amount")
    Set outcome = ..Approve("move-short", id)
    Do ..AssertFailedWithNoCall(outcome, plan, .before, .named, id, journal, entries, lines)
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "every order is put back")
    Do $$$AssertStatusOK(..PlanOf("move-short", .again), "the instance works the plan of move-short again")
    Do $$$AssertEquals(again.plan.%ToJSON(), plan.%ToJSON(), "and it is the plan from before")
}

Method TestARowOfThePlanThatNamesNoSupplierOrOrderIsRefusedBeforeAnyCall()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Prepare("move-short", .plan, .before, .named), "the plan of move-short is worked and its rows are noted")
    Set journal = ..JournalRows()
    For field = "supplierId", "purchaseOrderId" {
        Set wrong = {}.%FromJSON(plan.%ToJSON())
        Set place = $Select(field = "supplierId": 1, 1: ..#ShortRows)
        Do wrong.operations.%Get(place - 1).values.%Set(field, "zz-test-no-row", "string")
        Kill ^OcuDocket.Test("executor")
        Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(wrong, ..#At, .result, .cause)
        Do $$$AssertStatusNotOK(sc, field _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", field _ ": the result is failed")
        Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", field _ ": no call is made, not even for the rows before it")
        Do $$$AssertTrue((cause [ ("Row " _ place _ " ")) && (cause [ (field _ " zz-test-no-row")), field _ ": the cause names the row and the value: " _ cause)
        Do $$$AssertEquals(..Differing(plan, .before), 0, field _ ": no row of the plan changed")
        Do $$$AssertEquals(..JournalRows(), journal, field _ ": the journal is as it was")
        Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), field _ ": changes are not stopped")
    }
    Do ..Revert()
    Do $$$AssertEquals(..Noted(), 0, "nothing is left to put back")
}

}
