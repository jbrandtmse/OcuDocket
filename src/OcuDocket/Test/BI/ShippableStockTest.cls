/// Pins the shippable-stock cube OcuDocket.BI.ShippableStock and the KPI over it (OcuDocket.Ops.ShippableStockKpi) on an installed
/// instance of the install tier (never on a development slot), with steps "0 1 2a" on and the loaded declarations applied
/// (Test.BI.DeclaredKpis.Ready): the KPI's definition, the ship status at its boundaries, check (b) (the raw KPI value and the
/// cube's lot count equal the engine's shippable stock worked over the live tables and the reference file, at 21 days on both
/// as-of dates and at 14 days after an executor plan and a recompute), the tile's line, and that step 2a off loads nothing. The step
/// list, the as-of record and the minimum days are put back after, also after a failed assertion, and what a test built on another
/// date (the cube, or every own cube and the recompute's records) is built again on the install's own as-of date. Where an install
/// has ended, every loaded declaration is applied before the tests (the recompute a test sends reads the step 1 readings object,
/// which a step 0 install never made), and after them the issues and records of every candidate kind that the recomputes raised are
/// taken away once their analyses stopped (ShippingRuleCase.ClearRaised); a clearing that gave up fails the class.
Class OcuDocket.Test.BI.ShippableStockTest Extends OcuDocket.Test.BI.StepOneCase
{

Parameter Steps = "0 1 2a";

/// The logical name of the cube, the KPI and the member that holds the shippable lots.
Parameter Cube = "OcuDocketShippableStock";

Parameter Kpi = "OcuShippableUnits";

Parameter Shippable = "[Shipping].[H1].[Status].&[Shippable]";

/// The engine's figure names of the shippable units and lots at 21 days, and of the units at 14 days.
Parameter Units21 = "stock.shippable.21.units";

Parameter Lots21 = "stock.shippable.21.lots";

Parameter Units14 = "stock.shippable.14.units";

/// The units of the KPI as the reader gives them, or "?".
ClassMethod Units() As %String
{
    Quit ##class(OcuDocket.Test.BI.Reference).Raw(..#Kpi)
}

/// The lots that the cube holds in the member Shippable.
ClassMethod Lots() As %Integer
{
    Quit ##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Lots", ..#Shippable, ..#Cube)
}

/// The minimum days of the install's settings, as text.
ClassMethod Minimum() As %String
{
    Do ##class(OcuDocket.Core.Context).ReadSettings(.settings)
    Quit settings.%Get("minimum-days")
}

/// Records the as-of date and builds the cube again through the one-cube build with lock retries.
Method Rebuilt(asOf As %String) As %Status
{
    Set ^OcuDocket.Config("asOf") = asOf
    Quit ##class(OcuDocket.BI.BuildCubes).Build(..#Cube)
}

/// Puts the install's own as-of date back and builds the cube again on it.
Method Restore()
{
    Do ..PutBackAsOf()
    Do $$$AssertStatusOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube), "the cube is built again on the install's own date")
}

