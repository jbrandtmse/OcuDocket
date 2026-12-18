/// Pins the plan of the order short parts decision (kind order-short-parts, python/ocudocket/kinds/order_short_parts.py) and its
/// Approve on a stack, over the real plug-in and the supplied dataset the install loaded, as of the date ListsCase sets (Friday,
/// December 11, 2026), with the steps 0, 1, 2a and 3 on (the declarations run after them, so that the kind's issue KPI exists). It
/// extends OcuDocket.Test.Flow.DecisionPlanCase (the plan, press and approve helpers it shares with ShortTodayPlanTest), writes the
/// decision's record (Raise) and puts everything back, as OrderShortPartsListTest does. The shipping rule and the short today
/// decision are kept quiet (a withdrawn record of each), so that one recompute raises this decision only. The figures are those of
/// expected/ (the kind's file and the step 3 engine file), read through OrderShortPartsListTest. The rules core is run again on the
/// stack's tables by a test-only Python function (ProbeSource, planted in ocudocket_io): it returns each part's short days of one
/// whole unit or more, the order lines of the kind that are on order, and whether the kind still raises a candidate. The tests:
/// (a) the plan of each ordering option, asked of the instance, is the creates of the story (an order, then its line, for each
/// part with units, by part, with the engine's supplier, the part's delivery day, quantities and values of the figures), and
/// the plan of order nothing is empty; (b) an Approve of full-order is applied, every created order and line reads back through
/// the data API and through SQL with every planned value, the probe shows no short day from each delivery day, the new lines on
/// order and the Santas' short day before the delivery still there, no candidate, the log entry's figures are the served effect
/// line, and the candidate is settled; (c) a failure forced at row 3 (a commit fault) deletes the three created rows in reverse
/// order, leaves no row of the kind in the purchase order tables and the journal as it was, fails the candidate with the cause
/// action and logs a failed entry, and a plan whose supplier or part does not exist is refused before any call; (d) an Approve of
/// cautious applies two rows, says the remaining shortfall, shows no short day of the Santas through the month end, and stays
/// settled after a recompute with no open record of the kind; (e) an Approve of order nothing makes no executor call, adds no
/// order or line, settles the record, writes one entry that says nothing was changed and stays after a recompute, and one whose decision the plug-in no longer returns fails like any option and orders nothing
/// (DecisionPlanCase.ApproveGone), also in the late shape, as of the date of OrderShortPartsLateTest (the as-of date and the quiet
/// short today records are put back after the test); (f) the served
/// decision asks first with the agree text for the full order and not for the others, and a press whose amount shown differs
/// writes no order; (g) a failed Approve of a record that was never pressed through Press, whose reconcile closes the issue under
/// its waiting analysis, leaves no uncompleted analysis of that issue after the class's teardown; (h) an issue that the product
/// closed under the waiting analysis of a decision that is withdrawn fails the test that raised it, in a press and in the
/// teardown, which ends the analysis all the same. The Approve is a test-only subclass of OcuDocket.Flow.Approve (CommandSource)
/// that names the two fixtures, does not wait for a product issue and asks the plug-in for a subject it does not return while the switch
/// ^OcuDocket.Test("gone") is set. STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes the
/// decision's record, press records, log entries and purchase orders with their lines (every one deleted by the class). The class
/// ends with ^OcuDocket.State as it found it, an empty one included.
Class OcuDocket.Test.Flow.OrderShortPartsPlanTest Extends OcuDocket.Test.Flow.DecisionPlanCase
{

Parameter Kind = "order-short-parts";

Parameter KindUid = "order-short-parts__all";

/// The steps that are on while a test runs.
Parameter Steps = "0 1 2a 3";

/// Stop buying is kept quiet by each test.
Parameter QuietStopBuying As BOOLEAN = 1;

/// The test-only command: Approve with the fixtures below.
Parameter Command = "OcuDocket.Test.Flow.ZzOrderShortPartsCommand";

/// The real decisions that the same recompute raises, kept quiet.
Parameter OtherKind = "shipping-rule";

Parameter OtherUid = "shipping-rule__all";

Parameter ShortKind = "short-today";

Parameter ShortUid = "short-today__PART001";

/// The move suppliers decision that the same recompute raises, kept quiet (a QuietFixture record).
Parameter MoveKind = "move-suppliers";

Parameter MoveUid = "move-suppliers__all";

/// The records of the real decisions that a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 short-today__PART016 order-short-parts__all move-suppliers__all";

/// The owner of the step 3 engine file, which holds the supplier the orders go to.
Parameter EngineOwner = "step-3-engine";

/// The person the tests press as.
Parameter Who = "Zz OrderShortParts Sam";

/// The instant the plans are applied at.
Parameter At = "2026-12-11T10:20:30Z";

/// The start of every uid the plan creates.
Parameter CreatedPrefix = "order-short-parts__all__";

/// The test-only Python function, below the instance's package.
Parameter ProbeFile = "ocudocket_io/zz_order_probe.py";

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

/// The test-only Python function: the rules core run again on the tables of the dataset as the recompute reads them. It returns
/// shortDays ({part: [[day, units]]}: the days whose unmet need rounds half up to one unit or more), onOrder ({line uid: {part,
/// units, requested}}: the lines the kind created that count as on order) and candidate (whether the kind still works a decision).
/// It adds nothing to the engine.
XData ProbeSource [ MimeType = text/plain ]
{
    from ocudocket.engine import deliveries, supply
    from ocudocket.kinds import order_short_parts, stop_buying
    from ocudocket_io import manifest, tables


    def rules(dataset_folder, steps, context, readings=None):
        read = tables.read(manifest.load(dataset_folder), tables._iris_query)
        found = supply.supply(read, context["asOf"], context["horizon"], stop_buying._minimum(context))
        short_days = {}
        for part, each in found["parts"].items():
            rows = []
            for day, values in each["days"].items():
                units = (values["short"] + order_short_parts.HALF).__floor__()
                if units >= 1:
                    rows.append([day, int(units)])
            short_days[part] = rows
        lines = deliveries.on_order(deliveries.purchase_orders(read), deliveries.purchase_order_lines(read), deliveries.supply_shipments(read))
        on_order = {
            line["uid"]: {"part": line["part"], "units": int(line["units"]), "requested": line["requested"]}
            for line in lines
            if line["uid"].startswith(order_short_parts.KIND + "__")
        }
        return {"shortDays": short_days, "onOrder": on_order, "candidate": order_short_parts._worked(read, context) is not None}
}

/// Plants the function first, before the process calls Python (a process that loaded the package before the file appeared refuses
/// every later call), then ShippingRuleCase's preparation (the kind's issue KPI is noted first), the declarations with the steps
/// on, the command class, and a restart of the change item so that its job loads the package with the function. A flag notes the plant and a flag notes that ^OcuDocket.State was copied (the copy may be empty),
/// so that Unprepare takes the file away and puts the state back.
Method OnBeforeAllTests() As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit ##super()
    Kill ^||OrderShortPartsPlanState, ^||OrderShortPartsPlanKpi
    Merge ^||OrderShortPartsPlanState = ^OcuDocket.State
    Set ^||OrderShortPartsPlanStateTaken = 1
    Set ^||OrderShortPartsPlanPlanted = 1
    Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.OrderShortPartsKpi).KpiNameOf())
    If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||OrderShortPartsPlanKpi = 1
    Set sc = ##class(OcuDocket.Test.Rules.BridgeTest).WriteFile(..#ProbeFile, ..Source("ProbeSource"))
    If $$$ISERR(sc) {
        Do ..Unprepare()
        Quit sc
    }
    Set sc = ##super()
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    If $$$ISOK(sc) && ..Ready {
        Set fixture = "OcuDocket.Test.Core.ClassFixture"
        Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a"))
    }
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $$$ISERR(sc) || ('..Ready) {
        Do ..Clean()
        Do ..Restore()
        Do ..Unprepare()
        Set ..Ready = 0
    }
    Quit sc
}

