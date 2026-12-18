/// The display text of a pack list (build step 3, AD-15, AD-28). The plan of a step 3 kind attaches a pack list to its log entry
/// as plain data under the key packList of the record; Rendered turns it into the shape of the contract (log.json, PackList) once,
/// when the entry is built (OcuDocket.Flow.Action EntryOf), and the store and the Log area keep and serve it as it is. Every figure
/// comes from OcuDocket.Text.Formatter and every heading and group name from a catalog through OcuDocket.Text.Renderer.
///
/// The input, plain data (an unknown or missing key, a wrong type or a count that disagrees with its lines makes it malformed):
///   columns   {units, revenuePerUnit}: the two headings that name the part, from the kind's catalog. Each is a catalog key that
///             Renderer.Has finds, or {key, params} whose params are the strings that fill the entry's placeholders (such as the
///             part's name), or {key, fallback}: the key when Renderer.Has finds it, else the fallback, a catalog key of the same
///             kind (the text before the first dot of key) that the catalogs hold; a heading that cannot be rendered is malformed
///   groups    {ship, wait}: each {count, revenue}; count is an integer of 0 or more and revenue a money string
///   lines     an array, in the order to show, each {group, store, basket, quantity, requestedShipDate, units, revenue,
///             revenuePerUnit}: group is "ship" or "wait"; store and basket are non-empty strings; quantity and units are integers
///             of 0 or more; requestedShipDate is a real date YYYY-MM-DD; revenue and revenuePerUnit are money strings. A money
///             string is a decimal string of 0 or more with two places ("18.00"). A group's count is the number of lines that name
///             it (the plan supplies it; the server adds nothing up). A line whose units are 0 has no price for each unit: its
///             revenuePerUnit is shown as an empty text (its value is kept).
/// The output: {columns, groups, lines} with the seven headings, the two groups as {name, count, revenue} and each line with its
/// money as {text, value}, its integers as {text, value} with an integer value and its date as {text, value}. The revenuePerUnit
/// of a line of 0 units is {text: "", value}.
Class OcuDocket.Text.PackList Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "pack-list";

Parameter Step = "3";

/// The text Rendered gives for a malformed pack list; {field} is the path of the first field that is wrong.
Parameter BadMessage = "The pack list field {field} is not valid.";

XData Entries [ MimeType = application/json ]
{
    {
        "pack-list.group.ship": "Ship",
        "pack-list.group.wait": "Wait",
        "pack-list.line.one": "line",
        "pack-list.line.many": "lines",
        "pack-list.column.store": "Store",
        "pack-list.column.basket": "Basket",
        "pack-list.column.quantity": "Quantity",
        "pack-list.column.requested-ship-date": "Requested ship date",
        "pack-list.column.revenue": "Revenue",
        "pack-list.link.open": "See the pack list",
        "pack-list.group.head": "{name}:",
        "pack-list.view.plan": "This is a plan. Stock on hand does not change."
    }
}

