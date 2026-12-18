/// Pins the key parameter of an item (U-194): a stored parameter {"key": K} is served by OcuDocket.Flow.Shape through the catalog of the
/// item's own kind. A key of the kind that its catalog holds renders as it is. An unknown key of the kind, a key of another kind and
/// any other key render the kind's unit word (when the key ends in .one or .many) or its subject.fallback, and a catalog with neither
/// refuses the item. A key of the kind whose entry holds placeholders is filled from the other parameters of the same object (a typed
/// value or a key without placeholders, one level): a placeholder that no such parameter fills (missing, held only by another object,
/// or naming another key with placeholders) refuses the item, and another kind's entry with placeholders is served as the fallback,
/// as any key of another kind. The raw key is never served. The test catalogs zz-test-keyparam (with a fallback) and zz-test-keybare (without
/// one), both step 0, are made by OcuDocket.Test.Core.ClassFixture and removed after each test. Tier 2.
Class OcuDocket.Test.Flow.KeyParamTest Extends %UnitTest.TestCase
{

/// The catalog class of the test kind zz-test-keyparam, which holds a fallback.
Parameter Catalog = "OcuDocket.Test.Flow.ZzKeyParamCatalog";

/// The catalog class of the test kind zz-test-keybare, which holds no fallback.
Parameter BareCatalog = "OcuDocket.Test.Flow.ZzKeyBareCatalog";

/// The key of another kind that a real catalog of step 0 holds.
Parameter Other = "common.error.not-open";

XData CatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zz-test-keyparam";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zz-test-keyparam.decision.title": "{title}",
        "zz-test-keyparam.thing.title": "Gadgets are short today",
        "zz-test-keyparam.thing.one": "gadget",
        "zz-test-keyparam.thing.many": "gadgets",
        "zz-test-keyparam.unit.one": "unit",
        "zz-test-keyparam.unit.many": "units",
        "zz-test-keyparam.subject.fallback": "A part is short today",
        "zz-test-keyparam.option.sell.name": "Sell by the {part}",
        "zz-test-keyparam.option.sell.record": "Sell by the {part}, all {parts}.",
        "zz-test-keyparam.thing.short": "{n} {parts} short",
        "zz-test-keyparam.thing.again": "{what} again",
        "zz-test-keyparam.option.buy.name": "Buy: {what}",
        "zz-test-keyparam.option.buy.record": "Buy, as {what}."
    }
    }
    }
}

