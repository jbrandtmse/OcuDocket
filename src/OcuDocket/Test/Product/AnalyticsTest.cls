/// Pins OcuDocket.Ops.Installer.EnableAnalytics on an installed instance of the install tier (never on a development slot: it
/// changes the product's web application): with IRIS BI off for /csp/sc it turns it on and changes no other property of the
/// application, and with it on it changes nothing. The application is put back as the test found it.
Class OcuDocket.Test.Product.AnalyticsTest Extends %UnitTest.TestCase
{

Property Original As %String;

/// The properties of the application, in props.
ClassMethod Read(Output props)
{
    Set application = ##class(OcuDocket.Ops.Installer).#AnalyticsApplication
    New $Namespace
    Set $Namespace = "%SYS"
    Do ##class(Security.Applications).Get(application, .props)
}

/// Sets IRIS BI for the application to 0 or 1.
ClassMethod Set(value As %Boolean) As %Status
{
    Set application = ##class(OcuDocket.Ops.Installer).#AnalyticsApplication
    New $Namespace
    Set $Namespace = "%SYS"
    Set properties("DeepSeeEnabled") = value
    Quit ##class(Security.Applications).Modify(application, .properties)
}

/// The names of the properties of before whose value differs in after, or is missing there, and the properties after has
/// that before has not, comma separated, DeepSeeEnabled left out.
ClassMethod Differences(ByRef before, ByRef after) As %String
{
    Set names = "", name = ""
    For {
        Set name = $Order(before(name))
        Quit:(name = "")
        If (name '= "DeepSeeEnabled") && ($Get(after(name)) '= before(name)) Set names = names _ "," _ name
    }
    Set name = ""
    For {
        Set name = $Order(after(name))
        Quit:(name = "")
        If (name '= "DeepSeeEnabled") && '$Data(before(name)) Set names = names _ "," _ name
    }
    Quit names
}

Method OnBeforeAllTests() As %Status
{
    Do ..Read(.props)
    Set ..Original = +$Get(props("DeepSeeEnabled"))
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ..Set(..Original)
    Quit $$$OK
}

Method TestItTurnsBIOnAndChangesNoOtherProperty()
{
    Do $$$AssertStatusOK(..Set(0), "BI is turned off to begin with")
    Do ..Read(.before)
    Do $$$AssertEquals(+$Get(before("DeepSeeEnabled")), 0, "and it reads as off")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).EnableAnalytics(), "EnableAnalytics succeeds")
    Do ..Read(.after)
    Do $$$AssertEquals(+$Get(after("DeepSeeEnabled")), 1, "BI is on")
    Do $$$AssertEquals(..Differences(.before, .after), "", "and no other property of the application changed")
}

Method TestItChangesNothingWhenBIIsOn()
{
    Do $$$AssertStatusOK(..Set(1), "BI is turned on to begin with")
    Do ..Read(.before)
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).EnableAnalytics(), "EnableAnalytics succeeds")
    Do ..Read(.after)
    Do $$$AssertEquals(+$Get(after("DeepSeeEnabled")), 1, "BI stays on")
    Do $$$AssertEquals(..Differences(.before, .after), "", "and no property changed")
}

}
