/// Pins OcuDocket.Text.Renderer: the screen form fills placeholders and refuses what it cannot render, including a
/// clock time; the product-record form writes an instant in UTC saying so, and cuts to 64, 128 or 512 characters with
/// the ellipsis U+2026 at a word boundary when the text has one. The entries it renders are the shipped ones.
Class OcuDocket.Test.Text.RendererTest Extends %UnitTest.TestCase
{

/// Whether the render call throws for the arguments.
Method Refuses(method As %String, args...) As %Boolean
{
    Set refused = 0
    Try {
        Do $ClassMethod("OcuDocket.Text.Renderer", method, args...)
    } Catch {
        Set refused = 1
    }
    Quit refused
}

Method TestScreenFormRendersTheEntry()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Render("common.error.not-open"), ##class(OcuDocket.Text.Common).Entries().%Get("common.error.not-open"), "an entry without placeholders is its text")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Render("shell.header.as-of", {"date":"Friday, December 11, 2026"}), "Data as of Friday, December 11, 2026", "a placeholder takes its parameter")
}

Method TestHasSaysWhetherTheCatalogHoldsTheKey()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Has("common.error.not-open"), 1, "a key the catalog holds")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Has("common.error.no-such-key"), 0, "a key a loaded catalog does not hold")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Has("nosuch.thing.part"), 0, "a key whose prefix names no catalog")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Has(""), 0, "an empty key")
}

Method TestScreenFormRefusesWhatItCannotRender()
{
    Do $$$AssertTrue(..Refuses("Render", "common.error.no-such-key"), "an unknown key in a known catalog is refused")
    Do $$$AssertTrue(..Refuses("Render", "nosuch.thing.part"), "a key with no catalog is refused")
    Do $$$AssertTrue(..Refuses("Render", ""), "an empty key is refused")
    Do $$$AssertTrue(..Refuses("Render", "shell.header.as-of"), "a missing parameter object is refused")
    Do $$$AssertTrue(..Refuses("Render", "shell.header.as-of", {"other":"x"}), "a missing parameter is refused")
    Do $$$AssertTrue(..Refuses("Render", "shell.header.as-of", {"date":{"a":1}}), "a parameter that is not a string is refused")
    Do $$$AssertTrue(..Refuses("Render", "shell.header.as-of", {"date":96134}), "a number is refused: a figure is formatted first")
    Do $$$AssertTrue(..Refuses("Render", "shell.header.as-of", {"date":"at 14:05"}), "a parameter holding a clock time is refused")
    Do $$$AssertTrue(..Refuses("Render", "shell.header.as-of", {"date":"2026-12-11T14:05:00Z"}), "an instant is a clock time in the screen form")
}

Method TestRecordFormWritesAnInstantInUtc()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).RenderForRecord("shell.header.as-of", {"date":"2026-12-11T14:05:00Z"}, 128), "Data as of Friday, December 11, 2026, 2:05 PM UTC", "the date, the time on a 12-hour clock, and UTC")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).RenderForRecord("shell.header.as-of", {"date":"2026-12-11T00:00:00Z"}, 128), "Data as of Friday, December 11, 2026, 12:00 AM UTC", "midnight is 12:00 AM")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).RenderForRecord("shell.header.as-of", {"date":"2026-12-11T12:30:00Z"}, 128), "Data as of Friday, December 11, 2026, 12:30 PM UTC", "noon is 12:30 PM")
    Do $$$AssertTrue(..Refuses("RenderForRecord", "shell.header.as-of", {"date":"at 14:05"}, 128), "a clock time that is not an instant is refused")
    Do $$$AssertTrue(..Refuses("RenderForRecord", "shell.header.as-of", {"date":"2026-12-11T25:05:00Z"}, 128), "an impossible time is not an instant, so it is refused")
}

Method TestRecordFormRefusesAnotherSize()
{
    For size = 0, 63, 100, 129, 1000, "abc" {
        Do $$$AssertTrue(..Refuses("RenderForRecord", "common.error.internal", "", size), "the size " _ size _ " is refused")
    }
}

Method TestRecordFormIsCutAtAWordBoundary()
{
    Set words = ""
    For i = 1:1:200 {
        Set words = words _ "word" _ $Select(i < 200: " ", 1: "")
    }
    For size = 64, 128, 512 {
        Set text = ##class(OcuDocket.Text.Renderer).RenderForRecord("shell.header.as-of", {"date":(words)}, size)
        Do $$$AssertTrue($Length(text) <= size, size _ ": at most that many characters: " _ $Length(text))
        Do $$$AssertEquals($Extract(text, $Length(text)), $Char(8230), size _ ": it ends in the ellipsis")
        Do $$$AssertTrue($Length(text) > (size - 12), size _ ": it is cut no earlier than a word needs")
        Set body = $Extract(text, 1, $Length(text) - 1)
        Do $$$AssertEquals($Piece(body, " ", $Length(body, " ")), "word", size _ ": the last word is whole")
    }
}

Method TestRecordFormKeepsTextThatFits()
{
    Set text = ##class(OcuDocket.Text.Renderer).RenderForRecord("shell.header.as-of", {"date":"x"}, 64)
    Do $$$AssertEquals(text, "Data as of x", "short text is not cut")
    Set fill = $Translate($Justify("", 64 - $Length("Data as of ")), " ", "y")
    Set exact = ##class(OcuDocket.Text.Renderer).RenderForRecord("shell.header.as-of", {"date":(fill)}, 64)
    Do $$$AssertEquals($Length(exact), 64, "text of exactly the size is not cut")
    Do $$$AssertEquals($Find(exact, $Char(8230)), 0, "and has no ellipsis")
}

Method TestACutWithNoWordBoundaryFallsInsideTheWord()
{
    Set text = ##class(OcuDocket.Text.Renderer).Cut($Translate($Justify("", 200), " ", "y"), 64)
    Do $$$AssertEquals($Length(text), 64, "the cut falls inside the word, with the ellipsis counted")
    Do $$$AssertEquals($Extract(text, 64), $Char(8230), "and ends in the ellipsis")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Cut("aaa bbb ccc", 9), "aaa bbb" _ $Char(8230), "a cut inside a word gives way to the word before")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Cut("aaa bbb ccc", 8), "aaa bbb" _ $Char(8230), "and a cut at a space keeps every whole word")
}

}
