/// The KPI of ordered revenue by basket: the value of every sales order line, shipped or not, as one money total with the baskets
/// (the products) behind it. Its one raw KPI, OcuOrderedRevenue, reads the measure Revenue of the cube of sales order lines, and its
/// expanded read by the Basket level gives each basket's figure. The tile shows the total only, so it stays one cell wide; the term
/// of what is counted lists each basket with its figure, one line for each, worked from the live read.
Class OcuDocket.Ops.RevenueByBasketKpi Extends OcuDocket.Ops.KpiDeclaration
{

Parameter Step = "1";

Parameter KpiName = "OcuOrderedRevenue";

Parameter CubeName = "OcuDocketSalesLines";

Parameter Measure = "Revenue";

Parameter Format = "money";

Parameter DimensionName = "Basket";

Parameter DimensionLevel = "[Basket].[H1].[Basket]";

Parameter CatalogKeys = "warehouse.revenue";

Parameter GridPlace = 6;

Parameter ExpectedOwner = "step-1-engine";

Parameter ExpectedFigure = "sales.revenue.ordered";

Parameter Task = 4;

/// The rows of task check 4 for this KPI: the total only. A basket has no row, because the owner's file keys a basket by its
/// product uid and a row is keyed by name.
ClassMethod CheckRows(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicArray
{
    Quit [{"checked":(..Say(".name")), "now":(..Figure(values)), "expectedKey":(..#ExpectedFigure)}]
}

/// The contract's Kpi: the total as its figure and no rows. The term of what is counted is the catalog's sentence, then a line for
/// each basket (its name and its revenue).
ClassMethod Answer(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
{
    Set counted = ..Say(".counted")
    Set iterator = ..Members(values).%GetIterator()
    While iterator.%GetNext(.index, .member) {
        Set counted = counted _ $Char(10) _ ..Say(".basket", {"basket":(member.label), "revenue":(member.figure.text)})
    }
    Quit {"id":(..#KpiName), "name":(..Say(".name")), "figure":(..Figure(values)), "units":(..Say(".units")), "definition":{"counted":(counted), "against":(..Say(".against")), "leftOut":(..Say(".left-out"))}}
}

}
