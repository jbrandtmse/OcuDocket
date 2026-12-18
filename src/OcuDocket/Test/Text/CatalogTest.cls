/// Pins OcuDocket.Text.Catalog and the renderer's search for a catalog by its prefix: a test catalog is created at run
/// time, found by its prefix, rendered, and no longer found after it is deleted. The two shipped catalogs hold the entries
/// the contract and the screen need: the four fixed shell strings spelled exactly, and a sentence for each code of the
/// list. Only wording marked Fixed and the two messages the spec's matrix quotes are compared word for word (AD-22).
Class OcuDocket.Test.Text.CatalogTest Extends %UnitTest.TestCase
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
            "@PREFIX@.greeting.hello": "Hello {name}, welcome",
            "@PREFIX@.greeting.review": {"text": "A dashboard for {name}", "allow": ["dashboard"]}
        }
    }
    }
}

Parameter TestClass = "OcuDocket.Test.Text.ProbeCatalog";

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#TestClass)
    Quit $$$OK
}

Method TestACatalogMadeAtRunTimeIsFoundByItsPrefix()
{
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(..#TestClass, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "CatalogSource", ..#TestClass, "test-catalog"))
    Do $$$AssertStatusOK(status, "the test catalog compiles")
    Set entries = $ClassMethod(..#TestClass, "Entries")
    Do $$$AssertEquals(entries.%Get("test-catalog.greeting.hello"), "Hello {name}, welcome", "Entries holds the class's own entries")
    Do $$$AssertEquals(entries.%Get("test-catalog.greeting.review").allow.%Get(0), "dashboard", "an entry may carry an allow list")
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Text.Catalog").%Get("test-catalog"), ..#TestClass, "the subclass query finds it by prefix")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Render("test-catalog.greeting.hello", {"name":"Sam"}), "Hello Sam, welcome", "the renderer fills its placeholder")
    Do $$$AssertEquals(##class(OcuDocket.Text.Renderer).Render("test-catalog.greeting.review", {"name":"Sam"}), "A dashboard for Sam", "an entry with an allow list renders its text")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#TestClass)
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Text.Catalog").%Get("test-catalog"), "", "after it is deleted its prefix is not found")
    Set refused = 0
    Try {
        Do ##class(OcuDocket.Text.Renderer).Render("test-catalog.greeting.hello", {"name":"Sam"})
    } Catch {
        Set refused = 1
    }
    Do $$$AssertTrue(refused, "and its keys are refused")
}

Method TestACatalogWhoseStepIsOffIsNotFound()
{
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(..#TestClass, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "CatalogSource", ..#TestClass, "test-catalog", "back-test"))
    Do $$$AssertStatusOK(status, "a catalog of a step that is off compiles")
    Set recorded = $Data(^OcuDocket.Config("steps"), saved)
    Set ^OcuDocket.Config("steps") = "0"
    Do $$$AssertEquals(##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Text.Catalog").%Get("test-catalog"), "", "the subclass query does not find it")
    Set refused = 0
    Try {
        Do ##class(OcuDocket.Text.Renderer).Render("test-catalog.greeting.hello", {"name":"Sam"})
    } Catch {
        Set refused = 1
    }
    Do $$$AssertTrue(refused, "and its keys are refused")
    If recorded Set ^OcuDocket.Config("steps") = saved
    If 'recorded Kill ^OcuDocket.Config("steps")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#TestClass)
}

Method TestTheShippedCatalogsHoldTheirEntries()
{
    Set common = ##class(OcuDocket.Text.Common).Entries()
    Do $$$AssertEquals(common.%Get("common.error.not-found"), "OcuDocket has no such call or item.", "common.error.not-found")
    Do $$$AssertEquals(common.%Get("common.error.internal"), "OcuDocket could not load or do that.", "common.error.internal")
    For key = "common.error.not-open", "common.error.changes-stopped", "common.error.not-ready" {
        Do $$$AssertEquals(common.%GetTypeOf(key), "string", key _ " is a sentence")
        Do $$$AssertTrue($Length(common.%Get(key)) > 0, key _ " is not empty")
    }
    Set shell = ##class(OcuDocket.Text.Shell).Entries()
    Do $$$AssertEquals(shell.%Get("shell.header.as-of"), "Data as of {date}", "shell.header.as-of")
    Do $$$AssertEquals(shell.%Get("shell.failure.try-again"), "Try again", "shell.failure.try-again")
    Do $$$AssertEquals(shell.%Get("shell.sign-in.enter-demo"), "Enter the demo", "shell.sign-in.enter-demo")
    Do $$$AssertEquals(shell.%Get("shell.demo.visitor-name"), "Demo visitor", "shell.demo.visitor-name")
}

}