/// ShippingRuleCase's own teardown first, then takes away what the class planted and made and puts ^OcuDocket.State back as the
/// class found it.
Method OnAfterAllTests() As %Status
{
    Set sc = ##super()
    If $Get(^||OrderShortPartsPlanPlanted) Do ..Unprepare()
    Quit sc
}

/// Removes the function and the command class, restarts the change item so that its job no longer holds the function, and puts
/// ^OcuDocket.State back as OnBeforeAllTests found it, also when it held no node.
ClassMethod Unprepare()
{
    Set path = ##class(%File).NormalizeFilename($SYSTEM.Util.ManagerDirectory() _ "python/" _ ..#ProbeFile)
    If ##class(%File).Exists(path) Do ##class(%File).Delete(path)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Command)
    Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $Get(^||OrderShortPartsPlanStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||OrderShortPartsPlanState
    }
    Kill ^||OrderShortPartsPlanState, ^||OrderShortPartsPlanStateTaken, ^||OrderShortPartsPlanPlanted
}

/// The text of the XData as the file or the class holds it: the four leading spaces of each line taken off.
ClassMethod Source(xdata As %String) As %String
{
    Set stream = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||" _ xdata).Data
    Set raw = stream.Read(stream.Size)
    Set text = ""
    For i = 1:1:$Length(raw, $Char(10)) {
        Set line = $Translate($Piece(raw, $Char(10), i), $Char(13))
        If $Extract(line, 1, 4) = "    " Set line = $Extract(line, 5, *)
        Set text = text _ line _ $Char(10)
    }
    Quit text
}

/// Removes the kind's issue KPI only when the product did not hold it before the class ran, then ShippingRuleCase's restore.
ClassMethod Restore()
{
    If $Get(^||OrderShortPartsPlanKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.OrderShortPartsKpi).KpiNameOf())
    Kill ^||OrderShortPartsPlanKpi
    Do ##super()
}

/// The test nodes are empty and the real shipping rule and short today decisions are quiet, before each test; the reconciles the
/// test queues are counted from here (OnAfterOneTest settles them).
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test
    Set ^||OrderShortPartsPlanMark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#OtherUid, ..#OtherKind)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#ShortUid, ..#ShortKind)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#MoveUid, ..#MoveKind)
    Quit sc
}

/// Waits for the reconciles the test queued (each applied Approve queues one), so that the next test starts with an idle change
/// item, then ShippingRuleCase's own. The late test's as-of date and quiet records are put back first (EndLate). The status is
/// EndLate's error, or the chain's.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set late = ..EndLate()
    If ..Ready Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(+$Get(^||OrderShortPartsPlanMark))
    Kill ^||OrderShortPartsPlanMark
    Set rest = ##super(testname)
    Quit $Select($$$ISERR(late): late, 1: rest)
}

