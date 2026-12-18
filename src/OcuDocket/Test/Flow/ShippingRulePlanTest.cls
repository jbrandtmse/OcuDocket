/// Pins the plan of the shipping rule decision (kind shipping-rule, python/ocudocket/kinds/shipping_rule.py) and its Approve on a
/// stack, over the real plug-in and the supplied dataset the install loaded, as of the date ListsCase sets. It extends
/// OcuDocket.Test.Flow.DecisionPlanCase (the plan, press and approve helpers it shares with StopBuyingPlanTest, over
/// OcuDocket.Test.Api.ShippingRuleCase), which prepares the instance (steps, minimum days, the kind recorded as a feature, the issue
/// KPI), writes the decision's record (Raise) and puts everything back, as ShippingRuleTest's does. The plan is asked of the
/// instance (ocudocket_io.recompute:plan) and applied through the executor: one set row on the OcuSetting record minimum-days that
/// reads "14" afterwards, and a forced failure partway (OcuDocket.Test.Flow.ExecutorFixture) that puts the minimum days back to
/// 21. The Approve is a test-only subclass of OcuDocket.Flow.Approve (CommandSource, as ApproveTest's) whose executor is the
/// fixture and whose recompute records what was true when it ran: the minimum days of its context and the units the engine
/// calls shippable under it, worked by a test-only Python function planted in the instance's package (ProbeSource, planted as
/// CandidateKpiFixture plants its plug-ins). The class plants the function before any other call of Python in the process and
/// restarts the change item, so run it in a session of its own. The tests: the plan is one row the executor accepts; the forced
/// failure; the Approve of relax-14 reloads the context before its recompute (the units move from the 21-day to the 14-day figure
/// of expected/); a reload that fails is logged and the recompute and the reconcile still run; keep answers with the quoted
/// sentence and changes nothing; an Approve of keep-21 whose decision the plug-in no longer returns fails like any option and leaves the
/// rule at 21 (DecisionPlanCase.ApproveGone); and the 14-day names of every loaded plug-in's expected file are compared with what the plug-in
/// works out (Fourteen reads the owners from expected:owners and the loaded plug-ins, never from a guessed id), shown with a
/// test-only stand-in plug-in (StandInSource) that is off while its step is not on and loaded when it is. STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes the minimum days, the decision's record,
/// press records and log entries, plants a file and restarts the change item. The unknown-dataset setting of the reload test is
/// put back by the test and again after it. Each Approve names the press record that Press wrote (PressId), as the analysis process
/// does, and the class keeps the real stop buying decision quiet (QuietStopBuying), so that no analysis of it is left running when
/// the class ends. The class ends with ^OcuDocket.State as it found it, an empty one included.
Class OcuDocket.Test.Flow.ShippingRulePlanTest Extends OcuDocket.Test.Flow.DecisionPlanCase
{

Parameter Command = "OcuDocket.Test.Flow.ZzShippingCommand";

/// The class asserts on the shipping rule only: the real stop buying decision is kept quiet.
Parameter QuietStopBuying As BOOLEAN = 1;

/// The test-only Python function, below the instance's package.
Parameter ProbeFile = "ocudocket_io/zz_shipping_probe.py";

/// The instant the plans are applied at.
Parameter At = "2026-12-11T10:20:30Z";

/// The expected owner of the engine's step 1 figures, and the figures the tests compare the probe with.
Parameter Step1Owner = "step-1-engine";

/// The test-only stand-in for a plug-in that states a 14-day figure of its own (the pack-first list and the eighth KPI will, ruling
/// U-138): the module below the instance's package, its plug-in id, the step that switches it on (never one of the install's
/// steps) and the figure it states.
Parameter StandInFile = "ocudocket/kinds/zz_shipping_standin.py";

Parameter StandIn = "zz-shipping-standin";

Parameter StandInStep = "zz-standin";

Parameter StandInFigure = "standin.shippable.14.units";

/// The person the tests press as.
Parameter Who = "Zz Shipping Sam";

/// Approve with the executor's fault seam and a Recheck that asks the plug-in for a subject it does not return while the switch
/// ^OcuDocket.Test("gone") is set (DecisionPlanCase.GoneOf). When ^OcuDocket.Test("shipping-rule","reloadFail") is set, AwaitAction (the call just
/// before the reload) sets the dataset of the install's record to one that has no manifest, which makes Context.Reload fail; the
/// recompute puts the record back first, so that it and the reconcile run on a valid record, then notes the minimum days of its
/// context and the units the probe works under it.
XData CommandSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Approve
    {
    Parameter Step = "@STEP@";
    Parameter Executor = "OcuDocket.Test.Flow.ExecutorFixture";
    Method AwaitAction(issueUid As %String)
    {
        If +$Get(^OcuDocket.Test("shipping-rule", "reloadFail")) {
            Set ^OcuDocket.Test("shipping-rule", "dataset") = $Get(^OcuDocket.Config("dataset"))
            Set ^OcuDocket.Config("dataset") = "no-such-dataset-zz"
        }
        Do ##super(issueUid)
    }
    Method Recheck(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, record As %DynamicObject, Output item As %DynamicObject, Output option As %DynamicObject, Output plan As %DynamicObject, Output recordOfPlan As %DynamicObject) As %String
    {
        Quit ##super(context, press, ##class(OcuDocket.Test.Flow.DecisionPlanCase).GoneOf(record), .item, .option, .plan, .recordOfPlan)
    }
    ClassMethod Recompute(context As OcuDocket.Core.Context, Output queued As %Boolean) As %Status
    {
        If $Data(^OcuDocket.Test("shipping-rule", "dataset")) {
            Set saved = ^OcuDocket.Test("shipping-rule", "dataset")
            If saved = "" {
                Kill ^OcuDocket.Config("dataset")
            } Else {
                Set ^OcuDocket.Config("dataset") = saved
            }
            Kill ^OcuDocket.Test("shipping-rule", "dataset")
        }
        Set ^OcuDocket.Test("shipping-rule", "seen") = context.Plain().settings."minimum-days"
        Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.zz_shipping_probe:units", ##class(OcuDocket.Flow.Recompute).Arguments(context), .answer)
        Set ^OcuDocket.Test("shipping-rule", "units") = $Select($$$ISOK(sc): answer.units, 1: "the probe failed: " _ $System.Status.GetOneErrorText(sc))
        Quit ##super(context, .queued)
    }
    }
}

