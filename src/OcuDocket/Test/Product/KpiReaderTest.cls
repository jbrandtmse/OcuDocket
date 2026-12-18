/// Pins the refusals of the KPI reader (OcuDocket.Product.KpiReader, U-54) on an installed instance of the install tier (never on a
/// development slot), with step 1 on and the loaded declarations applied (Test.BI.DeclaredKpis.Ready): a request that is not the
/// KPI read, and a read whose Reads is not an array of objects with exactly the keys name and dimension, a name of Ocu and letters
/// and a dimension of letters and digits, are each refused with the reader's one fixed text, through the running item and not
/// through the class, and nothing reaches the product (the answer is the reader's own text, never the product's); and a valid read
/// through the gate gives the values that Product.Kpis.Read gives.
Class OcuDocket.Test.Product.KpiReaderTest Extends OcuDocket.Test.BI.StepOneCase
{

/// The error text of the answer that the running reader item gives to the request, or an empty string when it answers without
/// an error.
ClassMethod Refusal(request As Ens.Request) As %String
{
    Set sc = ##class(OcuDocket.Product.Production).CreateService($Parameter("OcuDocket.Ops.KpiGateItem", "ItemName"), .service)
    If $$$ISOK(sc) Set sc = service.SendRequestSync($Parameter("OcuDocket.Ops.KpiReaderItem", "ItemName"), request, .response, 30)
    Quit $Select($$$ISERR(sc): $System.Status.GetErrorText(sc), 1: "")
}

/// The fixed refusal text of the reader.
ClassMethod Fixed() As %String
{
    Quit $Parameter("OcuDocket.Product.KpiReader", "NotTheReadMessage")
}

/// The refusal that a KpiReadRequest of this Reads text gets.
ClassMethod RefusalOfReads(reads As %String) As %String
{
    Set request = ##class(OcuDocket.Product.KpiReadRequest).%New()
    Set request.Reads = reads
    Quit ..Refusal(request)
}

Method TestTheReaderItemRuns()
{
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning($Parameter("OcuDocket.Ops.KpiReaderItem", "ItemName")), "the reader item runs")
    Do $$$AssertTrue(..Fixed() '= "", "the reader has a fixed refusal text")
}

Method TestAnotherMessageTypeIsRefused()
{
    Set request = ##class(Ens.StringRequest).%New()
    Set request.StringValue = "[{""name"":""OcuExpiredUnits"",""dimension"":""""}]"
    Set text = ..Refusal(request)
    Do $$$AssertTrue(text [ ..Fixed(), "a string request is refused with the fixed text: " _ text)
}

Method TestReadsOfTheTextXIsRefused()
{
    Set text = ..RefusalOfReads("x")
    Do $$$AssertTrue(text [ ..Fixed(), "a Reads of x is refused with the fixed text: " _ text)
    Set text = ..RefusalOfReads("""x""")
    Do $$$AssertTrue(text [ ..Fixed(), "a Reads of the JSON string x is refused with the fixed text: " _ text)
}

Method TestReadsOfAnObjectIsRefused()
{
    Set text = ..RefusalOfReads("{}")
    Do $$$AssertTrue(text [ ..Fixed(), "a Reads of an object is refused with the fixed text: " _ text)
}

Method TestAnArrayOfANumberIsRefused()
{
    Set text = ..RefusalOfReads("[1]")
    Do $$$AssertTrue(text [ ..Fixed(), "an array of a number is refused with the fixed text: " _ text)
}

Method TestAnElementWithAThirdKeyIsRefused()
{
    Set text = ..RefusalOfReads("[{""name"":""OcuX"",""dimension"":"""",""extra"":1}]")
    Do $$$AssertTrue(text [ ..Fixed(), "an element with a third key is refused with the fixed text: " _ text)
}

Method TestAnElementWithNoDimensionIsRefused()
{
    Set text = ..RefusalOfReads("[{""name"":""OcuX""}]")
    Do $$$AssertTrue(text [ ..Fixed(), "an element with no dimension is refused with the fixed text: " _ text)
}

Method TestAPlainNameIsRefused()
{
    Set text = ..RefusalOfReads("[{""name"":""Plain"",""dimension"":""""}]")
    Do $$$AssertTrue(text [ ..Fixed(), "a name without Ocu is refused with the fixed text: " _ text)
}

Method TestAnOcuNameWithADigitOrNoLettersIsRefused()
{
    Set text = ..RefusalOfReads("[{""name"":""Ocu"",""dimension"":""""}]")
    Do $$$AssertTrue(text [ ..Fixed(), "the name Ocu alone is refused with the fixed text: " _ text)
    Set text = ..RefusalOfReads("[{""name"":""Ocu1"",""dimension"":""""}]")
    Do $$$AssertTrue(text [ ..Fixed(), "an Ocu name with a digit is refused with the fixed text: " _ text)
    Set text = ..RefusalOfReads("[{""name"":""Ocu\u00e9"",""dimension"":""""}]")
    Do $$$AssertTrue(text [ ..Fixed(), "an Ocu name with a letter outside A to Z is refused with the fixed text: " _ text)
}

Method TestADimensionThatIsNotLettersAndDigitsIsRefused()
{
    Set text = ..RefusalOfReads("[{""name"":""OcuExpiredUnits"",""dimension"":""a b""}]")
    Do $$$AssertTrue(text [ ..Fixed(), "a dimension with a space is refused with the fixed text: " _ text)
    Set text = ..RefusalOfReads("[{""name"":""OcuExpiredUnits"",""dimension"":5}]")
    Do $$$AssertTrue(text [ ..Fixed(), "a dimension that is a number is refused with the fixed text: " _ text)
    Set text = ..RefusalOfReads("[{""name"":""OcuExpiredUnits"",""dimension"":""a\u00e9""}]")
    Do $$$AssertTrue(text [ ..Fixed(), "a dimension with a letter outside A to Z is refused with the fixed text: " _ text)
}

Method TestAnEmptyOrMissingReadsIsRefused()
{
    Set request = ##class(OcuDocket.Product.KpiReadRequest).%New()
    Set text = ..Refusal(request)
    Do $$$AssertTrue(text [ ..Fixed(), "a Reads that is not set is refused with the fixed text: " _ text)
    Set text = ..RefusalOfReads("")
    Do $$$AssertTrue(text [ ..Fixed(), "a Reads of the empty text is refused with the fixed text: " _ text)
    Set text = ..RefusalOfReads("[]")
    Do $$$AssertTrue(text [ ..Fixed(), "an empty array is refused with the fixed text: " _ text)
}

Method TestAnArrayOfANonObjectIsRefused()
{
    For reads = "[null]", "[""x""]", "[[]]", "[true]" {
        Set text = ..RefusalOfReads(reads)
        Do $$$AssertTrue(text [ ..Fixed(), reads _ " is refused with the fixed text: " _ text)
    }
}

Method TestAnElementWithNoNameOrABadNameValueIsRefused()
{
    For reads = "[{""dimension"":""""}]", "[{""name"":5,""dimension"":""""}]", "[{""name"":"""",""dimension"":""""}]", "[{""name"":null,""dimension"":""""}]" {
        Set text = ..RefusalOfReads(reads)
        Do $$$AssertTrue(text [ ..Fixed(), reads _ " is refused with the fixed text: " _ text)
    }
}

Method TestTheOcuPrefixIsExactlyCapitalizedAndAtTheStart()
{
    For name = "ocuX", "OCUX", "XOcuY", " OcuX", "OcuX " {
        Set text = ..RefusalOfReads("[{""name"":""" _ name _ """,""dimension"":""""}]")
        Do $$$AssertTrue(text [ ..Fixed(), "the name '" _ name _ "' is refused with the fixed text: " _ text)
    }
}

Method TestAValidElementFollowedByABadOneIsRefused()
{
    Set text = ..RefusalOfReads("[{""name"":""OcuExpiredUnits"",""dimension"":""""},{""name"":""ocuX"",""dimension"":""""}]")
    Do $$$AssertTrue(text [ ..Fixed(), "a valid element then a bad name is refused with the fixed text: " _ text)
    Set text = ..RefusalOfReads("[{""name"":""OcuExpiredUnits"",""dimension"":""""},[]]")
    Do $$$AssertTrue(text [ ..Fixed(), "a valid element then an array is refused with the fixed text: " _ text)
}

Method TestTheGateAnswersAnEmptyReadWithoutSendingAnything()
{
    Set before = ##class(OcuDocket.Test.Api.KpiAreaTest).ReaderMessages()
    Do $$$AssertStatusOK(##class(OcuDocket.Product.KpiGate).Read([], .values), "the gate's read of no reads succeeds")
    Do $$$AssertEquals(values.%ToJSON(), "{}", "it answers an empty object")
    Do $$$AssertEquals(##class(OcuDocket.Test.Api.KpiAreaTest).ReaderMessages(), before, "and no request reached the KPI reader")
}

Method TestAValidReadThroughTheGateGivesTheValuesThatReadGives()
{
    Set reads = []
    Do reads.%Push({"name":"OcuExpiredUnits", "dimension":""})
    Do reads.%Push({"name":"OcuExpiredLots", "dimension":""})
    Do reads.%Push({"name":"OcuOrderedRevenue", "dimension":"Basket"})
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Read(reads, .direct), "Read succeeds")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.KpiGate).Read(reads, .gated), "the gate's read succeeds")
    Do $$$AssertEquals(gated.%ToJSON(), direct.%ToJSON(), "the gate gives the same values")
    Do $$$AssertEquals(..Refusal(..Valid()), "", "the running reader answers a valid read with no error")
}

/// A KpiReadRequest of one valid read.
ClassMethod Valid() As OcuDocket.Product.KpiReadRequest
{
    Set request = ##class(OcuDocket.Product.KpiReadRequest).%New()
    Set request.Reads = "[{""name"":""OcuExpiredUnits"",""dimension"":""""}]"
    Quit request
}

}