/// Puts the as-of date back to the class's own and takes away the quiet records of the late shape's short today decisions, read
/// back (QuietFixture.UnquietAll), when the late test set them. It runs after every test, also one that failed, and does nothing
/// otherwise. The status is UnquietAll's.
ClassMethod EndLate() As %Status
{
    If '$Data(^||OrderShortPartsPlanLate) Quit $$$OK
    Set uids = ^||OrderShortPartsPlanLate
    Kill ^||OrderShortPartsPlanLate
    Set ^OcuDocket.Config("asOf") = ..#AsOf
    Quit ##class(OcuDocket.Test.Flow.QuietFixture).UnquietAll(uids)
}

/// ShippingRuleCase's clean, the issues of the kind's KPI, every purchase order and line the plan created, and the press records,
/// the log entries and the action nodes the Approve of a test left.
ClassMethod Clean()
{
    Do ##super()
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.OrderShortPartsKpi).KpiNameOf())
    Do ..ClearCreated()
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who %STARTSWITH ?", "Zz OrderShortParts")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who %STARTSWITH ?", "Zz OrderShortParts")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// Deletes every line and then every order whose uid starts with the plan's created prefix, through the data API.
ClassMethod ClearCreated()
{
    For object = "PurchaseOrderLine", "PurchaseOrder" {
        Kill uids
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data." _ object _ " WHERE uid %STARTSWITH ?", ..#CreatedPrefix)
        While result.%Next() {
            Set uids($Increment(uids)) = result.%GetData(1)
        }
        For index = 1:1:+$Get(uids) {
            Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(object), uids(index))
        }
    }
}

/// The figure of the kind's file: order-short-parts.<name> (OrderShortPartsListTest's).
ClassMethod Figure(name As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.OrderShortPartsListTest).Figure(name)
}

/// The figure of the step 3 engine file.
ClassMethod Engine(name As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.OrderShortPartsListTest).Figures(..#EngineOwner).%Get(name)
}

/// The catalog's text of the key.
ClassMethod Text(key As %String) As %String
{
    Quit ##class(OcuDocket.Text.Renderer).Render(key)
}

/// The figure of the kind's file for a part, by the part's lowercase segment: order-short-parts.<segment>.<name>.
ClassMethod PartFigure(segment As %String, name As %String) As %String
{
    Quit ..Figure(segment _ "." _ name)
}

/// The lowercase segment of the part a line of the plan orders.
ClassMethod SegmentOf(line As %DynamicObject) As %String
{
    Quit $ZConvert(line.values.productId, "L")
}

/// How many parts the kind's file gives units above 0 for the option key (full or cautious).
ClassMethod PartsWith(key As %String) As %Integer
{
    Set count = 0
    Set iterator = ##class(OcuDocket.Test.Flow.OrderShortPartsListTest).Figures(..#Kind).%GetIterator()
    While iterator.%GetNext(.name, .value) {
        If $Match(name, "order-short-parts\.part[0-9]+\." _ key) && (value > 0) Set count = count + 1
    }
    Quit count
}

/// The lowercase segment of the part whose first too-soon run the kind's file states (the part with a short day before the order
/// lead time has passed).
ClassMethod TooSoonSegment() As %String
{
    Set found = ""
    Set iterator = ##class(OcuDocket.Test.Flow.OrderShortPartsListTest).Figures(..#Kind).%GetIterator()
    While iterator.%GetNext(.name) {
        If $Match(name, "order-short-parts\.part[0-9]+\.too-soon\.short") Set found = $Piece(name, ".", 2)
    }
    Quit found
}

