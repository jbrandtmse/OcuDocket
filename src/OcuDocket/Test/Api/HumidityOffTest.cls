/// Pins liveOff of GET /v1/humidity (OcuDocket.Api.Humidity.Payload): true, a JSON boolean, when the install recorded an empty
/// weather source (the feed is switched off and makes no call), false when a source is recorded. It reads the recorded value
/// ^OcuDocket.Config("weatherSource") through Config.WeatherSource(). The declaration is the humidity KPI of HumidityTest's
/// AbsentSource, whose cube class is not compiled, so the readings are null and no cube row or feed call is made; the install's
/// own record of the source is put back after each test. The call also shapes every listed or failed storm warning stored, which
/// needs step 1: with step 1 off and such a warning stored, it answers internal. So the class brings the instance to the state a
/// step 1 install leaves, the recorded storm warning listed (ReadingsFixture.StepOne, which also pauses the reconciler; Restore
/// puts the install's record back when the class ends), and each test sets the steps it runs under (Steps) and puts the recorded
/// step list back; each test checks that its call shaped that warning. It runs only where an install has ended. STACK ONLY, NEVER
/// A DEVELOPMENT SLOT: it runs the install's declarations and changes the step record.
Class OcuDocket.Test.Api.HumidityOffTest Extends %UnitTest.TestCase
{

/// The test declaration: the humidity KPI whose cube class is not compiled.
Parameter Declaration = "OcuDocket.Test.Api.ZzHumidityOff";

/// An address that no weather source answers.
Parameter Address = "https://weather-source.invalid";

/// The steps the tests run under: the humidity area (1), which shapes a stored warning.
Parameter Steps = "0 1";

Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Quit $ClassMethod(fixture, "Create", ..#Declaration, $ClassMethod(fixture, "Source", "OcuDocket.Test.Api.HumidityTest", "AbsentSource", ..#Declaration, "", "1"))
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Declaration)
    Quit ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
}

Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketTest("weatherSource"), ^||OcuDocketTest("steps")
    If $Data(^OcuDocket.Config("weatherSource"))#2 Set ^||OcuDocketTest("weatherSource") = ^OcuDocket.Config("weatherSource")
    If $Data(^OcuDocket.Config("steps"))#2 Set ^||OcuDocketTest("steps") = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = ..#Steps
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If $Data(^||OcuDocketTest("weatherSource"))#2 {
        Set ^OcuDocket.Config("weatherSource") = ^||OcuDocketTest("weatherSource")
    } Else {
        Kill ^OcuDocket.Config("weatherSource")
    }
    If $Data(^||OcuDocketTest("steps"))#2 {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketTest("steps")
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketTest("weatherSource"), ^||OcuDocketTest("steps")
    Quit $$$OK
}

Method TestAnEmptyRecordedSourceSwitchesTheLiveFeedOff()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("weatherSource") = ""
    Set data = ##class(OcuDocket.Api.Humidity).Payload(..#Declaration)
    Do $$$AssertTrue(data.warnings.%Size() > 0, "the call shaped the stored storm warning")
    Do $$$AssertEquals(data.%GetTypeOf("liveOff"), "boolean", "liveOff is a JSON boolean")
    Do $$$AssertEquals(data.liveOff, 1, "an empty source: the feed is off")
    Do $$$AssertEquals(data.%GetTypeOf("live"), "null", "live is null")
}

Method TestARecordedSourceLeavesTheLiveFeedOn()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("weatherSource") = ..#Address
    Set data = ##class(OcuDocket.Api.Humidity).Payload(..#Declaration)
    Do $$$AssertTrue(data.warnings.%Size() > 0, "the call shaped the stored storm warning")
    Do $$$AssertEquals(data.%GetTypeOf("liveOff"), "boolean", "liveOff is a JSON boolean")
    Do $$$AssertEquals(data.liveOff, 0, "a source is set: the feed is not off")
    Do $$$AssertEquals(data.%GetTypeOf("live"), "null", "live is null")
}

}
