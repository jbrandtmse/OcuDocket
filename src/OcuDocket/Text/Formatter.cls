/// The one place that formats a figure or a date for a sentence or a field. English names and words are constants here:
/// nothing depends on the instance's locale or clock, and money never goes through a floating-point number.
/// A value it cannot format is refused with an exception.
Class OcuDocket.Text.Formatter Extends %RegisteredObject
{

/// Throws an exception with the message. The one way a text class refuses a value.
ClassMethod Refuse(message As %String) [ Internal ]
{
    Throw ##class(%Exception.General).%New("OcuDocket.Text", 5001, , message)
}

/// Dollars always with cents and thousands separators: "$96,135.00", "-$1,234.50". Rounds half away from zero.
/// The argument is a decimal string; anything else is refused.
ClassMethod Money(text As %String) As %String
{
    Do ..Parts(text, .sign, .whole, .cents)
    Quit sign _ "$" _ ..Group(whole) _ "." _ cents
}

/// The money figure {text, value}: the display text and the decimal string "96135.00".
ClassMethod MoneyFigure(text As %String) As %DynamicObject
{
    Do ..Parts(text, .sign, .whole, .cents)
    Quit ..Figure(sign _ "$" _ ..Group(whole) _ "." _ cents, sign _ whole _ "." _ cents)
}

/// A whole number with thousands separators.
ClassMethod Number(count As %String) As %String
{
    Set count = count _ ""
    If '$Match(count, "-?\d+") Do ..Refuse("not a whole number")
    Set sign = $Select($Extract(count) = "-": "-", 1: "")
    Quit sign _ ..Group(..Strip($Select(sign '= "": $Extract(count, 2, *), 1: count)))
}

/// A count with its noun: "1 lot", "1,234 units".
ClassMethod Count(count As %String, singular As %String, plural As %String) As %String
{
    Quit $Select(..Number(count) = 1: "1 " _ singular, 1: ..Number(count) _ " " _ plural)
}

/// A share to one decimal with its two counts: "62.5% (5 of 8)". The whole must be above 0. The share is ShareFigure's text.
ClassMethod Share(part As %String, whole As %String) As %String
{
    Quit ..ShareFigure(part, whole).text _ " (" _ ..Number(part) _ " of " _ ..Number(whole) _ ")"
}

/// A share to one decimal as a figure: {text:"7.5%", value:"7.5"}, rounded half up. The part and the whole must be whole numbers
/// and the whole above 0. The one rounding of a share: Share writes the same text with its two counts.
ClassMethod ShareFigure(part As %String, whole As %String) As %DynamicObject
{
    If '$Match(part _ "", "\d+") || '$Match(whole _ "", "\d+") Do ..Refuse("a share needs whole numbers")
    If +whole = 0 Do ..Refuse("a share of a whole of 0")
    Set tenths = ((2000 * part) + whole) \ (2 * whole)
    Set value = (tenths \ 10) _ "." _ (tenths # 10)
    Quit ..Figure(value _ "%", value)
}

/// A share written as text from its one-decimal string: "7.5" is "7.5%". The argument is a decimal string; it is rounded half
/// away from zero to one decimal.
ClassMethod Percent(value As %String) As %String
{
    Set signed = ..Scaled(value, 1)
    Set sign = $Select($Extract(signed) = "-": "-", 1: "")
    Set digits = $Select(sign '= "": $Extract(signed, 2, *), 1: signed)
    While $Length(digits) < 2 {
        Set digits = "0" _ digits
    }
    Quit sign _ $Extract(digits, 1, $Length(digits) - 1) _ "." _ $Extract(digits, $Length(digits)) _ "%"
}

/// Humidity in whole percent, rounded down (floored) wherever it shows: "95.6" is "95%", "90" is "90%". It is the one humidity
/// format; no humidity text rounds half up.
ClassMethod Humidity(text As %String) As %String
{
    Quit ..Scaled(text, 0, 1) _ "%"
}

/// The same as Humidity, which is the one to call. It has no rounding of its own.
ClassMethod HumidityDown(text As %String) As %String
{
    Quit ..Humidity(text)
}

/// The long date with its year: "Friday, December 11, 2026". The argument is a calendar date YYYY-MM-DD.
ClassMethod Date(date As %String) As %String
{
    Do ..Check(date)
    Quit ..Weekday(date) _ ", " _ ..MonthDay(date) _ ", " _ +$Extract(date, 1, 4)
}

/// A decision's deadline: "Today, December 11" when it is the as-of date, else "Sunday, December 13".
ClassMethod Deadline(date As %String, asOf As %String) As %String
{
    Do ..Check(date)
    Do ..Check(asOf)
    Quit $Select(date = asOf: "Today", 1: ..Weekday(date)) _ ", " _ ..MonthDay(date)
}

/// A before and after pair written with an arrow: "$1.00 -> $2.00" (the arrow is U+2192).
ClassMethod Change(before As %String, after As %String) As %String
{
    Quit before _ " " _ $Char(8594) _ " " _ after
}

/// A figure that stands out as a field of its own: {text, value}.
ClassMethod Figure(text As %String, value As %String) As %DynamicObject
{
    Quit {"text":(text), "value":(value)}
}

/// The signed integer text of a decimal string scaled by 10 to the power of places and rounded half away from zero:
/// ("-1234.5", 2) is "-123450". Negative zero is "0". A decimal string may have no digit before its point, as a number between -1
/// and 1 has in its canonical form: ".5" is 0.5. With down true the digits past places are dropped, not rounded: "89.58" scaled by
/// 0 places is "89" (a negative value is cut toward zero).
ClassMethod Scaled(text As %String, places As %Integer, down As %Boolean = 0) As %String [ Internal ]
{
    If $IsObject(text) || ..IsDouble(text) || '$Match(text, "-?(\d+(\.\d+)?|\.\d+)") {
        Do ..Refuse("not a decimal string")
    }
    Set negative = ($Extract(text) = "-")
    Set digits = $Select(negative: $Extract(text, 2, *), 1: text)
    Set whole = $Piece(digits, ".", 1)
    If whole = "" Set whole = 0
    Set fraction = $Piece(digits, ".", 2)
    Set fraction = fraction _ $Extract("0000000000000000000000000000000", 1, places + 1 - $Length(fraction))
    Set number = ..Strip(whole _ $Extract(fraction, 1, places))
    If 'down && ($Extract(fraction, places + 1) >= 5) Set number = ..Increment(number)
    If number = 0 Set negative = 0
    Quit $Select(negative: "-", 1: "") _ number
}

/// Whether the value is a floating-point number ($Double). A $Double is a short $ListBuild item of type 8 or 9; a value
/// whose item has the long header (a string of 254 characters or more) is never one.
ClassMethod IsDouble(value) As %Boolean [ Internal ]
{
    Set item = $ListBuild(value)
    Quit ($ASCII(item) '= 0) && $Case($ASCII(item, 2), 8: 1, 9: 1, : 0)
}

/// The sign ("-" or ""), the whole dollars and the two-digit cents of a decimal string.
ClassMethod Parts(text As %String, Output sign As %String, Output whole As %String, Output cents As %String) [ Internal ]
{
    Set signed = ..Scaled(text, 2)
    Set sign = $Select($Extract(signed) = "-": "-", 1: "")
    Set digits = $Select(sign '= "": $Extract(signed, 2, *), 1: signed)
    While $Length(digits) < 3 {
        Set digits = "0" _ digits
    }
    Set whole = $Extract(digits, 1, $Length(digits) - 2)
    Set cents = $Extract(digits, $Length(digits) - 1, *)
}

/// The digits with a comma between each group of three.
ClassMethod Group(digits As %String) As %String [ Internal ]
{
    Set grouped = ""
    While $Length(digits) > 3 {
        Set grouped = "," _ $Extract(digits, $Length(digits) - 2, *) _ grouped
        Set digits = $Extract(digits, 1, $Length(digits) - 3)
    }
    Quit digits _ grouped
}

/// The digits without leading zeros (at least one digit stays).
ClassMethod Strip(digits As %String) As %String [ Internal ]
{
    While ($Length(digits) > 1) && ($Extract(digits) = "0") {
        Set digits = $Extract(digits, 2, *)
    }
    Quit digits
}

/// The digits plus one.
ClassMethod Increment(digits As %String) As %String [ Internal ]
{
    Set i = $Length(digits)
    While i >= 1 {
        If $Extract(digits, i) = 9 {
            Set $Extract(digits, i) = 0
            Set i = i - 1
        } Else {
            Set $Extract(digits, i) = $Extract(digits, i) + 1
            Quit
        }
    }
    Quit $Select(i = 0: "1" _ digits, 1: digits)
}

/// Refuses anything that is not a calendar date YYYY-MM-DD.
ClassMethod Check(date As %String) [ Internal ]
{
    If '##class(OcuDocket.Core.Config).IsDate(date) Do ..Refuse("not a calendar date")
}

/// The weekday name of a calendar date.
ClassMethod Weekday(date As %String) As %String [ Internal ]
{
    Quit $ListGet($ListBuild("Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"), (($ZDateH(date, 3) + 4) # 7) + 1)
}

/// The month name and the day of a calendar date: "December 11".
ClassMethod MonthDay(date As %String) As %String [ Internal ]
{
    Set months = $ListBuild("January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December")
    Quit $ListGet(months, +$Extract(date, 6, 7)) _ " " _ +$Extract(date, 9, 10)
}

}