/// The number of rows of the object whose uid starts with the plan's created prefix, as SQL counts them.
ClassMethod CreatedCount(object As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data." _ object _ " WHERE uid %STARTSWITH ?", ..#CreatedPrefix)
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The number of rows of the object (orders or lines), as SQL counts them.
ClassMethod AllCount(object As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data." _ object)
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The number of rows the change journal holds.
ClassMethod JournalRows() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Journal")
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The number of records of the kind that are open, as SQL counts them.
ClassMethod OpenRecords() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.OcuCandidate WHERE kind = ? AND state = 'open'", ..#Kind)
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The rules core run again on the stack's tables (ProbeSource), as the instance's context gives them.
ClassMethod Rules(Output answer As %DynamicObject) As %Status
{
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit sc
    Quit ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.zz_order_probe:rules", ##class(OcuDocket.Flow.Recompute).Arguments(context), .answer)
}

/// The number of days of the part from the first day through the last (both included) on which the probe shows a short day of one
/// whole unit or more; the last day may be empty for no end.
ClassMethod ShortDaysIn(rules As %DynamicObject, part As %String, first As %String, last As %String = "") As %Integer
{
    Set count = 0
    Set days = rules.shortDays.%Get(part)
    If '$IsObject(days) Quit 0
    Set iterator = days.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set day = $ZDateH(row.%Get(0), 3)
        If (day >= $ZDateH(first, 3)) && ((last = "") || (day <= $ZDateH(last, 3))) Set count = count + 1
    }
    Quit count
}

/// The day (YYYY-MM-DD) of a purchase order's requested delivery date, from the date and time the plan sends or a record serves.
ClassMethod DayOf(value As %String) As %String
{
    Quit $Extract(value, 1, 10)
}

/// Asserts that every create of the plan reads back through the data API and through SQL with every planned value (an order's
/// status, supplier, placed and requested dates and value; a line's order, part, line number, quantity, value and status): DW-427.
Method AssertRowsRead(plan As %DynamicObject, label As %String)
{
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.index, .operation) {
        Set values = operation.values, uid = operation.uid
        Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf(operation.object), uid, .record)
        If '$$$AssertStatusOK(sc, label _ ": " _ uid _ " is served by the data API") Continue
        If operation.object = "PurchaseOrder" {
            Do $$$AssertEquals(record.supplierId _ "|" _ record.orderStatus, values.supplierId _ "|" _ values.orderStatus, label _ ": " _ uid _ " serves its supplier and status")
            Do $$$AssertEquals(..DayOf(record.orderPlacedDate) _ "|" _ ..DayOf(record.requestedDeliveryDate), ..DayOf(values.orderPlacedDate) _ "|" _ ..DayOf(values.requestedDeliveryDate), label _ ": " _ uid _ " serves its dates")
            Do $$$AssertEquals(+record.orderValue, +values.orderValue, label _ ": " _ uid _ " serves its value")
            Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT supplierId, orderStatus, orderPlacedDate, requestedDeliveryDate, orderValue FROM SC_Data.PurchaseOrder WHERE uid = ?", uid)
            If '$$$AssertTrue(result.%Next(), label _ ": " _ uid _ " is in the SQL table") Continue
            Do $$$AssertEquals(result.%Get("supplierId") _ "|" _ result.%Get("orderStatus"), values.supplierId _ "|" _ values.orderStatus, label _ ": SQL reads " _ uid _ "'s supplier and status")
            Do $$$AssertEquals(..DayOf(result.%Get("orderPlacedDate")) _ "|" _ ..DayOf(result.%Get("requestedDeliveryDate")), ..DayOf(values.orderPlacedDate) _ "|" _ ..DayOf(values.requestedDeliveryDate), label _ ": SQL reads " _ uid _ "'s dates")
            Do $$$AssertEquals(+result.%Get("orderValue"), +values.orderValue, label _ ": SQL reads " _ uid _ "'s value")
        } Else {
            Do $$$AssertEquals(record.purchaseOrderId _ "|" _ record.productId _ "|" _ record.lineNumber _ "|" _ record.status, values.purchaseOrderId _ "|" _ values.productId _ "|" _ values.lineNumber _ "|" _ values.status, label _ ": " _ uid _ " serves its order, part, line number and status")
            Do $$$AssertEquals(+record.quantity _ "|" _ +record.value, +values.quantity _ "|" _ +values.value, label _ ": " _ uid _ " serves its quantity and value")
            Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT purchaseOrderId, productId, lineNumber, quantity, value, status FROM SC_Data.PurchaseOrderLine WHERE uid = ?", uid)
            If '$$$AssertTrue(result.%Next(), label _ ": " _ uid _ " is in the SQL table") Continue
            Do $$$AssertEquals(result.%Get("purchaseOrderId") _ "|" _ result.%Get("productId") _ "|" _ result.%Get("lineNumber") _ "|" _ result.%Get("status"), values.purchaseOrderId _ "|" _ values.productId _ "|" _ values.lineNumber _ "|" _ values.status, label _ ": SQL reads " _ uid _ "'s order, part, line number and status")
            Do $$$AssertEquals(+result.%Get("quantity") _ "|" _ +result.%Get("value"), +values.quantity _ "|" _ +values.value, label _ ": SQL reads " _ uid _ "'s quantity and value")
        }
    }
}

/// The calls of a plan as the fixture records them: "create <uid>" for each operation, joined by commas.
ClassMethod CallsOf(plan As %DynamicObject) As %String
{
    Set text = ""
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.index, .operation) {
        Set text = text _ $Select(text = "": "", 1: ",") _ operation.op _ " " _ operation.uid
    }
    Quit text
}

/// The effect line the decision serves for the option, as a text of its parts: name, before and after (text and value).
ClassMethod EffectText(line As %DynamicObject) As %String
{
    Quit line.name _ "|" _ line.before.text _ "|" _ line.before.value _ "|" _ line.after.text _ "|" _ line.after.value
}

