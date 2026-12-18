/// Pins that the two dataset readers agree (AD-21): the rules core gives the same rows and the same figures over the CSV files of
/// the installed dataset and over the instance's tables, for every cell the engine reads (the demand forecast, the bill of
/// materials, the sales order line quantity, the purchase orders, the purchase order line each supply shipment line ships and the
/// sales shipments too, and the purchase order's placed date, which step 3's order lead time reads) and every figure of the
/// step-1-engine, step-2a-engine and step-3-engine files of every as-of date, the need figures and the supply figures of step 2a
/// and the step 3 figures (the order lead time, the supplier choice, short today and the order-by dates) among them, each
/// compared exactly. It needs an instance that holds the Python packages and the
/// dataset, so it runs on the stacks of the install tier (ci/tier.sh 2) and never on a development slot.
Class OcuDocket.Test.Rules.ReadersTest Extends %UnitTest.TestCase
{

/// The first differences, as one text for a failure message.
ClassMethod Sample(differences As %DynamicArray) As %String
{
    Set text = ""
    For i = 0:1:2 {
        If i < differences.%Size() Set text = text _ $Select(text = "": "", 1: " | ") _ differences.%Get(i)
    }
    Quit text
}

Method TestBothReadersGiveTheSameFiguresAndCells()
{
    Set dataset = ##class(OcuDocket.Core.Config).Dataset()
    Set args = []
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(dataset))
    Do args.%Push(##class(OcuDocket.Product.Dataset).FilesFolder(dataset))
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(dataset)
    Set status = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.agreement:differences", args, .result)
    Do $$$AssertStatusOK(status, "the agreement check runs over the instance's tables and the dataset's files")
    If $$$ISERR(status) Quit
    Do $$$AssertEquals(result.differences.%Size(), 0, "the readers agree: " _ ..Sample(result.differences))
    Do $$$AssertTrue(result.compared > 0, "cells and figures were compared")
    Do $$$AssertTrue(result.dates.%Size() >= 2, "the engine figures of at least two as-of dates were compared")
    Set stepTwoA = result.engines."step-2a-engine"
    Do $$$AssertEquals(stepTwoA.%Size(), 2, "the step 2a figures of two as-of dates were compared")
    Do $$$AssertEquals(stepTwoA.%Get(0) _ " " _ stepTwoA.%Get(1), "2026-12-11 2026-12-14", "the step 2a figures of both dates were compared")
    Set stepThree = result.engines."step-3-engine"
    Do $$$AssertEquals(stepThree.%Size(), 2, "the step 3 figures of two as-of dates were compared")
    Do $$$AssertEquals(stepThree.%Get(0) _ " " _ stepThree.%Get(1), "2026-12-11 2026-12-14", "the step 3 figures of both dates were compared")
}

}
