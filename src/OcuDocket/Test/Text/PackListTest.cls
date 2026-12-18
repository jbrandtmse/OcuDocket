/// Pins OcuDocket.Text.PackList (build step 3, AD-15) and its one call in OcuDocket.Flow.Action EntryOf: a plan's pack list is turned
/// into the contract's shape (log.json, PackList) with every figure from OcuDocket.Text.Formatter and every heading and group name
/// from the catalogs, the lines keep the plan's order, a record with no pack list is kept as it is, and a malformed pack list gives a
/// text that names the field, so that the entry check refuses the entry (the record is not an object) before anything is applied.
/// Input() is the fixed plan record that the contract example with-pack-list mirrors (contract/log.json, listLogEntries). It reads
/// no product table and writes nothing; it sets the install's step list to "0 1 2a 3" and puts it back after each test, so it runs
/// on a stack only.
Class OcuDocket.Test.Text.PackListTest Extends %UnitTest.TestCase
{

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketSteps = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = "0 1 2a 3"
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If $Data(^||OcuDocketSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketSteps
    Quit $$$OK
}

/// The record of a plan: a pack list in the input shape of OcuDocket.Text.PackList (two groups with their counts and revenue, and
/// three lines in the order ship, wait, ship) and one more key that is kept as it is. The two part headings are catalog keys of
/// the stop-buying kind.
ClassMethod Input() As %DynamicObject
{
    Set record = {"packList": {"columns": {"units": "stop-buying.col.units", "revenuePerUnit": "stop-buying.col.value"}, "groups": {"ship": {"count": 2, "revenue": "30.00"}, "wait": {"count": 1, "revenue": "5.50"}}, "lines": []}, "other": 1}
    Do record.packList.lines.%Push(..Line("ship", "Harbor Market", "B-2001", 4, "2026-12-14", 12, "18.00", "1.50"))
    Do record.packList.lines.%Push(..Line("wait", "Hilltop Grocer", "B-2002", 2, "2026-12-15", 5, "5.50", "1.10"))
    Do record.packList.lines.%Push(..Line("ship", "Harbor Market", "B-2003", 1, "2026-12-14", 8, "12.00", "1.50"))
    Quit record
}

/// One line of the input.
ClassMethod Line(group As %String, store As %String, basket As %String, quantity As %Integer, date As %String, units As %Integer, revenue As %String, perUnit As %String) As %DynamicObject
{
    Quit {"group": (group), "store": (store), "basket": (basket), "quantity": (quantity), "requestedShipDate": (date), "units": (units), "revenue": (revenue), "revenuePerUnit": (perUnit)}
}

/// What Rendered gives for Input(), as compact JSON: the record of the contract example with-pack-list. Its catalog strings (the
/// headings, the group names and the noun of a count) come from the Renderer, so only the shape, the order and the formatter's
/// figures are written out here.
ClassMethod Expected() As %String
{
    Set text = "{""packList"":{""columns"":{""store"":""@pack-list.column.store@"",""basket"":""@pack-list.column.basket@"",""quantity"":""@pack-list.column.quantity@"","
    Set text = text _ """requestedShipDate"":""@pack-list.column.requested-ship-date@"",""units"":""@stop-buying.col.units@"",""revenue"":""@pack-list.column.revenue@"",""revenuePerUnit"":""@stop-buying.col.value@""},"
    Set text = text _ """groups"":{""ship"":{""name"":""@pack-list.group.ship@"",""count"":{""text"":""2 @pack-list.line.many@"",""value"":2},""revenue"":{""text"":""$30.00"","
    Set text = text _ """value"":""30.00""}},""wait"":{""name"":""@pack-list.group.wait@"",""count"":{""text"":""1 @pack-list.line.one@"",""value"":1},""revenue"":{""text"":""$5.50"","
    Set text = text _ """value"":""5.50""}}},""lines"":[{""group"":""ship"",""store"":""Harbor Market"",""basket"":""B-2001"",""quantity"":{""text"":""4"","
    Set text = text _ """value"":4},""requestedShipDate"":{""text"":""Monday, December 14, 2026"",""value"":""2026-12-14""},""units"":{""text"":""12"","
    Set text = text _ """value"":12},""revenue"":{""text"":""$18.00"",""value"":""18.00""},""revenuePerUnit"":{""text"":""$1.50"",""value"":""1.50""}},"
    Set text = text _ "{""group"":""wait"",""store"":""Hilltop Grocer"",""basket"":""B-2002"",""quantity"":{""text"":""2"",""value"":2},"
    Set text = text _ """requestedShipDate"":{""text"":""Tuesday, December 15, 2026"",""value"":""2026-12-15""},""units"":{""text"":""5"",""value"":5},"
    Set text = text _ """revenue"":{""text"":""$5.50"",""value"":""5.50""},""revenuePerUnit"":{""text"":""$1.10"",""value"":""1.10""}},{""group"":""ship"","
    Set text = text _ """store"":""Harbor Market"",""basket"":""B-2003"",""quantity"":{""text"":""1"",""value"":1},"
    Set text = text _ """requestedShipDate"":{""text"":""Monday, December 14, 2026"",""value"":""2026-12-14""},""units"":{""text"":""8"",""value"":8},"
    Set text = text _ """revenue"":{""text"":""$12.00"",""value"":""12.00""},""revenuePerUnit"":{""text"":""$1.50"",""value"":""1.50""}}]},""other"":1}"
    For key = "pack-list.column.store", "pack-list.column.basket", "pack-list.column.quantity", "pack-list.column.requested-ship-date", "pack-list.column.revenue", "pack-list.group.ship", "pack-list.group.wait", "pack-list.line.one", "pack-list.line.many", "stop-buying.col.units", "stop-buying.col.value" {
        Set text = $Replace(text, "@" _ key _ "@", ##class(OcuDocket.Text.Renderer).Render(key))
    }
    Quit text
}

Method TestAPackListIsRenderedToTheContractsShape()
{
    Set input = ..Input()
    Set before = input.%ToJSON()
    Set rendered = ##class(OcuDocket.Text.PackList).Rendered(input)
    If '$$$AssertTrue($IsObject(rendered), "a well formed pack list is rendered to an object") Quit
    Do $$$AssertEquals(rendered.%ToJSON(), ..Expected(), "the record has the contract example's shape and figures")
    Do $$$AssertEquals(input.%ToJSON(), before, "the argument is not changed: the record is a copy")
    Do $$$AssertEquals(rendered.other, 1, "a key the pack list does not own is kept")
    Set pack = rendered.packList
    Set formatter = "OcuDocket.Text.Formatter"
    Do $$$AssertEquals(pack.groups.ship.revenue.%ToJSON(), ##class(OcuDocket.Text.Formatter).MoneyFigure("30.00").%ToJSON(), "a group's revenue is the formatter's money figure")
    Set one = $ClassMethod("OcuDocket.Text.Renderer", "Render", "pack-list.line.one"), many = $ClassMethod("OcuDocket.Text.Renderer", "Render", "pack-list.line.many")
    Do $$$AssertEquals(pack.groups.ship.count.text, $ClassMethod(formatter, "Count", 2, one, many), "a group's count text is the formatter's count with the catalog's noun")
    Do $$$AssertEquals(pack.groups.wait.count.text, $ClassMethod(formatter, "Count", 1, one, many), "a group of one line takes the noun for one")
    Do $$$AssertEquals(pack.groups.ship.count.%GetTypeOf("value"), "number", "and its value is an integer")
    Do $$$AssertEquals(pack.groups.ship.name _ "|" _ pack.groups.wait.name, $ClassMethod("OcuDocket.Text.Renderer", "Render", "pack-list.group.ship") _ "|" _ $ClassMethod("OcuDocket.Text.Renderer", "Render", "pack-list.group.wait"), "the group names are the catalog's")
    Set line = pack.lines.%Get(0)
    Do $$$AssertEquals(line.requestedShipDate.text, $ClassMethod(formatter, "Date", "2026-12-14"), "a date is the formatter's long date")
    Do $$$AssertEquals(line.units.text, $ClassMethod(formatter, "Number", 12), "units are the formatter's number")
    Do $$$AssertEquals(line.revenuePerUnit.text, ##class(OcuDocket.Text.Formatter).MoneyFigure("1.50").text, "a price for each unit is the formatter's money")
    Do $$$AssertEquals(pack.lines.%Get(0).group _ pack.lines.%Get(1).group _ pack.lines.%Get(2).group, "shipwaitship", "the lines keep the plan's order")
    Do $$$AssertEquals(pack.columns.requestedShipDate _ "|" _ pack.columns.units _ "|" _ pack.columns.revenuePerUnit, $ClassMethod("OcuDocket.Text.Renderer", "Render", "pack-list.column.requested-ship-date") _ "|" _ $ClassMethod("OcuDocket.Text.Renderer", "Render", "stop-buying.col.units") _ "|" _ $ClassMethod("OcuDocket.Text.Renderer", "Render", "stop-buying.col.value"), "the headings are the catalogs'")
}

/// A part heading given as {key, params}: the catalog entry with its placeholders filled from the params, so that it names the
/// part; a heading that cannot be rendered (no string for a placeholder, a missing or an extra member) names its field.
Method TestAPartHeadingFillsItsPlaceholdersFromItsParams()
{
    Set key = "humidity.task.soft-goods"
    Set record = ..Input()
    Do record.packList.columns.%Set("units", {"key": (key), "params": {"groups": "Snow globes"}})
    Set rendered = ##class(OcuDocket.Text.PackList).Rendered(record)
    If '$$$AssertTrue($IsObject(rendered), "a pack list whose heading has its params is rendered") Quit
    Do $$$AssertEquals(rendered.packList.columns.units, ##class(OcuDocket.Text.Renderer).Render(key, {"groups": "Snow globes"}), "the heading is the catalog entry with its placeholder filled")
    Do $$$AssertTrue(rendered.packList.columns.units [ "Snow globes", "so it names the part")
    Do $$$AssertEquals(rendered.packList.columns.revenuePerUnit, ##class(OcuDocket.Text.Renderer).Render("stop-buying.col.value"), "a heading given as a key is rendered as before")
    For case = 1:1:4 {
        Set record = ..Input()
        If case = 1 Do record.packList.columns.%Set("units", {"key": (key), "params": {}})
        If case = 2 Do record.packList.columns.%Set("units", {"key": (key)})
        If case = 3 Do record.packList.columns.%Set("units", {"key": (key), "params": {"groups": "Snow globes"}, "extra": 1})
        If case = 4 Do record.packList.columns.%Set("units", key)
        Set field = $Case(case, 2: "packList.columns.units.params", 3: "packList.columns.units.extra", : "packList.columns.units")
        Do $$$AssertEquals(##class(OcuDocket.Text.PackList).Rendered(record), $Replace(##class(OcuDocket.Text.PackList).#BadMessage, "{field}", field), "case " _ case _ ": the text names " _ field)
    }
}

/// A heading given as {key, fallback}: the key's text when the catalogs hold the key, else the fallback's text when the catalogs
/// hold it and it is of the key's kind; a fallback of another kind, one the catalogs lack, or an extra member makes it malformed.
Method TestAHeadingWithAFallbackRendersTheKeyWhenHeldAndElseTheFallback()
{
    Set renderer = "OcuDocket.Text.Renderer"
    Set record = ..Input()
    Do record.packList.columns.%Set("units", {"key": "stop-buying.col.units", "fallback": "stop-buying.col.value"})
    Set rendered = ##class(OcuDocket.Text.PackList).Rendered(record)
    If '$$$AssertTrue($IsObject(rendered), "a heading whose key is held is rendered") Quit
    Do $$$AssertEquals(rendered.packList.columns.units, $ClassMethod(renderer, "Render", "stop-buying.col.units"), "the key's own text is shown when the catalogs hold the key")
    Set record = ..Input()
    Do record.packList.columns.%Set("units", {"key": "stop-buying.col.nothing", "fallback": "stop-buying.col.value"})
    Set rendered = ##class(OcuDocket.Text.PackList).Rendered(record)
    If '$$$AssertTrue($IsObject(rendered), "a heading whose key is missing but whose fallback is held is rendered") Quit
    Do $$$AssertEquals(rendered.packList.columns.units, $ClassMethod(renderer, "Render", "stop-buying.col.value"), "the fallback's text is shown when the key is missing")
    Set record = ..Input()
    Do record.packList.columns.%Set("units", {"key": "short-today.part999.needed", "fallback": "short-today.col.needed"})
    Set rendered = ##class(OcuDocket.Text.PackList).Rendered(record)
    If '$$$AssertTrue($IsObject(rendered), "a short today part with no heading of its own is rendered") Quit
    Do $$$AssertEquals(rendered.packList.columns.units, $ClassMethod(renderer, "Render", "short-today.col.needed"), "with the kind's fallback heading")
    For case = 1:1:3 {
        Set record = ..Input()
        If case = 1 Do record.packList.columns.%Set("units", {"key": "stop-buying.col.nothing", "fallback": "pack-list.column.store"})
        If case = 2 Do record.packList.columns.%Set("units", {"key": "stop-buying.col.nothing", "fallback": "stop-buying.col.nothing-either"})
        If case = 3 Do record.packList.columns.%Set("units", {"key": "stop-buying.col.units", "fallback": "stop-buying.col.value", "params": {}})
        Set field = $Case(case, 3: "packList.columns.units.params", : "packList.columns.units")
        Do $$$AssertEquals(##class(OcuDocket.Text.PackList).Rendered(record), $Replace(##class(OcuDocket.Text.PackList).#BadMessage, "{field}", field), "case " _ case _ ": the text names " _ field)
    }
}

/// A line of 0 units has no price for each unit: its revenuePerUnit keeps its value and shows an empty text; a priced line is as before.
Method TestALineOfNoUnitsShowsAnEmptyPricePerUnitBesideAPricedLine()
{
    Set record = ..Input()
    Do record.packList.lines.%Push(..Line("ship", "Harbor Market", "B-2004", 3, "2026-12-14", 0, "9.00", "0.00"))
    Do record.packList.groups.ship.%Set("count", 3, "number")
    Set rendered = ##class(OcuDocket.Text.PackList).Rendered(record)
    If '$$$AssertTrue($IsObject(rendered), "a pack list with a line of no units is rendered") Quit
    Set lines = rendered.packList.lines
    Do $$$AssertEquals(lines.%Get(3).revenuePerUnit.%ToJSON(), "{""text"":"""",""value"":""0.00""}", "the line of no units has an empty text and its money value")
    Do $$$AssertEquals(lines.%Get(3).units.text, "0", "and its units show 0")
    Do $$$AssertEquals(lines.%Get(3).revenue.text, "$9.00", "and its revenue is shown")
    Do $$$AssertEquals(lines.%Get(0).revenuePerUnit.text, "$1.50", "a priced line shows its price for each unit")
    Do $$$AssertEquals(lines.%Get(0).revenuePerUnit.value, "1.50", "with its value")
}

Method TestARecordWithNoPackListIsReturnedAsItIs()
{
    Set record = {"removed": ["L-1"]}
    Set rendered = ##class(OcuDocket.Text.PackList).Rendered(record)
    Do $$$AssertTrue($IsObject(rendered), "the record is still an object")
    Do $$$AssertEquals(rendered.%ToJSON(), "{""removed"":[""L-1""]}", "and it is as it came in")
}

Method TestAMalformedPackListGivesATextThatNamesTheField()
{
    Set cases = $ListBuild("revenue a float", "units missing", "count differs", "extra column key", "unknown column key", "negative money", "not a date", "group unknown", "lines not an array", "quantity text", "quantity fraction", "revenue text", "revenue with non-ASCII digits", "store empty", "group revenue text", "wait group missing", "group count negative", "line with an extra key", "pack list with an extra key", "pack list null", "pack list not an object", "line not an object", "revenue with three places", "group revenue with no places")
    Set fields = $ListBuild("packList.lines[0].revenue", "packList.lines[1].units", "packList.groups.ship.count", "packList.columns.extra", "packList.columns.units", "packList.lines[2].revenue", "packList.lines[0].requestedShipDate", "packList.lines[1].group", "packList.lines", "packList.lines[0].quantity", "packList.lines[2].quantity", "packList.lines[1].revenue", "packList.lines[0].revenue", "packList.lines[0].store", "packList.groups.ship.revenue", "packList.groups.wait", "packList.groups.ship.count", "packList.lines[1].note", "packList.extra", "packList", "packList", "packList.lines[1]", "packList.lines[0].revenue", "packList.groups.ship.revenue")
    For index = 1:1:$ListLength(cases) {
        Set record = ..Input()
        Do ..Break(record, index)
        Set rendered = ##class(OcuDocket.Text.PackList).Rendered(record)
        Set label = $List(cases, index)
        Do $$$AssertNotTrue($IsObject(rendered), label _ ": the result is a text, not an object")
        Set expected = $Replace(##class(OcuDocket.Text.PackList).#BadMessage, "{field}", $List(fields, index))
        Do $$$AssertEquals(rendered, expected, label _ ": the text names the field")
    }
}

/// Breaks the record's pack list in the way of the case's number (see the cases of TestAMalformedPackListGivesATextThatNamesTheField).
ClassMethod Break(record As %DynamicObject, number As %Integer)
{
    Set pack = record.packList
    If number = 1 Do pack.lines.%Get(0).%Set("revenue", 18.5, "number")
    If number = 2 Do pack.lines.%Get(1).%Remove("units")
    If number = 3 Do pack.groups.ship.%Set("count", 3, "number")
    If number = 4 Do pack.columns.%Set("extra", "stop-buying.col.units")
    If number = 5 Do pack.columns.%Set("units", "stop-buying.col.nothing")
    If number = 6 Do pack.lines.%Get(2).%Set("revenue", "-1.00")
    If number = 7 Do pack.lines.%Get(0).%Set("requestedShipDate", "2026-02-30")
    If number = 8 Do pack.lines.%Get(1).%Set("group", "hold")
    If number = 9 Set pack.lines = "none"
    If number = 10 Do pack.lines.%Get(0).%Set("quantity", "4", "string")
    If number = 11 Do pack.lines.%Get(2).%Set("quantity", 1.5, "number")
    If number = 12 Do pack.lines.%Get(1).%Set("revenue", "five")
    If number = 13 Do pack.lines.%Get(0).%Set("revenue", $Char(1633) _ ".50")
    If number = 14 Do pack.lines.%Get(0).%Set("store", "")
    If number = 15 Do pack.groups.ship.%Set("revenue", "abc")
    If number = 16 Do pack.groups.%Remove("wait")
    If number = 17 Do pack.groups.ship.%Set("count", -1, "number")
    If number = 18 Do pack.lines.%Get(1).%Set("note", "x")
    If number = 19 Do pack.%Set("extra", 1, "number")
    If number = 20 Do record.%Set("packList", "", "null")
    If number = 21 Do record.%Set("packList", "none")
    If number = 22 Do pack.lines.%Set(1, "none")
    If number = 23 Do pack.lines.%Get(0).%Set("revenue", "18.005")
    If number = 24 Do pack.groups.ship.%Set("revenue", "30")
}

Method TestEntryOfRendersThePackListOnceAndTheCheckAcceptsIt()
{
    Set press = ##class(OcuDocket.Store.Press).%New()
    Set press.Who = "Zz Pack Sam", press.Channel = "screen"
    Set entry = ##class(OcuDocket.Flow.Action).EntryOf(press, "2026-12-11T14:05:00Z", "done", "", "Pack the short shipments", "Ship what is in stock", "Two lines ship and one waits.", [], "", ..Input())
    Do $$$AssertEquals(entry.record.%ToJSON(), ..Expected(), "the entry's record is the rendered one")
    Do $$$AssertTrue(##class(OcuDocket.Flow.Action).Check(entry, ##class(OcuDocket.Test.Flow.ShapeTest).Context(), .cause), "the entry check accepts it: " _ $Get(cause))
    Set plain = ##class(OcuDocket.Flow.Action).EntryOf(press, "2026-12-11T14:05:00Z", "done", "", "Remove expired stock", "Confirmed: 1 lot", "Done.", [], "", {"removed": ["L-1"]})
    Do $$$AssertEquals(plain.record.%ToJSON(), "{""removed"":[""L-1""]}", "a record with no pack list is stored as it is")
    Set none = ##class(OcuDocket.Flow.Action).EntryOf(press, "2026-12-11T14:05:00Z", "not-done", "", "Remove expired stock", "Confirmed: 1 lot", "Done.", [])
    Do $$$AssertEquals(none.%IsDefined("record"), 0, "an entry with no record has none")
}

Method TestAMalformedPackListMakesTheEntryCheckRefuseTheEntry()
{
    Set press = ##class(OcuDocket.Store.Press).%New()
    Set press.Who = "Zz Pack Sam", press.Channel = "screen"
    Set record = ..Input()
    Do record.packList.lines.%Get(0).%Set("revenue", 18.5, "number")
    Set entry = ##class(OcuDocket.Flow.Action).EntryOf(press, "2026-12-11T14:05:00Z", "done", "", "Pack the short shipments", "Ship what is in stock", "Two lines ship and one waits.", [], "", record)
    Do $$$AssertEquals(entry.%GetTypeOf("record"), "string", "the entry's record is the text that names the field")
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.Action).Check(entry, ##class(OcuDocket.Test.Flow.ShapeTest).Context(), .cause), "the entry check refuses it")
    Do $$$AssertEquals(cause, "The field record is not an object.", "because the record is not an object")
}

}
