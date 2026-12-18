/// Pins the three cubes of Story 8.2 (OcuDocket.BI.SalesOrders, SalesLines and SupplyShipments) and the three KPIs over them on an
/// installed instance of the install tier (never on a development slot), with step 1 switched on and the loaded declarations
/// applied (Test.BI.DeclaredKpis.Ready): the late and overdue levels at their boundaries, the fact counts, the late count against an
/// SQL oracle that shares no code with the cube, check (b) (the raw KPI values, and each basket, equal the engine's figures worked
/// over the live tables), the tiles against the reference file of the install's as-of date, the baskets adding up to the total, the
/// order of the list, the three terms of each definition, and the build-time rule (a change of the as-of date shows only after a
/// rebuild). The step list and the as-of record are put back after, and the cubes are built again on the install's own date.
Class OcuDocket.Test.BI.SalesAndShipmentsTest Extends OcuDocket.Test.BI.StepOneCase
{

Parameter Orders = "OcuDocketSalesOrders";

Parameter Lines = "OcuDocketSalesLines";

Parameter Shipments = "OcuDocketSupplyShipments";

/// Builds the three cubes again through the one-cube build with lock retries (BI.BuildCubes.Build), in a fixed order; the first
/// failure is returned.
ClassMethod BuildAll() As %Status
{
    Set sc = $$$OK
    For cube = ..#Orders, ..#Lines, ..#Shipments {
        Set one = ##class(OcuDocket.BI.BuildCubes).Build(cube)
        If $$$ISERR(one) && $$$ISOK(sc) Set sc = one
    }
    Quit sc
}

/// Records the as-of date of the install and builds the three cubes again.
Method Rebuilt(asOf As %String) As %Status
{
    Set ^OcuDocket.Config("asOf") = asOf
    Quit ..BuildAll()
}

/// Puts the install's own as-of date back and builds the three cubes again on it.
Method Restore()
{
    Do ..PutBackAsOf()
    Do $$$AssertStatusOK(..BuildAll(), "the three cubes are built again on the install's own date")
}

/// The cube's value of a measure over a filter, as MDX answers it.
ClassMethod Mdx(measure As %String, filter As %String, cube As %String) As %String
{
    Quit ##class(OcuDocket.Test.Product.KpiFixture).MdxValue(measure, filter, cube)
}

/// The number of one SQL count, from a statement and its arguments.
ClassMethod Sql(sql As %String, args...) As %String
{
    Set row = ##class(%SQL.Statement).%ExecDirect(, sql, args...)
    Do row.%Next()
    Quit +row.%GetData(1)
}

/// The three raw values of the three KPIs, "<late>|<overdue>|<revenue>", each as the reader gives it, or "?".
ClassMethod Raw() As %String
{
    Set ref = "OcuDocket.Test.BI.Reference"
    Quit $ClassMethod(ref, "Raw", "OcuLateSalesOrders") _ "|" _ $ClassMethod(ref, "Raw", "OcuOverdueShipments") _ "|" _ $ClassMethod(ref, "Raw", "OcuOrderedRevenue")
}

/// The same three values as the reference file gives them: the late sales orders, the overdue shipments and the revenue as the
/// decimal string of two places.
ClassMethod Reference(figures As %DynamicObject) As %String
{
    Quit +figures.%Get("sales.late-orders") _ "|" _ +figures.%Get("shipments.overdue.shipments") _ "|" _ figures.%Get("sales.revenue.ordered")
}

