/// The KPI of the stock that expires within 3 weeks: the units of the lots that are not expired and expire within 21 days of the
/// as-of date, as a share of all units on hand. The share is worked from two raw KPIs, OcuExpiringUnits and OcuStockUnits. The
/// setting line serves the two counts, and says that expired stock is not in the share, is shown on its own tile, and what the
/// share is with it counted too, worked from the third raw KPI OcuExpiredUnits (the KPI of ExpiredStockKpi).
Class OcuDocket.Ops.ExpiringStockKpi Extends OcuDocket.Ops.KpiDeclaration
{

Parameter Step = "1";

Parameter KpiName = "OcuExpiringUnits";

Parameter CubeName = "OcuDocketInventory";

Parameter Measure = "Units";

Parameter Conditions = "[Expiry].[H1].[Status].&[Within21]";

Parameter TotalKpiName = "OcuStockUnits";

Parameter CatalogKeys = "warehouse.expiring";

Parameter GridPlace = 1;

Parameter ExpectedOwner = "step-1-engine";

Parameter ExpectedFigure = "stock.expiring.21.share";

Parameter Task = 4;

/// The raw KPI of the expired units, which ExpiredStockKpi defines.
Parameter ExpiredKpiName = "OcuExpiredUnits";

/// The reads of the share and, besides them, of the expired units.
ClassMethod Reads() As %DynamicArray
{
    Set reads = ##super()
    Do reads.%Push({"name":(..#ExpiredKpiName), "dimension":""})
    Quit reads
}

/// The contract's Kpi with its setting line (the two counts, then the sentence about expired stock) and the same sentence added
/// to the term of what is left out. A share with expired stock that has no value is the no-value sentence on its own.
ClassMethod Answer(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
{
    Set kpi = ##super(values, context)
    Set count = ..Whole(values, ..#KpiName, .countGone)
    Set total = ..Whole(values, ..#TotalKpiName, .totalGone)
    Set expired = ..Whole(values, ..#ExpiredKpiName, .expiredGone)
    Set share = ..ShareOf(expired + count, total, countGone || totalGone || expiredGone)
    Set expiredText = ##class(OcuDocket.Text.Formatter).Count(expired, ..Say(".one-expired-unit"), ..Say(".many-expired-units"))
    Set withExpired = ..Say($Select(share.value = "": ".with-expired-none", 1: ".with-expired"), {"expired":(expiredText), "share":(share.text)})
    Set counts = ..Say(".counts", {"count":(##class(OcuDocket.Text.Formatter).Number(count)), "total":(##class(OcuDocket.Text.Formatter).Number(total))})
    Do kpi.%Set("setting", counts _ " " _ withExpired)
    Do kpi.definition.%Set("leftOut", ..Say(".left-out") _ " " _ withExpired)
    Quit kpi
}

/// The whole number that one raw KPI read gave, 0 when it had no value; gone is 1 for no value.
ClassMethod Whole(values As %DynamicObject, name As %String, Output gone As %Boolean) As %String
{
    Set value = ..One(values, name, .gone)
    If gone Quit 0
    Quit ##class(OcuDocket.Text.Formatter).Scaled(value, 0)
}

}
