/// Pins the key cell of a row (DW-569): a row cell {"key": K} is served by OcuDocket.Flow.Shape RowsOf as the figure {text, value},
/// both the catalog's rendered text of K, and a key of another kind is refused. The test catalog zz-test-keycell (step 0) is made
/// by OcuDocket.Test.Core.ClassFixture and removed after each test. Tier 2.
Class OcuDocket.Test.Flow.KeyCellTest Extends %UnitTest.TestCase
{

/// The catalog class of the test kind zz-test-keycell.
Parameter Catalog = "OcuDocket.Test.Flow.ZzKeyCellCatalog";

/// The sentence of the key zz-test-keycell.row.overdue.
Parameter Sentence = "longer than any delivery on record";

XData CatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zz-test-keycell";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zz-test-keycell.row.overdue": "longer than any delivery on record",
        "zz-test-keycell.col.when": "When"
    }
    }
    }
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Catalog)
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Quit $ClassMethod(fixture, "Create", ..#Catalog, $ClassMethod(fixture, "Source", $ClassName(), "CatalogSource", ..#Catalog, "", "0"))
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Catalog)
    Quit $$$OK
}

/// The as-of context of the rows.
ClassMethod Context() As OcuDocket.Core.Context
{
    Set context = ##class(OcuDocket.Core.Context).%New()
    Set context.AsOf = "2026-12-11"
    Set context.Settings = {}
    Quit context
}

/// The rows answer of one row with one cell, which is the given value.
ClassMethod RowsWith(cell As %DynamicObject) As %DynamicObject
{
    Quit {"columns": ["zz-test-keycell.col.when"], "rows": [{"kind": "row", "cells": [(cell)], "changedBy": []}]}
}

Method TestAKeyCellIsServedAsTheCatalogsRenderedTextInBothFields()
{
    Set shown = ##class(OcuDocket.Flow.Shape).RowsOf("zz-test-keycell", ..RowsWith({"key": "zz-test-keycell.row.overdue"}), ..Context())
    Set expected = ##class(OcuDocket.Text.Renderer).Render("zz-test-keycell.row.overdue", {})
    Do $$$AssertEquals(expected, ..#Sentence, "the catalog renders the sentence")
    Set cell = shown.rows.%Get(0).cells.%Get(0)
    Do $$$AssertEquals(cell.text, expected, "the text of the cell is the rendered key")
    Do $$$AssertEquals(cell.value, expected, "the value of the cell is the rendered key")
    Do $$$AssertEquals(shown.columns.%Get(0), "When", "the column is the catalog's")
}

Method TestAKeyCellOfAnotherKindIsRefused()
{
    Set other = "common.error.not-open"
    Do $$$AssertNotEquals(##class(OcuDocket.Text.Renderer).Render(other, {}), "", "the key of the other kind is in a real catalog of step 0, so only the kind check can refuse it")
    Set text = ""
    Try {
        Do ##class(OcuDocket.Flow.Shape).RowsOf("zz-test-keycell", ..RowsWith({"key": (other)}), ..Context())
    } Catch exception {
        Set text = $System.Status.GetErrorText(exception.AsStatus())
    }
    Do $$$AssertTrue(text [ ("The key " _ other _ " is not a key of the kind zz-test-keycell."), "a cell key of another kind is refused by the kind check: " _ text)
}

Method TestACellThatIsNoKeyIsStillAFigure()
{
    Set shown = ##class(OcuDocket.Flow.Shape).RowsOf("zz-test-keycell", ..RowsWith({"text": "plain"}), ..Context())
    Set cell = shown.rows.%Get(0).cells.%Get(0)
    Do $$$AssertEquals(cell.text _ "|" _ cell.value, "plain|plain", "a text cell keeps its figure")
}

}