XData BareSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zz-test-keybare";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zz-test-keybare.decision.title": "{title}",
        "zz-test-keybare.thing.title": "Gadgets are short today",
        "zz-test-keybare.option.sell.name": "Sell by the {part}",
        "zz-test-keybare.option.sell.record": "Sell by the {part}, all {parts}."
    }
    }
    }
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $ClassMethod(fixture, "Remove", ..#Catalog)
    Do $ClassMethod(fixture, "Remove", ..#BareCatalog)
    Set status = $ClassMethod(fixture, "Create", ..#Catalog, $ClassMethod(fixture, "Source", $ClassName(), "CatalogSource", ..#Catalog, "", "0"))
    If $$$ISERR(status) Quit status
    Quit $ClassMethod(fixture, "Create", ..#BareCatalog, $ClassMethod(fixture, "Source", $ClassName(), "BareSource", ..#BareCatalog, "", "0"))
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Catalog)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#BareCatalog)
    Quit $$$OK
}

/// The record row of a decision of the kind whose title and one option take the three key parameters title, part and parts.
ClassMethod RowOf(kind As %String, title As %String, part As %String, parts As %String) As %DynamicObject
{
    Set detail = {"group": "kinds", "acts": 0}
    Set detail.params = {"title": {"key": (title)}, "part": {"key": (part)}, "parts": {"key": (parts)}}
    Set detail.options = [{"id": "sell", "productNumber": 1, "labels": ["recommended"], "amount": null}]
    Quit {"uid": "zz-test-keyparam__all", "kind": (kind), "detail": (detail.%ToJSON())}
}

/// The record row of a decision of the zz-test-keyparam kind whose one option, buy, holds the key parameters what (an entry with the
/// placeholders n and parts) and parts, and the number n when counted is true.
ClassMethod RowOfBuy(counted As %Boolean) As %DynamicObject
{
    Set own = {"what": {"key": "zz-test-keyparam.thing.short"}, "parts": {"key": "zz-test-keyparam.thing.many"}}
    If counted Set own.n = {"number": 3}
    Quit ..RowOfOwn(own, {"title": {"key": "zz-test-keyparam.thing.title"}})
}

/// The record row of a decision of the zz-test-keyparam kind with the item's params and one option, buy, whose params are own.
ClassMethod RowOfOwn(own As %DynamicObject, params As %DynamicObject) As %DynamicObject
{
    Set detail = {"group": "kinds", "acts": 0}
    Set detail.params = params
    Set option = {"id": "buy", "productNumber": 1, "labels": ["recommended"], "amount": null}
    Set option.params = own
    Set detail.options = [(option)]
    Quit {"uid": "zz-test-keyparam__all", "kind": "zz-test-keyparam", "detail": (detail.%ToJSON())}
}

/// The text of the refusal of the record texts of the row, or "" when they are served.
ClassMethod RefusalOfRow(row As %DynamicObject) As %String
{
    Set text = ""
    Try {
        Do ##class(OcuDocket.Flow.Shape).RecordTexts(row)
    } Catch exception {
        Set text = $System.Status.GetErrorText(exception.AsStatus())
    }
    Quit text
}

/// The texts of the record of the decision, with the title key, part key and parts key of the zz-test-keyparam kind.
ClassMethod TextsOf(title As %String, part As %String, parts As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Flow.Shape).RecordTexts(..RowOf("zz-test-keyparam", title, part, parts))
}

/// The text of the refusal of the texts of a decision of the kind, or "" when it is served.
ClassMethod RefusalOf(kind As %String, title As %String, part As %String, parts As %String) As %String
{
    Set text = ""
    Try {
        Do ##class(OcuDocket.Flow.Shape).RecordTexts(..RowOf(kind, title, part, parts))
    } Catch exception {
        Set text = $System.Status.GetErrorText(exception.AsStatus())
    }
    Quit text
}

/// Whether any text that the record serves (title, option name or option description) holds the text.
ClassMethod Holds(texts As %DynamicObject, text As %String) As %Boolean
{
    Quit (texts.title [ text) || (texts.options.%Get(0).name [ text) || (texts.options.%Get(0).description [ text)
}

Method TestAKnownKeyOfTheKindIsServedAsItsCatalogText()
{
    Set texts = ..TextsOf("zz-test-keyparam.thing.title", "zz-test-keyparam.thing.one", "zz-test-keyparam.thing.many")
    Do $$$AssertEquals(texts.title, "Gadgets are short today", "the title is the catalog's text of the key")
    Do $$$AssertEquals(texts.options.%Get(0).name, "Sell by the gadget", "the singular word is the catalog's")
    Do $$$AssertEquals(texts.options.%Get(0).description, "Sell by the gadget, all gadgets.", "the plural word is the catalog's")
}

Method TestAnUnknownKeyOfTheKindIsServedAsTheUnitWordOrTheFallbackNeverTheRawKey()
{
    Set title = "zz-test-keyparam.nothing.title", part = "zz-test-keyparam.nothing.one", parts = "zz-test-keyparam.nothing.many"
    Set texts = ..TextsOf(title, part, parts)
    Do $$$AssertEquals(texts.title, "A part is short today", "an unknown title key is the fallback")
    Do $$$AssertEquals(texts.options.%Get(0).name, "Sell by the unit", "an unknown .one key is the kind's unit.one")
    Do $$$AssertEquals(texts.options.%Get(0).description, "Sell by the unit, all units.", "an unknown .many key is the kind's unit.many")
    Do $$$AssertNotTrue(..Holds(texts, "nothing"), "the raw key is not served")
}

Method TestAKeyOfAnotherKindIsServedAsTheFallbackNeverTheRawKey()
{
    Set other = ..#Other
    Do $$$AssertNotEquals(##class(OcuDocket.Text.Renderer).Render(other, {}), "", "the key of the other kind is in a real catalog of step 0, so only the kind check can refuse it")
    Set texts = ..TextsOf(other, other, other)
    Do $$$AssertEquals(texts.title, "A part is short today", "a key of another kind in the title is the fallback")
    Do $$$AssertEquals(texts.options.%Get(0).name, "Sell by the A part is short today", "a key of another kind that is no .one or .many is the fallback")
    Do $$$AssertNotTrue(..Holds(texts, other), "the raw key is not served")
    Do $$$AssertNotTrue(..Holds(texts, ##class(OcuDocket.Text.Renderer).Render(other, {})), "the other kind's text is not served")
    Set texts = ..TextsOf(other, "common.error.one", "common.error.many")
    Do $$$AssertEquals(texts.options.%Get(0).description, "Sell by the unit, all units.", "a .one and a .many key of another kind are the kind's unit words")
}

Method TestACatalogWithNoFallbackRefusesTheItemNamingTheKind()
{
    Set text = ..RefusalOf("zz-test-keybare", "zz-test-keybare.nothing.title", "zz-test-keybare.nothing.one", "zz-test-keybare.nothing.many")
    Do $$$AssertTrue(text [ "zz-test-keybare", "the refusal names the kind: " _ text)
    Do $$$AssertTrue(text [ "zz-test-keybare.subject.fallback", "the refusal names the missing fallback: " _ text)
    Do $$$AssertEquals(..RefusalOf("zz-test-keyparam", "zz-test-keyparam.nothing.title", "zz-test-keyparam.nothing.one", "zz-test-keyparam.nothing.many"), "", "the catalog with a fallback serves it")
}

Method TestAKeyWhoseEntryHoldsPlaceholdersIsServedWithTheTypedParametersOfTheSameObject()
{
    Set texts = ##class(OcuDocket.Flow.Shape).RecordTexts(..RowOfBuy(1))
    Do $$$AssertEquals(texts.options.%Get(0).name, "Buy: 3 gadgets short", "the entry is filled from the option's own number and key parameter")
    Do $$$AssertEquals(texts.options.%Get(0).description, "Buy, as 3 gadgets short.", "the record text takes the same filled entry")
    Do $$$AssertNotTrue(..Holds(texts, "{"), "no placeholder is served")
    Do $$$AssertNotTrue(..Holds(texts, "zz-test-keyparam.thing.short"), "the raw key is not served")
}

Method TestAKeyWhoseEntryHoldsAPlaceholderWithNoParameterRefusesTheItem()
{
    Set text = ""
    Try {
        Do ##class(OcuDocket.Flow.Shape).RecordTexts(..RowOfBuy(0))
    } Catch exception {
        Set text = $System.Status.GetErrorText(exception.AsStatus())
    }
    Do $$$AssertTrue(text [ "no parameter n", "the refusal names the missing parameter: " _ text)
    Do $$$AssertTrue(text [ "zz-test-keyparam.thing.short", "the refusal names the entry: " _ text)
}

Method TestAKeyWhoseEntryHoldsPlaceholdersTakesOnlyItsOwnObjectOneLevelDeep()
{
    Set own = {"what": {"key": "zz-test-keyparam.thing.short"}, "parts": {"key": "zz-test-keyparam.thing.many"}}
    Set text = ..RefusalOfRow(..RowOfOwn(own, {"title": {"key": "zz-test-keyparam.thing.title"}, "n": {"number": 3}}))
    Do $$$AssertTrue(text [ "no parameter n for zz-test-keyparam.thing.short", "a parameter of the item does not fill the option's entry: " _ text)
    Set own = {"what": {"key": "zz-test-keyparam.thing.short"}, "parts": {"key": "zz-test-keyparam.thing.many"}, "n": {"number": 3}}
    Set own.more = {"key": "zz-test-keyparam.thing.again"}
    Set text = ..RefusalOfRow(..RowOfOwn(own, {"title": {"key": "zz-test-keyparam.thing.title"}}))
    Do $$$AssertTrue(text [ "no parameter what for zz-test-keyparam.thing.again", "another key with placeholders does not fill an entry: " _ text)
}

Method TestAKeyOfAnotherKindWhoseEntryHoldsAPlaceholderIsServedAsTheFallback()
{
    Set other = "shell.header.as-of"
    Do $$$AssertTrue(##class(OcuDocket.Text.Renderer).Names(other).%Size() > 0, "the other kind's entry holds a placeholder, so only the kind check keeps it out")
    Set texts = ##class(OcuDocket.Flow.Shape).RecordTexts(..RowOfOwn({"what": {"key": (other)}, "date": {"date": "2026-12-11"}}, {"title": {"key": "zz-test-keyparam.thing.title"}}))
    Do $$$AssertEquals(texts.options.%Get(0).name, "Buy: A part is short today", "a key of another kind is the fallback, even beside the parameter its entry names")
    Do $$$AssertNotTrue(..Holds(texts, "Data as of"), "the other kind's text is not served")
}

}