/// The test-only Python function: the units that are shippable on the context's as-of date under the context's minimum days, read
/// from the tables of the dataset as the recompute reads them. It adds nothing to the engine.
XData ProbeSource [ MimeType = text/plain ]
{
    from ocudocket.engine import stock
    from ocudocket_io import manifest, tables


    def units(dataset_folder, steps, context, readings=None):
        read = tables.read(manifest.load(dataset_folder), tables._iris_query)
        days = int(context["settings"]["minimum-days"])
        found = stock.shippable_stock(stock.inventory_lots(read), stock.unit_prices(read), context["asOf"], days)
        return {"minimumDays": days, "units": int(found["units"])}
}

/// The test-only stand-in plug-in: it finds no candidate and states one figure, whose name carries 14 days: the units the engine
/// calls shippable under 14 days. It is imported only when its step is on.
XData StandInSource [ MimeType = text/plain ]
{
    from ocudocket.engine import stock

    STEP = "zz-standin"
    KIND = "zz-shipping-standin"


    def detect(tables, context, readings):
        return []


    def figures(tables, context):
        found = stock.shippable_stock(stock.inventory_lots(tables), stock.unit_prices(tables), context["asOf"], 14)
        return {"standin.shippable.14.units": int(found["units"])}
}

/// Plants the function and the stand-in first, before the process calls Python (a process that loaded the package before the file appeared
/// refuses every later call), then ShippingRuleCase's preparation, then compiles the command and restarts the change item so that
/// its job loads the package with the function. A flag notes the plant, so that the files are taken away even when a step after
/// it ends the preparation, and a flag notes that ^OcuDocket.State was copied (the copy may be empty), so that Unprepare puts it back.
Method OnBeforeAllTests() As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit ##super()
    Kill ^||ShippingPlanState
    Merge ^||ShippingPlanState = ^OcuDocket.State
    Set ^||ShippingPlanStateTaken = 1
    Set ^||ShippingPlanPlanted = 1
    Set sc =##class(OcuDocket.Test.Rules.BridgeTest).WriteFile(..#ProbeFile, ..Source("ProbeSource"))
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Rules.BridgeTest).WriteFile(..#StandInFile, ..Source("StandInSource"))
    If $$$ISERR(sc) {
        Do ..Unprepare()
        Quit sc
    }
    Set sc = ##super()
    If $$$ISERR(sc) || ('..Ready) {
        Do ..Unprepare()
        Quit sc
    }
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a"))
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $$$ISERR(sc) {
        Do ..Clean()
        Do ..Restore()
        Do ..Unprepare()
        Set ..Ready = 0
    }
    Quit sc
}

