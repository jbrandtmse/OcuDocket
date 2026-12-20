/// Pins the dashboard container OcuDocket.BI.Dashboards on an installed instance of the install tier (never on a development slot),
/// with step 1 on and the loaded declarations applied (Test.BI.DeclaredKpis.Ready): the dashboard and its seven pivots exist, each
/// widget reads one of them, every pivot is in manual mode over an own cube of OcuDocket.BI and the supplier pivot is over
/// OcuDocketOnTime; the cells of each pivot, read by the query that the viewer runs (Test.BI.Pivots), equal the raw values of the
/// KPI reader and, in the Formatter's form, the figures of the tiles that the Kpi area answers, including each basket and each
/// supplier; no pivot has a row for an All member, so the expiring rows add up to the units on hand and the basket rows add up to
/// the ordered revenue; the expired lots and the expired units are two pivots; the supplier pivot has one column, the share in
/// percent, whose cells equal the tile's share, to one decimal and half up; and the stock, sales and shipment cells equal the
/// reference file of the as-of date (the expiring units, the units on hand, the expired lots and units, the late orders, the
/// overdue shipments and the ordered revenue).
Class OcuDocket.Test.BI.DashboardsTest Extends OcuDocket.Test.BI.StepOneCase
{

/// The cells of the pivot of the catalog's name key, or an empty string.
ClassMethod CellsOf(key As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.BI.Pivots).Cells("OcuDocket/" _ ##class(OcuDocket.Text.Renderer).Render(key) _ ".pivot")
}

/// The value of a cell by its row and column label, as the number it holds.
ClassMethod Cell(cells As %DynamicObject, rowLabel As %String, columnLabel As %String) As %String
{
    Quit ##class(OcuDocket.Test.BI.Pivots).Value(cells, rowLabel, columnLabel) + 0
}

/// The label of the row whose label is not among the labels of the members, which is the row of an All member: a pivot of this
/// dashboard has none, so this answers an empty string.
ClassMethod TotalLabel(cells As %DynamicObject, members As %DynamicObject) As %String
{
    Set label = ""
    Set iterator = cells.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If 'members.%IsDefined(row.label) Set label = row.label
    }
    Quit label
}

/// The labels of the rows of the pivot, as an object whose keys they are.
ClassMethod RowLabels(cells As %DynamicObject) As %DynamicObject
{
    Set labels = {}
    Set iterator = cells.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Do labels.%Set(row.label, 1)
    }
    Quit labels
}

