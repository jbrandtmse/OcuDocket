/// The sentences of the warehouse KPIs of the contest's tasks: the name, the unit words and the three terms of each KPI's
/// definition, the sentences of the stock KPIs that hold figures, the line of the late sales orders and the line of each basket
/// of the revenue, and the entry and the viewer address of the dashboards; and the words of task check 4 and of its step of the guide:
/// the view's title and the line under it, the link to the dashboard and the line under that, the step's label and its "Next"
/// line. Every figure in them is a placeholder that the formatter fills.
Class OcuDocket.Text.Warehouse Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "warehouse";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "warehouse.expiring.name": "Stock expiring within 3 weeks",
        "warehouse.expiring.units": "of stock on hand",
        "warehouse.expiring.counted": "Units on hand that are not expired and expire within 21 days, as a share of all units on hand.",
        "warehouse.expiring.against": "The as-of date. A lot that expires on it is not expired, and one that expires 21 days after it is counted.",
        "warehouse.expiring.left-out": "Lots of quantity 0.",
        "warehouse.expiring.counts": "{count} of {total} units.",
        "warehouse.expiring.with-expired": "Expired stock is not in this figure and is shown separately. With the {expired} counted too, the share is {share}.",
        "warehouse.expiring.with-expired-none": "Expired stock is not in this figure and is shown separately. {share}",
        "warehouse.expiring.one-expired-unit": "expired unit",
        "warehouse.expiring.many-expired-units": "expired units",
        "warehouse.expired.name": "Expired stock",
        "warehouse.expired.lots-chart": "Expired stock in lots",
        "warehouse.expired.units-chart": "Expired stock in units",
        "warehouse.expired.figure": "{lots} \u00b7 {units}",
        "warehouse.expired.one-lot": "lot",
        "warehouse.expired.many-lots": "lots",
        "warehouse.expired.one-unit": "unit",
        "warehouse.expired.many-units": "units",
        "warehouse.expired.counted": "Lots and units on hand whose expiry date is before the as-of date.",
        "warehouse.expired.against": "The as-of date. A lot that expires on it is not expired.",
        "warehouse.expired.left-out": "Lots of quantity 0.",
        "warehouse.late.name": "Late sales orders",
        "warehouse.late.units": "",
        "warehouse.late.line": "Not fully shipped, with a requested ship date before the as-of date.",
        "warehouse.late.counted": "Sales orders that are open or part-shipped, have a line that no shipment of quantity above 0 ships, and have a requested ship date before the as-of date.",
        "warehouse.late.against": "The as-of date. An order whose requested ship date is the as-of date is not late.",
        "warehouse.late.left-out": "Orders that are not open or part-shipped. A shipment line of quantity 0 ships nothing and counts nowhere.",
        "warehouse.overdue.name": "Overdue shipments",
        "warehouse.overdue.units": "shipments",
        "warehouse.overdue.counted": "Supplier shipments with no delivery date that have been on the way, from their ship date to the as-of date, for at least as many days as the longest delivery on record.",
        "warehouse.overdue.against": "The as-of date, which ends the count of days on the way.",
        "warehouse.overdue.left-out": "Shipments that have a delivery date. With no delivery on record, nothing is overdue.",
        "warehouse.revenue.name": "Revenue by basket",
        "warehouse.revenue.units": "ordered",
        "warehouse.revenue.basket": "{basket}: {revenue}",
        "warehouse.revenue.counted": "The value of every sales order line, shipped or not, added up for each basket. The baskets and their figures:",
        "warehouse.revenue.against": "No date. Every sales order line counts, whatever the as-of date.",
        "warehouse.revenue.left-out": "Nothing. An order of any status counts, and so does a line that has not shipped.",
        "warehouse.dashboards.entry": {"text": "Dashboards", "allow": ["dashboard"]},
        "warehouse.dashboards.viewer": {"text": "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=OcuDocket/{name}.dashboard", "allow": ["dashboard"]},
        "warehouse.task.title": {"text": "Task 4: Warehouse dashboard", "allow": ["dashboard"]},
        "warehouse.task.asks": {"text": "The contest asks for the warehouse KPIs, each defined over a cube, and a dashboard over the same cubes.", "allow": ["dashboard"]},
        "warehouse.task.dashboard": {"text": "Open the dashboard \"{name}\"", "allow": ["dashboard"]},
        "warehouse.task.dashboard-line": {"text": "The dashboard charts the counts and amounts behind these figures.", "allow": ["dashboard"]},
        "warehouse.task.dashboard-compare": "This screen checks them against the README.",
        "warehouse.guide.label": {"text": "Warehouse dashboard", "allow": ["dashboard"]},
        "warehouse.guide.next": {"text": "Check task 4: warehouse dashboard.", "allow": ["dashboard"]}
    }
}

}
