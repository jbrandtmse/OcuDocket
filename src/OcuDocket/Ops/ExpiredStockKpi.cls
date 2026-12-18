/// The KPI of expired stock: the lots whose expiry date is before the as-of date, and their units. Its figure holds both counts,
/// the lots and then the units, each with its noun and a middle dot between them, and its value is the units. The product's KPI definitions are two raw KPIs of
/// one condition: OcuExpiredUnits (the measure Units) and OcuExpiredLots (the count measure Lots).
///
/// Task 4 checks it in one row, which compares the lots and the units together as the value <lots>|<units> (as OnTimeKpi compares its three
/// figures); the README's answer comes from the owner's lots figure and units figure.
Class OcuDocket.Ops.ExpiredStockKpi Extends OcuDocket.Ops.KpiDeclaration
{

Parameter Step = "1";

Parameter KpiName = "OcuExpiredUnits";

/// The raw KPI of the expired lots.
Parameter LotsKpiName = "OcuExpiredLots";

/// The count measure of the cube, which the lots KPI reads.
Parameter LotsMeasure = "Lots";

Parameter CubeName = "OcuDocketInventory";

Parameter Measure = "Units";

Parameter Conditions = "[Expiry].[H1].[Status].&[Expired]";

Parameter CatalogKeys = "warehouse.expired";

Parameter GridPlace = 2;

Parameter ExpectedOwner = "step-1-engine";

Parameter ExpectedFigure = "stock.expired.units";

/// The owner's figure of the expired lots, which the row's answer holds beside ExpectedFigure.
Parameter ExpectedLotsFigure = "stock.expired.lots";

Parameter Task = 4;

/// Creates the KPI of the units and the KPI of the lots.
ClassMethod Apply() As %Status
{
    Set sc = ##super()
    If $$$ISERR(sc) Quit sc
    Set definition = ..Definition(..#LotsKpiName, ..#Conditions, ".counted")
    Do definition.deepseeKpiSpec.%Set("kpiMeasure", ..#LotsMeasure)
    Quit ##class(OcuDocket.Product.Kpis).Define(definition)
}

/// The reads of the units and of the lots.
ClassMethod Reads() As %DynamicArray
{
    Set reads = ##super()
    Do reads.%Push({"name":(..#LotsKpiName), "dimension":""})
    Quit reads
}

/// The figure: the lots and the units written with their words, and the units as its value. No value for either is internal.
ClassMethod Figure(values As %DynamicObject) As %DynamicObject
{
    Set units = ..One(values, ..#KpiName, .unitsGone)
    Set lots = ..One(values, ..#LotsKpiName, .lotsGone)
    If unitsGone || lotsGone Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set parts = ..Parts(lots, units)
    Quit ##class(OcuDocket.Text.Formatter).Figure(parts.text, parts.units)
}

/// The lots and the units as whole numbers, and the text that writes both with their words: {text, lots, units}.
ClassMethod Parts(lots As %String, units As %String) As %DynamicObject
{
    Set wholeLots = ##class(OcuDocket.Text.Formatter).Scaled(lots, 0)
    Set wholeUnits = ##class(OcuDocket.Text.Formatter).Scaled(units, 0)
    Set lotsText = ##class(OcuDocket.Text.Formatter).Count(wholeLots, ..Say(".one-lot"), ..Say(".many-lots"))
    Set unitsText = ##class(OcuDocket.Text.Formatter).Count(wholeUnits, ..Say(".one-unit"), ..Say(".many-units"))
    Quit {"text":(..Say(".figure", {"lots":(lotsText), "units":(unitsText)})), "lots":(wholeLots), "units":(wholeUnits)}
}

/// The figure of the task check's one row: the text of the tile's figure, and the value <lots>|<units>.
ClassMethod RowFigure(lots As %String, units As %String) As %DynamicObject
{
    Set parts = ..Parts(lots, units)
    Quit ##class(OcuDocket.Text.Formatter).Figure(parts.text, parts.lots _ "|" _ parts.units)
}

/// The rows of task check 4 for this KPI: one row, which compares the lots and the units together. checked is the KPI's name,
/// now is RowFigure of the live counts, and expectedKey is the figure of the units in the owner's file.
ClassMethod CheckRows(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicArray
{
    Set units = ..One(values, ..#KpiName, .unitsGone)
    Set lots = ..One(values, ..#LotsKpiName, .lotsGone)
    If unitsGone || lotsGone Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Quit [{"checked":(..Say(".name")), "now":(..RowFigure(lots, units)), "expectedKey":(..#ExpectedFigure)}]
}

/// The README's answer of the row: RowFigure of the owner's lots figure and units figure. An empty string when figures is not an
/// object, the key is not the units figure, or either of the two figures is not in figures.
ClassMethod ExpectedOf(figures As %DynamicObject, key As %String) As %DynamicObject
{
    If '$IsObject(figures) || (key '= ..#ExpectedFigure) Quit ""
    If '(figures.%IsDefined(..#ExpectedLotsFigure) && figures.%IsDefined(key)) Quit ""
    Quit ..RowFigure(figures.%Get(..#ExpectedLotsFigure) _ "", figures.%Get(key) _ "")
}

/// The contract's Kpi. The unit words are inside the figure's text, so its units are empty.
ClassMethod Answer(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
{
    Quit {"id":(..#KpiName), "name":(..Say(".name")), "figure":(..Figure(values)), "units":"", "definition":{"counted":(..Say(".counted")), "against":(..Say(".against")), "leftOut":(..Say(".left-out"))}}
}

}
