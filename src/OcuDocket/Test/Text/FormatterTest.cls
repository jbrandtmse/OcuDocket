/// Pins OcuDocket.Text.Formatter: each figure and date form, rounding half away from zero in decimal arithmetic, the humidity
/// form rounded down wherever a humidity shows, the arrow as U+2192, and that a value it cannot format is refused with an
/// exception.
Class OcuDocket.Test.Text.FormatterTest Extends %UnitTest.TestCase
{

/// Whether the formatter method throws for the arguments.
Method Refuses(method As %String, args...) As %Boolean
{
    Set refused = 0
    Try {
        Do $ClassMethod("OcuDocket.Text.Formatter", method, args...)
    } Catch {
        Set refused = 1
    }
    Quit refused
}

Method TestMoneyHasCentsAndSeparators()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("96135"), "$96,135.00", "whole dollars gain cents and a separator")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("-1234.5"), "-$1,234.50", "a negative amount has its sign before the dollar sign")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("0.005"), "$0.01", "half a cent rounds up")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("-0.005"), "-$0.01", "half a cent rounds away from zero when negative")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("0.004"), "$0.00", "less than half a cent rounds down")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("-0.004"), "$0.00", "and a negative zero has no sign")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("999.995"), "$1,000.00", "a carry runs through the digits")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("1234567890123456789012.345"), "$1,234,567,890,123,456,789,012.35", "digits beyond a floating-point number keep their value")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("7"), "$7.00", "one digit")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("0"), "$0.00", "zero")
}

Method TestALongDecimalStringIsNotTakenForAFloatingPointNumber()
{
    Set digits = $Translate($Justify("", 263), " ", "1")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).MoneyFigure(digits).value, digits _ ".00", "263 digits keep their value")
}

Method TestMoneyFigureHasTextAndValue()
{
    Set figure = ##class(OcuDocket.Text.Formatter).MoneyFigure("96135")
    Do $$$AssertEquals(figure.%ToJSON(), "{""text"":""$96,135.00"",""value"":""96135.00""}", "the display text and the decimal string")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).MoneyFigure("-1234.5").value, "-1234.50", "a negative value keeps its sign")
}

Method TestMoneyRefusesAnythingButADecimalString()
{
    Do $$$AssertTrue(..Refuses("Money", "1e3"), "an exponent is refused")
    Do $$$AssertTrue(..Refuses("Money", "abc"), "text is refused")
    Do $$$AssertTrue(..Refuses("Money", ""), "an empty value is refused")
    Do $$$AssertTrue(..Refuses("Money", "1,000"), "a separator is refused")
    Do $$$AssertTrue(..Refuses("Money", "$5"), "a dollar sign is refused")
    Do $$$AssertTrue(..Refuses("Money", $DOUBLE(1.5)), "a floating-point number is refused")
    Do $$$AssertTrue(..Refuses("Money", $DOUBLE(1.1)), "a floating-point number that is not exact in binary is refused")
    Do $$$AssertTrue(..Refuses("Money", $DOUBLE(-19.99)), "and a negative one")
    Do $$$AssertTrue(..Refuses("MoneyFigure", "abc"), "the figure refuses the same")
}

Method TestCountUsesTheSingularForOne()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Count(1, "lot", "lots"), "1 lot", "one takes the singular")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Count(1234, "unit", "units"), "1,234 units", "a larger count takes the plural and a separator")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Count(0, "lot", "lots"), "0 lots", "zero takes the plural")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Count("01", "lot", "lots"), "1 lot", "a count written 01 is one")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Number("1234567"), "1,234,567", "a number has separators")
    Do $$$AssertTrue(..Refuses("Number", "1.5"), "a fraction is refused")
}

Method TestShareHasOneDecimalAndItsCounts()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Share(5, 8), "62.5% (5 of 8)", "a share to one decimal with its two counts")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Share(0, 5), "0.0% (0 of 5)", "none of the whole")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Share(5, 5), "100.0% (5 of 5)", "all of the whole")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Share(1, 8), "12.5% (1 of 8)", "an exact tenth")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Share(1, 16), "6.3% (1 of 16)", "half a tenth rounds up")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Share(1, 3), "33.3% (1 of 3)", "a recurring decimal below half a tenth rounds down")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Share(2, 3), "66.7% (2 of 3)", "a recurring decimal above half a tenth rounds up")
    Do $$$AssertTrue(..Refuses("Share", 1, 0), "a whole of 0 is refused")
    Do $$$AssertTrue(..Refuses("Share", "a", 3), "a part that is not a whole number is refused")
}

Method TestAShareFigureHasTheShareAndItsRawValue()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).ShareFigure(5, 8).%ToJSON(), {"text":"62.5%", "value":"62.5"}.%ToJSON(), "the text and the value of a share")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).ShareFigure(0, 5).%ToJSON(), {"text":"0.0%", "value":"0.0"}.%ToJSON(), "none of the whole")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).ShareFigure(1, 16).value, "6.3", "half a tenth rounds up, as Share does")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).ShareFigure(1, 3).value, "33.3", "a recurring decimal rounds down, as Share does")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).ShareFigure(2, 3).value, "66.7", "and up, as Share does")
    Do $$$AssertTrue(..Refuses("ShareFigure", 1, 0), "a whole of 0 is refused")
    Do $$$AssertTrue(..Refuses("ShareFigure", "a", 3), "a part that is not a whole number is refused")
}

