/// The KPI of each supplier's on-time deliveries, over the cube OcuDocketOnTime. Two raw KPIs, never a percentage: OcuOnTime
/// counts the delivered shipments that are on time and OcuOnTimeDelivered counts the delivered shipments. Each has one condition,
/// one member key (sets are not used), and the suppliers are the members of the one dimension, supplier, which the expanded
/// value call reads over the level SupplierKey of the cube: the product's read answers only a member's name, so a member's name
/// is the supplier's uid (its key) and its row shows the supplier's name (MemberName). The share of a supplier is worked by
/// OcuDocket from its two counts (ShareOf). On the data the engine accepts, the counting rule is the engine's on_time_share:
/// delivered shipments only, on time when delivered on or before the calendar date of the requested delivery. The cube
/// (OcuDocket.BI.OnTime.Timeliness) counts a delivered shipment with no requested date as late, where the engine refuses it.
///
/// Task 1 checks it. Its check has one row for each supplier, and a row compares three figures in one value: the delivered
/// count, the on-time count and the share. The row's now and the README's answer (ExpectedOf) are both built by RowFigure, so
/// they agree only when all three figures agree. The README's figures of a supplier are the keys
/// on-time.<supplier uid in lower case>.delivered, .on-time and .share of the owner's file (CheckRows gives the row's key as
/// on-time.<uid>).
Class OcuDocket.Ops.OnTimeKpi Extends OcuDocket.Ops.KpiDeclaration
{

Parameter Step = "1";

Parameter KpiName = "OcuOnTime";

Parameter CubeName = "OcuDocketOnTime";

Parameter Measure = "Shipments";

Parameter Conditions = "[OnTime].[H1].[OnTime].&[OnTime]";

Parameter TotalKpiName = "OcuOnTimeDelivered";

Parameter TotalConditions = "[Delivery].[H1].[Delivered].&[Delivered]";

Parameter DimensionName = "supplier";

Parameter DimensionLevel = "[SupplierKey].[H1].[SupplierKey]";

Parameter CatalogKeys = "ontime.kpi";

Parameter GridPlace = 5;

Parameter ExpectedOwner = "step-1-engine";

Parameter ExpectedFigure = "on-time";

Parameter Task = 1;

/// Creates the two raw KPIs, each with the label and the description of what that raw count counts (the catalog's .count-name and
/// .count-counted for OcuOnTime, .total-name and .total-counted for OcuOnTimeDelivered). The tile's name and terms (.name,
/// .counted and .against) are not these: they describe the share.
ClassMethod Apply() As %Status
{
    Set sc = ..Check()
    If $$$ISERR(sc) Quit sc
    Set count = ..Definition(..KpiNameOf(), ..ConditionsOf(), ".count-counted")
    Do count.%Set("label", ..Say(".count-name"))
    Set total = ..Definition(..#TotalKpiName, ..#TotalConditions, ".total-counted")
    Do total.%Set("label", ..Say(".total-name"))
    Set sc = ##class(OcuDocket.Product.Kpis).Define(count)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Kpis).Define(total)
    Quit sc
}

/// The rows of task check 1: one row for each supplier, in the order of the expanded read (by uid), and no row for the KPI as a
/// whole. checked is the supplier's name, now is RowFigure of its counts, and expectedKey is <ExpectedFigure>.<uid in lower
/// case>, or empty when the uid is empty.
ClassMethod CheckRows(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicArray
{
    Set rows = []
    Set iterator = ..Members(values).%GetIterator()
    While iterator.%GetNext(.index, .member) {
        Do rows.%Push({"checked":(member.label), "now":(..RowFigure(member.counts.share, member.counts.count, member.counts.total)), "expectedKey":($Select(member.key = "": "", 1: ..#ExpectedFigure _ "." _ $ZConvert(member.key, "L")))})
    }
    Quit rows
}

/// The README's answer of a supplier's row: RowFigure of the owner's three figures <key>.share, <key>.on-time and
/// <key>.delivered. An empty string when the key is empty or any of the three is not in figures.
ClassMethod ExpectedOf(figures As %DynamicObject, key As %String) As %DynamicObject
{
    If '$IsObject(figures) || (key = "") Quit ""
    If '(figures.%IsDefined(key _ ".share") && figures.%IsDefined(key _ ".on-time") && figures.%IsDefined(key _ ".delivered")) Quit ""
    Quit ..RowFigure(..ExpectedFigureOf(figures.%Get(key _ ".share") _ ""), ..Plain(figures.%Get(key _ ".on-time") _ ""), ..Plain(figures.%Get(key _ ".delivered") _ ""))
}

/// The figure of one supplier's row from its share, its on-time count and its delivered count (each a Figure): the text is the
/// share's text and the counts text of the catalog (kpis.tile.counts) filled with the two counts, and the value is
/// <on-time value>|<delivered value>|<share value>.
ClassMethod RowFigure(share As %DynamicObject, count As %DynamicObject, total As %DynamicObject) As %DynamicObject
{
    Set counts = ##class(OcuDocket.Text.Renderer).Render("kpis.tile.counts", {"count":(count.text), "total":(total.text)})
    Quit ##class(OcuDocket.Text.Formatter).Figure(share.text _ " " _ counts, count.value _ "|" _ total.value _ "|" _ share.value)
}

/// The supplier's name from the product's supplier table, or the uid when the table has no such supplier.
ClassMethod MemberName(key As %String) As %String
{
    Quit ##class(OcuDocket.BI.OnTime).SupplierName(key)
}

}
