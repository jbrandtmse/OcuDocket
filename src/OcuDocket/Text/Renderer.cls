/// Renders a catalog entry into a sentence. A key is <prefix>.<thing>.<part>; the catalog whose Prefix is the key's first
/// segment holds it, and {name} placeholders take the parameters. Anything that cannot be rendered is refused with an
/// exception: an unknown key, a missing or non-string parameter, a parameter that holds a clock time.
Class OcuDocket.Text.Renderer Extends %RegisteredObject
{

/// The screen form: a sentence never holds a clock time, so a parameter that holds one is refused.
ClassMethod Render(key As %String, params As %DynamicObject = "") As %String
{
    Quit ..Fill(key, params, 0)
}

/// The product-record form for text written to a product record: an instant parameter (YYYY-MM-DDThh:mm:ssZ) is written
/// "Friday, December 11, 2026, 2:05 PM UTC". The result is at most size characters (64, 128 or 512); when it is cut
/// it ends in the ellipsis U+2026, after a whole word when the text has one.
ClassMethod RenderForRecord(key As %String, params As %DynamicObject = "", size As %Integer) As %String
{
    If '$Case(size, 64: 1, 128: 1, 512: 1, : 0) Do ##class(OcuDocket.Text.Formatter).Refuse("a record text is cut to 64, 128 or 512 characters")
    Quit ..Cut(..Fill(key, params, 1), size)
}

/// The text cut to at most size characters. A text that is cut ends in the ellipsis U+2026, after a whole word when the
/// text has a space before the cut.
ClassMethod Cut(text As %String, size As %Integer) As %String [ Internal ]
{
    If $Length(text) <= size Quit text
    Set head = $Extract(text, 1, size - 1)
    If ($Extract(text, size) '= " ") && (head [ " ") {
        Set head = $Piece(head, " ", 1, $Length(head, " ") - 1)
    }
    While $Extract(head, $Length(head)) = " " {
        Set head = $Extract(head, 1, $Length(head) - 1)
    }
    Quit head _ $Char(8230)
}

/// The entry's text with its placeholders filled.
ClassMethod Fill(key As %String, params As %DynamicObject, forRecord As %Boolean) As %String [ Private ]
{
    Set rest = ..Template(key)
    Set text = ""
    While rest [ "{" {
        Set text = text _ $Piece(rest, "{", 1)
        Set after = $Piece(rest, "{", 2, *)
        If after '[ "}" Do ##class(OcuDocket.Text.Formatter).Refuse("an open placeholder in " _ key)
        Set text = text _ ..Value(key, $Piece(after, "}", 1), params, forRecord)
        Set rest = $Piece(after, "}", 2, *)
    }
    Quit text _ rest
}

/// Whether the catalog that the key's prefix names (a loaded one) holds the key: 1 or 0. It never throws.
ClassMethod Has(key As %String) As %Boolean
{
    Set found = 0
    Try {
        Set entries = ..CatalogEntries(key)
        Set found = $IsObject(entries) && entries.%IsDefined(key)
    } Catch {
        Set found = 0
    }
    Quit found
}

/// The {name} placeholders of the entry the key names, each once, in order of first use, as a dynamic array of strings. An unknown
/// key is refused, as Render refuses it.
ClassMethod Names(key As %String) As %DynamicArray
{
    Set names = []
    Set rest = ..Template(key)
    While rest [ "{" {
        Set after = $Piece(rest, "{", 2, *)
        If after '[ "}" Do ##class(OcuDocket.Text.Formatter).Refuse("an open placeholder in " _ key)
        Set name = $Piece(after, "}", 1)
        If '$Data(seen(name)) {
            Set seen(name) = ""
            Do names.%Push(name)
        }
        Set rest = $Piece(after, "}", 2, *)
    }
    Quit names
}

/// The entries of the catalog the key's prefix names, or an empty string when no loaded catalog has that prefix.
ClassMethod CatalogEntries(key As %String) As %DynamicObject [ Private ]
{
    Set prefix = $Piece(key, ".", 1)
    If prefix = "" Quit ""
    Set class = ##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Text.Catalog").%Get(prefix)
    If class = "" Quit ""
    Quit $ClassMethod(class, "Entries")
}

/// The text of the entry the key names.
ClassMethod Template(key As %String) As %String [ Private ]
{
    Set entries = ..CatalogEntries(key)
    If '$IsObject(entries) Do ##class(OcuDocket.Text.Formatter).Refuse("no catalog for " _ key)
    If 'entries.%IsDefined(key) Do ##class(OcuDocket.Text.Formatter).Refuse("no entry " _ key)
    Set value = entries.%Get(key)
    If entries.%GetTypeOf(key) = "object" Set value = value.text
    Quit value
}

/// The text one placeholder takes.
ClassMethod Value(key As %String, name As %String, params As %DynamicObject, forRecord As %Boolean) As %String [ Private ]
{
    If '$IsObject(params) || ('params.%IsDefined(name)) Do ##class(OcuDocket.Text.Formatter).Refuse("no parameter " _ name _ " for " _ key)
    If params.%GetTypeOf(name) '= "string" Do ##class(OcuDocket.Text.Formatter).Refuse("parameter " _ name _ " of " _ key _ " is not a string")
    Set value = params.%Get(name) _ ""
    If forRecord && ..IsInstant(value) {
        Quit ##class(OcuDocket.Text.Formatter).Date($Extract(value, 1, 10)) _ ", " _ ..ClockText(value) _ " UTC"
    }
    If ..HoldsClockTime(value) Do ##class(OcuDocket.Text.Formatter).Refuse("parameter " _ name _ " of " _ key _ " holds a clock time")
    Quit value
}

/// Whether the text holds a clock time (h:mm or hh:mm anywhere in it), which no sentence may show: Render refuses such a
/// parameter, and a writer that keeps a text for a later sentence refuses it with the same rule.
ClassMethod HoldsClockTime(text As %String) As %Boolean
{
    Quit $Match(text, "(?s).*\d{1,2}:\d{2}.*")
}

/// Whether the text is an instant YYYY-MM-DDThh:mm:ssZ of a real date and time.
ClassMethod IsInstant(text As %String) As %Boolean
{
    If '$Match(text, "\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z") Quit 0
    Quit ##class(OcuDocket.Core.Config).IsDate($Extract(text, 1, 10)) && ($Extract(text, 12, 13) < 24) && ($Extract(text, 15, 16) < 60) && ($Extract(text, 18, 19) < 60)
}

/// The time of day of an instant on a 12-hour clock: "2:05 PM".
ClassMethod ClockText(instant As %String) As %String [ Private ]
{
    Set hour = +$Extract(instant, 12, 13)
    Quit $Select(hour # 12 = 0: 12, 1: hour # 12) _ ":" _ $Extract(instant, 15, 16) _ " " _ $Select(hour < 12: "AM", 1: "PM")
}

}
