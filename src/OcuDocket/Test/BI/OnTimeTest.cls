/// Pins the cube OcuDocketOnTime (OcuDocket.BI.OnTime) and the on-time KPI (OcuDocket.Ops.OnTimeKpi) on an installed instance of
/// the install tier that holds the supplied dataset (never on a development slot). The class sets the step list "0 1" (put back
/// after), applies the loaded declarations and builds the cube through Test.Product.KpiFixture.Declared, and stops with a failed
/// assertion when no install has ended. It pins: Timeliness and Delivery for each row of the story's matrix; the contract of the
/// declarations and the catalog (step, cube, measure, dimension, expected owner and figure, catalog keys, and six entries that
/// render and never say "unreliable"); the SupplierName and PurchaseOrderOf fallbacks; the cube's fact count against SQL's count
/// of supply shipments, its delivered total against SQL's count of shipments with an arrival, and a purchase order for every
/// shipment; the two raw definitions (over OcuDocketOnTime, one condition each, the dimension supplier); the declaration order
/// and the loaded cube declaration; check (b), the cube's counts for each supplier against the engine's on_time_share over the
/// live tables, worked through OcuDocket.Rules.Bridge and expected.compare_steps; and the Kpi area's tile: its name, muted line,
/// six rows in supplier uid order with the share and the two counts of the engine owner's file
/// (expected/<dataset>/<as-of>/step-1-engine.json, read through Api.Marks.Expected), its figure as the share of those counts
/// summed over the suppliers, the catalog's three definition terms, no "unreliable", and the same six-row answer whatever the
/// settings.
Class OcuDocket.Test.BI.OnTimeTest Extends %UnitTest.TestCase
{

Parameter Cube = "OcuDocketOnTime";

Parameter Declaration = "OcuDocket.Ops.OnTimeKpi";

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketOnTimeSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketOnTimeSteps = ^OcuDocket.Config("steps")
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") {
        Quit $$$ERROR($$$GeneralError, "no install has ended on this instance")
    }
    Set ^OcuDocket.Config("steps") = "0 1"
    Set sc = ##class(OcuDocket.Test.Product.KpiFixture).Declared()
    Do $$$AssertStatusOK(sc, "the loaded declarations apply and the cubes are built")
    Quit sc
}

Method OnAfterAllTests() As %Status
{
    If $Data(^||OcuDocketOnTimeSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketOnTimeSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketOnTimeSteps
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ^OcuDocket.Config("steps") = "0 1"
    Quit $$$OK
}

/// The cube's shipment count as MDX answers it, with an optional filter member (Test.Product.KpiFixture.MdxValue): a number, or
/// an empty string when MDX fails.
ClassMethod Mdx(filter As %String = "") As %String
{
    Quit ##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Shipments", filter, ..#Cube)
}

/// The count of rows that SQL gives for a statement over the product's shipment table.
ClassMethod Count(where As %String = "") As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) n FROM SC_Data.SupplyShipment" _ $Select(where = "": "", 1: " WHERE " _ where))
    Do result.%Next()
    Quit +result.n
}

/// The suppliers in uid order as an array of {uid, name}.
ClassMethod Suppliers() As %DynamicArray
{
    Set list = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, name FROM SC_Data.Supplier ORDER BY uid")
    While result.%Next() {
        Do list.%Push({"uid":(result.%Get("uid")), "name":(result.%Get("name"))})
    }
    Quit list
}

/// Whether the uid is a supplier's of the product.
ClassMethod IsSupplier(uid As %String) As %Boolean
{
    Set found = 0, iterator = ..Suppliers().%GetIterator()
    While iterator.%GetNext(.index, .supplier) {
        If supplier.uid = uid Set found = 1
    }
    Quit found
}

/// The raw values of the two KPIs, expanded over the supplier dimension, read through the KPI gate.
ClassMethod Values() As %DynamicObject
{
    Set reads = [{"name":"OcuOnTime", "dimension":"supplier"}, {"name":"OcuOnTimeDelivered", "dimension":"supplier"}, {"name":"OcuOnTime", "dimension":""}, {"name":"OcuOnTimeDelivered", "dimension":""}]
    Set sc = ##class(OcuDocket.Product.KpiGate).Read(reads, .values)
    If $$$ISERR(sc) Quit {}
    Quit values
}

