/// Pins task check 4 of the Kpi area on an installed instance of the install tier (never on a development slot): the answer of
/// OcuDocket.Api.Kpi.TaskChecks for task 4 has five rows, in the grid order of the tiles, each with the README's answer beside the
/// figure now and the mark "matches" (when the install's dataset is the supplied one); the expired stock row compares its lots and
/// its units together, and has no README answer when either figure is missing; the revenue row is the total only, keyed by the
/// owner's total; and exactly five loaded declarations declare task 4.
Class OcuDocket.Test.BI.TaskFourTest Extends OcuDocket.Test.BI.StepOneCase
{

Parameter Task = 4;

/// The catalog keys of the five tiles' names, in the grid order.
ClassMethod Keys() As %List
{
    Quit $ListBuild("warehouse.expiring.name", "warehouse.expired.name", "warehouse.late.name", "warehouse.overdue.name", "warehouse.revenue.name")
}

/// The task check of task 4 in the answer of the route, or an empty string.
ClassMethod TaskFour() As %DynamicObject
{
    Set data = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "TaskChecks")).data
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .check) {
        If check.task = ..#Task Quit
    }
    Quit $Select($IsObject($Get(check)) && (check.task = ..#Task): check, 1: "")
}

/// The values of the loaded declarations' reads, as the route gathers them.
ClassMethod Values() As %DynamicObject
{
    Do ##class(OcuDocket.Api.Kpi).Gather(##class(OcuDocket.Api.Kpi).Declarations(1), .values)
    Quit values
}

Method TestTaskFourHasFiveRowsInGridOrderEachMatchingTheReadme()
{
    Set figures = ##class(OcuDocket.Test.BI.Reference).FileFigures(..Home)
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Set check = ..TaskFour()
    Do $$$AssertTrue($IsObject(check), "the answer holds task 4")
    If '$IsObject(check) Quit
    Do $$$AssertEquals(check.compared, 1, "the supplied default is compared")
    Do $$$AssertEquals(check.rows.%Size(), 5, "five rows")
    For i = 1:1:$ListLength(..Keys()) {
        Set row = check.rows.%Get(i - 1), name = ##class(OcuDocket.Text.Renderer).Render($List(..Keys(), i))
        Do $$$AssertEquals(row.checked, name, "row " _ i _ " is the tile " _ name)
        Do $$$AssertTrue(row.%IsDefined("expected"), name _ " has the README's answer")
        If row.%IsDefined("expected") {
            Do $$$AssertEquals(row.expected.text, row.now.text, name _ ": the README's text is the text now")
            Do $$$AssertEquals(row.expected.value, row.now.value, name _ ": the README's value is the value now")
        }
        Do $$$AssertEquals(row.mark, "matches", name _ " matches the README")
    }
    Set expired = check.rows.%Get(1)
    Do $$$AssertEquals(expired.now.value, figures.%Get("stock.expired.lots") _ "|" _ figures.%Get("stock.expired.units"), "expired stock compares <lots>|<units>")
    Do $$$AssertEquals(check.rows.%Get(4).now.value, figures.%Get("sales.revenue.ordered"), "revenue is the total")
}

Method TestTheExpiredAnswerNeedsBothFigures()
{
    Set class = "OcuDocket.Ops.ExpiredStockKpi"
    Set key = $Parameter(class, "ExpectedFigure")
    Set unitsOnly = {}, lotsOnly = {}, both = {}, one = {}
    Do unitsOnly.%Set(key, 4242)
    Do lotsOnly.%Set("stock.expired.lots", 7)
    Do both.%Set("stock.expired.lots", 7)
    Do both.%Set(key, 4242)
    Do one.%Set("stock.expired.lots", 1)
    Do one.%Set(key, 1)
    Do $$$AssertEquals($ClassMethod(class, "ExpectedOf", unitsOnly, key), "", "no lots figure, no answer")
    Do $$$AssertEquals($ClassMethod(class, "ExpectedOf", lotsOnly, key), "", "no units figure, no answer")
    Do $$$AssertEquals($ClassMethod(class, "ExpectedOf", "", key), "", "no figures, no answer")
    Do $$$AssertEquals($ClassMethod(class, "ExpectedOf", both, "stock.expired.lots"), "", "a key that is not the units figure has no answer")
    Set answer = $ClassMethod(class, "ExpectedOf", both, key)
    Do $$$AssertTrue($IsObject(answer), "with both figures there is an answer")
    Do $$$AssertEquals(answer.value, "7|4242", "its value is <lots>|<units>")
    Do $$$AssertEquals(answer.text, ##class(OcuDocket.Text.Renderer).Render("warehouse.expired.figure", {"lots":"7 lots", "units":"4,242 units"}), "its text is the tile's figure")
    Set single = $ClassMethod(class, "ExpectedOf", one, key)
    Do $$$AssertEquals(single.text, ##class(OcuDocket.Text.Renderer).Render("warehouse.expired.figure", {"lots":"1 lot", "units":"1 unit"}), "one lot and one unit use the singular words")
}

Method TestTheExpiredRowHoldsTheLotsAndTheUnitsAndTheRevenueRowIsTheTotal()
{
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    Set context.Settings = {}
    Set values = ..Values()
    Set rows = ##class(OcuDocket.Ops.ExpiredStockKpi).CheckRows(values, context)
    Do $$$AssertEquals(rows.%Size(), 1, "expired stock gives one row")
    Do $$$AssertEquals(rows.%Get(0).expectedKey, "stock.expired.units", "keyed by the units figure")
    Do $$$AssertEquals(rows.%Get(0).now.value, ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiredLots") _ "|" _ ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiredUnits"), "its value is <lots>|<units> of the raw values")
    Set tile = ##class(OcuDocket.Ops.ExpiredStockKpi).Figure(values)
    Do $$$AssertEquals(rows.%Get(0).now.text, tile.text, "its text is the tile's figure text")
    Do $$$AssertEquals(tile.value, ##class(OcuDocket.Test.BI.Reference).Raw("OcuExpiredUnits"), "the tile's value stays the units")
    Set revenue = ##class(OcuDocket.Ops.RevenueByBasketKpi).CheckRows(values, context)
    Do $$$AssertEquals(revenue.%Size(), 1, "revenue gives one row")
    Do $$$AssertEquals(revenue.%Get(0).expectedKey, "sales.revenue.ordered", "keyed by the owner's total")
    Do $$$AssertEquals(revenue.%Get(0).checked, ##class(OcuDocket.Text.Renderer).Render("warehouse.revenue.name"), "its name is the tile's")
}

Method TestExactlyFiveLoadedDeclarationsDeclareTaskFour()
{
    Set names = "", count = 0
    Set iterator = ##class(OcuDocket.Api.Kpi).Declarations(1).%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If $Parameter(class, "Task") = ..#Task {
            Set count = count + 1, names = names _ $Piece(class, ".", 3) _ " "
        }
    }
    Do $$$AssertEquals(count, 5, "five declarations declare task 4: " _ names)
    Do $$$AssertEquals(names, "ExpiringStockKpi ExpiredStockKpi LateSalesOrdersKpi OverdueShipmentsKpi RevenueByBasketKpi ", "the five tiles, in grid order")
}

}