/// ShippingRuleCase's own teardown first, then takes away what the class planted and made and puts ^OcuDocket.State back as the
/// class found it (last, so that no clean after it removes a node of it).
Method OnAfterAllTests() As %Status
{
    Set sc = ##super()
    If $Get(^||ShippingPlanPlanted) Do ..Unprepare()
    Quit sc
}

/// Removes the function, the stand-in and its figure file, then the command class, restarts the change item so that its job no
/// longer holds the function, and puts ^OcuDocket.State back as OnBeforeAllTests found it, also when it held no node.
ClassMethod Unprepare()
{
    For file = ..#ProbeFile, ..#StandInFile {
        Set path = ##class(%File).NormalizeFilename($SYSTEM.Util.ManagerDirectory() _ "python/" _ file)
        If ##class(%File).Exists(path) Do ##class(%File).Delete(path)
    }
    Do ..RemoveStandInFigures()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Command)
    Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $Get(^||ShippingPlanStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||ShippingPlanState
    }
    Kill ^||ShippingPlanState, ^||ShippingPlanStateTaken
    Kill ^||ShippingPlanPlanted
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

/// The test nodes and the minimum days are as the tests need them, before each test.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test
    Quit ##super(testname)
}

/// Puts the dataset record, the steps, the stand-in's figure file and the minimum days back, then the base class's clean, which removes the records, nodes and press records of the test.
Method OnAfterOneTest(testname As %String) As %Status
{
    Do ..RestoreDataset()
    Do ..RemoveStandInFigures()
    If ..Ready {
        Set ^OcuDocket.Config("steps") = ..#Steps
        Do ..SetMinimum(..#Minimum)
    }
    Quit ##super(testname)
}

/// ShippingRuleCase's clean, and the press records, the log entries and the action nodes the Approve of a test left.
ClassMethod Clean()
{
    Do ##super()
    Do ..RestoreDataset()
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who %STARTSWITH ?", "Zz Shipping")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who %STARTSWITH ?", "Zz Shipping")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// Puts the install's dataset record back when the reload test changed it.
ClassMethod RestoreDataset()
{
    If '$Data(^OcuDocket.Test("shipping-rule", "dataset")) Quit
    Set saved = ^OcuDocket.Test("shipping-rule", "dataset")
    If saved = "" {
        Kill ^OcuDocket.Config("dataset")
    } Else {
        Set ^OcuDocket.Config("dataset") = saved
    }
    Kill ^OcuDocket.Test("shipping-rule", "dataset")
}

/// The figure of the engine's step 1 file of expected/ for the dataset and the as-of date of the install.
ClassMethod Expected(name As %String) As %String
{
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(##class(OcuDocket.Core.Config).Dataset())
    Do args.%Push(##class(OcuDocket.Core.Config).AsOf())
    Do args.%Push([(..#Step1Owner)])
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found)
    If $$$ISERR(sc) || (found.%Size() '= 1) Quit ""
    Quit found.%Get(0).figures.%Get(name)
}

/// The units the probe works as shippable under the minimum days of a context loaded now.
ClassMethod UnitsNow() As %String
{
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit "context: " _ $System.Status.GetOneErrorText(sc)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.zz_shipping_probe:units", ##class(OcuDocket.Flow.Recompute).Arguments(context), .answer)
    Quit $Select($$$ISOK(sc): answer.units, 1: "probe: " _ $System.Status.GetOneErrorText(sc))
}

/// The minimum days the setting holds now, as text.
ClassMethod MinimumNow() As %String
{
    Do ##class(OcuDocket.Core.Context).ReadSettings(.settings)
    Quit settings.%Get("minimum-days")
}

Method TestTheRelaxPlanIsOneSetRowThatTheExecutorAccepts()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..PlanOf("relax-14", .answer), "the instance works the plan of relax-14")
    Do $$$AssertTrue(answer.found, "the plug-in returns the decision")
    Set operations = answer.plan.operations
    Do $$$AssertEquals(operations.%Size(), 1, "one row")
    Set row = operations.%Get(0)
    Do $$$AssertEquals(row.op _ "|" _ row.object _ "|" _ row.uid, "set|" _ $Parameter("OcuDocket.Ops.OcuSettingObject", "ObjectName") _ "|" _ $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Key"), "a set of the minimum days on the settings object")
    Do $$$AssertEquals(row.values.%GetTypeOf("settingValue") _ "|" _ row.values.settingValue, "string|14", "its value is the text 14")
    Do $$$AssertEquals(answer.plan.%GetTypeOf("logRecord"), "null", "and there is no log record")
    Do $$$AssertEquals(..MinimumNow(), "21", "the minimum days reads 21 before")
    Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(answer.plan, ..#At, .result, .cause)
    Do $$$AssertStatusOK(sc, "the executor applies it")
    Do $$$AssertEquals(result, "done", "the result is done")
    Do $$$AssertEquals(..MinimumNow(), "14", "the minimum days reads 14")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "a context loaded now")
    Do $$$AssertEquals(context.Settings.%Get("minimum-days"), "14", "holds 14")
    Do $$$AssertStatusOK(..SetMinimum(..#Minimum), "21 is put back")
    Do $$$AssertEquals(..MinimumNow(), "21", "and reads back")
}

Method TestAForcedFailurePartwayPutsTheMinimumDaysBackTo21()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..PlanOf("relax-14", .answer), "the instance works the plan of relax-14")
    Set plan = answer.plan
    // A second set row on the same record (the install holds the one setting of step 0 only): row 2 fails, row 1 is put back.
    Do plan.operations.%Push({"op": "set", "object": "OcuSetting", "uid": "minimum-days", "values": {"settingValue": "7"}})
    Do $$$AssertEquals(plan.operations.%Size(), 2, "the plan holds the kind's row and a second set row")
    Kill ^OcuDocket.Test("executor")
    Set ^OcuDocket.Test("executor", "fail", 2) = 1
    Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(plan, ..#At, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result, "failed", "the result is failed")
    Do $$$AssertEquals(..Calls(), "set minimum-days,set minimum-days,set minimum-days", "the calls are row 1, row 2 (made to fail) and the put-back of row 1")
    Do $$$AssertEquals(..MinimumNow(), "21", "the minimum days reads 21 again")
    Set journal = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Journal WHERE Uid = ?", "minimum-days")
    Do journal.%Next()
    Do $$$AssertEquals(+journal.%GetData(1), 0, "the journal rows are cleared")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), "changes are not stopped")
    // The plan of one row, failed at its call: never sent, nothing to put back.
    Do $$$AssertStatusOK(..PlanOf("relax-14", .single), "the single row plan")
    Kill ^OcuDocket.Test("executor")
    Set ^OcuDocket.Test("executor", "fail", 1) = 1
    Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(single.plan, ..#At, .result, .cause)
    Do $$$AssertStatusNotOK(sc, "the status is an error")
    Do $$$AssertEquals(result _ "|" _ ..Calls(), "failed|set minimum-days", "the one call is made to fail, and no put-back follows")
    Do $$$AssertEquals(..MinimumNow(), "21", "the minimum days still reads 21")
}

Method TestApprovingRelax14ReloadsTheContextBeforeItsRecompute()
{
    If '..Guard() Quit
    Set shippable21 = ..Expected("stock.shippable.21.units"), shippable14 = ..Expected("stock.shippable.14.units")
    Do $$$AssertTrue(shippable14 > shippable21, "expected/ states more shippable units at 14 days than at 21 (" _ shippable21 _ " to " _ shippable14 _ ")")
    Do $$$AssertEquals(..UnitsNow(), shippable21, "before the press the engine's shippable stock is the 21-day figure of expected/")
    Set id = ..Press("relax-14", .amount)
    Do $$$AssertTrue(amount '= "", "the option asks first, with its amount " _ amount)
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set outcome = ..Approve("relax-14", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the decision is settled")
    Do $$$AssertEquals($Get(^OcuDocket.Test("shipping-rule", "seen")), "14", "the context that the recompute held says 14 days: it was reloaded after the plan")
    Do $$$AssertEquals($Get(^OcuDocket.Test("shipping-rule", "units")), shippable14, "and the engine's shippable stock under it is the 14-day figure of expected/")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued")
    Do $$$AssertEquals(..MinimumNow(), "14", "the setting reads 14")
    Do $$$AssertEquals(..Record(id).Outcome _ "|" _ ..Record(id).Sentence, "applied|" _ ##class(OcuDocket.Text.Renderer).Render("shipping-rule.option.relax-14.name"), "the press is applied and its sentence is the option's rendered name (a relax option has no result sentence)")
    Do $$$AssertStatusOK(..Recompute(), "a later recompute")
    Do $$$AssertEquals(..MinimumNow() _ "|" _ ..Row(..#KindUid).state, "14|settled", "the setting stays 14 and the decision stays settled")
    Do $$$AssertEquals(..UnitsNow(), shippable14, "and the engine's shippable stock stays the 14-day figure")
    Do $$$AssertStatusOK(..SetMinimum(..#Minimum), "21 is put back")
    Do $$$AssertEquals(..MinimumNow(), "21", "and reads back")
}

Method TestAReloadThatFailsIsLoggedAndTheRecomputeAndReconcileStillRun()
{
    If '..Guard() Quit
    Set id = ..Press("relax-14", .amount)
    Set ^OcuDocket.Test("shipping-rule", "reloadFail") = 1
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastLog()
    Set outcome = ..Approve("relax-14", id)
    Do ..RestoreDataset()
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve stays applied")
    Do $$$AssertEquals($Get(^OcuDocket.Test("shipping-rule", "seen")), "21", "the recompute still ran, and its context is as it was: the failed reload left it")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM Ens_Util.Log WHERE ID > ? AND Text [ ?", mark, "The context could not be reloaded after the Approve of " _ ..#KindUid)
    Do result.%Next()
    Do $$$AssertEquals(+result.%GetData(1), 1, "the failure is logged once")
    Do $$$AssertEquals(..MinimumNow(), "14", "the setting reads 14")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the decision is settled")
    Do $$$AssertStatusOK(..SetMinimum(..#Minimum), "21 is put back")
    Do $$$AssertEquals(..MinimumNow(), "21", "and reads back")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).Dataset(), ..#Dataset, "the install's dataset record is as it was")
}

Method TestTheKeepAnswerIsTheQuotedSentenceAndNothingChanges()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..PlanOf("keep-21", .kept), "the instance works the plan of keep-21")
    Do $$$AssertEquals(kept.plan.operations.%Size() _ "|" _ kept.plan.%GetTypeOf("logRecord"), "0|null", "the plan of keeping holds no row and no log record")
    Set id = ..Press("keep-21", .amount)
    Do $$$AssertEquals(amount, "", "keeping has no amount")
    Set outcome = ..Approve("keep-21", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Sentence, ##class(OcuDocket.Text.Renderer).Render("shipping-rule.option.keep-21.result"), "the sentence is the rendered result of the option")
    Do $$$AssertEquals(press.Sentence, "You kept the 3-week rule. Nothing was changed.", "which is the quoted sentence")
    Do $$$AssertEquals(..MinimumNow(), "21", "the setting still reads 21")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "a leave-as-is Approve calls no executor")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the decision is settled")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(..#KindUid, .copy), "and logged, with its copy")
    Do $$$AssertEquals(copy.chosenOption, "keep-21", "the copy holds the choice")
}

Method TestAnApproveOfKeep21WhoseDecisionThePlugInNoLongerReturnsFailsAndTheRuleStays21()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..MinimumNow(), "21", "the setting reads 21 before")
    Do ..ApproveGone("keep-21")
    Do $$$AssertEquals(..MinimumNow(), "21", "the setting still reads 21")
}

Method TestWherePackFirstOrTheEighthKpiIsLoadedTheirExpectedFilesAreRead()
{
    If '..Guard() Quit
    // The stand-in's file states a wrong figure and sits where the install's files sit, but its step is not on: it is not loaded.
    Do $$$AssertStatusOK(..PlantStandInFigures(1), "the stand-in's expected file is written, with a wrong value")
    Do $$$AssertStatusOK(..Fourteen(.loaded, .names, .difference), "the 14-day names of the loaded plug-ins' expected files are compared")
    Do $$$AssertTrue(..Has(loaded, "shipping-rule"), "the plug-in of this story is loaded (" _ loaded _ ")")
    Do $$$AssertNotTrue(..Has(loaded, ..#StandIn), "the stand-in is not loaded while its step is off")
    Do $$$AssertNotTrue(..Has(names, ..#StandIn), "so none of its names is compared, though its file is there and wrong")
    Do $$$AssertEquals(difference, "", "and nothing differs: only the loaded plug-ins' files are read")
}

Method TestALoadedPlugInsFourteenDayNamesAreComparedAndAWrongValueIsRed()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("steps") = ..#Steps _ " " _ ..#StandInStep
    Do $$$AssertStatusOK(..PlantStandInFigures(0), "the stand-in's expected file is written, with the engine's 14-day figure of expected/")
    Do $$$AssertStatusOK(..Fourteen(.loaded, .names, .difference), "the 14-day names of the loaded plug-ins' expected files are compared")
    Do $$$AssertTrue(..Has(loaded, ..#StandIn), "the stand-in is loaded once its step is on (" _ loaded _ ")")
    Do $$$AssertTrue(..Has(names, ..#StandIn _ "/" _ ..#StandInFigure), "its 14-day name is among the names compared (" _ names _ ")")
    Do $$$AssertEquals(difference, "", "and the plug-in works out the figure its file states")
    Do $$$AssertStatusOK(..PlantStandInFigures(1), "the file now states a wrong value")
    Do $$$AssertStatusOK(..Fourteen(.loaded, .names, .difference), "the names are compared again")
    Do $$$AssertTrue(..Has(names, ..#StandIn _ "/" _ ..#StandInFigure), "the name is still compared")
    Do $$$AssertEquals(difference, ..#StandIn _ "/" _ ..#StandInFigure, "and the wrong value is the difference")
}

/// Whether the comma-separated text holds an item that is the name or begins with it and a slash.
ClassMethod Has(text As %String, name As %String) As %Boolean
{
    Set found = 0
    For i = 1:1:$Length(text, ",") {
        Set item = $Piece(text, ",", i)
        If (item = name) || ($Extract(item, 1, $Length(name) + 1) = (name _ "/")) Set found = 1
    }
    Quit found
}

/// The path of the stand-in's file of expected/ for the dataset and the as-of date of the install.
ClassMethod StandInFiguresPath() As %String
{
    Quit ##class(%File).NormalizeFilename(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/" _ ##class(OcuDocket.Core.Config).Dataset() _ "/" _ ##class(OcuDocket.Core.Config).AsOf() _ "/" _ ..#StandIn _ ".json")
}

/// Writes the stand-in's file of expected/: its one figure is the engine's shippable units under 14 days, read from the step 1 file of
/// expected/, plus the difference (0 or 1).
ClassMethod PlantStandInFigures(difference As %Integer) As %Status
{
    Set units = ..Expected("stock.shippable.14.units")
    If units = "" Quit $$$ERROR($$$GeneralError, "The step 1 figure stock.shippable.14.units cannot be read from expected/.")
    Set out = ##class(%Stream.FileCharacter).%New()
    Set out.Filename = ..StandInFiguresPath()
    Do out.Write("{""figures"": {""" _ ..#StandInFigure _ """: " _ (units + difference) _ "}}")
    Quit out.%Save()
}

/// Removes the stand-in's file of expected/. Nothing happens when it is not there.
ClassMethod RemoveStandInFigures()
{
    Set path = ..StandInFiguresPath()
    If ##class(%File).Exists(path) Do ##class(%File).Delete(path)
}

/// The 14-day names of the loaded plug-ins' expected files, and whether each is what the plug-in works out. The owners come from
/// ocudocket_io.expected:owners (the plug-ins that are on and the engine owner of each step that is on), narrowed to the ids of the
/// plug-ins that are on (Bridge.Plugins), whatever their ids are; each owner's file is read with ocudocket_io.expected:read, and
/// the names that carry the minimum days (.14.) are listed. When there are some, ocudocket_io.expected:compare_steps works out the
/// figures of those plug-ins, as the install does (with the declared defaults of the settings), and every such name must be among
/// the figures that matched. loaded is the comma-separated ids of the plug-ins that are on, names the comma-separated
/// <owner>/<name> of the 14-day names read, and difference is empty or the first figure that differs or was not compared.
ClassMethod Fourteen(Output loaded As %String, Output names As %String, Output difference As %String) As %Status
{
    Set loaded = "", names = "", difference = ""
    Set sc = ##class(OcuDocket.Rules.Bridge).Plugins(.list)
    If $$$ISERR(sc) Quit sc
    Set args = []
    Do args.%Push(list)
    Do args.%Push(##class(OcuDocket.Core.Config).StepList())
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:owners", args, .owners)
    If $$$ISERR(sc) Quit sc
    Set ids = []
    Set plugins = list.%GetIterator()
    While plugins.%GetNext(.index, .plugin) {
        Set loaded = loaded _ $Select(loaded = "": "", 1: ",") _ plugin.id
        Set each = owners.%GetIterator()
        While each.%GetNext(.at, .owner) {
            If owner = plugin.id Do ids.%Push(owner)
        }
    }
    Set folder = ##class(OcuDocket.Core.Config).PackageFolder() _ "expected/"
    Set read = []
    Do read.%Push(folder)
    Do read.%Push(##class(OcuDocket.Core.Config).Dataset())
    Do read.%Push(##class(OcuDocket.Core.Config).AsOf())
    Do read.%Push(ids)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", read, .found)
    If $$$ISERR(sc) Quit sc
    Set files = found.%GetIterator()
    While files.%GetNext(.index, .file) {
        Set figures = file.figures.%GetIterator()
        While figures.%GetNext(.name, .value) {
            If name [ ".14." Set names = names _ $Select(names = "": "", 1: ",") _ file.owner _ "/" _ name
        }
    }
    If names = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit sc
    Set context.Settings = ##class(OcuDocket.Ops.SettingDeclaration).Defaults()
    Set compare = []
    Do compare.%Push(folder)
    Do compare.%Push(##class(OcuDocket.Product.Dataset).Folder(context.Dataset))
    Do compare.%Push(context.Dataset)
    Do compare.%Push(context.AsOf)
    Do compare.%Push(list)
    Do compare.%Push([])
    Do compare.%Push(context.Plain())
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:compare_steps", compare, .result)
    If $$$ISERR(sc) Quit sc
    If $IsObject(result.difference) {
        Set difference = result.difference.figure
        Quit $$$OK
    }
    Set matched = ","
    Set passed = result.compared.%GetIterator()
    While passed.%GetNext(.index, .each) {
        Set matched = matched _ each.figure _ ","
    }
    For i = 1:1:$Length(names, ",") {
        If matched '[ ("," _ $Piece(names, ",", i) _ ",") {
            Set difference = $Piece(names, ",", i)
            Quit
        }
    }
    Quit $$$OK
}

}
