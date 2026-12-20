/// A test helper, not a test (DashboardsTest, ci/tier2/dashboards.test.sh): the full names of the dashboard and the pivots of the
/// dashboard container (OcuDocket.BI.Dashboards), built from its folder and the catalog names, and the cells of a saved pivot, read
/// by the query that the IRIS BI viewer runs for it. A pivot is in manual mode, so the query is the pivot's own MDX text, which the
/// pivot's %GetBaseMDX answers outside a page.
Class OcuDocket.Test.BI.Pivots Extends %RegisteredObject
{

/// The full name of the dashboard: the container's folder, the catalog's name and the dashboard extension.
ClassMethod DashboardName() As %String
{
    Quit ##class(OcuDocket.BI.Dashboards).#Folder _ "/" _ ##class(OcuDocket.Text.Renderer).Render("calls.dashboard.name") _ ".dashboard"
}

/// The full names of the seven pivots, in the order of the widgets, as an array of strings.
ClassMethod Names() As %DynamicArray
{
    Set pivots = []
    For key = "warehouse.expiring.name", "warehouse.expired.lots-chart", "warehouse.expired.units-chart", "warehouse.late.name", "warehouse.overdue.name", "warehouse.revenue.name", "ontime.kpi.name" {
        Do pivots.%Push(##class(OcuDocket.BI.Dashboards).#Folder _ "/" _ ##class(OcuDocket.Text.Renderer).Render(key) _ ".pivot")
    }
    Quit pivots
}

/// The saved pivot of the full name (folder/name.pivot), or an empty string when it does not exist or cannot be opened by this user.
ClassMethod Open(fullName As %String) As %DeepSee.Dashboard.Pivot
{
    Set pivot = ##class(%DeepSee.UserLibrary.Utils).%OpenFolderItem(fullName, .sc)
    Quit $Select($$$ISOK(sc) && $IsObject(pivot) && pivot.%IsA("%DeepSee.Dashboard.Pivot"): pivot, 1: "")
}

/// The cells of the pivot as {columns: [label, ...], formats: [format, ...], rows: [{label, values: [value, ...]}, ...]}, or an
/// empty string when the pivot is missing or its query fails. A column label joins the labels of the column's members, from the
/// most general to the most specific, with a bar; a column's format is the format that the query gives its cells (the FORMAT_STRING
/// of a calculated member, or an empty text); a value is the cell's raw value as text (an empty cell is an empty text).
ClassMethod Cells(fullName As %String) As %DynamicObject
{
    Set pivot = ..Open(fullName)
    If '$IsObject(pivot) Quit ""
    Set result = ##class(%DeepSee.ResultSet).%New()
    Set sc = result.%PrepareMDX(pivot.%GetBaseMDX())
    If $$$ISOK(sc) Set sc = result.%Execute()
    If $$$ISERR(sc) Quit ""
    Set columns = [], formats = [], rows = []
    Set columnCount = result.%GetColumnCount(), rowCount = result.%GetRowCount()
    For column = 1:1:columnCount {
        Do columns.%Push(..Label(result, 1, column))
        Do result.%GetOrdinalLabel(.labels, 1, column, .format)
        Do formats.%Push($Get(format))
    }
    For row = 1:1:rowCount {
        Set values = []
        For column = 1:1:columnCount {
            Do values.%Push(result.%GetOrdinalValue(column, row))
        }
        Do rows.%Push({"label":(..Label(result, 2, row)), "values":(values)})
    }
    Quit {"columns":(columns), "formats":(formats), "rows":(rows)}
}

/// The label of an item of an axis (1 columns, 2 rows): its member labels from the most general to the most specific, with a bar.
ClassMethod Label(result As %DeepSee.ResultSet, axis As %Integer, position As %Integer) As %String
{
    Set count = result.%GetOrdinalLabel(.labels, axis, position)
    Set text = ""
    For i = count:-1:1 {
        Set text = text _ $Select(text = "": "", 1: "|") _ labels(i)
    }
    Quit text
}

/// The value of the row of the label in the cells, for the column of the label, or an empty string when there is none.
ClassMethod Value(cells As %DynamicObject, rowLabel As %String, columnLabel As %String) As %String
{
    Set column = ""
    For i = 0:1:cells.columns.%Size() - 1 {
        If cells.columns.%Get(i) = columnLabel Set column = i Quit
    }
    If column = "" Quit ""
    Set iterator = cells.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If row.label = rowLabel Quit
    }
    Quit $Select($IsObject($Get(row)) && (row.label = rowLabel): row.values.%Get(column), 1: "")
}

}