/// The raw values as the tiles' own values: the late and overdue counts as whole numbers and the revenue as money's decimal string.
ClassMethod RawValues() As %String
{
    Set raw = ..Raw()
    Set revenue = $Piece(raw, "|", 3)
    Quit +$Piece(raw, "|", 1) _ "|" _ +$Piece(raw, "|", 2) _ "|" _ $Select(revenue = "?": "?", 1: ##class(OcuDocket.Text.Formatter).MoneyFigure(revenue).value)
}

/// The names of the products as {product id: name}.
ClassMethod Baskets() As %DynamicObject
{
    Set names = {}
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, name FROM SC_Data.Product")
    While rows.%Next() {
        Do names.%Set(rows.%GetData(1), rows.%GetData(2))
    }
    Quit names
}

/// The sum of an object's values, as cents (the values are decimal strings of two places).
ClassMethod Cents(values As %DynamicObject) As %Integer
{
    Set cents = 0
    Set iterator = values.%GetIterator()
    While iterator.%GetNext(.key, .value) {
        Set cents = cents + ##class(OcuDocket.Text.Formatter).Scaled(value, 2)
    }
    Quit cents
}

/// The money figure of a decimal string as the tile writes it.
ClassMethod Money(value As %String) As %String
{
    Quit ##class(OcuDocket.Text.Formatter).MoneyFigure(value).text
}

Method TestTheLateLevelAtItsBoundaries()
{
    Set cube = "OcuDocket.BI.SalesOrders", asOf = ..#Friday
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", "2026-12-10", asOf, 1), "Late", "an open order with an unshipped line and a date before the as-of date is late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", "2026-12-11", asOf, 1), "NotLate", "an order due on the as-of date is not late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", "2026-12-12", asOf, 1), "NotLate", "an order due the day after is not late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "PartialShip", "2026-12-10 00:00:00", asOf, 1), "Late", "a part-shipped order is late too, and a time of day is left out")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", "2026-12-10", asOf, 0), "NotLate", "an order with no unshipped line is not late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Closed", "2026-12-10", asOf, 1), "NotLate", "a closed order is not late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "FullShip", "2026-12-10", asOf, 1), "NotLate", "a fully shipped order is not late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", "", asOf, 1), "NotLate", "an order with no requested date is not late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", "soon", asOf, 1), "NotLate", "nor is one whose date cannot be read")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", "2026-12-10", "2026-12-10", 1), "NotLate", "the as-of date is the one given: the day before it is not late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", ..Home, "", 1), "NotLate", "an empty as-of date is the install's recorded one: its own day is not late")
    Do $$$AssertEquals($ClassMethod(cube, "LateStatus", "u", "Open", $ZDate($ZDateH(..Home, 3) - 1, 3), "", 1), "Late", "an empty as-of date is the install's recorded one: the day before is late")
}

Method TestTheOverdueLevelAtItsBoundaries()
{
    Set cube = "OcuDocket.BI.SupplyShipments", asOf = "2026-12-08"
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", "2026-12-01 09:00:00", "", asOf, 7), "Overdue", "on the way for exactly the longest delivery is overdue")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", "2026-12-02 09:00:00", "", asOf, 7), "OnTheWay", "one day less is not")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", "2026-11-30", "", asOf, 7), "Overdue", "longer than the longest is overdue")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", "2026-11-01", "2026-11-03 09:00:00", asOf, 7), "Delivered", "a shipment with a delivery date is delivered, however long ago it shipped")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", "2026-12-01", "", asOf, "none"), "OnTheWay", "with nothing delivered nothing is overdue")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", "", "", asOf, 7), "OnTheWay", "a shipment with no ship date is not overdue")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", "2026-12-01", "", ..Home, 0), "Overdue", "a longest of 0 days makes every shipment on the way overdue")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", $ZDate($ZDateH(..Home, 3) - 3, 3), "", "", 3), "Overdue", "an empty as-of date is the install's recorded one: 3 days on the way is the longest")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", $ZDate($ZDateH(..Home, 3) - 2, 3), "", "", 3), "OnTheWay", "and 2 days is not")
}

