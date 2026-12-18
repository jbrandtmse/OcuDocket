/// Pins the dashboard container OcuDocket.BI.Dashboards on an installed instance of the install tier (never on a development slot),
/// with step 1 on and the loaded declarations applied (Test.BI.DeclaredKpis.Ready): the dashboard and its six pivots exist, each
/// widget reads one of them, every pivot is in manual mode over an own cube of OcuDocket.BI and the supplier pivot is over
/// OcuDocketOnTime; the cells of each pivot, read by the query that the viewer runs (Test.BI.Pivots), equal the raw values of the
/// KPI reader and, in the Formatter's form, the figures of the tiles that the Kpi area answers, including the share and each basket
/// and each supplier; and the stock, sales and shipment cells equal the reference file of the as-of date (the expiring units, the
/// units on hand, the expired lots and units, the late orders, the overdue shipments and the ordered revenue).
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

/// The label of the row that the query answers for the All member: the one row whose label is not among the labels of the members.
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

Method TestTheDashboardAndEveryPivotExist()
{
    Set full = ##class(OcuDocket.Test.BI.Pivots).DashboardName()
    Do $$$AssertEquals(full, "OcuDocket/" _ ##class(OcuDocket.Text.Renderer).Render("calls.dashboard.name") _ ".dashboard", "the dashboard is named by the catalog entry")
    Do $$$AssertEquals(##class(%DeepSee.UserLibrary.Utils).%FolderItemExists(full), 1, "the dashboard exists and this user sees it")
    Set pivots = ##class(OcuDocket.Test.BI.Pivots).Names()
    Do $$$AssertEquals(pivots.%Size(), 6, "there are six pivots")
    Kill known
    Set iterator = pivots.%GetIterator()
    While iterator.%GetNext(.index, .pivot) {
        Set known(pivot) = ""
        Do $$$AssertEquals(##class(%DeepSee.UserLibrary.Utils).%FolderItemExists(pivot), 1, pivot _ " exists")
    }
    Set dashboard = ##class(%DeepSee.UserLibrary.Utils).%OpenFolderItem(full, .sc)
    Do $$$AssertStatusOK(sc, "the dashboard opens")
    If '$IsObject(dashboard) Quit
    Do $$$AssertEquals(dashboard.widgets.Count(), 6, "it has six widgets")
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
    Do $$$AssertEquals(shown, 6, "every pivot is shown by a widget")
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
    Set last = ##class(OcuDocket.Test.BI.Pivots).Open(pivots.%Get(5))
    Do $$$AssertEquals($Select($IsObject(last): last.cubeName, 1: ""), "OcuDocketOnTime", "the supplier pivot is over the on-time cube")
}

Method TestTheExpiringPivotEqualsTheStockValuesAndTheTile()
{
    Set cells = ..CellsOf("warehouse.expiring.name")
    Do $$$AssertTrue($IsObject(cells), "the pivot answers")
    If '$IsObject(cells) Quit
    Set labels = ..RowLabels(cells)
    Set total = ..TotalLabel(cells, {"Within21":1, "Expired":1, "Later":1, "None":1})
    Do $$$AssertTrue(total '= "", "the pivot has a total row")
    Set expiring = ..Cell(cells, "Within21", "Units"), all = ..Cell(cells, total, "Units")
    Do $$$AssertEquals(expiring, ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiringUnits"), "the expiring units equal the KPI reader's")
    Do $$$AssertEquals(all, ##class(OcuDocket.Test.BI.Reference).Raw("OcuStockUnits"), "the total equals the KPI reader's units on hand")
    Do $$$AssertEquals(..Cell(cells, "Within21", "Units") + ..Cell(cells, "Expired", "Units") + ..Cell(cells, "Later", "Units") + ..Cell(cells, "None", "Units"), all, "the members add up to the total")
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuExpiringUnits")
    Do $$$AssertTrue($IsObject(tile), "the list holds the expiring tile")
    If $IsObject(tile) {
        Set share = ##class(OcuDocket.Text.Formatter).ShareFigure(expiring, all)
        Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, share.text _ "|" _ share.value, "the tile's share is the Formatter's share of the cells")
        Do $$$AssertTrue(tile.setting [ ##class(OcuDocket.Text.Formatter).Number(expiring), "the tile's line serves the expiring units of the cells")
        Do $$$AssertTrue(tile.setting [ ##class(OcuDocket.Text.Formatter).Number(all), "the tile's line serves the units on hand of the cells")
    }
}

Method TestTheExpiredPivotEqualsTheLotsUnitsAndTheTile()
{
    Set cells = ..CellsOf("warehouse.expired.name")
    Do $$$AssertTrue($IsObject(cells), "the pivot answers")
    If '$IsObject(cells) Quit
    Set lots = ..Cell(cells, "Expired", "Lots"), units = ..Cell(cells, "Expired", "Units")
    Do $$$AssertEquals(lots, ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiredLots"), "the lots equal the KPI reader's")
    Do $$$AssertEquals(units, ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiredUnits"), "the units equal the KPI reader's")
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuExpiredUnits")
    Do $$$AssertTrue($IsObject(tile), "the list holds the expired tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.figure.text, ##class(OcuDocket.Text.Formatter).Count(lots, "lot", "lots") _ " " _ $Char(183) _ " " _ ##class(OcuDocket.Text.Formatter).Count(units, "unit", "units"), "the tile's figure is the Formatter's form of the cells")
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

Method TestTheRevenuePivotEqualsTheBasketsAndTheTile()
{
    Set cells = ..CellsOf("warehouse.revenue.name")
    Do $$$AssertTrue($IsObject(cells), "the pivot answers")
    If '$IsObject(cells) Quit
    Set baskets = ##class(OcuDocket.Test.BI.Reference).Members("OcuOrderedRevenue", "Basket")
    Do $$$AssertTrue($IsObject(baskets), "the reader answers the baskets")
    If '$IsObject(baskets) Quit
    Set total = ..TotalLabel(cells, baskets)
    Set all = ##class(OcuDocket.Text.Formatter).MoneyFigure(##class(OcuDocket.Test.BI.Pivots).Value(cells, total, "Revenue") + 0)
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuOrderedRevenue")
    Do $$$AssertTrue($IsObject(tile), "the list holds the revenue tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, all.text _ "|" _ all.value, "the tile's total is the Formatter's money of the cells' total")
    }
    Set count = 0, sum = 0
    Set iterator = baskets.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        Set count = count + 1
        Set cell = ##class(OcuDocket.Test.BI.Pivots).Value(cells, name, "Revenue") + 0
        Set sum = sum + cell
        Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money(cell), ##class(OcuDocket.Text.Formatter).Money(value), "the basket " _ name _ " equals the KPI reader's")
        If $IsObject(tile) {
            Set line = ##class(OcuDocket.Text.Renderer).Render("warehouse.revenue.basket", {"basket":(name), "revenue":(##class(OcuDocket.Text.Formatter).Money(cell))})
            Do $$$AssertTrue(tile.definition.counted [ line, "the tile's definition holds the line " _ line)
        }
    }
    Do $$$AssertTrue(count > 1, "there is more than one basket")
    Do $$$AssertEquals(cells.rows.%Size(), count + 1, "the pivot has one row for each basket and the total")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money(sum), all.text, "the baskets add up to the total, to the cent")
}

Method TestTheOnTimePivotEqualsEachSuppliersCountsAndShare()
{
    Set cells = ..CellsOf("ontime.kpi.name")
    Do $$$AssertTrue($IsObject(cells), "the pivot answers")
    If '$IsObject(cells) Quit
    // The reader's members are named by the supplier uid (the level SupplierKey); the pivot and the tile show the supplier's name.
    Set onTime = ##class(OcuDocket.Test.BI.Reference).Members("OcuOnTime", "supplier")
    Set delivered = ##class(OcuDocket.Test.BI.Reference).Members("OcuOnTimeDelivered", "supplier")
    Do $$$AssertTrue($IsObject(onTime) && $IsObject(delivered), "the reader answers both counts by supplier")
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile("OcuOnTime")
    Do $$$AssertTrue($IsObject(tile), "the list holds the on-time tile")
    Do $$$AssertEquals(cells.columns.%Size(), 2, "the pivot has two columns")
    Set onTimeColumn = cells.columns.%Get(0), deliveredColumn = cells.columns.%Get(1)
    Do $$$AssertTrue(onTimeColumn [ "OnTime", "its first column is the on-time shipments: " _ onTimeColumn)
    Do $$$AssertTrue(deliveredColumn [ "Delivered", "its second column is the delivered shipments: " _ deliveredColumn)
    Set count = 0
    Set iterator = onTime.%GetIterator()
    While iterator.%GetNext(.uid, .value) {
        Set count = count + 1
        Set name = ##class(OcuDocket.BI.OnTime).SupplierName(uid)
        Set cellOnTime = ..Cell(cells, name, onTimeColumn), cellDelivered = ..Cell(cells, name, deliveredColumn)
        Do $$$AssertEquals(cellOnTime, value + 0, name _ ": the on-time count equals the KPI reader's")
        Do $$$AssertEquals(cellDelivered, delivered.%Get(uid) + 0, name _ ": the delivered count equals the KPI reader's")
        If '$IsObject(tile) Continue
        Set found = ""
        Set rows = tile.rows.%GetIterator()
        While rows.%GetNext(.index, .row) {
            If row.name = name Set found = row
        }
        Do $$$AssertTrue($IsObject(found), name _ ": the tile has its row")
        If '$IsObject(found) Continue
        Set share = ##class(OcuDocket.Text.Formatter).ShareFigure(cellOnTime, cellDelivered)
        Do $$$AssertEquals(found.counts.share.text _ "|" _ found.counts.count.text _ "|" _ found.counts.total.text, share.text _ "|" _ ##class(OcuDocket.Text.Formatter).Number(cellOnTime) _ "|" _ ##class(OcuDocket.Text.Formatter).Number(cellDelivered), name _ ": the tile's share and counts are the Formatter's form of the cells")
    }
    Do $$$AssertTrue(count > 0, "there are suppliers")
    Do $$$AssertEquals(cells.rows.%Size(), count, "the pivot has one row for each supplier")
}

Method TestTheCellsEqualTheReferenceFileOfTheAsOfDate()
{
    Set figures = ##class(OcuDocket.Test.BI.Reference).FileFigures(..Home)
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Set expiring = ..CellsOf("warehouse.expiring.name")
    Set expired = ..CellsOf("warehouse.expired.name")
    Set late = ..CellsOf("warehouse.late.name")
    Set overdue = ..CellsOf("warehouse.overdue.name")
    Set revenue = ..CellsOf("warehouse.revenue.name")
    Set baskets = ##class(OcuDocket.Test.BI.Reference).Members("OcuOrderedRevenue", "Basket")
    Do $$$AssertEquals(..Cell(expiring, "Within21", "Units"), figures.%Get("stock.expiring.21.units") + 0, "the expiring units equal the file's")
    Do $$$AssertEquals(..Cell(expiring, ..TotalLabel(expiring, {"Within21":1, "Expired":1, "Later":1, "None":1}), "Units"), figures.%Get("stock.on-hand.units") + 0, "the units on hand equal the file's")
    Do $$$AssertEquals(..Cell(revenue, $Select($IsObject(baskets): ..TotalLabel(revenue, baskets), 1: ""), "Revenue"), figures.%Get("sales.revenue.ordered") + 0, "the ordered revenue equals the file's")
    Do $$$AssertEquals(..Cell(expired, "Expired", "Lots") _ "|" _ ..Cell(expired, "Expired", "Units"), (figures.%Get("stock.expired.lots") + 0) _ "|" _ (figures.%Get("stock.expired.units") + 0), "the expired lots and units equal the file's")
    Do $$$AssertEquals(..Cell(late, "Late", "Orders"), figures.%Get("sales.late-orders") + 0, "the late orders equal the file's")
    Do $$$AssertEquals(..Cell(overdue, "Overdue", "Shipments"), figures.%Get("shipments.overdue.shipments") + 0, "the overdue shipments equal the file's")
}

}
