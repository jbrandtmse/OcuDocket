/// The cube of ordered revenue over the product's sales order lines: one fact for each line, shipped or not, the measure Revenue
/// (the sum of the line's value), the count measure Lines, and the level Basket.Basket: the line's product, named by the product's
/// name. Nothing about the as-of date is in it, so a rebuild on another date gives the same facts. The names of the products are
/// worked once for each build (OnBuildCube).
Class OcuDocket.BI.SalesLines Extends %DeepSee.CubeDefinition [ DependsOn = (SC.Data.SalesOrderLine, SC.Data.Product) ]
{

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="OcuDocketSalesLines" displayName="OcuDocketSalesLines" sourceClass="SC.Data.SalesOrderLine" owner="_SYSTEM" countMeasureName="Lines" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
  <dimension name="Basket" displayName="Basket" hasAll="true" allCaption="All baskets" allDisplayName="All baskets">
    <hierarchy name="H1">
      <level name="Basket" displayName="Basket" sourceExpression="%cube.BasketName(%source.productId)" />
    </hierarchy>
  </dimension>
  <measure name="Revenue" displayName="Revenue" sourceProperty="value" aggregate="SUM" />
</cube>
}

/// The basket of a line: the name of the product, or the product's own id when the product table holds no name for it. An empty
/// id is a basket of its own, None.
ClassMethod BasketName(productId As %String = "") As %String
{
    If productId = "" Quit "None"
    Set worked = $Data(^IRIS.Temp.OcuDocketBI("SalesLines"))
    If 'worked Do ..Work()
    Set name = $Get(^IRIS.Temp.OcuDocketBI("SalesLines", productId))
    If 'worked Kill ^IRIS.Temp.OcuDocketBI("SalesLines")
    Quit $Select(name '= "": name, 1: productId)
}

/// Works the name of each product: the global ^IRIS.Temp.OcuDocketBI("SalesLines", <product id>).
ClassMethod Work()
{
    Kill ^IRIS.Temp.OcuDocketBI("SalesLines")
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, name FROM SC_Data.Product")
    While rows.%Next() {
        If rows.%GetData(1) '= "" Set ^IRIS.Temp.OcuDocketBI("SalesLines", rows.%GetData(1)) = rows.%GetData(2)
    }
    Set ^IRIS.Temp.OcuDocketBI("SalesLines") = 1
}

/// Before a build: works the names of the products once, for every fact of the build.
ClassMethod %OnBuildCube(pFactList As %List) As %Status
{
    Do ..Work()
    Quit $$$OK
}

/// After a build: drops those names, so a call outside a build reads the table.
ClassMethod %OnAfterBuildCube(pBuildStatus As %Status, pBuildErrors As %Boolean = 0) As %Status
{
    Kill ^IRIS.Temp.OcuDocketBI("SalesLines")
    Quit $$$OK
}

}