Method TestNothingDeliveredLeavesNothingOverdue()
{
    Set cube = "OcuDocket.BI.SupplyShipments", asOf = "2026-12-08"
    Set longest = $ClassMethod(cube, "Longer")
    Do $$$AssertEquals(longest, "none", "before any shipment the longest delivery is none")
    Set longest = $ClassMethod(cube, "Longer", longest, "2026-12-01", "")
    Do $$$AssertEquals(longest, "none", "a shipment with no delivery date leaves it none")
    Do $$$AssertEquals($ClassMethod(cube, "OverdueStatus", "2026-11-01", "", asOf, longest), "OnTheWay", "with nothing delivered, a shipment on the way for any time is not overdue")
    Set longest = $ClassMethod(cube, "Longer", longest, "2026-12-01", "2026-12-04 08:00:00")
    Do $$$AssertEquals(longest, 3, "the first pair sets the longest, in whole days")
    Set longest = $ClassMethod(cube, "Longer", longest, "2026-12-01", "2026-12-03")
    Do $$$AssertEquals(longest, 3, "a shorter pair keeps the longer")
    Set longest = $ClassMethod(cube, "Longer", longest, "2026-12-01", "2026-12-06")
    Do $$$AssertEquals(longest, 5, "a longer pair replaces it")
    Set longest = $ClassMethod(cube, "Longer", longest, "soon", "2026-12-09")
    Do $$$AssertEquals(longest, 5, "an unreadable ship date is skipped")
    Set longest = $ClassMethod(cube, "Longer", longest, "2026-12-01", "later")
    Do $$$AssertEquals(longest, 5, "an unreadable delivery date is skipped")
    Set longest = $ClassMethod(cube, "Longer", longest, "", "2026-12-09")
    Do $$$AssertEquals(longest, 5, "an empty ship date is skipped")
    Set longest = $ClassMethod(cube, "Longer", "none", "2026-12-01", "2026-12-01")
    Do $$$AssertEquals(longest, 0, "a delivery on the day of shipping is a longest of 0 days, not none")
}