/// The effect line of the option with the id in the decision the API serves now, as EffectText gives it, and a count of the lines.
Method ServedEffect(optionId As %String, Output lines As %Integer) As %String
{
    Set answer = ..Get("/v1/decisions/" _ ..#KindUid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Set effect = ..OptionOf(answer.data, optionId).effect
    Set lines = effect.%Size()
    Quit $Select(lines = 0: "", 1: ..EffectText(effect.%Get(0)))
}

Method TestThePlanOfEachOrderingOptionIsTheCreatesOfTheStoryAndOrderNothingPlansNothing()
{
    If '..Guard() Quit
    Set supplier = ..Engine("supplier-choice.supplier")
    For option = "full-order", "cautious" {
        Set key = $Select(option = "full-order": "full", 1: "cautious")
        Do $$$AssertStatusOK(..PlanOf(option, .answer), option _ ": the instance works the plan")
        If '$$$AssertTrue(answer.found, option _ ": the plug-in returns the decision") Continue
        Set operations = answer.plan.operations
        Do $$$AssertEquals(answer.plan.%GetTypeOf("logRecord"), "null", option _ ": there is no log record")
        Do $$$AssertEquals(operations.%Size(), 2 * ..PartsWith(key), option _ ": an order and a line for each part with units")
        Set total = 0
        For place = 0:2:operations.%Size() - 1 {
            Set order = operations.%Get(place), line = operations.%Get(place + 1)
            Set segment = ..SegmentOf(line)
            Do $$$AssertEquals(order.op _ "|" _ order.object _ "|" _ order.uid, "create|PurchaseOrder|" _ ..#CreatedPrefix _ (place + 1), option _ ": row " _ (place + 1) _ " creates the order")
            Do $$$AssertEquals(line.op _ "|" _ line.object _ "|" _ line.uid, "create|PurchaseOrderLine|" _ ..#CreatedPrefix _ (place + 2), option _ ": row " _ (place + 2) _ " creates its line")
            Do $$$AssertEquals(order.values.supplierId _ "|" _ order.values.orderStatus, supplier _ "|Open", option _ ": " _ segment _ " goes to the engine's supplier, open")
            Do $$$AssertEquals(..DayOf(order.values.orderPlacedDate) _ "|" _ order.values.orderPlacedDate, ..#AsOf _ "|" _ ..#AsOf _ "T00:00:00Z", option _ ": " _ segment _ " is placed on the as-of date")
            Do $$$AssertEquals(order.values.requestedDeliveryDate, ..PartFigure(segment, "delivery") _ "T00:00:00Z", option _ ": " _ segment _ " is delivered on its delivery day")
            Do $$$AssertEquals(order.values.orderValue _ "|" _ line.values.value, ..PartFigure(segment, key _ "-cost") _ "|" _ ..PartFigure(segment, key _ "-cost"), option _ ": " _ segment _ " order and line hold the part's cost")
            Do $$$AssertEquals(line.values.purchaseOrderId _ "|" _ line.values.quantity _ "|" _ line.values.status, order.uid _ "|" _ ..PartFigure(segment, key) _ "|Active", option _ ": " _ segment _ " line names its order, its units and is active")
            Set total = total + order.values.orderValue
        }
        Do $$$AssertEquals(total, +..Figure(key _ ".cost"), option _ ": the orders add up to the option's cost")
    }
    Do $$$AssertStatusOK(..PlanOf("order-nothing", .answer), "order-nothing: the instance works the plan")
    Do $$$AssertEquals(answer.plan.operations.%Size() _ "|" _ answer.plan.%GetTypeOf("logRecord"), "0|null", "order-nothing plans nothing and has no log record")
}

Method TestAnApproveOfTheFullOrderCreatesEveryOrderAndLineAndTheRulesCoreSeesThemOnOrder()
{
    If '..Guard() Quit
    Set id = ..Press("full-order", .amount)
    Do $$$AssertEquals(amount, ..Figure("full.cost"), "the amount shown is the full order's cost")
    Do $$$AssertStatusOK(..PlanOf("full-order", .answer), "the instance works the plan")
    Set plan = answer.plan
    Set served = ..ServedEffect("full-order", .lines)
    Set journal = ..JournalRows(), orders = ..AllCount("PurchaseOrder"), purchaseLines = ..AllCount("PurchaseOrderLine"), entries = ..Entries()
    Set outcome = ..Approve("full-order", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals(..Calls(), ..CallsOf(plan), "the executor made the plan's creates in order")
    Do $$$AssertEquals(..AllCount("PurchaseOrder"), orders + ..PartsWith("full"), "an order was created for each part the full order orders")
    Do $$$AssertEquals(..AllCount("PurchaseOrderLine"), purchaseLines + ..PartsWith("full"), "and a line for each")
    Do ..AssertRowsRead(plan, "full order")
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
    Set rules = ""
    Do $$$AssertStatusOK(..Rules(.rules), "the rules core runs again on the stack's tables")
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.index, .operation) {
        If operation.object '= "PurchaseOrderLine" Continue
        Set part = operation.values.productId, order = plan.operations.%Get(index - 1)
        Set delivery = ..DayOf(order.values.requestedDeliveryDate)
        Do $$$AssertEquals(delivery, ..PartFigure($ZConvert(part, "L"), "delivery"), part _ ": the order is delivered on the delivery day of the files")
        Do $$$AssertEquals(..ShortDaysIn(rules, part, delivery), 0, part _ ": no short day from its delivery day through the horizon")
        Set line = rules.onOrder.%Get(operation.uid)
        If $$$AssertTrue($IsObject(line), part _ ": the new line counts as on order") {
            Do $$$AssertEquals(line.part _ "|" _ line.units _ "|" _ line.requested, part _ "|" _ operation.values.quantity _ "|" _ delivery, part _ ": with its units on its delivery day")
        }
    }
    Set segment = ..TooSoonSegment()
    Set late = $ZConvert(segment, "U")
    Set soon = ..Engine("order-by." _ segment _ ".too-soon")
    Do $$$AssertEquals(..ShortDaysIn(rules, late, soon, soon), 1, late _ ": its short day before the delivery day is still there")
    Do $$$AssertEquals(rules.shortDays.%Get(late).%Get(0).%Get(1), ..PartFigure(segment, "too-soon.short"), "and it is short by the units of the files")
    Do $$$AssertEquals(rules.shortDays.%Get(late).%Size(), 1, "it is the only one")
    Do $$$AssertEquals(rules.candidate, 0, "the rules core raises no decision any more")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Do $$$AssertEquals(entry.result _ "|" _ entry.decision, "done|" _ ..#KindUid, "a done entry of the decision")
    Do $$$AssertEquals(entry.effect, "You ordered the full shortfall: " _ $FNumber(..Figure("full.units"), ",") _ " units for $" _ $FNumber(..Figure("full.cost"), ",", 2) _ ".", "its sentence is the full order's")
    Do $$$AssertEquals(entry.figures.%Size(), lines, "its figures are the one effect line the decision served")
    Do $$$AssertEquals(..EffectText(entry.figures.%Get(0)), served, "and the line is the served one, before and after")
    Do $$$AssertEquals(served, ..Text("order-short-parts.effect.not-built") _ "|$" _ $FNumber(..Figure("money-at-risk"), ",", 2) _ "|" _ ..Figure("money-at-risk") _ "|$" _ $FNumber(..Figure("full.at-risk-after"), ",", 2) _ "|" _ ..Figure("full.at-risk-after"), "the line reads the money at risk before and the figure of the files after")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the candidate is settled")
    Do $$$AssertEquals(..Record(id).Outcome _ "|" _ ..Record(id).Sentence, "applied|" _ entry.effect, "the press says the same sentence")
}

Method TestAForcedFailureAtRow3DeletesTheCreatedRowsInReverseOrderAndAPlanOfAMissingSupplierOrPartIsRefused()
{
    If '..Guard() Quit
    Set id = ..Press("full-order", .amount)
    Do $$$AssertStatusOK(..PlanOf("full-order", .answer), "the instance works the plan")
    Set plan = answer.plan
    Set journal = ..JournalRows(), entries = ..Entries(), orders = ..AllCount("PurchaseOrder"), purchaseLines = ..AllCount("PurchaseOrderLine")
    Set ^OcuDocket.Test("executor", "commit", 3) = 1
    Set outcome = ..Approve("full-order", id)
    Kill ^OcuDocket.Test("executor", "commit")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Approve failed and changed 1")
    Do $$$AssertEquals(..Calls(), "create " _ ..#CreatedPrefix _ "1,create " _ ..#CreatedPrefix _ "2,create " _ ..#CreatedPrefix _ "3,delete " _ ..#CreatedPrefix _ "3,delete " _ ..#CreatedPrefix _ "2,delete " _ ..#CreatedPrefix _ "1", "three creates, then the three deletes in reverse order")
    Do $$$AssertEquals(..CreatedCount("PurchaseOrder") _ "|" _ ..CreatedCount("PurchaseOrderLine"), "0|0", "no order or line of the kind remains (SQL)")
    Do $$$AssertEquals(..AllCount("PurchaseOrder") _ "|" _ ..AllCount("PurchaseOrderLine"), orders _ "|" _ purchaseLines, "the purchase order tables hold what they held")
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.index, .operation) {
        Do $$$AssertStatusNotOK(##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf(operation.object), operation.uid, .gone), operation.uid _ " is not served by the data API")
    }
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are not stopped")
    Set row = ..Row(..#KindUid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..Newest()
    If $$$AssertTrue($IsObject(entry), "the log holds an entry") Do $$$AssertEquals(entry.result, "failed", "it is a failed entry")
    Do $$$AssertEquals(..Record(id).Outcome, "failed", "the press is failed")
    For case = "supplier", "part" {
        Do ..ClearCreated()
        Do $$$AssertEquals(..CreatedCount("PurchaseOrder") _ "|" _ ..CreatedCount("PurchaseOrderLine"), "0|0", case _ ": the case starts with no order or line of the kind")
        Set refused = {}.%FromJSON(plan.%ToJSON())
        If case = "supplier" Do refused.operations.%Get(0).values.%Set("supplierId", "SUP-9999")
        If case = "part" Do refused.operations.%Get(1).values.%Set("productId", "PART-9999")
        Kill ^OcuDocket.Test("executor")
        Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(refused, ..#At, .result, .cause)
        Do $$$AssertStatusNotOK(sc, case _ ": the status is an error")
        Do $$$AssertEquals(result, "failed", case _ ": the result is failed")
        Do $$$AssertEquals(..Calls(), "", case _ ": the plan is refused before any call")
        Do $$$AssertEquals(..CreatedCount("PurchaseOrder") _ "|" _ ..CreatedCount("PurchaseOrderLine"), "0|0", case _ ": nothing was created")
    }
}

Method TestAnApproveOfTheCautiousOrderCreatesTwoRowsStatesTheRemainingShortfallAndStaysSettledAfterARecompute()
{
    If '..Guard() Quit
    Set id = ..Press("cautious", .amount)
    Do $$$AssertEquals(amount, ..Figure("cautious.cost"), "the amount shown is the cautious order's cost")
    Do $$$AssertStatusOK(..PlanOf("cautious", .answer), "the instance works the plan")
    Set plan = answer.plan
    Set served = ..ServedEffect("cautious", .lines)
    Set outcome = ..Approve("cautious", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals(plan.operations.%Size(), 2 * ..PartsWith("cautious"), "the plan holds an order and its line for each part the cautious order orders")
    Do $$$AssertEquals(..Calls(), ..CallsOf(plan), "the executor made the plan's creates in order")
    Do $$$AssertEquals(..CreatedCount("PurchaseOrder") _ "|" _ ..CreatedCount("PurchaseOrderLine"), ..PartsWith("cautious") _ "|" _ ..PartsWith("cautious"), "those orders and lines were created")
    Do ..AssertRowsRead(plan, "cautious order")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(entry.effect, "You ordered what is needed through " _ ##class(OcuDocket.Text.Formatter).Date(..Figure("cautious.through")) _ ". The remaining shortfall is " _ $FNumber(..Figure("cautious.remaining"), ",") _ " units.", "its sentence states the remaining shortfall")
    Do $$$AssertEquals(..EffectText(entry.figures.%Get(0)), served, "its figure is the served effect line")
    Do $$$AssertEquals(+entry.figures.%Get(0).after.value, +..Figure("cautious.at-risk-after"), "which ends at the money at risk the files give")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the candidate is settled")
    Set rules = ""
    Do $$$AssertStatusOK(..Rules(.rules), "the rules core runs again on the stack's tables")
    Set order = plan.operations.%Get(0)
    Set part = plan.operations.%Get(1).values.productId
    Do $$$AssertEquals(..ShortDaysIn(rules, part, ..DayOf(order.values.requestedDeliveryDate), ..Figure("cautious.through")), 0, part _ ": no short day from its delivery day through the end of the month")
    Set after = $ZDate($ZDateH(..Figure("cautious.through"), 3) + 1, 3)
    Do $$$AssertTrue(..ShortDaysIn(rules, part, after) > 0, part _ ": it is short again after the month end, the remaining shortfall")
    Do $$$AssertEquals(rules.candidate, 1, "the rules core still works a decision for the rest")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Do $$$AssertStatusOK(..Recompute(), "a recompute runs")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark), "and its reconcile is settled")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the record stays settled")
    Do $$$AssertEquals(..OpenRecords(), 0, "and no open record of the kind exists")
}

Method TestAnApproveOfOrderNothingCallsNoExecutorChangesNoOrderAndKeepsItsEntry()
{
    If '..Guard() Quit
    Set id = ..Press("order-nothing", .amount)
    Do $$$AssertEquals(amount, "", "order nothing has no amount")
    Set orders = ..AllCount("PurchaseOrder"), purchaseLines = ..AllCount("PurchaseOrderLine"), entries = ..Entries(), journal = ..JournalRows()
    Set outcome = ..Approve("order-nothing", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "the executor was not called")
    Do $$$AssertEquals(..AllCount("PurchaseOrder") _ "|" _ ..AllCount("PurchaseOrderLine"), orders _ "|" _ purchaseLines, "no order or line was created")
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the candidate is settled")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ ..Text("log.effect.nothing-changed"), "a done entry that says nothing was changed")
    Do $$$AssertEquals(entry.figures.%Size(), 0, "with no figures")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Do $$$AssertStatusOK(..Recompute(), "a recompute runs")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark), "and its reconcile is settled")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the record stays settled")
    Do $$$AssertEquals(..Entries(), entries + 1, "and the entry is still there")
}

Method TestAnApproveOfOrderNothingWhoseDecisionThePlugInNoLongerReturnsFailsAndOrdersNothing()
{
    If '..Guard() Quit
    Set orders = ..AllCount("PurchaseOrder"), purchaseLines = ..AllCount("PurchaseOrderLine"), journal = ..JournalRows()
    Do ..ApproveGone("order-nothing")
    Do $$$AssertEquals(..AllCount("PurchaseOrder") _ "|" _ ..AllCount("PurchaseOrderLine"), orders _ "|" _ purchaseLines, "no order or line was created")
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
}

/// As of the date of OrderShortPartsLateTest (December 18 to 31: no order placed that day covers a short day through the month
/// end), the decision is the late shape, with the full order and order nothing only. Order nothing pressed while the plug-in no
/// longer returns the decision fails like any option and orders nothing. The as-of date is set from that class and not typed, the
/// short today decisions of that date are kept quiet as that class keeps them, and EndLate puts both back after the test. Before
/// the press, the instance works the full order and refuses a plan of cautious, which the late shape does not list.
Method TestALateApproveOfOrderNothingWhoseDecisionIsGoneFailsAndOrdersNothing()
{
    If '..Guard() Quit
    Set late = "OcuDocket.Test.Flow.OrderShortPartsLateTest"
    Set uids = $Parameter(late, "ShortUids")
    Set ^||OrderShortPartsPlanLate = uids
    Set ^OcuDocket.Config("asOf") = $Parameter(late, "AsOf")
    For place = 1:1:$Length(uids, " ") {
        Set uid = $Piece(uids, " ", place)
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.QuietFixture).Quiet(uid, $Piece(uid, "__", 1)), uid _ " is kept quiet")
    }
    If $$$AssertStatusOK(..PlanOf("full-order", .full), "as of that date the instance works the plan of the full order") {
        Do $$$AssertTrue(full.found, "and the plug-in returns the decision")
    }
    Do $$$AssertStatusNotOK(..PlanOf("cautious", .cautious), "and refuses a plan of cautious: the decision is the late shape, which lists no cautious option")
    Set orders = ..AllCount("PurchaseOrder"), purchaseLines = ..AllCount("PurchaseOrderLine"), journal = ..JournalRows()
    // The option goes through a variable: ci/tests/leave-as-is-one-path.test.sh replaces only the first literal ApproveGone("order-nothing").
    Set option = "order-nothing"
    Do ..ApproveGone(option)
    Do $$$AssertEquals(..AllCount("PurchaseOrder") _ "|" _ ..AllCount("PurchaseOrderLine"), orders _ "|" _ purchaseLines, "no order or line was created")
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
    Do $$$AssertStatusOK(..EndLate(), "the quiet records of that date are taken away, read back")
    Do $$$AssertEquals(^OcuDocket.Config("asOf"), ..#AsOf, "the as-of date is back at the class's own")
}

Method TestTheFullOrderAsksFirstWithItsAgreeTextTheOthersDoNotAndAPressWithAnotherAmountWritesNoOrder()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record, and it is listed")
    Set answer = ..Get("/v1/decisions/" _ ..#KindUid, .status)
    Do $$$AssertEquals(status, "200", "the decision is served")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "the context is loaded")
    Set large = context.Settings.%Get($Parameter("OcuDocket.Ops.LargeAmountSetting", "Key"))
    If large = "" Set large = $Parameter("OcuDocket.Ops.LargeAmountSetting", "Default")
    Set full = ..OptionOf(answer.data, "full-order"), cautious = ..OptionOf(answer.data, "cautious"), nothing = ..OptionOf(answer.data, "order-nothing")
    Do $$$AssertTrue(+..Figure("full.cost") >= +large, "the full order is at or above the large amount " _ large)
    Do $$$AssertTrue(+..Figure("cautious.cost") < +large, "the cautious order is below it")
    Do $$$AssertEquals(full.asksFirst _ "|" _ full.agreeLabel, "1|Agree to order $" _ $FNumber(..Figure("full.cost"), ",", 2), "the full order asks first with its agree text")
    Do $$$AssertEquals(cautious.asksFirst, 0, "the cautious order does not ask first")
    Do $$$AssertEquals(nothing.asksFirst, 0, "order nothing does not ask first")
    Do $$$AssertEquals(nothing.agreeLabel, "Approve", "and its agree text is Approve")
    Set rests = {"uid": (..#KindUid), "optionId": "full-order", "amountShown": "1.00"}
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Begin(..#Who, "screen", ..#Command, rests.%ToJSON(), "[]", .id), "a press that shows another amount is written")
    Set orders = ..AllCount("PurchaseOrder"), purchaseLines = ..AllCount("PurchaseOrderLine")
    Set outcome = ..Approve("full-order", id)
    Do $$$AssertEquals(outcome.Outcome, "failed", "its Approve fails")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "the executor was not called")
    Do $$$AssertEquals(..AllCount("PurchaseOrder") _ "|" _ ..AllCount("PurchaseOrderLine"), orders _ "|" _ purchaseLines, "no order or line was written")
}

/// A decision raised and approved without a Press: the Approve fails, the reconcile it queues closes the issue under the analysis
/// that waits on its task, and the product leaves that analysis running. The class's teardown (DecisionPlanCase.OnAfterOneTest,
/// called here as the test manager calls it) ends it, and the analysis count of the issue is 0 afterwards.
Method TestAFailedApproveWithoutAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheTeardown()
{
    If '..Guard() Quit
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record, and it is listed")
    Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
    If '$$$AssertTrue(issue '= "", "the record holds an issue") Quit
    Set rests = {"uid": (..#KindUid), "optionId": "full-order", "amountShown": "1.00"}
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Begin(..#Who, "screen", ..#Command, rests.%ToJSON(), "[]", .id), "a press that shows another amount is written")
    Set outcome = ..Approve("full-order", id)
    Do $$$AssertEquals(outcome.Outcome, "failed", "its Approve fails")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark), "and the reconcile it queued is settled")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(issue), ##class(OcuDocket.Product.Issues).#Closed, "the reconcile closed the decision's issue")
    Do $$$AssertEquals(..Uncompleted(issue), 1, "an analysis of the decision's issue is uncompleted before the teardown")
    Do $$$AssertStatusOK(..OnAfterOneTest("TestAFailedApproveWithoutAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheTeardown"), "the teardown ends it and the clean-up runs")
    Do $$$AssertEquals(..Uncompleted(issue), 0, "no analysis of the decision's issue is uncompleted after the teardown")
}

/// The product closes the issue of a decision under its waiting analysis: the record is kept from the KPI for one kpiissues call
/// and is withdrawn after it (a withdrawn record is not raised again, so the reconciler's timer cannot re-raise it in the middle of
/// the test; the re-raise of an open decision is ReraiseTest's). EndAnalysis as Press calls it answers an error and writes no status
/// back, so a press of that decision fails. The teardown (EndRaised) ends the analysis and answers an error that says the product
/// closed the issue, so the fault always shows.
Method TestAnIssueTheProductClosedUnderAWithdrawnDecisionFailsThePressAndTheTeardown()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record, and it is listed")
    Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid), closed = ##class(OcuDocket.Product.Issues).#Closed
    If '$$$AssertTrue(issue '= "", "the record holds an issue") Quit
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "Unlist", ..#KindUid, "settled"), "the record is kept from the KPI")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube is built without it")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise(##class(OcuDocket.Ops.OrderShortPartsKpi).KpiNameOf()), "the product works the KPI's issues")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "Unlist", ..#KindUid, "withdrawn"), "the record is withdrawn")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(issue) _ "|" _ ..Uncompleted(issue), closed _ "|1", "the product closed the issue, and its analysis is uncompleted")
    Do $$$AssertStatusNotOK(..EndAnalysis(issue), "what a press calls answers an error")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(issue) _ "|" _ ..Uncompleted(issue), closed _ "|1", "and leaves the issue and the analysis as the product left them")
    Set sc = ..EndRaised("TestAnIssueTheProductClosedUnderAWithdrawnDecisionFailsThePressAndTheTeardown")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ ("The product closed the issue " _ issue), "the teardown answers an error that says so: " _ $System.Status.GetErrorText(sc))
    Do $$$AssertEquals(..Uncompleted(issue), 0, "and no analysis of the issue is uncompleted after it")
}

}
