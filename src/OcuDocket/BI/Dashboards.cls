/// The IRIS BI dashboard named by the catalog entry calls.dashboard.name and the six pivots it shows, one for each warehouse tile
/// (expiring stock, expired stock, late sales orders, overdue shipments, revenue by basket and the on-time share by supplier), over
/// the five own cubes of OcuDocket.BI. Compiling the package loads the items into the namespace, so a fresh install and a reset
/// need no manual step. Each pivot is in manual mode, so the viewer runs the MDX text that holds the same levels, members and
/// measures that the tile's KPI declaration reads. The names and titles of the pivots and of the widgets are the tiles' catalog
/// names (Text.Warehouse and Text.OnTime).
Class OcuDocket.BI.Dashboards Extends %DeepSee.UserLibrary.Container [ DependsOn = (OcuDocket.BI.Inventory, OcuDocket.BI.SalesOrders, OcuDocket.BI.SalesLines, OcuDocket.BI.SupplyShipments, OcuDocket.BI.OnTime) ]
{

/// The folder of the items.
Parameter Folder = "OcuDocket";

XData Contents [ XMLNamespace = "http://www.intersystems.com/deepsee/library" ]
{
    <items>
    <pivot xmlns="http://www.intersystems.com/deepsee/library" name="Stock expiring within 3 weeks" folderName="OcuDocket" title="Stock expiring within 3 weeks" shared="true" public="true" owner="" resource="" cubeName="OcuDocketInventory" manualMode="true" showStatus="false" userMDX="SELECT {[Measures].[Units]} ON 0, {[Expiry].[H1].[Status].Members,[Expiry].[H1].[All stock]} ON 1 FROM [OcuDocketInventory]" />
    <pivot xmlns="http://www.intersystems.com/deepsee/library" name="Expired stock" folderName="OcuDocket" title="Expired stock" shared="true" public="true" owner="" resource="" cubeName="OcuDocketInventory" manualMode="true" showStatus="false" userMDX="SELECT {[Measures].[Lots],[Measures].[Units]} ON 0, {[Expiry].[H1].[Status].&amp;[Expired]} ON 1 FROM [OcuDocketInventory]" />
    <pivot xmlns="http://www.intersystems.com/deepsee/library" name="Late sales orders" folderName="OcuDocket" title="Late sales orders" shared="true" public="true" owner="" resource="" cubeName="OcuDocketSalesOrders" manualMode="true" showStatus="false" userMDX="SELECT {[Measures].[Orders]} ON 0, {[Late].[H1].[Status].Members} ON 1 FROM [OcuDocketSalesOrders]" />
    <pivot xmlns="http://www.intersystems.com/deepsee/library" name="Overdue shipments" folderName="OcuDocket" title="Overdue shipments" shared="true" public="true" owner="" resource="" cubeName="OcuDocketSupplyShipments" manualMode="true" showStatus="false" userMDX="SELECT {[Measures].[Shipments]} ON 0, {[Overdue].[H1].[Status].Members} ON 1 FROM [OcuDocketSupplyShipments]" />
    <pivot xmlns="http://www.intersystems.com/deepsee/library" name="Revenue by basket" folderName="OcuDocket" title="Revenue by basket" shared="true" public="true" owner="" resource="" cubeName="OcuDocketSalesLines" manualMode="true" showStatus="false" userMDX="SELECT {[Measures].[Revenue]} ON 0, {[Basket].[H1].[Basket].Members,[Basket].[H1].[All baskets]} ON 1 FROM [OcuDocketSalesLines]" />
    <pivot xmlns="http://www.intersystems.com/deepsee/library" name="On-time share by supplier" folderName="OcuDocket" title="On-time share by supplier" shared="true" public="true" owner="" resource="" cubeName="OcuDocketOnTime" manualMode="true" showStatus="false" userMDX="SELECT {([Measures].[Shipments],[OnTime].[H1].[OnTime].&amp;[OnTime]),([Measures].[Shipments],[Delivery].[H1].[Delivered].&amp;[Delivered])} ON 0, {[Supplier].[H1].[Supplier].Members} ON 1 FROM [OcuDocketOnTime]" />
    <dashboard xmlns="http://www.intersystems.com/deepsee/library" name="OcuDocket KPIs" folderName="OcuDocket" title="OcuDocket KPIs" shared="true" public="true" owner="" resource="" scheme="" worklistCount="0" snapTo="true" snapGrid="true" gridRows="10" gridCols="10" canResize="false" canModify="false" showTitleBar="true">
      <widget name="Expiring" type="pivot" subtype="columnChart" title="Stock expiring within 3 weeks" dataSource="OcuDocket/Stock expiring within 3 weeks.pivot" homeRowL="0" homeColL="0" colSpanL="5" rowSpanL="3" showToolbar="false" />
      <widget name="Expired" type="pivot" subtype="columnChart" title="Expired stock" dataSource="OcuDocket/Expired stock.pivot" homeRowL="0" homeColL="5" colSpanL="5" rowSpanL="3" showToolbar="false" />
      <widget name="Late" type="pivot" subtype="columnChart" title="Late sales orders" dataSource="OcuDocket/Late sales orders.pivot" homeRowL="3" homeColL="0" colSpanL="5" rowSpanL="3" showToolbar="false" />
      <widget name="Overdue" type="pivot" subtype="columnChart" title="Overdue shipments" dataSource="OcuDocket/Overdue shipments.pivot" homeRowL="3" homeColL="5" colSpanL="5" rowSpanL="3" showToolbar="false" />
      <widget name="Revenue" type="pivot" subtype="columnChart" title="Revenue by basket" dataSource="OcuDocket/Revenue by basket.pivot" homeRowL="6" homeColL="0" colSpanL="5" rowSpanL="3" showToolbar="false" />
      <widget name="OnTime" type="pivot" subtype="barChart" title="On-time share by supplier" dataSource="OcuDocket/On-time share by supplier.pivot" homeRowL="6" homeColL="5" colSpanL="5" rowSpanL="3" showToolbar="false" />
    </dashboard>
    </items>
}

}