/// The figures of the engine owner's file for the instance's dataset and as-of date, read by the bridge's reader as the task checks
/// read them (Api.Marks.Expected), or an empty object when it cannot be read.
ClassMethod Engine() As %DynamicObject
{
    Set figures = {}
    Try {
        Set found = ##class(OcuDocket.Api.Marks).Expected(["step-1-engine"], ##class(OcuDocket.Core.Context).Recorded())
        If $IsObject(found.%Get("step-1-engine")) Set figures = found.%Get("step-1-engine")
    } Catch exception {
        Set figures = {}
    }
    Quit figures
}

/// The OcuOnTime tile of the Kpi area's list, or an empty string.
ClassMethod Tile() As %DynamicObject
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List")
    Set iterator = {}.%FromJSON(body).data.%GetIterator()
    While iterator.%GetNext(.index, .kpi) {
        If kpi.id = "OcuOnTime" Quit
    }
    Quit $Select($IsObject($Get(kpi)) && (kpi.id = "OcuOnTime"): kpi, 1: "")
}

Method TestTimelinessAndDeliveryForEachRowOfTheMatrix()
{
    Set cube = "OcuDocket.BI.OnTime"
    Set cases = $ListBuild("2026-12-03 10:00:00|2026-12-03 08:00:00|OnTime|Delivered", "2026-12-02 23:59:59|2026-12-03 08:00:00|OnTime|Delivered", "2026-12-04 00:00:00|2026-12-03 08:00:00|Late|Delivered", "||OnTheWay|OnTheWay", "|2026-12-03 08:00:00|OnTheWay|OnTheWay", "|2999-12-31 00:00:00|OnTheWay|OnTheWay", "2026-12-03 10:00:00||Late|Delivered", "2027-01-01 00:00:00|2026-12-31 23:59:59|Late|Delivered", "2026-12-31 23:59:59|2027-01-01 00:00:00|OnTime|Delivered", "2026-12-03|2026-12-03 08:00:00|OnTime|Delivered", "2026-11-30 09:00:00|2026-12-01 09:00:00|OnTime|Delivered", "2026-12-10 09:00:00|2026-11-30 09:00:00|Late|Delivered")
    For i = 1:1:$ListLength(cases) {
        Set case = $ListGet(cases, i)
        Set label = $Piece(case, "|", 1) _ " against " _ $Piece(case, "|", 2)
        Do $$$AssertEquals($ClassMethod(cube, "Timeliness", $Piece(case, "|", 1), $Piece(case, "|", 2)), $Piece(case, "|", 3), label _ " is " _ $Piece(case, "|", 3))
        Do $$$AssertEquals($ClassMethod(cube, "Delivery", $Piece(case, "|", 1), $Piece(case, "|", 2)), $Piece(case, "|", 4), label _ " is " _ $Piece(case, "|", 4) _ " as to delivery")
    }
}