/// The cells of an MDX text as {columns, rows} (the shape of Test.BI.Pivots.Cells without its formats), or an empty string when it fails.
ClassMethod CellsOfMDX(mdx As %String) As %DynamicObject
{
    Set result = ##class(%DeepSee.ResultSet).%New()
    Set sc = result.%PrepareMDX(mdx)
    If $$$ISOK(sc) Set sc = result.%Execute()
    If $$$ISERR(sc) Quit ""
    Set columns = [], rows = []
    For column = 1:1:result.%GetColumnCount() {
        Do columns.%Push(##class(OcuDocket.Test.BI.Pivots).Label(result, 1, column))
    }
    For row = 1:1:result.%GetRowCount() {
        Set values = []
        For column = 1:1:result.%GetColumnCount() {
            Do values.%Push(result.%GetOrdinalValue(column, row))
        }
        Do rows.%Push({"label":(##class(OcuDocket.Test.BI.Pivots).Label(result, 2, row)), "values":(values)})
    }
    Quit {"columns":(columns), "rows":(rows)}
}

/// The sum of the cells of one column over every row of the pivot.
ClassMethod Sum(cells As %DynamicObject, columnLabel As %String) As %String
{
    Set sum = 0
    Set iterator = cells.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Set sum = sum + (##class(OcuDocket.Test.BI.Pivots).Value(cells, row.label, columnLabel) + 0)
    }
    Quit sum
}

Method TestTheDashboardAndEveryPivotExist()
{
    Set full = ##class(OcuDocket.Test.BI.Pivots).DashboardName()
    Do $$$AssertEquals(full, "OcuDocket/" _ ##class(OcuDocket.Text.Renderer).Render("calls.dashboard.name") _ ".dashboard", "the dashboard is named by the catalog entry")
    Do $$$AssertEquals(##class(%DeepSee.UserLibrary.Utils).%FolderItemExists(full), 1, "the dashboard exists and this user sees it")
    Set pivots = ##class(OcuDocket.Test.BI.Pivots).Names()
    Do $$$AssertEquals(pivots.%Size(), 7, "there are seven pivots")
    Kill known
    Set iterator = pivots.%GetIterator()
    While iterator.%GetNext(.index, .pivot) {
        Set known(pivot) = ""
        Do $$$AssertEquals(##class(%DeepSee.UserLibrary.Utils).%FolderItemExists(pivot), 1, pivot _ " exists")
    }
    Set dashboard = ##class(%DeepSee.UserLibrary.Utils).%OpenFolderItem(full, .sc)
    Do $$$AssertStatusOK(sc, "the dashboard opens")
    If '$IsObject(dashboard) Quit
    Do $$$AssertEquals(dashboard.widgets.Count(), 7, "it has seven widgets")
    Do $$$AssertTrue(dashboard.shared && dashboard.public, "it is shared and public")
    Do $$$AssertEquals(dashboard.owner _ "|" _ dashboard.resource, "|", "it has no owner and no resource")
    Kill used
    For i = 1:1:dashboard.widgets.Count() {
        Set widget = dashboard.widgets.GetAt(i)
        Do $$$AssertTrue($Data(known(widget.dataSource)), "the widget " _ widget.name _ " reads one of the pivots: " _ widget.dataSource)
        Set used(widget.dataSource) = ""
        Set pivot = ##class(OcuDocket.Test.BI.Pivots).Open(widget.dataSource)
        Do $$$AssertTrue($IsObject(pivot) && (pivot.title = widget.title), "its title is its pivot's title")
    }
    Set shown = 0, key = $Order(known(""))
    While key '= "" {
        If $Data(used(key)) Set shown = shown + 1
        Set key = $Order(known(key))
    }
    Do $$$AssertEquals(shown, 7, "every pivot is shown by a widget")
}

Method TestEveryPivotIsOverAnOwnCubeInManualMode()
{
    Set pivots = ##class(OcuDocket.Test.BI.Pivots).Names()
    Set iterator = pivots.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        Set pivot = ##class(OcuDocket.Test.BI.Pivots).Open(name)
        Do $$$AssertTrue($IsObject(pivot), name _ " opens")
        If '$IsObject(pivot) Continue
        Do $$$AssertEquals(pivot.manualMode, 1, name _ " is in manual mode")
        Do $$$AssertTrue($Extract(pivot.cubeName, 1, 9) = "OcuDocket", name _ " is over an OcuDocket cube: " _ pivot.cubeName)
        Set cubeClass = $Select(##class(%DeepSee.Utils).%CubeExists(pivot.cubeName): ##class(%DeepSee.Utils).%GetCubeClass(pivot.cubeName), 1: "")
        Do $$$AssertTrue($Extract(cubeClass, 1, 13) = "OcuDocket.BI.", name _ " is over a cube of OcuDocket.BI: " _ cubeClass)
        Do $$$AssertTrue(pivot.userMDX [ ("FROM [" _ pivot.cubeName _ "]"), name _ " queries its cube")
        Do $$$AssertEquals(pivot.%GetBaseMDX(), pivot.userMDX, name _ " runs its own MDX text")
    }
    Set last = ##class(OcuDocket.Test.BI.Pivots).Open(pivots.%Get(6))
    Do $$$AssertEquals($Select($IsObject(last): last.cubeName, 1: ""), "OcuDocketOnTime", "the supplier pivot is over the on-time cube")
}

Method TestTheExpiringPivotHasTheStatusesAndNoTotalAndAddsUpToTheStockAndTheTile()
{
    Set cells = ..CellsOf("warehouse.expiring.name")
    Do $$$AssertTrue($IsObject(cells), "the pivot answers")
    If '$IsObject(cells) Quit
    Set labels = ..RowLabels(cells)
    // A status with no lot has no row, so None (a lot with no expiry date) is not there on the supplied data.
    For status = "Within21", "Expired", "Later" {
        Do $$$AssertTrue(labels.%IsDefined(status), "the pivot has the row " _ status)
    }
    Do $$$AssertEquals(cells.rows.%Size(), 3 + labels.%IsDefined("None"), "its rows are statuses and no more")
    Do $$$AssertEquals(..TotalLabel(cells, {"Within21":1, "Expired":1, "Later":1, "None":1}), "", "no row is an All member")
    Set expiring = ..Cell(cells, "Within21", "Units"), all = ..Sum(cells, "Units")
    Do $$$AssertEquals(expiring, ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiringUnits"), "the expiring units equal the KPI reader's")
    Do $$$AssertEquals(all, ##class(OcuDocket.Test.BI.Reference).Raw("OcuStockUnits"), "the rows add up to the KPI reader's units on hand")
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuExpiringUnits")
    Do $$$AssertTrue($IsObject(tile), "the list holds the expiring tile")
    If $IsObject(tile) {
        Set share = ##class(OcuDocket.Text.Formatter).ShareFigure(expiring, all)
        Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, share.text _ "|" _ share.value, "the tile's share is the Formatter's share of the cells")
        Do $$$AssertTrue(tile.setting [ ##class(OcuDocket.Text.Formatter).Number(expiring), "the tile's line serves the expiring units of the cells")
        Do $$$AssertTrue(tile.setting [ ##class(OcuDocket.Text.Formatter).Number(all), "the tile's line serves the units on hand that the rows add up to")
    }
}

Method TestTheTwoExpiredPivotsEqualTheLotsUnitsAndTheTile()
{
    Set lotsCells = ..CellsOf("warehouse.expired.lots-chart")
    Set unitsCells = ..CellsOf("warehouse.expired.units-chart")
    Do $$$AssertTrue($IsObject(lotsCells) && $IsObject(unitsCells), "both pivots answer")
    If '$IsObject(lotsCells) || '$IsObject(unitsCells) Quit
    Do $$$AssertEquals(lotsCells.columns.%Size() _ "|" _ lotsCells.columns.%Get(0), "1|Lots", "the lots pivot has the one column Lots")
    Do $$$AssertEquals(unitsCells.columns.%Size() _ "|" _ unitsCells.columns.%Get(0), "1|Units", "the units pivot has the one column Units")
    Do $$$AssertEquals(lotsCells.rows.%Size() _ "|" _ unitsCells.rows.%Size(), "1|1", "each pivot has the one row")
    Do $$$AssertEquals(lotsCells.rows.%Get(0).label _ "|" _ unitsCells.rows.%Get(0).label, "Expired|Expired", "the row of each is Expired")
    Set lots = ..Cell(lotsCells, "Expired", "Lots"), units = ..Cell(unitsCells, "Expired", "Units")
    Do $$$AssertEquals(lots, ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiredLots"), "the lots equal the KPI reader's")
    Do $$$AssertEquals(units, ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiredUnits"), "the units equal the KPI reader's")
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuExpiredUnits")
    Do $$$AssertTrue($IsObject(tile), "the list holds the expired tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.figure.text, ##class(OcuDocket.Text.Formatter).Count(lots, "lot", "lots") _ " " _ $Char(183) _ " " _ ##class(OcuDocket.Text.Formatter).Count(units, "unit", "units"), "the tile's figure is the Formatter's form of the two cells")
        Do $$$AssertEquals(tile.figure.value, units, "the tile's value is the units of the cells")
    }
}

Method TestTheLateAndOverduePivotsEqualTheCountsAndTheTiles()
{
    Set late = ..CellsOf("warehouse.late.name")
    Set overdue = ..CellsOf("warehouse.overdue.name")
    Do $$$AssertTrue($IsObject(late) && $IsObject(overdue), "both pivots answer")
    If '$IsObject(late) || '$IsObject(overdue) Quit
    Set orders = ..Cell(late, "Late", "Orders"), shipments = ..Cell(overdue, "Overdue", "Shipments")
    Do $$$AssertEquals(orders, ##class(OcuDocket.Test.BI.Reference).Raw("OcuLateSalesOrders"), "the late orders equal the KPI reader's")
    Do $$$AssertEquals(shipments, ##class(OcuDocket.Test.BI.Reference).Raw("OcuOverdueShipments"), "the overdue shipments equal the KPI reader's")
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuLateSalesOrders")
    Do $$$AssertEquals($Select($IsObject(tile): tile.figure.text _ "|" _ tile.figure.value, 1: ""), ##class(OcuDocket.Text.Formatter).Number(orders) _ "|" _ orders, "the late tile is the Formatter's form of the cell")
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuOverdueShipments")
    Do $$$AssertEquals($Select($IsObject(tile): tile.figure.text _ "|" _ tile.figure.value, 1: ""), ##class(OcuDocket.Text.Formatter).Number(shipments) _ "|" _ shipments, "the overdue tile is the Formatter's form of the cell")
}

Method TestTheRevenuePivotHasOneRowForEachBasketAndNoTotalAndAddsUpToTheTile()
{
    Set cells = ..CellsOf("warehouse.revenue.name")
    Do $$$AssertTrue($IsObject(cells), "the pivot answers")
    If '$IsObject(cells) Quit
    Set baskets = ##class(OcuDocket.Test.BI.Reference).Members("OcuOrderedRevenue", "Basket")
    Do $$$AssertTrue($IsObject(baskets), "the reader answers the baskets")
    If '$IsObject(baskets) Quit
    Do $$$AssertEquals(..TotalLabel(cells, baskets), "", "no row is an All member")
    Set all = ##class(OcuDocket.Text.Formatter).MoneyFigure(..Sum(cells, "Revenue"))
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuOrderedRevenue")
    Do $$$AssertTrue($IsObject(tile), "the list holds the revenue tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, all.text _ "|" _ all.value, "the tile's total is the Formatter's money of the rows' sum")
    }
    Set count = 0
    Set iterator = baskets.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        Set count = count + 1
        Set cell = ##class(OcuDocket.Test.BI.Pivots).Value(cells, name, "Revenue") + 0
        Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money(cell), ##class(OcuDocket.Text.Formatter).Money(value), "the basket " _ name _ " equals the KPI reader's")
        If $IsObject(tile) {
            Set line = ##class(OcuDocket.Text.Renderer).Render("warehouse.revenue.basket", {"basket":(name), "revenue":(##class(OcuDocket.Text.Formatter).Money(cell))})
            Do $$$AssertTrue(tile.definition.counted [ line, "the tile's definition holds the line " _ line)
        }
    }
    Do $$$AssertTrue(count > 1, "there is more than one basket")
    Do $$$AssertEquals(cells.rows.%Size(), count, "the pivot has one row for each basket and none more")
}

Method TestTheOnTimePivotIsTheShareOfEachSupplierAndEqualsTheTile()
{
    Set cells = ..CellsOf("ontime.kpi.name")
    Do $$$AssertTrue($IsObject(cells), "the pivot answers")
    If '$IsObject(cells) Quit
    // The reader's members are named by the supplier uid (the level SupplierKey); the pivot and the tile show the supplier's name.
    Set onTime = ##class(OcuDocket.Test.BI.Reference).Members("OcuOnTime", "supplier")
    Set delivered = ##class(OcuDocket.Test.BI.Reference).Members("OcuOnTimeDelivered", "supplier")
    Do $$$AssertTrue($IsObject(onTime) && $IsObject(delivered), "the reader answers both counts by supplier")
    If '$IsObject(onTime) || '$IsObject(delivered) Quit
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuOnTime")
    Do $$$AssertTrue($IsObject(tile), "the list holds the on-time tile")
    Do $$$AssertEquals(cells.columns.%Size(), 1, "the pivot has one column")
    Do $$$AssertEquals(cells.columns.%Get(0), "On-time share (%)", "its column is the share in percent")
    Set format = cells.formats.%Get(0)
    Do $$$AssertEquals(format, "#.#", "the column's format shows one decimal")
    Set count = 0
    Set iterator = onTime.%GetIterator()
    While iterator.%GetNext(.uid, .value) {
        Set count = count + 1
        Set name = ##class(OcuDocket.BI.OnTime).SupplierName(uid)
        Set onTimeCount = value + 0, deliveredCount = delivered.%Get(uid) + 0
        Set raw = ##class(OcuDocket.Test.BI.Pivots).Value(cells, name, "On-time share (%)")
        If deliveredCount = 0 {
            Do $$$AssertEquals(raw, "", name _ ": a supplier with nothing delivered has no cell")
            Continue
        }
        Do $$$AssertTrue($Extract(raw, 1) '= "", name _ ": the share has a cell")
        Do $$$AssertTrue($ZAbs(raw - (100 * onTimeCount / deliveredCount)) < 0.000000001, name _ ": the cell is 100 x on-time / delivered: " _ raw)
        Set share = ##class(OcuDocket.Text.Formatter).ShareFigure(onTimeCount, deliveredCount)
        Do $$$AssertEquals(##class(%DeepSee.ResultSet).%FormatNumber(raw, format), share.value, name _ ": the cell shown is the Formatter's share")
        If '$IsObject(tile) Continue
        Set found = ""
        Set rows = tile.rows.%GetIterator()
        While rows.%GetNext(.index, .row) {
            If row.name = name Set found = row
        }
        Do $$$AssertTrue($IsObject(found), name _ ": the tile has its row")
        If '$IsObject(found) Continue
        Do $$$AssertEquals(found.counts.share.value, ##class(%DeepSee.ResultSet).%FormatNumber(raw, format), name _ ": the cell shown is the tile's share")
        Do $$$AssertEquals(found.counts.count.text _ "|" _ found.counts.total.text, ##class(OcuDocket.Text.Formatter).Number(onTimeCount) _ "|" _ ##class(OcuDocket.Text.Formatter).Number(deliveredCount), name _ ": the tile's counts are the reader's")
    }
    Do $$$AssertTrue(count > 0, "there are suppliers")
    Do $$$AssertEquals(cells.rows.%Size(), count, "the pivot has one row for each supplier")
}

Method TestTheOnTimePivotShowsNoCellAndNoErrorTextWhenNothingIsDelivered()
{
    Set pivot = ##class(OcuDocket.Test.BI.Pivots).Open(##class(OcuDocket.Test.BI.Pivots).Names().%Get(6))
    Do $$$AssertTrue($IsObject(pivot), "the pivot opens")
    If '$IsObject(pivot) Quit
    Set cells = ..CellsOfMDX(pivot.%GetBaseMDX() _ " %FILTER [OnTime].[H1].[OnTime].&[OnTheWay]")
    Do $$$AssertTrue($IsObject(cells), "the query with nothing delivered answers")
    If '$IsObject(cells) Quit
    Do $$$AssertTrue(cells.rows.%Size() > 0, "it has the suppliers' rows")
    Set iterator = cells.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        Do $$$AssertEquals(row.values.%Get(0), "", row.label _ ": the cell is empty, with no error text")
    }
}

Method TestTheShareFormatRoundsHalfUpLikeTheFormatter()
{
    Do $$$AssertEquals(##class(%DeepSee.ResultSet).%FormatNumber(6.25, "#.#"), ##class(OcuDocket.Text.Formatter).ShareFigure(1, 16).value, "6.25 shows as the share of 1 in 16")
    Do $$$AssertEquals(##class(%DeepSee.ResultSet).%FormatNumber(38.125, "#.#"), ##class(OcuDocket.Text.Formatter).ShareFigure(61, 160).value, "38.125 shows as the share of 61 in 160")
    Do $$$AssertEquals(##class(%DeepSee.ResultSet).%FormatNumber(6.25, "#.#"), "6.3", "a half rounds up (6.25)")
    Do $$$AssertEquals(##class(%DeepSee.ResultSet).%FormatNumber(38.125, "#.#"), "38.1", "the two at the second decimal rounds the tenth down (38.125)")
}

Method TestTheCellsEqualTheReferenceFileOfTheAsOfDate()
{
    Set figures = ##class(OcuDocket.Test.BI.Reference).FileFigures(..Home)
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Set expiring = ..CellsOf("warehouse.expiring.name")
    Set lots = ..CellsOf("warehouse.expired.lots-chart")
    Set units = ..CellsOf("warehouse.expired.units-chart")
    Set late = ..CellsOf("warehouse.late.name")
    Set overdue = ..CellsOf("warehouse.overdue.name")
    Set revenue = ..CellsOf("warehouse.revenue.name")
    Do $$$AssertEquals(..Cell(expiring, "Within21", "Units"), figures.%Get("stock.expiring.21.units") + 0, "the expiring units equal the file's")
    Do $$$AssertEquals(..Sum(expiring, "Units"), figures.%Get("stock.on-hand.units") + 0, "the rows add up to the file's units on hand")
    Do $$$AssertEquals(..Sum(revenue, "Revenue"), figures.%Get("sales.revenue.ordered") + 0, "the baskets add up to the file's ordered revenue")
    Do $$$AssertEquals(..Cell(lots, "Expired", "Lots") _ "|" _ ..Cell(units, "Expired", "Units"), (figures.%Get("stock.expired.lots") + 0) _ "|" _ (figures.%Get("stock.expired.units") + 0), "the expired lots and units equal the file's")
    Do $$$AssertEquals(..Cell(late, "Late", "Orders"), figures.%Get("sales.late-orders") + 0, "the late orders equal the file's")
    Do $$$AssertEquals(..Cell(overdue, "Overdue", "Shipments"), figures.%Get("shipments.overdue.shipments") + 0, "the overdue shipments equal the file's")
}

}