/// The record with its packList rendered into the contract's shape (a copy; the argument is not changed). A record with no packList
/// is returned as it is. A pack list that cannot be rendered gives a text that names the field (BadMessage), never an exception,
/// so the one call in EntryOf cannot raise: the entry's check refuses an entry whose record is not an object.
ClassMethod Rendered(record As %DynamicObject) As %DynamicAbstractObject
{
    If '$IsObject(record) || 'record.%IsDefined("packList") Quit record
    Set result = ""
    Try {
        Set rendered = ..Render(record.%Get("packList"), record.%GetTypeOf("packList"))
        Set copy = {}.%FromJSON(record.%ToJSON())
        Do copy.%Set("packList", rendered)
        Set result = copy
    } Catch exception {
        Set field = $Select(exception.Name = "OcuDocket.Text.PackList": exception.Data, 1: "packList")
        Set result = $Replace(..#BadMessage, "{field}", field)
    }
    Quit result
}

/// The rendered pack list; throws the exception of Fail for the first field that is wrong.
ClassMethod Render(packList As %DynamicAbstractObject, type As %String) As %DynamicObject [ Private ]
{
    If type '= "object" Do ..Fail("packList")
    Do ..Keys(packList, "columns,groups,lines", "packList")
    Set renderer = "OcuDocket.Text.Renderer", formatter = "OcuDocket.Text.Formatter"
    Set columns = ..Columns(..Child(packList, "columns", "packList.columns", "object"))
    Set lines = ..Child(packList, "lines", "packList.lines", "array")
    Kill tally
    Set tally("ship") = 0, tally("wait") = 0
    Set shown = []
    Set iterator = lines.%GetIterator()
    While iterator.%GetNext(.index, .line) {
        Set path = "packList.lines[" _ index _ "]"
        If lines.%GetTypeOf(index) '= "object" Do ..Fail(path)
        Do ..Keys(line, "group,store,basket,quantity,requestedShipDate,units,revenue,revenuePerUnit", path)
        Set group = ..Text(line, "group", path _ ".group")
        If '$Data(tally(group)) Do ..Fail(path _ ".group")
        Set tally(group) = tally(group) + 1
        Set one = {}
        Do one.%Set("group", group, "string")
        Do one.%Set("store", ..Text(line, "store", path _ ".store"), "string")
        Do one.%Set("basket", ..Text(line, "basket", path _ ".basket"), "string")
        Do one.%Set("quantity", ..CountFigure(line, "quantity", path _ ".quantity"))
        Do one.%Set("requestedShipDate", ..DateFigure(line, "requestedShipDate", path _ ".requestedShipDate"))
        Do one.%Set("units", ..CountFigure(line, "units", path _ ".units"))
        Do one.%Set("revenue", ..MoneyFigure(line, "revenue", path _ ".revenue"))
        Set perUnit = ..MoneyFigure(line, "revenuePerUnit", path _ ".revenuePerUnit")
        If one.units.value = 0 Do perUnit.%Set("text", "", "string")
        Do one.%Set("revenuePerUnit", perUnit)
        Do shown.%Push(one)
    }
    Set groups = ..Child(packList, "groups", "packList.groups", "object")
    Do ..Keys(groups, "ship,wait", "packList.groups")
    Set shownGroups = {}
    For group = "ship", "wait" {
        Set path = "packList.groups." _ group
        Set held = ..Child(groups, group, path, "object")
        Do ..Keys(held, "count,revenue", path)
        Set count = ..Whole(held, "count", path _ ".count")
        If count '= tally(group) Do ..Fail(path _ ".count")
        Set text = $ClassMethod(formatter, "Count", count, $ClassMethod(renderer, "Render", "pack-list.line.one"), $ClassMethod(renderer, "Render", "pack-list.line.many"))
        Set figure = $ClassMethod(formatter, "Figure", text, count)
        Do figure.%Set("value", count, "number")
        Set entry = {}
        Do entry.%Set("name", $ClassMethod(renderer, "Render", "pack-list.group." _ group), "string")
        Do entry.%Set("count", figure)
        Do entry.%Set("revenue", ..MoneyFigure(held, "revenue", path _ ".revenue"))
        Do shownGroups.%Set(group, entry)
    }
    Quit {"columns": (columns), "groups": (shownGroups), "lines": (shown)}
}

/// The seven headings: five from this catalog, and the two that name the part from the headings the plan gives (Heading).
ClassMethod Columns(held As %DynamicObject) As %DynamicObject [ Private ]
{
    Do ..Keys(held, "units,revenuePerUnit", "packList.columns")
    Set columns = {}
    For name = "store", "basket", "quantity", "requestedShipDate", "units", "revenue", "revenuePerUnit" {
        If (name = "units") || (name = "revenuePerUnit") {
            Set text = ..Heading(held, name, "packList.columns." _ name)
        } Else {
            Set text = ##class(OcuDocket.Text.Renderer).Render("pack-list.column." _ $Select(name = "requestedShipDate": "requested-ship-date", 1: name))
        }
        Do columns.%Set(name, text, "string")
    }
    Quit columns
}

/// A heading the plan gives: a catalog key, or {key, params} whose params fill the entry's placeholders, or {key, fallback}, rendered
/// by the Renderer. A key the catalogs do not hold fails, unless a fallback is given: then the fallback is rendered when the
/// catalogs hold it and it is of the same kind as the key (the same text before the first dot), else it fails. An entry that cannot
/// be rendered with the params (a placeholder with no string) fails.
ClassMethod Heading(held As %DynamicObject, name As %String, path As %String) As %String [ Private ]
{
    Set params = "", fallback = ""
    If held.%GetTypeOf(name) = "object" {
        Set given = held.%Get(name)
        If given.%IsDefined("fallback") {
            Do ..Keys(given, "key,fallback", path)
            Set key = ..Text(given, "key", path _ ".key")
            Set fallback = ..Text(given, "fallback", path _ ".fallback")
        } Else {
            Do ..Keys(given, "key,params", path)
            Set key = ..Text(given, "key", path _ ".key")
            Set params = ..Child(given, "params", path _ ".params", "object")
        }
    } Else {
        Set key = ..Text(held, name, path)
    }
    If '##class(OcuDocket.Text.Renderer).Has(key) {
        If (fallback = "") || ($Piece(fallback, ".", 1) '= $Piece(key, ".", 1)) || '##class(OcuDocket.Text.Renderer).Has(fallback) Do ..Fail(path)
        Set key = fallback
    }
    Set text = "", rendered = 0
    Try {
        Set text = ##class(OcuDocket.Text.Renderer).Render(key, params), rendered = 1
    } Catch {
    }
    If 'rendered Do ..Fail(path)
    Quit text
}

/// Throws the exception that Rendered turns into its text: the field's path is its data.
ClassMethod Fail(field As %String) [ Private ]
{
    Throw ##class(%Exception.General).%New("OcuDocket.Text.PackList", 5001, , field)
}

/// The object's keys are exactly the comma separated names.
ClassMethod Keys(object As %DynamicObject, names As %String, path As %String) [ Private ]
{
    Set iterator = object.%GetIterator()
    While iterator.%GetNext(.key) {
        If '$ListFind($ListFromString(names), key) Do ..Fail(path _ "." _ key)
    }
    Set list = $ListFromString(names)
    For index = 1:1:$ListLength(list) {
        If 'object.%IsDefined($List(list, index)) Do ..Fail(path _ "." _ $List(list, index))
    }
}

/// The member of the given type (object, array), else the field is wrong.
ClassMethod Child(parent As %DynamicObject, key As %String, path As %String, type As %String) As %DynamicAbstractObject [ Private ]
{
    If parent.%GetTypeOf(key) '= type Do ..Fail(path)
    Quit parent.%Get(key)
}

/// A non-empty string member.
ClassMethod Text(object As %DynamicObject, key As %String, path As %String) As %String [ Private ]
{
    If (object.%GetTypeOf(key) '= "string") || (object.%Get(key) = "") Do ..Fail(path)
    Quit object.%Get(key)
}

/// An integer member of 0 or more (a JSON number with digits only).
ClassMethod Whole(object As %DynamicObject, key As %String, path As %String) As %Integer [ Private ]
{
    If object.%GetTypeOf(key) '= "number" Do ..Fail(path)
    Set value = object.%Get(key) _ ""
    If '$Match(value, "[0-9]{1,15}") Do ..Fail(path)
    Quit +value
}

/// An integer member as {text, value}: the formatter's number and the integer.
ClassMethod CountFigure(object As %DynamicObject, key As %String, path As %String) As %DynamicObject [ Private ]
{
    Set value = ..Whole(object, key, path)
    Set figure = ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Number(value), value)
    Do figure.%Set("value", value, "number")
    Quit figure
}

/// A money string member (a decimal string of 0 or more with two places) as the formatter's money figure.
ClassMethod MoneyFigure(object As %DynamicObject, key As %String, path As %String) As %DynamicObject [ Private ]
{
    If (object.%GetTypeOf(key) '= "string") || '$Match(object.%Get(key), "[0-9]{1,15}\.[0-9]{2}") Do ..Fail(path)
    Quit ##class(OcuDocket.Text.Formatter).MoneyFigure(object.%Get(key))
}

/// A date member YYYY-MM-DD of a real day as {text, value}: the formatter's long date and the date.
ClassMethod DateFigure(object As %DynamicObject, key As %String, path As %String) As %DynamicObject [ Private ]
{
    Set figure = ""
    If (object.%GetTypeOf(key) = "string") && $Match(object.%Get(key), "[0-9]{4}-[0-9]{2}-[0-9]{2}") {
        Try {
            Set figure = ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Date(object.%Get(key)), object.%Get(key))
        } Catch exception {
            Set figure = ""
        }
    }
    If '$IsObject(figure) Do ..Fail(path)
    Quit figure
}

}