Method TestPercentWritesAOneDecimalString()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Percent("7.5"), "7.5%", "one decimal")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Percent("7.50"), "7.5%", "a trailing zero is dropped")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Percent("94"), "94.0%", "a whole value gets its decimal")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Percent("0.5"), "0.5%", "less than one")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Percent("12.34"), "12.3%", "rounds down below half a tenth")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Percent("12.35"), "12.4%", "and up from half a tenth")
    Do $$$AssertTrue(..Refuses("Percent", "wet"), "text is refused")
}

/// Humidity is the whole percent rounded down (cut), the one humidity format. Shares, percents and money keep rounding half up.
Method TestHumidityIsWholePercent()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity("95.6"), "95%", "95.6 reads 95%")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity("89.99"), "89%", "89.99 reads 89%")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity("86.5"), "86%", "half rounds down")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity("86.4"), "86%", "less than half rounds down")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity("90.00"), "90%", "a trailing zero fraction stays whole")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity("100"), "100%", "a whole value stays")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity(.5), "0%", "a value below one in its canonical form (.5) reads 0%")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity(".4"), "0%", "and so does .4")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Humidity(0), "0%", "zero reads 0%")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Percent("12.35"), "12.4%", "a share still rounds half up")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).ShareFigure(1, 16).text, "6.3%", "a share figure still rounds half up (6.25 reads 6.3%)")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Money("-.5"), "-$0.50", "a negative value above -1 with no digit before the point keeps its sign")
    Do $$$AssertTrue(..Refuses("Humidity", "wet"), "text is refused")
    Do $$$AssertTrue(..Refuses("Humidity", "."), "a point alone is refused")
    Do $$$AssertTrue(..Refuses("Humidity", "-."), "and a sign and a point")
    Do $$$AssertTrue(..Refuses("Humidity", $DOUBLE(1.5)), "a $Double is refused")
}

/// HumidityDown is the same as Humidity for every value, and refuses the same input.
Method TestHumidityDownIsWholePercentRoundedDown()
{
    Set class = "OcuDocket.Text.Formatter"
    Set values = $ListBuild("95.6", "89.58", "89.99", "86.5", "90", "90.00", "100", .5, 0)
    For position = 1:1:$ListLength(values) {
        Set value = $List(values, position)
        Do $$$AssertEquals($ClassMethod(class, "HumidityDown", value), $ClassMethod(class, "Humidity", value), value _ " reads the same through both")
    }
    Do $$$AssertEquals($ClassMethod(class, "HumidityDown", "89.58"), "89%", "89.58 is under 90 and reads 89%")
    Do $$$AssertTrue(..Refuses("HumidityDown", "wet"), "text is refused")
    Do $$$AssertTrue(..Refuses("HumidityDown", "."), "a point alone is refused")
    Do $$$AssertTrue(..Refuses("HumidityDown", "-."), "and a sign and a point")
    Do $$$AssertTrue(..Refuses("HumidityDown", $DOUBLE(1.5)), "a $Double is refused")
}

Method TestDatesUseTheLongUsForm()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Date("2026-12-11"), "Friday, December 11, 2026", "the long form with the year")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Date("2026-12-14"), "Monday, December 14, 2026", "another date")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Date("2028-02-29"), "Tuesday, February 29, 2028", "a leap day")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Date("2026-01-04"), "Sunday, January 4, 2026", "a Sunday, with no leading zero on the day")
    Do $$$AssertTrue(..Refuses("Date", "2026-02-30"), "a day that does not exist is refused")
    Do $$$AssertTrue(..Refuses("Date", "2026-13-01"), "a month that does not exist is refused")
    Do $$$AssertTrue(..Refuses("Date", "12/11/2026"), "another form is refused")
    Do $$$AssertTrue(..Refuses("Date", ""), "an empty date is refused")
}

Method TestDeadlineHasNoYear()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Deadline("2026-12-11", "2026-12-11"), "Today, December 11", "the as-of date is today")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Deadline("2026-12-13", "2026-12-11"), "Sunday, December 13", "another date has its weekday")
    Do $$$AssertTrue(..Refuses("Deadline", "2026-12-32", "2026-12-11"), "a deadline that is not a date is refused")
    Do $$$AssertTrue(..Refuses("Deadline", "2026-12-11", "soon"), "an as-of date that is not a date is refused")
}

Method TestChangeIsWrittenWithAnArrow()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Change("$1.00", "$2.00"), "$1.00 " _ $Char(8594) _ " $2.00", "before, a space, the arrow U+2192, a space, after")
}

Method TestFigureIsTextAndValue()
{
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Figure("87%", "86.5").%ToJSON(), "{""text"":""87%"",""value"":""86.5""}", "text then value")
}

}
