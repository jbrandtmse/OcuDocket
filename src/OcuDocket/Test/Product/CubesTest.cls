/// Pins OcuDocket.Product.Cubes and OcuDocket.Ops.CubeDeclaration on an installed instance of the install tier: a probe cube over
/// the product's lots, declared at run time, lets the service account select its listing table; Build fills the fact table with
/// one row for each source row, by the one full build method. The probe cube class and its declaration are removed again.
Class OcuDocket.Test.Product.CubesTest Extends %UnitTest.TestCase
{

XData CubeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.ProductInventory ]
    {
    XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
    {
    <cube xmlns="http://www.intersystems.com/deepsee" name="OcuZzCube" displayName="OcuZzCube" sourceClass="SC.Data.ProductInventory" owner="_SYSTEM" countMeasureName="LotCount" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
      <dimension name="Part" displayName="Part" hasAll="true" allCaption="All parts" allDisplayName="All parts">
        <hierarchy name="H1">
          <level name="Part" displayName="Part" sourceProperty="productId" />
        </hierarchy>
      </dimension>
      <measure name="Quantity" displayName="Quantity" sourceProperty="quantity" aggregate="SUM" />
      <listing name="Lots" displayName="Lots" fieldList="uid,productId,quantity" />
    </cube>
    }
    }
}

XData DeclarationSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CubeDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter CubeClass = "OcuDocket.Test.Product.ZzCube";
    }
}

Parameter Cube = "OcuDocket.Test.Product.ZzCube";

Parameter Declaration = "OcuDocket.Test.Product.ZzCubeDeclaration";

Parameter CubeName = "OcuZzCube";

Method OnBeforeAllTests() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#Cube, $ClassMethod(fixture, "Source", $ClassName(), "CubeSource", ..#Cube, "", "0")), "the probe cube compiles")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#Declaration, $ClassMethod(fixture, "Source", $ClassName(), "DeclarationSource", ..#Declaration, "", "0")), "the probe declaration compiles")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Declaration)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Cube)
    Quit $$$OK
}

/// The schema of the cube class's tables: the class name with an underscore for each dot.
ClassMethod Schema() As %String
{
    Quit $Translate(..#Cube, ".", "_")
}

ClassMethod Count(table As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM " _ table)
    Do result.%Next()
    Quit +result.n
}

Method TestTheDeclarationLetsTheServiceAccountSelectTheListing()
{
    Do ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    Set table = ..Schema() _ ".Listing"
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "the declaration applies")
    Do $$$AssertTrue($SYSTEM.SQL.Security.CheckPrivilege(user, 1, table, "s"), "the service account may select from " _ table)
    Do $$$AssertStatusOK($ClassMethod(..#Declaration, "Apply"), "a second run passes")
}

Method TestBuildFillsTheFactTableWithTheSourceRows()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Cubes).Build(..#CubeName), "Build is a full build and ends in OK")
    Set facts = ..Count(..Schema() _ ".Fact")
    Do $$$AssertTrue(facts > 0, "the fact table holds rows")
    Do $$$AssertEquals(facts, ..Count("SC_Data.ProductInventory"), "one for each source row")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Cubes).Build(..#CubeName), "a second build passes")
    Do $$$AssertEquals(..Count(..Schema() _ ".Fact"), facts, "with the same rows")
}

}