Method TestTheLongestDeliveryIsWorkedForEachBuild()
{
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT actualShipDate, actualTimeOfArrival FROM SC_Data.SupplyShipment")
    Set longest = ""
    While rows.%Next() {
        Set arrived = rows.%GetData(2)
        If $Extract(arrived, 1, 10) = "" Continue
        Set days = $ZDateH($Extract(arrived, 1, 10), 3) - $ZDateH($Extract(rows.%GetData(1), 1, 10), 3)
        If (longest = "") || (days > longest) Set longest = days
    }
    Do $$$AssertNotEquals(longest, "", "the data holds delivered shipments")
    Do $$$AssertEquals(##class(OcuDocket.BI.SupplyShipments).LongestDeliveryDays(), longest, "the longest delivery is the most days from ship date to delivery date, worked from the table")
    Set ^IRIS.Temp.OcuDocketBI("SupplyShipments", "longest") = 999
    Do $$$AssertStatusOK(##class(OcuDocket.BI.BuildCubes).Build(..#Shipments), "the cube is built with a stale longest delivery left behind")
    Do $$$AssertEquals($Data(^IRIS.Temp.OcuDocketBI("SupplyShipments")), 0, "the build leaves no worked value behind")
    Do $$$AssertEquals(##class(OcuDocket.BI.SupplyShipments).LongestDeliveryDays(), longest, "a call outside a build reads the table")
    Do $$$AssertTrue(..Mdx("Shipments", "[Overdue].[H1].[Status].&[Overdue]", ..#Shipments) > 0, "the build worked the longest delivery again: shipments are overdue, which a longest of 999 days would never give")
}

Method TestTheCubesHoldOneFactForEachSourceRow()
{
    Do $$$AssertEquals(..Mdx("Orders", "", ..#Orders), ..Sql("SELECT COUNT(*) FROM SC_Data.SalesOrder"), "one fact for each sales order")
    Do $$$AssertEquals(..Mdx("Lines", "", ..#Lines), ..Sql("SELECT COUNT(*) FROM SC_Data.SalesOrderLine"), "one fact for each sales order line, shipped or not")
    Do $$$AssertEquals(..Mdx("Shipments", "", ..#Shipments), ..Sql("SELECT COUNT(*) FROM SC_Data.SupplyShipment"), "one fact for each supplier shipment")
    Set late = ..Mdx("Orders", "[Late].[H1].[Status].&[Late]", ..#Orders), notLate = ..Mdx("Orders", "[Late].[H1].[Status].&[NotLate]", ..#Orders)
    Do $$$AssertEquals(late + notLate, ..Mdx("Orders", "", ..#Orders), "every order is Late or NotLate")
    Set delivered = ..Mdx("Shipments", "[Overdue].[H1].[Status].&[Delivered]", ..#Shipments), onTheWay = ..Mdx("Shipments", "[Overdue].[H1].[Status].&[OnTheWay]", ..#Shipments), overdue = ..Mdx("Shipments", "[Overdue].[H1].[Status].&[Overdue]", ..#Shipments)
    Do $$$AssertEquals(delivered + onTheWay + overdue, ..Mdx("Shipments", "", ..#Shipments), "every shipment is Delivered, OnTheWay or Overdue")
    Do $$$AssertEquals(delivered, ..Sql("SELECT COUNT(*) FROM SC_Data.SupplyShipment WHERE actualTimeOfArrival IS NOT NULL AND actualTimeOfArrival <> ''"), "the delivered shipments are those with a delivery date")
}

/// The late sales orders by SQL from the tables alone, as an oracle: an order of status Open or PartialShip (exact, as the cube
/// compares it), a requested ship date (the date part) before the as-of date, and a line that no sales shipment line ships. A shipment line ships a line only when its
/// quantity is above 0, unless anyQuantity is 1 (which is the rule that the data refuses).
ClassMethod SqlLate(asOf As %String, anyQuantity As %Boolean = 0) As %Integer
{
    Set sql = "SELECT COUNT(*) FROM SC_Data.SalesOrder o WHERE %EXACT(o.orderStatus) IN ('Open', 'PartialShip') AND SUBSTRING(o.requestedShipDate, 1, 10) < ? AND EXISTS (SELECT 1 FROM SC_Data.SalesOrderLine l WHERE %EXACT(l.salesOrderId) = %EXACT(o.uid) AND NOT EXISTS (SELECT 1 FROM SC_Data.SalesShipmentLine s WHERE %EXACT(s.salesOrderLineId) = %EXACT(l.uid)" _ $Select(anyQuantity: "", 1: " AND s.quantityShipped > 0") _ "))"
    Quit ..Sql(sql, asOf)
}

Method TestTheLateCountEqualsAnSqlOracleAndTheLinesOfQuantityZeroCountNowhere()
{
    Set failure = ""
    Try {
        For asOf = ..#Friday, ..#Monday, "2026-12-01" {
            Do $$$AssertStatusOK(..Rebuilt(asOf), "the cubes are built with the as-of date " _ asOf)
            Do $$$AssertEquals(..Mdx("Orders", "[Late].[H1].[Status].&[Late]", ..#Orders), ..SqlLate(asOf), "the cube's late orders equal the SQL count from the tables, as-of " _ asOf)
        }
        Do $$$AssertTrue(..Sql("SELECT COUNT(*) FROM SC_Data.SalesShipmentLine WHERE quantityShipped = 0") > 0, "the data holds shipment lines of quantity 0")
        Do $$$AssertNotEquals(..SqlLate(..#Monday, 1), ..SqlLate(..#Monday), "a line whose only shipment line has quantity 0 would not be late if that line counted as shipped")
        Do $$$AssertStatusOK(..Rebuilt(..#Monday), "the cubes are built with the as-of date " _ ..#Monday)
        Do $$$AssertNotEquals(..Mdx("Orders", "[Late].[H1].[Status].&[Late]", ..#Orders), ..SqlLate(..#Monday, 1), "so the cube does not count a shipment line of quantity 0 as shipped")
    } Catch exception {
        Set failure = exception
    }
    Do ..Restore()
    If $IsObject(failure) Throw failure
}

Method TestTheRawValuesAndEachBasketEqualTheEnginesFiguresOverTheLiveTables()
{
    Set ref = "OcuDocket.Test.BI.Reference"
    Do $$$AssertStatusOK($ClassMethod(ref, "Worked", .worked, .difference), "the engine's figures are worked over the live tables")
    Do $$$AssertEquals($IsObject(difference), 0, "none of them differs from its reference file")
    For name = "sales.late-orders", "shipments.overdue.shipments", "sales.revenue.ordered" {
        Do $$$AssertTrue(worked.%IsDefined(name), "the engine worked " _ name)
    }
    Do $$$AssertEquals(..RawValues(), +worked.%Get("sales.late-orders") _ "|" _ +worked.%Get("shipments.overdue.shipments") _ "|" _ worked.%Get("sales.revenue.ordered"), "the raw KPI values equal the engine's late sales orders, overdue shipments and ordered revenue")
    Set names = ..Baskets()
    Set members = $ClassMethod(ref, "Members", "OcuOrderedRevenue", "Basket")
    Do $$$AssertTrue($IsObject(members), "the expanded read of the revenue by basket is answered")
    If '$IsObject(members) Quit
    Set seen = 0
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.uid, .name) {
        Set key = "sales.revenue.ordered." _ $ZConvert(uid, "L")
        If 'worked.%IsDefined(key) Continue
        Set seen = seen + 1
        Do $$$AssertTrue(members.%IsDefined(name), "the cube has the basket " _ name)
        Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).MoneyFigure(members.%Get(name)).value, worked.%Get(key), "the basket " _ name _ " equals the engine's " _ key)
    }
    Do $$$AssertTrue(seen > 1, "the engine worked more than one basket")
    Set count = 0
    Set iterator = worked.%GetIterator()
    While iterator.%GetNext(.key, .value) {
        If $Extract(key, 1, 22) = "sales.revenue.ordered." Set count = count + 1
    }
    Do $$$AssertEquals(members.%Size(), count, "the cube has a member for each basket that the engine worked, and no other")
}

Method TestTheTilesEqualTheReferenceFileOfTheAsOfDate()
{
    Set ref = "OcuDocket.Test.BI.Reference"
    Set figures = $ClassMethod(ref, "FileFigures", ..Home)
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Do $$$AssertEquals(..RawValues(), ..Reference(figures), "the raw values equal the reference file of " _ ..Home)
    Set tile = $ClassMethod(ref, "Tile", "OcuLateSalesOrders")
    Do $$$AssertTrue($IsObject(tile), "the list holds the late sales orders tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.figure.value, figures.%Get("sales.late-orders"), "the late sales orders equal the file's")
        Do $$$AssertEquals(tile.figure.text, ##class(OcuDocket.Text.Formatter).Number(figures.%Get("sales.late-orders")), "and are written as a count")
        Do $$$AssertEquals(tile.setting, ##class(OcuDocket.Text.Renderer).Render("warehouse.late.line"), "its muted line is the catalog's")
        Do $$$AssertEquals(tile.units, ##class(OcuDocket.Text.Renderer).Render("warehouse.late.units"), "and its unit word")
    }
    Set tile = $ClassMethod(ref, "Tile", "OcuOverdueShipments")
    Do $$$AssertTrue($IsObject(tile), "the list holds the overdue shipments tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.figure.value, figures.%Get("shipments.overdue.shipments"), "the overdue shipments equal the file's")
        Do $$$AssertEquals(tile.%IsDefined("setting"), 0, "it has no line")
    }
    Set tile = $ClassMethod(ref, "Tile", "OcuOrderedRevenue")
    Do $$$AssertTrue($IsObject(tile), "the list holds the revenue tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.figure.value, figures.%Get("sales.revenue.ordered"), "the revenue equals the file's")
        Do $$$AssertEquals(tile.figure.text, ..Money(figures.%Get("sales.revenue.ordered")), "and is written as money")
        Do $$$AssertEquals(tile.%IsDefined("rows"), 0, "the tile shows the total with no rows, so it stays one cell")
        Set names = ..Baskets()
        Set iterator = names.%GetIterator()
        Set found = 0
        While iterator.%GetNext(.uid, .name) {
            Set key = "sales.revenue.ordered." _ $ZConvert(uid, "L")
            If 'figures.%IsDefined(key) Continue
            Set found = found + 1
            Set line = ##class(OcuDocket.Text.Renderer).Render("warehouse.revenue.basket", {"basket":(name), "revenue":(..Money(figures.%Get(key)))})
            Do $$$AssertTrue(tile.definition.counted [ line, "the counted term lists " _ line)
        }
        Do $$$AssertTrue(found > 1, "the file holds more than one basket")
    }
}

Method TestTheBasketsAddUpToTheTotalToTheCent()
{
    Set ref = "OcuDocket.Test.BI.Reference"
    Set members = $ClassMethod(ref, "Members", "OcuOrderedRevenue", "Basket")
    Do $$$AssertTrue($IsObject(members) && (members.%Size() > 1), "the revenue is read by basket")
    If '$IsObject(members) Quit
    Set total = ##class(OcuDocket.Text.Formatter).Scaled($ClassMethod(ref, "Raw", "OcuOrderedRevenue"), 2)
    Do $$$AssertEquals(..Cents(members), total, "the cube's baskets add up to its total, to the cent (the difference is " _ (..Cents(members) - total) _ " cents)")
    Set figures = $ClassMethod(ref, "FileFigures", ..Home)
    If '$IsObject(figures) Quit
    Set baskets = {}
    Set iterator = figures.%GetIterator()
    While iterator.%GetNext(.key, .value) {
        If $Extract(key, 1, 22) = "sales.revenue.ordered." Do baskets.%Set(key, value)
    }
    Do $$$AssertEquals(..Cents(baskets), ##class(OcuDocket.Text.Formatter).Scaled(figures.%Get("sales.revenue.ordered"), 2), "the reference file's baskets add up to its total, to the cent")
}

Method TestTheFiveTilesAreInGridOrderBesideAnyOther()
{
    Set data = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List")).data
    Set mine = ",OcuExpiringUnits,OcuExpiredUnits,OcuLateSalesOrders,OcuOverdueShipments,OcuOrderedRevenue,", order = ""
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .kpi) {
        If mine [ ("," _ kpi.id _ ",") Set order = order _ $Select(order = "": "", 1: ",") _ kpi.id
    }
    Do $$$AssertEquals(order, "OcuExpiringUnits,OcuExpiredUnits,OcuLateSalesOrders,OcuOverdueShipments,OcuOrderedRevenue", "the five tiles of this epic are in the list, in grid order")
    Set places = ""
    For class = "ExpiringStockKpi", "ExpiredStockKpi", "LateSalesOrdersKpi", "OverdueShipmentsKpi", "RevenueByBasketKpi" {
        Set places = places _ $Select(places = "": "", 1: ",") _ $Parameter("OcuDocket.Ops." _ class, "GridPlace")
    }
    Do $$$AssertEquals(places, "1,2,3,4,6", "their grid places are 1, 2, 3, 4 and 6")
}

Method TestTheDefinitionTermsAreTheWarehouseCatalogEntries()
{
    Set renderer = "OcuDocket.Text.Renderer", ref = "OcuDocket.Test.BI.Reference"
    For area = "late", "overdue", "revenue" {
        Set id = $Case(area, "late": "OcuLateSalesOrders", "overdue": "OcuOverdueShipments", : "OcuOrderedRevenue")
        Set tile = $ClassMethod(ref, "Tile", id)
        Do $$$AssertTrue($IsObject(tile), "the list holds the tile " _ id)
        If '$IsObject(tile) Continue
        Do $$$AssertEquals(tile.name, $ClassMethod(renderer, "Render", "warehouse." _ area _ ".name"), id _ ": the name is the catalog's")
        Do $$$AssertEquals(tile.definition.against, $ClassMethod(renderer, "Render", "warehouse." _ area _ ".against"), id _ ": the term of the date is the catalog's")
        Do $$$AssertEquals(tile.definition.leftOut, $ClassMethod(renderer, "Render", "warehouse." _ area _ ".left-out"), id _ ": the term of what is left out is the catalog's")
        If area = "revenue" {
            Do $$$AssertEquals($Piece(tile.definition.counted, $Char(10), 1), $ClassMethod(renderer, "Render", "warehouse.revenue.counted"), id _ ": the term of what is counted starts with the catalog's sentence")
            Set members = $ClassMethod(ref, "Members", "OcuOrderedRevenue", "Basket")
            Do $$$AssertTrue($IsObject(members) && (members.%Size() > 1), id _ ": the revenue is read by basket")
            If '$IsObject(members) Continue
            Do $$$AssertEquals($Length(tile.definition.counted, $Char(10)) - 1, members.%Size(), id _ ": and has one line for each basket")
            Set iterator = members.%GetIterator()
            While iterator.%GetNext(.label, .value) {
                Do $$$AssertTrue(tile.definition.counted [ $ClassMethod(renderer, "Render", "warehouse.revenue.basket", {"basket":(label), "revenue":(..Money(value))}), id _ ": it lists " _ label _ " with its figure")
            }
        } Else {
            Do $$$AssertEquals(tile.definition.counted, $ClassMethod(renderer, "Render", "warehouse." _ area _ ".counted"), id _ ": the term of what is counted is the catalog's")
        }
    }
}

Method TestLevelsAreWorkedAtBuildTimeFromTheRecordedAsOfDate()
{
    Set ref = "OcuDocket.Test.BI.Reference"
    Set figures = $ClassMethod(ref, "FileFigures", ..Home)
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Set other = ..Other(), otherFigures = $ClassMethod(ref, "FileFigures", other)
    Set before = ..RawValues()
    Do $$$AssertEquals(before, ..Reference(figures), "the values equal the file of " _ ..Home _ " before the date changes")
    Set failure = ""
    Try {
        Set ^OcuDocket.Config("asOf") = other
        Do $$$AssertEquals(..RawValues(), before, "a change of the as-of date leaves the values as they were: nothing reads the date at query time")
        Do $$$AssertStatusOK(..BuildAll(), "the cubes are built again")
        Set after = ..RawValues()
        Do $$$AssertEquals($Piece(after, "|", 1, 2), $Piece(..Reference(otherFigures), "|", 1, 2), "after the rebuild the late sales orders and the overdue shipments equal the file of " _ other)
        Do $$$AssertEquals($Piece(after, "|", 3), $Piece(before, "|", 3), "and the revenue is the same on both dates")
        Do $$$AssertNotEquals($Piece(after, "|", 1), $Piece(before, "|", 1), "the late sales orders differ between the two dates")
        Do $$$AssertNotEquals($Piece(after, "|", 2), $Piece(before, "|", 2), "and so do the overdue shipments")
        Do $$$AssertStatusOK(..BuildAll(), "and built once more")
        Do $$$AssertEquals(..RawValues(), after, "a second rebuild on the same date gives the same values")
    } Catch exception {
        Set failure = exception
    }
    Do ..Restore()
    Do $$$AssertEquals(..RawValues(), before, "and the values are the install's again")
    If $IsObject(failure) Throw failure
}

Method TestWithNothingLateAndNothingOverdueTheTilesStillAnswer()
{
    Set failure = ""
    Try {
        Do $$$AssertStatusOK(..Rebuilt("2000-01-01"), "the cubes are built with an as-of date before every date")
        Do $$$AssertEquals(..Mdx("Orders", "[Late].[H1].[Status].&[Late]", ..#Orders), 0, "no order is late")
        Do $$$AssertEquals(..Mdx("Shipments", "[Overdue].[H1].[Status].&[Overdue]", ..#Shipments), 0, "and no shipment is overdue")
        Set ref = "OcuDocket.Test.BI.Reference"
        Set tile = $ClassMethod(ref, "Tile", "OcuLateSalesOrders")
        Do $$$AssertTrue($IsObject(tile), "the list answers with no late order")
        If $IsObject(tile) Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, "0|0", "the late sales orders tile reads 0")
        Set tile = $ClassMethod(ref, "Tile", "OcuOverdueShipments")
        Do $$$AssertTrue($IsObject(tile), "the list answers with no overdue shipment")
        If $IsObject(tile) Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, "0|0", "the overdue shipments tile reads 0")
        Set tile = $ClassMethod(ref, "Tile", "OcuOrderedRevenue")
        Do $$$AssertTrue($IsObject(tile), "the revenue tile answers too")
    } Catch exception {
        Set failure = exception
    }
    Do ..Restore()
    If $IsObject(failure) Throw failure
}

}
