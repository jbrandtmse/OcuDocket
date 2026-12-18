/// Pins OcuDocket.Core.Subclasses.ByPrefix, Loaded and their step filter, with catalogs made at run time: one of step 0, one of
/// back-test, one with no step. The recorded steps switch the second on; the third is never found. Each test starts with
/// only step 0 recorded, so neither the instance's release/steps nor OCUDOCKET_STEPS reaches it, and the install-time record
/// ^OcuDocket.Config is put back as it was after each test.
Class OcuDocket.Test.Core.SubclassesTest Extends %UnitTest.TestCase
{

XData CatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "@PREFIX@";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
        {
            "@PREFIX@.probe.name": "Probe"
        }
    }
    }
}

XData NoStepSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "@PREFIX@";
    XData Entries [ MimeType = application/json ]
    {
        {
            "@PREFIX@.probe.name": "Probe"
        }
    }
    }
}

Parameter OnClass = "OcuDocket.Test.Core.ProbeStepZero";

Parameter LaterClass = "OcuDocket.Test.Core.ProbeStepBackTest";

Parameter NoStepClass = "OcuDocket.Test.Core.ProbeStepNone";

Parameter Base = "OcuDocket.Text.Catalog";

/// Makes the catalog class from the named XData of this class, with the prefix and the step.
Method Make(name As %String, xdata As %String, prefix As %String, step As %String = "0") As %Status
{
    Quit ##class(OcuDocket.Test.Core.ClassFixture).Create(name, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), xdata, name, prefix, step))
}

Method OnBeforeAllTests() As %Status
{
    Do $$$AssertStatusOK(..Make(..#OnClass, "CatalogSource", "test-step-on", "0"), "the step 0 catalog compiles")
    Do $$$AssertStatusOK(..Make(..#LaterClass, "CatalogSource", "test-step-later", "back-test"), "the back-test catalog compiles")
    Do $$$AssertStatusOK(..Make(..#NoStepClass, "NoStepSource", "test-step-none"), "the catalog with no step compiles")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#OnClass)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#LaterClass)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#NoStepClass)
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSaved
    Merge ^||OcuDocketSaved = ^OcuDocket.Config
    Set ^OcuDocket.Config("steps") = "0"
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketSaved
    Kill ^||OcuDocketSaved
    Quit $$$OK
}

Method TestAClassOfAStepThatIsOnIsFound()
{
    Set found = ##class(OcuDocket.Core.Subclasses).ByPrefix(..#Base)
    Do $$$AssertEquals(found.%Get("test-step-on"), ..#OnClass, "the step 0 class is found by its prefix")
}

Method TestAClassOfAStepThatIsOffIsNotFoundUntilTheStepIsRecorded()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix(..#Base).%Get("test-step-later"), "", "back-test is off: its class is not found")
    Set ^OcuDocket.Config("steps") = "0 back-test"
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix(..#Base).%Get("test-step-later"), ..#LaterClass, "with back-test recorded, its class is found")
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix(..#Base).%Get("test-step-on"), ..#OnClass, "and the step 0 class still is")
}

Method TestAClassWithNoStepIsNeverFound()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix(..#Base).%Get("test-step-none"), "", "an empty step is off")
    Set ^OcuDocket.Config("steps") = "0 1 2a health-view second-dataset 3 soft-goods back-test"
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix(..#Base).%Get("test-step-none"), "", "even with every step on")
}

Method TestAClassWhoseStepIsOffDoesNotHoldItsPrefix()
{
    Set name = "OcuDocket.Test.Core.ProbeStepZzLate"
    Do $$$AssertStatusOK(..Make(name, "CatalogSource", "test-step-later", "0"), "a step 0 class of the same prefix compiles")
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix(..#Base).%Get("test-step-later"), name, "the class that is on keeps the prefix, though the off class sorts first")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
}

Method TestLoadedListsTheClassesOfAStepThatIsOnByName()
{
    Set names = ##class(OcuDocket.Core.Subclasses).Loaded(..#Base)
    Do $$$AssertTrue(..Position(names, ..#OnClass) > 0, "the step 0 class is loaded")
    Do $$$AssertEquals(..Position(names, ..#LaterClass), 0, "the back-test class is not loaded while that step is off")
    Do $$$AssertEquals(..Position(names, ..#NoStepClass), 0, "a class with no step is never loaded")
    Set ^OcuDocket.Config("steps") = "0 back-test"
    Set names = ##class(OcuDocket.Core.Subclasses).Loaded(..#Base)
    Set later = ..Position(names, ..#LaterClass), on = ..Position(names, ..#OnClass)
    Do $$$AssertTrue(later > 0, "with back-test recorded, the back-test class is loaded")
    Do $$$AssertTrue(later < on, "the classes come in the order of their names (ProbeStepBackTest before ProbeStepZero)")
    Set sorted = 1, previous = ""
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If (previous '= "") && (previous ]] name) Set sorted = 0
        Set previous = name
    }
    Do $$$AssertTrue(sorted, "the whole list is sorted by class name")
}

/// The place of the class name in the array of names, 0 when it is not there.
ClassMethod Position(names As %DynamicArray, name As %String) As %Integer
{
    Set position = 0
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .value) {
        If value = name Set position = index + 1
    }
    Quit position
}

}