/// Check (b) for the as-of date on record: the KPI's units and the cube's lots equal the reference file's shippable figures at 21
/// days and the engine's, worked over the live tables. Nothing is asserted on an install whose dataset has no reference file.
Method AssertEqualToTheEngine(label As %String)
{
    Set asOf = ##class(OcuDocket.Core.Config).AsOf()
    Set figures = ##class(OcuDocket.Test.BI.Reference).FileFigures(asOf)
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Do $$$AssertEquals(..Minimum(), 21, label _ ": the install's minimum days are 21, as the file's figures are")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.BI.Reference).Worked(.worked, .difference), "the engine's figures are worked over the live tables")
    For name = ..#Units21, ..#Lots21 {
        Do $$$AssertTrue(figures.%IsDefined(name), label _ ": the reference file of " _ asOf _ " holds " _ name)
        Do $$$AssertTrue(worked.%IsDefined(name), label _ ": the engine worked " _ name _ " and it equals the file")
    }
    Do $$$AssertEquals(..Units(), +figures.%Get(..#Units21), label _ ": the KPI is the file's shippable units at 21 days")
    Do $$$AssertEquals(..Units(), +worked.%Get(..#Units21), label _ ": the KPI is the engine's shippable units")
    Do $$$AssertEquals(..Lots(), +figures.%Get(..#Lots21), label _ ": the cube's lots are the file's shippable lots at 21 days")
    Do $$$AssertEquals(..Lots(), +worked.%Get(..#Lots21), label _ ": the cube's lots are the engine's shippable lots")
}

Method TestTheKpiIsRawOverTheCubeAndLastInTheGrid()
{
    Set class = "OcuDocket.Ops.ShippableStockKpi"
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(..#Kpi, .definition), "the KPI has a definition")
    If '$IsObject($Get(definition)) Quit
    Set spec = definition.deepseeKpiSpec
    Do $$$AssertEquals(spec.valueType, "raw", "it is raw: a count of units, never a percentage")
    Do $$$AssertEquals(spec.kpiMeasure, "Units", "its measure is the bare name Units")
    Do $$$AssertEquals(spec.cube, ..#Cube, "it reads the shippable-stock cube")
    Do $$$AssertEquals(spec.kpiConditions.%Size() _ spec.kpiConditions.%Get(0), "1" _ ..#Shippable, "it has the one condition Shippable")
    Do $$$AssertEquals(definition.label, ##class(OcuDocket.Text.Renderer).Render("shippable.kpi.name"), "its label is the catalog's name")
    Do $$$AssertEquals(definition.label, "Shippable stock", "and the name is Shippable stock")
    Do $$$AssertEquals(definition.description, ##class(OcuDocket.Text.Renderer).Render("shippable.kpi.counted"), "its description is the catalog's counted term")
    Do $$$AssertEquals($Parameter(class, "GridPlace"), 8, "it takes grid place 8")
    Do $$$AssertEquals($Parameter(class, "Step"), "2a", "it is a step 2a declaration")
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.ShippableStockCube", "Step") _ "|" _ +$Parameter("OcuDocket.Ops.ShippableStockCube", "OverCandidates"), "2a|0", "so is its cube, built by every recompute")
    Set data = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List")).data
    Do $$$AssertEquals(data.%Get(data.%Size() - 1).id, ..#Kpi, "it is the last tile of the list")
}

Method TestTheTileHasTheFigureTheUnitsTheLineAndTheThreeTerms()
{
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile(..#Kpi)
    Do $$$AssertTrue($IsObject(tile), "the list holds the KPI")
    If '$IsObject(tile) Quit
    Set whole = ##class(OcuDocket.Text.Formatter).Scaled(..Units(), 0)
    Do $$$AssertEquals(tile.figure.value, whole, "the figure's value is the raw units")
    Do $$$AssertEquals(tile.figure.text, ##class(OcuDocket.Text.Formatter).Number(whole), "its text is the formatter's number")
    Do $$$AssertEquals(tile.name, "Shippable stock", "the name is the catalog's")
    Do $$$AssertEquals(tile.units, "units", "the unit word is the catalog's")
    Do $$$AssertEquals(tile.setting, "Minimum days: " _ ..Minimum(), "the muted line names the current minimum days")
    Do $$$AssertEquals(tile.definition.counted, ##class(OcuDocket.Text.Renderer).Render("shippable.kpi.counted"), "the counted term is the catalog's")
    Do $$$AssertEquals(tile.definition.against, ##class(OcuDocket.Text.Renderer).Render("shippable.kpi.against"), "the against term is the catalog's")
    Do $$$AssertEquals(tile.definition.leftOut, ##class(OcuDocket.Text.Renderer).Render("shippable.kpi.left-out"), "the left-out term is the catalog's")
}

Method TestAMissingSettingGivesTheDefaultLine()
{
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    Do $$$AssertEquals(context.Settings.%Size(), 0, "the recorded context holds no setting")
    Set values = {"OcuShippableUnits|":[{"label":"kpi", "value":"5"}]}
    Set tile = ##class(OcuDocket.Ops.ShippableStockKpi).Answer(values, context)
    Do $$$AssertEquals(tile.setting, "Minimum days: " _ $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Default"), "the line holds the setting's default, and the list does not fail")
    Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, "5|5", "the figure is the value")
    Do $$$AssertEquals(context.Settings.%Size(), 0, "and the context is left as it was")
    Set context.Settings = {"minimum-days":"14"}
    Do $$$AssertEquals(##class(OcuDocket.Ops.ShippableStockKpi).Answer(values, context).setting, "Minimum days: 14", "a setting that is there is the line's")
}

Method TestShipStatusBoundaries()
{
    Set asOf = ..#Friday, base = $ZDateH(asOf, 3), class = "OcuDocket.BI.ShippableStock"
    Set on = $ZDate(base + 21, 3), after = $ZDate(base + 22, 3), before = $ZDate(base + 20, 3)
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", on, asOf, 21), "Later", "a lot that expires on the as-of date plus the minimum days is not shippable")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", after, asOf, 21), "Shippable", "one day more is shippable")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", before, asOf, 21), "Later", "one day less is not")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", asOf, asOf, 21), "Later", "a lot that expires on the as-of date is not")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", $ZDate(base - 1, 3), asOf, 21), "Later", "an expired lot is not")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", after _ "T10:00:00Z", asOf, 21), "Shippable", "the time of day after the date is ignored")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", on _ " 23:59:59", asOf, 21), "Later", "also on the last day")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", asOf, asOf, 0), "Later", "with 0 minimum days a lot that expires on the as-of date is not shippable")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", $ZDate(base + 1, 3), asOf, 0), "Shippable", "and one that expires the day after is")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", after, asOf, 14), "Shippable", "a lot is shippable at 14 days when it is at 21")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", $ZDate(base + 15, 3), asOf, 14), "Shippable", "and one that expires in 15 days is, at 14")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", $ZDate(base + 14, 3), asOf, 14), "Later", "one that expires in 14 days is not, at 14")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", "", asOf, 21), "None", "an empty date is None")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", "soon", asOf, 21), "None", "an unreadable date is None")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", after, "never", 21), "None", "an unreadable as-of date is None")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", after, asOf, "x"), "None", "a minimum days that is not a number is None")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", after, asOf, -1), "None", "a negative minimum days is None")
}

Method TestAnEmptyMinimumDaysIsTheSettingOfTheInstall()
{
    Set class = "OcuDocket.BI.ShippableStock"
    Do $$$AssertEquals($ClassMethod(class, "MinimumDays"), ..Minimum(), "the cube reads the install's minimum days")
    Set expiry = $ZDate($ZDateH(..#Friday, 3) + ..Minimum() + 1, 3)
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", expiry, ..#Friday), "Shippable", "an empty minimum days is the setting: one day past it is shippable")
    Do $$$AssertEquals($ClassMethod(class, "ShipStatus", $ZDate($ZDateH(..#Friday, 3) + ..Minimum(), 3), ..#Friday), "Later", "and on it is not")
}

Method TestAMissingMinimumDaysSettingGivesTheDefaultInTheCube()
{
    Set default = $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Default")
    Set class = "OcuDocket.BI.ShippableStock"
    Do $$$AssertEquals($ClassMethod(class, "Chosen", {}), default, "settings with no minimum-days entry give the default")
    Do $$$AssertEquals($ClassMethod(class, "Chosen", {"minimum-days":""}), default, "an empty entry gives the default")
    Do $$$AssertEquals($ClassMethod(class, "Chosen", ""), default, "no settings object gives the default")
    Do $$$AssertEquals($ClassMethod(class, "Chosen", {"minimum-days":"14"}), 14, "an entry that is there is the cube's")
}

Method TestTheKpiEqualsTheEngineAtTwentyOneDaysAsOfFriday()
{
    Set failure = ""
    Try {
        Do $$$AssertStatusOK(..Rebuilt(..#Friday), "the cube is built as of Friday")
        Do ..AssertEqualToTheEngine("Friday, 21 days")
    } Catch exception {
        Set failure = exception
    }
    Do ..Restore()
    If $IsObject(failure) Throw failure
}

Method TestTheKpiEqualsTheEngineAsOfMonday()
{
    Set failure = ""
    Try {
        Do $$$AssertStatusOK(..Rebuilt(..#Monday), "the cube is built as of Monday")
        Do ..AssertEqualToTheEngine("Monday, 21 days")
    } Catch exception {
        Set failure = exception
    }
    Do ..Restore()
    If $IsObject(failure) Throw failure
}

/// Sets minimum-days through the executor, as a one-row set plan, and answers the executor's result.
ClassMethod SetMinimum(days As %String) As %String
{
    Set plan = {"operations":[{"op":"set", "object":"OcuSetting", "uid":"minimum-days", "values":{"settingValue":(days _ "")}}]}
    Do ##class(OcuDocket.Flow.Executor).Apply(plan, ##class(OcuDocket.Core.Clock).Now(), .result, .cause)
    Quit result
}

/// Sends one Recompute through the gate and answers its outcome.
ClassMethod Recomputed() As %String
{
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Quit $Select($$$ISOK(sc) && $IsObject($Get(outcome)): outcome.Outcome, 1: "no outcome")
}

/// StepOneCase's preparation, then, where an install has ended, every loaded declaration applied (Ops.Installer.RunDeclarations,
/// as the recompute tests of the warehouse cubes do): the recompute that a test sends through the gate reads the step 1 readings
/// object, which a step 0 install never made.
Method OnBeforeAllTests() As %Status
{
    Set sc = ##super()
    If $$$ISOK(sc) && (##class(OcuDocket.Core.Config).InstallEnded() '= "") Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Quit sc
}

/// The recomputes of the tests write the records of the kinds of step 2a, which a reconcile lists as issues that the product
/// analyzes: where an install has ended, takes them away (ShippingRuleCase.ClearRaised) before StepOneCase takes the definitions
/// away, so that no later class finds an analysis still running. The status is an error when a clearing gave up.
Method OnAfterAllTests() As %Status
{
    Set sc = $$$OK
    If ##class(OcuDocket.Core.Config).InstallEnded() '= "" Set sc = ##class(OcuDocket.Test.Api.ShippingRuleCase).ClearRaised()
    Quit $$$ADDSC(sc, ##super())
}

Method TestTheKpiFollowsTheMinimumDaysSetByAnExecutorPlan()
{
    Set original = ..Minimum()
    Set ^OcuDocket.Config("asOf") = ..#Friday
    Set figures = ##class(OcuDocket.Test.BI.Reference).FileFigures(..#Friday)
    Set failure = ""
    Try {
        Do $$$AssertEquals(..SetMinimum(14), "done", "the executor sets the minimum days to 14")
        Do $$$AssertEquals(..Minimum(), "14", "and the record says 14")
        Do $$$AssertEquals(..Recomputed(), "applied", "the recompute sent through the gate ends applied")
        If '$IsObject(figures) {
            Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        } Else {
            Do $$$AssertStatusOK(##class(OcuDocket.Test.BI.Reference).Worked(.worked), "the engine's figures are worked")
            Do $$$AssertTrue(figures.%IsDefined(..#Units14) && worked.%IsDefined(..#Units14), "the engine worked " _ ..#Units14 _ " and it equals the file")
            Do $$$AssertEquals(..Units(), +figures.%Get(..#Units14), "the KPI is the file's shippable units at 14 days")
            Do $$$AssertEquals(..Units(), +worked.%Get(..#Units14), "the KPI is the engine's shippable units at 14 days")
        }
        Do $$$AssertTrue(+..Units() > 0, "the KPI holds units")
        Set tile = ##class(OcuDocket.Test.BI.Reference).Tile(..#Kpi)
        Do $$$AssertEquals($Select($IsObject(tile): tile.setting, 1: ""), "Minimum days: 14", "the tile's line reads Minimum days: 14")
    } Catch exception {
        Set failure = exception
    }
    Do ..PutBackAsOf()
    Set restored = ..SetMinimum(original)
    Set rebuilt = ..Recomputed()
    Do $$$AssertEquals(restored _ "|" _ ..Minimum() _ "|" _ rebuilt, "done|" _ original _ "|applied", "the minimum days are put back through the executor and the cubes are built again")
    Do ..Restore()
    If $IsObject(failure) Throw failure
}

Method TestWithStepTwoAOffNothingOfTheKpiIsLoaded()
{
    Set failure = ""
    Try {
        Set ^OcuDocket.Config("steps") = "0 1"
        Set kpis = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.KpiDeclaration")
        Set cubes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration")
        Do $$$AssertNotTrue(##class(OcuDocket.Test.BI.OnTimeRecomputeTest).Holds(kpis, "OcuDocket.Ops.ShippableStockKpi"), "the KPI declaration is not loaded")
        Do $$$AssertNotTrue(##class(OcuDocket.Test.BI.OnTimeRecomputeTest).Holds(cubes, "OcuDocket.Ops.ShippableStockCube"), "the cube declaration is not loaded")
        Do $$$AssertNotTrue(##class(OcuDocket.Text.Renderer).Has("shippable.kpi.name"), "the catalog is not loaded")
        Set data = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List")).data
        Set found = 0, iterator = data.%GetIterator()
        While iterator.%GetNext(.index, .kpi) {
            If kpi.id = ..#Kpi Set found = 1
        }
        Do $$$AssertEquals(found, 0, "the list holds no shippable KPI")
    } Catch exception {
        Set failure = exception
    }
    Set ^OcuDocket.Config("steps") = ..#Steps
    If $IsObject(failure) Throw failure
    Do $$$AssertTrue(##class(OcuDocket.Test.BI.OnTimeRecomputeTest).Holds(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.KpiDeclaration"), "OcuDocket.Ops.ShippableStockKpi"), "with step 2a on the KPI declaration is loaded")
    Do $$$AssertTrue(##class(OcuDocket.Test.BI.OnTimeRecomputeTest).Holds(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration"), "OcuDocket.Ops.ShippableStockCube"), "and so is the cube declaration")
}

}