Method TestTheDeclarationsAndTheCatalogCarryTheirContract()
{
    Set kpi = ..#Declaration
    Do $$$AssertEquals($Parameter(kpi, "Step") _ "|" _ $Parameter("OcuDocket.Ops.OnTimeCube", "Step") _ "|" _ $Parameter("OcuDocket.Text.OnTime", "Step"), "1|1|1", "the KPI, its cube and its catalog belong to step 1")
    Do $$$AssertEquals($Parameter(kpi, "CubeName"), ..#Cube, "the KPI names the on-time cube")
    Do $$$AssertEquals($Parameter(kpi, "Measure"), "Shipments", "it counts the cube's shipments")
    Do $$$AssertEquals($Parameter(kpi, "DimensionName") _ "|" _ $Parameter(kpi, "DimensionLevel"), "supplier|[SupplierKey].[H1].[SupplierKey]", "its one dimension is the supplier-key level, whose member names are the uids")
    Do $$$AssertEquals($Parameter(kpi, "ExpectedOwner") _ "|" _ $Parameter(kpi, "ExpectedFigure"), "step-1-engine|on-time", "its expected answers are the engine's on-time figures")
    Do $$$AssertEquals($Parameter(kpi, "CatalogKeys") _ "|" _ $Parameter("OcuDocket.Text.OnTime", "Prefix"), "ontime.kpi|ontime", "its words come from the on-time catalog")
    For part = "name", "line", "units", "counted", "against", "left-out" {
        Set text = "", failed = 0
        Try {
            Set text = ##class(OcuDocket.Text.Renderer).Render("ontime.kpi." _ part)
        } Catch exception {
            Set failed = 1
        }
        Do $$$AssertTrue('failed && (text '= ""), "the catalog renders ontime.kpi." _ part)
        Do $$$AssertTrue($ZConvert(text, "L") '[ "unreliable", "ontime.kpi." _ part _ " never says unreliable")
    }
}

Method TestTheSupplierNameAndThePurchaseOrderFallBackToNothingInvented()
{
    Set suppliers = ..Suppliers()
    Do $$$AssertTrue(suppliers.%Size() > 0, "the instance holds suppliers")
    Set first = suppliers.%Get(0)
    Do $$$AssertEquals(##class(OcuDocket.BI.OnTime).SupplierName(first.uid), first.name, "a supplier's uid gives its name")
    Do $$$AssertEquals(##class(OcuDocket.BI.OnTime).SupplierName("NO-SUCH-SUPPLIER"), "NO-SUCH-SUPPLIER", "a uid that is no supplier is its own name")
    Do $$$AssertEquals(##class(OcuDocket.BI.OnTime).PurchaseOrderOf("NO-SUCH-SHIPMENT"), "", "a shipment with no line has no purchase order")
}

Method TestTheCubeHoldsOneFactForEachSupplyShipmentAndTheDeliveredOnesAreCounted()
{
    Set shipments = ..Count()
    Do $$$AssertTrue(shipments > 0, "the instance holds supply shipments")
    Do $$$AssertEquals(..Mdx(), shipments, "the cube holds one fact for each supply shipment")
    Do $$$AssertEquals(..Mdx("[Delivery].[H1].[Delivered].&[Delivered]"), ..Count("actualTimeOfArrival IS NOT NULL"), "the delivered total is the count of shipments with an arrival")
    Do $$$AssertEquals(..Mdx("[Delivery].[H1].[Delivered].&[OnTheWay]"), ..Count("actualTimeOfArrival IS NULL"), "the shipments on the way are the others")
    Do $$$AssertEquals(..Mdx("[OnTime].[H1].[OnTime].&[OnTheWay]"), ..Mdx("[Delivery].[H1].[Delivered].&[OnTheWay]"), "a shipment on the way is in neither count")
    Set total = ..Mdx("[OnTime].[H1].[OnTime].&[OnTime]") + ..Mdx("[OnTime].[H1].[OnTime].&[Late]") + ..Mdx("[OnTime].[H1].[OnTime].&[OnTheWay]")
    Do $$$AssertEquals(total, shipments, "on time, late and on the way make every shipment")
}

Method TestEveryShipmentNamesAPurchaseOrderAndTheCubeKnowsThem()
{
    Set empty = 0, seen = 0
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.SupplyShipment")
    While result.%Next() {
        Set seen = seen + 1
        If ##class(OcuDocket.BI.OnTime).PurchaseOrderOf(result.%Get("uid")) = "" Set empty = empty + 1
    }
    Do $$$AssertTrue(seen > 0, "the instance holds supply shipments")
    Do $$$AssertEquals(empty, 0, "every shipment names a purchase order through its lines")
    Set mdx = ##class(%DeepSee.ResultSet).%New()
    Set sc = mdx.%PrepareMDX("SELECT {[Measures].[Shipments]} ON 0, NON EMPTY [PurchaseOrder].[H1].[PurchaseOrder].Members ON 1 FROM [" _ ..#Cube _ "]")
    If $$$ISOK(sc) Set sc = mdx.%Execute()
    Do $$$AssertStatusOK(sc, "the cube answers by purchase order")
    Set sum = 0
    For row = 1:1:mdx.%GetRowCount() {
        Set sum = sum + mdx.%GetOrdinalValue(1, row)
    }
    Do $$$AssertTrue(mdx.%GetRowCount() > 0, "the cube holds purchase orders")
    Do $$$AssertEquals(sum, seen, "its purchase orders hold every shipment")
}

Method TestTheTwoDefinitionsAreRawOverTheCubeWithOneConditionEach()
{
    Set class = ..#Declaration
    For name = $Parameter(class, "KpiName"), $Parameter(class, "TotalKpiName") {
        Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(name, .definition), name _ " has a definition")
        If '$IsObject($Get(definition)) Continue
        Set spec = definition.deepseeKpiSpec
        Do $$$AssertEquals(spec.valueType, "raw", name _ " is raw")
        Do $$$AssertEquals(spec.cube, ..#Cube, name _ " reads the on-time cube")
        Do $$$AssertEquals(spec.kpiMeasure, "Shipments", name _ " reads the shipment count")
        Do $$$AssertEquals(spec.kpiConditions.%Size(), 1, name _ " has one condition")
        Do $$$AssertEquals(spec.kpiDimensions.%Size() _ spec.kpiDimensions.%Get(0).name, "1supplier", name _ " has the one dimension supplier")
    }
    Do $$$AssertEquals($Parameter(class, "KpiName") _ "|" _ $Parameter(class, "TotalKpiName"), "OcuOnTime|OcuOnTimeDelivered", "the KPI names are the stable ones")
    Do $$$AssertEquals($Length($Parameter(class, "Conditions"), ";"), 1, "the count declares one condition")
    Do $$$AssertEquals($Length($Parameter(class, "TotalConditions"), ";"), 1, "the total declares one condition")
    Set ok = ##class(OcuDocket.Product.Kpis).Get($Parameter(class, "KpiName"), .count)
    If $IsObject($Get(count)) Do $$$AssertEquals(count.deepseeKpiSpec.kpiConditions.%Get(0), $Parameter(class, "Conditions"), "the count's condition is the declared member key")
    Set ok = ##class(OcuDocket.Product.Kpis).Get($Parameter(class, "TotalKpiName"), .total)
    If $IsObject($Get(total)) Do $$$AssertEquals(total.deepseeKpiSpec.kpiConditions.%Get(0), $Parameter(class, "TotalConditions"), "the total's condition is the declared member key")
}

Method TestEachRawKpiHasItsOwnLabelAndDescriptionInTheProduct()
{
    Set class = ..#Declaration
    Set count = $Parameter(class, "KpiName"), total = $Parameter(class, "TotalKpiName")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(count, .countDefinition), count _ " has a definition")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(total, .totalDefinition), total _ " has a definition")
    If '$IsObject($Get(countDefinition)) || '$IsObject($Get(totalDefinition)) Quit
    Do $$$AssertEquals(countDefinition.label, ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.count-name"), "the count's label is the count's name")
    Do $$$AssertEquals(countDefinition.description, ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.count-counted"), "the count's description says what it counts")
    Do $$$AssertEquals(totalDefinition.label, ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.total-name"), "the total's label is the total's name")
    Do $$$AssertEquals(totalDefinition.description, ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.total-counted"), "the total's description says what it counts")
    Do $$$AssertNotEquals(countDefinition.label, totalDefinition.label, "the two labels differ")
    Do $$$AssertNotEquals(countDefinition.label, ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.name"), "neither label is the tile's name")
    Do $$$AssertNotEquals(totalDefinition.description, ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.against"), "the total is not described by the tile's against term")
}

Method TestTheCubeIsALoadedDeclarationAndTheKpiHasItsGridPlace()
{
    Set names = ##class(OcuDocket.Core.Declaration).Ordered(5, 5)
    Set found = 0, iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = "OcuDocket.Ops.OnTimeCube" Set found = 1
    }
    Do $$$AssertTrue(found, "the cube declaration is loaded with step 1 on")
    Do $$$AssertEquals($ClassMethod($Parameter("OcuDocket.Ops.OnTimeCube", "CubeClass"), "%GetCubeName"), ..#Cube, "its cube class names the on-time cube")
    Do $$$AssertEquals($Parameter(..#Declaration, "GridPlace"), 5, "the KPI takes grid place 5")
    Do $$$AssertEquals($Parameter(..#Declaration, "Task"), 1, "it is the KPI of task 1")
    Set kpis = ##class(OcuDocket.Api.Kpi).Declarations(0), found = 0, iterator = kpis.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = ..#Declaration {
            Set found = 1
        } ElseIf 'found {
            Do $$$AssertTrue(+$Parameter(name, "GridPlace") <= 5, name _ " comes before the on-time KPI with a place of 5 or less")
        }
    }
    Do $$$AssertTrue(found, "the Kpi area serves the on-time KPI")
}

/// Check (b): the cube's delivered and on-time counts of each supplier, written as the engine owner's figures, are compared with
/// the engine's own work over the live tables (expected.compare_steps through Rules.Bridge, the comparison the install makes).
Method TestTheCubesCountsEqualTheEnginesForEverySupplier()
{
    Set values = ..Values()
    Set onTime = values.%Get("OcuOnTime|supplier"), delivered = values.%Get("OcuOnTimeDelivered|supplier")
    Do $$$AssertTrue($IsObject(onTime) && $IsObject(delivered) && (onTime.%Size() = 6) && (delivered.%Size() = 6), "the two reads give six suppliers each")
    If '$IsObject(onTime) || '$IsObject(delivered) Quit
    Set figures = {}
    For i = 0:1:onTime.%Size() - 1 {
        Set label = onTime.%Get(i).label
        If '$$$AssertTrue(..IsSupplier(label), "the cube's member " _ label _ " is a supplier's uid") Continue
        Set prefix = "on-time." _ $ZConvert(label, "L")
        Set count = onTime.%Get(i).value, total = 0
        For j = 0:1:delivered.%Size() - 1 {
            If delivered.%Get(j).label = label Set total = delivered.%Get(j).value
        }
        Do figures.%Set(prefix _ ".delivered", +total)
        Do figures.%Set(prefix _ ".on-time", +count)
        Do figures.%Set(prefix _ ".share", ##class(OcuDocket.Text.Formatter).ShareFigure(count, total).value, "string")
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "the context loads")
    If '$IsObject($Get(context)) Quit
    Set context.Settings = ##class(OcuDocket.Ops.SettingDeclaration).Defaults()
    Set marker = ##class(%File).TempFilename()
    Set folder = ##class(%File).NormalizeDirectory(marker _ "-on-time")
    Set dated = ##class(%File).NormalizeDirectory(folder _ context.Dataset _ "/" _ context.AsOf)
    Do ##class(%File).CreateDirectoryChain(dated)
    Set stream = ##class(%Stream.FileCharacter).%New()
    Set sc = stream.LinkToFile(dated _ "step-1-engine.json")
    If $$$ISOK(sc) Set sc = stream.Write({"figures":(figures)}.%ToJSON())
    If $$$ISOK(sc) Set sc = stream.%Save()
    Do $$$AssertStatusOK(sc, "the cube's counts are written as the engine owner's file")
    Set args = []
    Do args.%Push(folder)
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(context.Dataset))
    Do args.%Push(context.Dataset)
    Do args.%Push(context.AsOf)
    Do args.%Push([])
    Do args.%Push(["1"])
    Do args.%Push(context.Plain())
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:compare_steps", args, .result)
    Do ##class(%File).RemoveDirectoryTree(folder)
    Do ##class(%File).Delete(marker)
    Do $$$AssertStatusOK(sc, "the engine works its figures over the live tables")
    If $$$ISERR(sc) Quit
    Do $$$AssertEquals(result.compared.%Size(), 3 * onTime.%Size(), "every figure of the six suppliers is compared")
    If $IsObject(result.difference) {
        Set uid = $Piece($Piece(result.difference.figure, "on-time.", 2), ".", 1)
        Do $$$AssertFailure("the cube and the engine differ for the supplier " _ $ZConvert(uid, "U") _ ": " _ result.difference.figure _ " is " _ result.difference.%Get("worked") _ " in the engine and " _ result.difference.expected _ " in the cube")
    } Else {
        Do $$$AssertSuccess("the cube's counts equal the engine's for every supplier")
    }
}

Method TestTheTileHasItsFixedWordsAndOneRowForEachSupplierWithTheEnginesFigures()
{
    Set tile = ..Tile()
    If '$$$AssertTrue($IsObject(tile), "the Kpi area serves the on-time tile") Quit
    Do $$$AssertEquals(tile.name, "On-time share by supplier", "the tile has the Fixed name")
    Do $$$AssertEquals(tile.setting, "Delivered shipments only, against the requested delivery date.", "and the Fixed muted line")
    Do $$$AssertEquals(tile.name, ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.name"), "the name is the catalog's")
    Do $$$AssertEquals(tile.units, ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.units"), "so are the units")
    Set terms = ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.counted") _ "|" _ ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.against") _ "|" _ ##class(OcuDocket.Text.Renderer).Render("ontime.kpi.left-out")
    Do $$$AssertEquals(tile.definition.counted _ "|" _ tile.definition.against _ "|" _ tile.definition.leftOut, terms, "and the three terms of its definition")
    Do $$$AssertTrue($ZConvert(tile.%ToJSON(), "L") '[ "unreliable", "the tile never says unreliable")
    Set suppliers = ..Suppliers(), engine = ..Engine()
    Do $$$AssertTrue(engine.%Size() > 0, "the engine owner's file is read")
    Do $$$AssertEquals(tile.rows.%Size(), suppliers.%Size(), "one row for each supplier")
    Do $$$AssertEquals(suppliers.%Size(), 6, "the six suppliers")
    Set onTime = 0, delivered = 0
    For i = 0:1:suppliers.%Size() - 1 {
        Set supplier = suppliers.%Get(i), row = tile.rows.%Get(i), key = "on-time." _ $ZConvert(supplier.uid, "L")
        Do $$$AssertEquals(row.name, supplier.name, "row " _ i _ " is " _ supplier.name _ ", in uid order")
        Do $$$AssertEquals(row.value.value _ "|" _ row.value.text, engine.%Get(key _ ".share") _ "|" _ engine.%Get(key _ ".share") _ "%", supplier.name _ "'s share is the engine's")
        Do $$$AssertEquals(row.counts.count.value _ " of " _ row.counts.total.value, engine.%Get(key _ ".on-time") _ " of " _ engine.%Get(key _ ".delivered"), supplier.name _ "'s two counts are the engine's")
        Set onTime = onTime + engine.%Get(key _ ".on-time"), delivered = delivered + engine.%Get(key _ ".delivered")
    }
    Set all = ##class(OcuDocket.Text.Formatter).ShareFigure(onTime, delivered)
    Do $$$AssertEquals(tile.figure.value _ "|" _ tile.figure.text, all.value _ "|" _ all.text, "the tile's figure is the share of the engine's counts summed over the suppliers")
}

Method TestTheTileDoesNotChangeWithTheSettings()
{
    Set values = ..Values(), members = values.%Get("OcuOnTime|supplier")
    Do $$$AssertTrue($IsObject(members) && (members.%Size() = 6), "the values of the six suppliers are read")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "the context loads")
    If '$IsObject($Get(context)) Quit
    Set class = ..#Declaration
    Set context.Settings = ##class(OcuDocket.Ops.SettingDeclaration).Defaults()
    Set first = $ClassMethod(class, "Answer", values, context).%ToJSON()
    Set other = ##class(OcuDocket.Core.Context).Recorded()
    Set other.Settings = {"minimum-days":"99", "humidity-threshold":"1"}
    Set second = $ClassMethod(class, "Answer", values, other).%ToJSON()
    Do $$$AssertEquals(second, first, "the answer is the same with other settings in the context")
    Do $$$AssertEquals({}.%FromJSON(first).rows.%Size(), 6, "and it holds the six rows")
}

}
