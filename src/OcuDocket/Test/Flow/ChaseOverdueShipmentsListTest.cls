/// Pins the job chase-overdue-shipments (step 3: python/ocudocket/jobs/chase_overdue_shipments.py, OcuDocket.Text.ChaseOverdueShipments
/// and OcuDocket.Ops.ChaseOverdueShipmentsKpi) as the strip consumes it, on an installed instance of a stack, over the supplied dataset
/// as of the as-of date the class sets (ListsCase.AsOf, Friday, December 11, 2026), with the steps 0, 1, 2a and 3 on (the declarations
/// run after them, so that the job's issue KPI exists). One recompute writes the job's record, the reconcile raises its issue and
/// records its issueUid, and the class lists the record (ListNow) and reads the strip and the job's rows through the router. Every
/// figure comes from expected/<dataset>/<as-of>/chase-overdue-shipments.json, read at run time through the rules bridge; the class
/// states none. The job has a plan, so the strip serves it with a Confirm (confirm true, list false) and no amount: nothing is asked
/// first. Its setup and helpers are those of OcuDocket.Test.Flow.ChaseOverdueShipmentsCase. A
/// second test marks one overdue shipment as chased through the data API (each write read back by GET and by SQL) and recomputes: the
/// list holds one shipment fewer; then it marks every overdue shipment: the record is withdrawn and the strip no longer holds the job.
/// A third runs with step 3 off and asserts that no record of the kind is written. Each test starts and ends with no record of the
/// kind and no chased mark: the marks are put back to null and read back whatever the test did (ClearChased), and each test keeps the
/// other decisions quiet (StepThreeCase for the step 3 decisions, QuietUids for the shipping rule: a withdrawn record of each, which
/// the candidate writer does not write over). STACK ONLY,
/// NEVER A DEVELOPMENT SLOT: it switches steps on and writes records and the chased time of shipments.
Class OcuDocket.Test.Flow.ChaseOverdueShipmentsListTest Extends OcuDocket.Test.Flow.ChaseOverdueShipmentsCase
{

Method TestTheRecomputeWritesTheJobAndTheStripServesItWithAConfirmAndTheFilesFigures()
{
    If '..Guard() Quit
    Set figures = ..Figures(..#Kind)
    Do $$$AssertEquals(..Records() _ "|" _ ..ChasedCount(), "0|0", "the test starts with no record of the kind and no chased mark")
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Do $$$AssertEquals(..Records(), 1, "one record of the kind")
    Do $$$AssertEquals(..StateOf(..#KindUid), "open", "the record is open")
    Do $$$AssertNotEquals(..IssueOf(..#KindUid), "", "and holds the product's issue, which the job's KPI raised")
    Set item = ..Served()
    If '$IsObject(item) Quit
    Do $$$AssertEquals(item.title, "Chase overdue shipments", "the title is the fixed one")
    Do $$$AssertEquals(item.figures, ..FiguresLine(figures.%Get("listed.shipments"), figures.%Get("listed.units"), figures.%Get("listed.value")), "the figures line is the catalog's, with the file's shipments, units and value")
    Do $$$AssertEquals(item.rows.label, ##class(OcuDocket.Text.Renderer).Render(..#Kind _ ".rows.label"), "the rows link has the catalog's label")
    Do $$$AssertEquals(item.list _ "|" _ item.confirm _ "|" _ item.asksFirst _ "|" _ item.%GetTypeOf("amount"), "0|1|0|null", "a job with a plan: a Confirm, no amount, and it asks nothing first")
    Do $$$AssertEquals(item.state _ "|" _ item.kind, "open|" _ ..#Kind, "it is open")
    Set rows = ..Rows()
    Set total = rows.rows.%Get(0)
    Do $$$AssertEquals(total.kind, "total", "the first row is the total row")
    Do $$$AssertEquals(rows.columns.%Size(), 8, "the rows serve eight columns")
    Set names = $ListBuild("supplier", "short-part", "short-units", "parts", "units", "value", "days", "arrival"), served = "", want = ""
    For place = 1:1:$ListLength(names) {
        Set served = served _ "|" _ rows.columns.%Get(place - 1)
        Set want = want _ "|" _ ##class(OcuDocket.Text.Renderer).Render(..#Kind _ ".col." _ $List(names, place))
    }
    Do $$$AssertEquals(served, want, "the rows serve the catalog's headings in the order of their cells, the short part units after the short part")
    Do $$$AssertEquals(total.cells.%Get(2).text _ "|" _ total.cells.%Get(0).value _ "|" _ total.cells.%Get(4).value _ "|" _ total.cells.%Get(5).value, "|" _ figures.%Get("listed.shipments") _ "|" _ figures.%Get("listed.units") _ "|" _ figures.%Get("listed.value"), "its short part units cell is empty and its shipments, units and value are the file's")
    Do $$$AssertEquals(rows.rows.%Size(), figures.%Get("listed.shipments") + 1, "there is one row for each shipment after it")
    Set first = figures.%Get("first.shipments")
    Do $$$AssertEquals(..FlaggedRows(rows), first, "the first rows, as many as the file says, name a short part")
    Set parts = $ListFromString(figures.%Get("first.parts"), " ")
    For place = 1:1:first {
        Do $$$AssertEquals(rows.rows.%Get(place).cells.%Get(1).value, ..PartNameOf($List(parts, place)), "row " _ place _ " names the product name of the part " _ $List(parts, place))
    }
    Set units = $ListFromString(figures.%Get("first.units"), " ")
    For place = 1:1:first {
        Set cell = rows.rows.%Get(place).cells.%Get(2)
        Do $$$AssertEquals(cell.text _ "|" _ cell.value, ..UnitsText($List(units, place)) _ "|" _ $List(units, place), "row " _ place _ " shows the units of " _ $List(parts, place) _ " on its shipment, " _ $List(units, place))
    }
    Set empty = 0
    For place = first + 1:1:rows.rows.%Size() - 1 {
        If rows.rows.%Get(place).cells.%Get(2).text = "" Set empty = empty + 1
    }
    Do $$$AssertEquals(empty, figures.%Get("listed.shipments") - first, "every row without a short part has an empty short part units cell")
    Set arrival = 0
    For place = 1:1:rows.rows.%Size() - 1 {
        If rows.rows.%Get(place).cells.%Get(7).text = "At least as long as the longest delivery on record" Set arrival = arrival + 1
    }
    Do $$$AssertEquals(arrival, figures.%Get("listed.shipments"), "every arrival cell reads At least as long as the longest delivery on record")
}

Method TestAChasedShipmentLeavesTheListAndWithEveryOneChasedTheJobIsWithdrawn()
{
    If '..Guard() Quit
    Set figures = ..Figures(..#Kind)
    Set listed = ..Listed()
    Do $$$AssertEquals(..Records() _ "|" _ ..ChasedCount(), "0|0", "the test starts with no record of the kind and no chased mark")
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record and lists it")
    Set one = $List(listed, 1)
    Do $$$AssertStatusOK(..MarkChased(one), "the first listed shipment is marked chased and reads back (data API and SQL)")
    Do $$$AssertEquals(..ChasedCount(), 1, "one shipment holds a chased time")
    Do $$$AssertStatusOK(..PassJob(), "the recompute runs")
    Set item = ..Served()
    If $IsObject(item) {
        Do $$$AssertEquals(..StateOf(..#KindUid), "open", "the record is open still")
        Set rows = ..Rows()
        Set count = figures.%Get("listed.shipments") - 1
        Do $$$AssertEquals(rows.rows.%Get(0).cells.%Get(0).value, count, "the total row counts one shipment fewer")
        Do $$$AssertEquals(rows.rows.%Size(), count + 1, "and one row is gone")
        Do $$$AssertEquals(..FlaggedRows(rows), figures.%Get("first.shipments") - 1, "the chased shipment, which names a short part, is not among the first rows")
        Do $$$AssertEquals(rows.rows.%Get(1).cells.%Get(1).value, ..PartNameOf($ListGet($ListFromString(figures.%Get("first.parts"), " "), 2)), "the first row is now the second listed shipment's")
        Do $$$AssertTrue(item.figures '= ..FiguresLine(figures.%Get("listed.shipments"), figures.%Get("listed.units"), figures.%Get("listed.value")), "the figures line no longer states the file's totals")
    }
    Set sc = $$$OK
    For place = 1:1:$ListLength(listed) {
        If $$$ISOK(sc) Set sc = ..MarkChased($List(listed, place))
    }
    Do $$$AssertStatusOK(sc, "every listed shipment is marked chased and reads back (data API and SQL)")
    Do $$$AssertEquals(..ChasedCount(), figures.%Get("listed.shipments"), "the marks are as many as the shipments listed")
    Do $$$AssertStatusOK(..PassJob(), "the recompute runs")
    Do $$$AssertEquals(..StateOf(..#KindUid), "withdrawn", "the job's record is withdrawn")
    Do $$$AssertTrue('$IsObject(..Served(0)), "and the strip does not serve the job")
    Do ..ClearChased()
    Do $$$AssertEquals(..ChasedCount(), 0, "the marks are put back to null and read back")
    Do $$$AssertEquals(..ChasedOf(one) _ "|" _ ..ChasedSql(one), "|", "the first shipment reads no chased time (data API and SQL)")
}

Method TestWithStep3OffNoRecordOfTheKindIsWritten()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..Records(), 0, "the test starts with no record of the kind")
    Set ^OcuDocket.Config("steps") = "0 1 2a"
    Do $$$AssertStatusOK(..Recompute(), "the recompute runs")
    Do $$$AssertEquals(..Records(), 0, "no record of the kind is written")
}

}
