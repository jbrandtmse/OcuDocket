/// The setup that the warehouse KPI tests share (InventoryTest, SalesAndShipmentsTest, ShippableStockTest), not a test: before the tests it switches
/// the steps of the Steps parameter on ("0 1"; a subclass that tests a later step sets its own), applies the loaded declarations
/// (Test.BI.DeclaredKpis.Ready) and keeps the as-of date that the install recorded (Home); after each test it puts the as-of
/// record back; after all of them it takes away the definitions that Ready created and puts the step list back as it was.
Class OcuDocket.Test.BI.StepOneCase Extends %UnitTest.TestCase
{

/// The step list that the tests run with. A subclass that tests a later step sets its own.
Parameter Steps = "0 1";

/// The two as-of dates of the reference files.
Parameter Friday = "2026-12-11";

Parameter Monday = "2026-12-14";

/// The as-of date that the install recorded, before the tests.
Property Home As %String;

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketStepOneSteps, ^||OcuDocketStepOneAsOf
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketStepOneSteps = ^OcuDocket.Config("steps")
    If $Data(^OcuDocket.Config("asOf")) Set ^||OcuDocketStepOneAsOf = ^OcuDocket.Config("asOf")
    Set ^OcuDocket.Config("steps") = ..#Steps
    Set ..Home = ##class(OcuDocket.Core.Config).AsOf()
    Quit ##class(OcuDocket.Test.BI.DeclaredKpis).Ready()
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.BI.DeclaredKpis).Unready()
    Do ..PutBackAsOf()
    If $Data(^||OcuDocketStepOneSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketStepOneSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketStepOneSteps
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ..PutBackAsOf()
    Quit $$$OK
}

/// The as-of record of the install as it was.
Method PutBackAsOf()
{
    If $Data(^||OcuDocketStepOneAsOf) {
        Set ^OcuDocket.Config("asOf") = ^||OcuDocketStepOneAsOf
    } Else {
        Kill ^OcuDocket.Config("asOf")
    }
}

/// The reference date that is not the install's own.
Method Other() As %String
{
    Quit $Select(..Home = ..#Monday: ..#Friday, 1: ..#Monday)
}

}
