/// Pins OcuDocket.Product.Kpis and OcuDocket.Ops.KpiDeclaration, and the hop that reads a KPI through the production
/// (OcuDocket.Product.KpiGate to OcuDocket.Product.KpiReader), on an installed instance of the install tier (never on a development
/// slot): the three test declarations of Test.Product.KpiFixture create raw definitions named as declared, and a second run leaves
/// them equal; Read gives the cube's own MDX values, unexpanded and for each member; a total that matches nothing reads 0 and a
/// read that the product answers with a 500 is a no-value answer, not an error; a definition that is not raw or has a bad name is
/// refused and sends nothing; a declaration with a bad name (its own or its total's), no measure, a dimension with one of its two
/// parts or a cube outside OcuDocket.BI is refused with a message that names its class; a value below 1 keeps its leading zero; a
/// member's slug is lower case with one hyphen for each run of other characters; and the gate gives the values that Read gives.
/// The fixture is taken away again at the end.
Class OcuDocket.Test.Product.KpisTest Extends %UnitTest.TestCase
{

Parameter Probe = "OcuDocket.Test.Product.ZzKpiProbe";

Parameter OtherCube = "OcuDocket.Test.Product.ZzKpiOtherCube";

XData OtherCubeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.ProductInventory ]
    {
    XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
    {
    <cube xmlns="http://www.intersystems.com/deepsee" name="OcuZzKpiOther" displayName="OcuZzKpiOther" sourceClass="SC.Data.ProductInventory" owner="_SYSTEM" countMeasureName="LotCount" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
      <dimension name="Part" displayName="Part" hasAll="true" allCaption="All parts" allDisplayName="All parts">
        <hierarchy name="H1">
          <level name="Part" displayName="Part" sourceProperty="productId" />
        </hierarchy>
      </dimension>
    </cube>
    }
    }
}

XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.KpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KpiName = "@KPI@";
    Parameter CubeName = "@CUBE@";
    Parameter Measure = "@MEASURE@";
    Parameter DimensionName = "@DIM@";
    Parameter DimensionLevel = "@LEVEL@";
    Parameter TotalKpiName = "@TOTAL@";
    Parameter CatalogKeys = "zzkpi.lots";
    }
}

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketKpisSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketKpisSteps = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = "0 1"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.KpiFixture).Load(), "the KPI fixture loads")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Probe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#OtherCube)
    If ##class(%DeepSee.Utils).%CubeExists("OcuZzKpiOther") Do ##class(%DeepSee.Utils).%KillCube("OcuZzKpiOther")
    For name = "OcuZzKpiBad", "OcuZzKpiPercent", "OcuZzKpiProbe", "OcuBad1", "OcuBad2" {
        Do ##class(OcuDocket.Product.Kpis).Remove(name)
    }
    Do ##class(OcuDocket.Test.Product.KpiFixture).Unload()
    If $Data(^||OcuDocketKpisSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketKpisSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketKpisSteps
    Quit $$$OK
}

/// The product's definition of the KPI, as the KPI definition call answers it, or empty when there is none.
ClassMethod Definition(name As %String) As %DynamicObject
{
    Set sc = ##class(OcuDocket.Product.Kpis).Get(name, .reply)
    Quit $Select($$$ISOK(sc): reply, 1: "")
}

/// A probe declaration with the KPI name, cube, measure, optional dimension and optional total, compiled at run time. The status
/// of its Apply, with the probe removed.
ClassMethod ProbeApply(kpi As %String, cube As %String, measure As %String, dimension As %String = "", level As %String = "", total As %String = "") As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set text = $ClassMethod(fixture, "Source", $ClassName(), "ProbeSource", ..#Probe, "", "1")
    Set text = $Replace($Replace($Replace(text, "@KPI@", kpi), "@CUBE@", cube), "@MEASURE@", measure)
    Set text = $Replace($Replace($Replace(text, "@DIM@", dimension), "@LEVEL@", level), "@TOTAL@", total)
    Set sc = $ClassMethod(fixture, "Create", ..#Probe, text)
    If $$$ISOK(sc) Set sc = $ClassMethod(..#Probe, "Apply")
    Do $ClassMethod(fixture, "Remove", ..#Probe)
    Quit sc
}

Method TestEveryDefinitionIsRawAndNamedAsDeclared()
{
    Set names = $Parameter("OcuDocket.Test.Product.KpiFixture", "KpiNames")
    For i = 1:1:$Length(names, ",") {
        Set name = $Piece(names, ",", i)
        Set definition = ..Definition(name)
        Do $$$AssertTrue($IsObject(definition), name _ " exists in the product")
        If $IsObject(definition) {
            Do $$$AssertEquals(definition.name, name, name _ " is named as declared")
            Do $$$AssertEquals(definition.deepseeKpiSpec.valueType, "raw", name _ " is raw")
            Do $$$AssertEquals(definition.deepseeKpiSpec.cube, "OcuZzKpi", name _ " reads the test cube")
        }
    }
}

Method TestASecondApplyLeavesTheDefinitionsEqual()
{
    Set names = $Parameter("OcuDocket.Test.Product.KpiFixture", "KpiNames")
    For i = 1:1:$Length(names, ",") {
        Set before(i) = ..Definition($Piece(names, ",", i)).%ToJSON()
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.KpiFixture).ApplyAll(), "the declarations apply a second time")
    For i = 1:1:$Length(names, ",") {
        Do $$$AssertEquals(..Definition($Piece(names, ",", i)).%ToJSON(), before(i), $Piece(names, ",", i) _ " is equal after the second run")
    }
}

Method TestTheShareDefinitionsCarryTheirConditionsAndTheDimension()
{
    Set share = ..Definition("OcuZzKpiShare")
    Do $$$AssertEquals(share.deepseeKpiSpec.kpiConditions.%Get(0), $Parameter("OcuDocket.Test.Product.KpiFixture", "PartFilter"), "the count has its condition")
    Do $$$AssertEquals(share.deepseeKpiSpec.kpiDimensions.%Get(0).name, "part", "and the dimension")
    Set all = ..Definition("OcuZzKpiAll")
    Do $$$AssertEquals(all.deepseeKpiSpec.%IsDefined("kpiConditions"), 0, "the total has no condition")
    Do $$$AssertEquals(all.deepseeKpiSpec.kpiDimensions.%Get(0).name, "part", "and the same dimension")
}

Method TestReadGivesTheCubesValuesAndTheMembers()
{
    Set fixture = "OcuDocket.Test.Product.KpiFixture"
    Set sc = ##class(OcuDocket.Product.Kpis).Read([{"name":"OcuZzKpiLots", "dimension":""}, {"name":"OcuZzKpiLots", "dimension":"part"}, {"name":"OcuZzKpiShare", "dimension":""}], .values)
    Do $$$AssertStatusOK(sc, "the reads succeed")
    Set one = values.%Get("OcuZzKpiLots|")
    Do $$$AssertEquals(one.%Size(), 1, "an unexpanded read has one value")
    Do $$$AssertEquals(one.%Get(0).value, $ClassMethod(fixture, "MdxValue"), "it is the cube's value")
    Set members = values.%Get("OcuZzKpiLots|part")
    Set parts = $ClassMethod(fixture, "Parts")
    Do $$$AssertEquals(members.%Size(), parts.%Size(), "an expanded read has a value for each part")
    For i = 0:1:parts.%Size() - 1 {
        Do $$$AssertEquals(members.%Get(i).label, parts.%Get(i), "member " _ i _ " is " _ parts.%Get(i))
        Do $$$AssertEquals(members.%Get(i).value, $ClassMethod(fixture, "MdxValue", "LotCount", $ClassMethod(fixture, "PartFilter", parts.%Get(i))), "and its value is the cube's")
    }
    Do $$$AssertEquals(values.%Get("OcuZzKpiShare|").%Get(0).value, $ClassMethod(fixture, "MdxValue", "LotCount", $Parameter(fixture, "PartFilter")), "a KPI with a condition reads the cube with it")
}

Method TestATotalThatMatchesNothingReadsZeroAndTheShareHasNoValue()
{
    Set sc = ##class(OcuDocket.Product.Kpis).Read([{"name":"OcuZzKpiNothing", "dimension":""}], .values)
    Do $$$AssertStatusOK(sc, "reading a total that matches nothing is not an error")
    Do $$$AssertEquals(values.%Get("OcuZzKpiNothing|").%Get(0).value, "0", "it reads 0")
    Set none = $Parameter("OcuDocket.Test.Product.KpiFixture", "None")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Read($ClassMethod(none, "Reads"), .values), "the share's reads succeed")
    Set kpi = $ClassMethod(none, "Answer", values, ##class(OcuDocket.Core.Context).Recorded())
    Do $$$AssertEquals(kpi.figure.text, ##class(OcuDocket.Text.Renderer).Render("kpis.share.no-value"), "the figure is the catalog's no-value text")
    Do $$$AssertEquals(kpi.figure.value, "", "with no value")
}

Method TestAReadThatTheProductAnswersWith500IsNoValueAndNotAnError()
{
    Set spec = {"cube":"OcuNoSuchCube", "kpiMeasure":"LotCount", "valueType":"raw"}
    Set definition = {"name":"OcuZzKpiBad", "label":"Bad", "description":"A KPI over no cube", "type":"DeepSee", "deepseeKpiSpec":(spec)}
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Define(definition), "the KPI over no cube is defined")
    Set sc = ##class(OcuDocket.Product.Kpis).Read([{"name":"OcuZzKpiBad", "dimension":""}, {"name":"OcuZzKpiLots", "dimension":""}], .values)
    Do $$$AssertStatusOK(sc, "the read of a KPI that the product answers 500 for is not an error")
    Do $$$AssertEquals(values.%Get("OcuZzKpiBad|").noValue, 1, "it is a no-value answer")
    Do $$$AssertEquals(values.%Get("OcuZzKpiLots|").%Get(0).value, ##class(OcuDocket.Test.Product.KpiFixture).MdxValue(), "and the other read is answered")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Remove("OcuZzKpiBad"), "the KPI is removed")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Remove("OcuZzKpiBad"), "and a second removal of a missing KPI is not an error")
    Do $$$AssertNotTrue($IsObject(..Definition("OcuZzKpiBad")), "it is gone")
}

Method TestANonRawDefinitionAndABadNameAreRefusedAndNothingIsSent()
{
    Set spec = {"cube":"OcuZzKpi", "kpiMeasure":"LotCount", "valueType":"percentage"}
    Set sc = ##class(OcuDocket.Product.Kpis).Define({"name":"OcuZzKpiPercent", "label":"x", "description":"x", "type":"DeepSee", "deepseeKpiSpec":(spec)})
    Do $$$AssertStatusNotOK(sc, "a percentage definition is refused")
    Do $$$AssertNotTrue($IsObject(..Definition("OcuZzKpiPercent")), "and nothing is created")
    Set spec = {"cube":"OcuZzKpi", "kpiMeasure":"LotCount", "valueType":"raw"}
    Set sc = ##class(OcuDocket.Product.Kpis).Define({"name":"Plain1", "label":"x", "description":"x", "type":"DeepSee", "deepseeKpiSpec":(spec)})
    Do $$$AssertStatusNotOK(sc, "a name that is not Ocu and letters is refused")
    Do $$$AssertNotTrue($IsObject(..Definition("Plain1")), "and nothing is created")
    Set text = $SYSTEM.Status.GetErrorText(##class(OcuDocket.Product.Kpis).Get("", .reply))
    Do $$$AssertTrue(text [ "not Ocu and letters", "a definition of no name is refused before anything is sent, so the definitions collection is never read: " _ text)
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.Kpis).Remove("Plain1"), "a removal of such a name is refused")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.Kpis).Remove(""), "and so is a removal of no name")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.Kpis).Read([{"name":"Plain1", "dimension":""}], .values), "a read of such a name is refused")
    Do $$$AssertEquals(values, "", "with no values")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Product.Kpis).Read([{"name":"OcuZzKpiLots", "dimension":"a&b"}], .values), "and so is a read of such a dimension")
}

Method TestADeclarationThatIsWrongIsRefusedNamingItsClassAndOneThatIsRightIsApplied()
{
    Set probe = ..#Probe
    Set text = $SYSTEM.Status.GetErrorText(..ProbeApply("OcuBad1", "OcuZzKpi", "LotCount"))
    Do $$$AssertTrue(text [ probe, "a bad name is refused naming the class: " _ text)
    Do $$$AssertTrue(text [ "not Ocu and letters", "and saying why")
    Set text = $SYSTEM.Status.GetErrorText(..ProbeApply("OcuZzKpiProbe", "OcuZzKpi", "LotCount", "bad dim", "[Part].[H1].[Part]"))
    Do $$$AssertTrue((text [ probe) && (text [ "not letters and digits"), "a dimension name that is not letters and digits is refused naming the class: " _ text)
    Set text = $SYSTEM.Status.GetErrorText(..ProbeApply("OcuZzKpiProbe", "OcuZzKpi", "LotCount", "part", ""))
    Do $$$AssertTrue((text [ probe) && (text [ "a name or a level but not both"), "a dimension with a name and no level is refused naming the class: " _ text)
    Set text = $SYSTEM.Status.GetErrorText(..ProbeApply("OcuZzKpiProbe", "OcuZzKpi", "LotCount", "", "", "OcuBad2"))
    Do $$$AssertTrue((text [ probe) && (text [ "OcuBad2") && (text [ "not Ocu and letters"), "a total whose name is not Ocu and letters is refused naming the class: " _ text)
    Set text = $SYSTEM.Status.GetErrorText(..ProbeApply("OcuZzKpiProbe", "OcuZzKpi", ""))
    Do $$$AssertTrue((text [ probe) && (text [ "declares no measure"), "no measure is refused naming the class: " _ text)
    Set text = $SYSTEM.Status.GetErrorText(..ProbeApply("OcuZzKpiProbe", "OcuNoSuchCube", "LotCount"))
    Do $$$AssertTrue((text [ probe) && (text [ "not a cube of OcuDocket.BI"), "a cube that does not exist is refused: " _ text)
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#OtherCube, $ClassMethod(fixture, "Source", $ClassName(), "OtherCubeSource", ..#OtherCube, "", "0")), "a cube outside OcuDocket.BI compiles")
    Do $$$AssertTrue(##class(%DeepSee.Utils).%CubeExists("OcuZzKpiOther"), "and exists")
    Set text = $SYSTEM.Status.GetErrorText(..ProbeApply("OcuZzKpiProbe", "OcuZzKpiOther", "LotCount"))
    Do $$$AssertTrue((text [ probe) && (text [ "not a cube of OcuDocket.BI"), "a cube outside OcuDocket.BI is refused naming the class: " _ text)
    Do $$$AssertNotTrue($IsObject(..Definition("OcuBad1")) || $IsObject(..Definition("OcuZzKpiProbe")), "none of them created a definition")
    Do $$$AssertStatusOK(..ProbeApply("OcuZzKpiProbe", "OcuZzKpi", "LotCount"), "a declaration over a cube of OcuDocket.BI is applied")
    Set definition = ..Definition("OcuZzKpiProbe")
    Do $$$AssertTrue($IsObject(definition) && (definition.deepseeKpiSpec.valueType = "raw"), "and creates a raw definition")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Remove("OcuZzKpiProbe"), "which is removed again")
}

Method TestAValueBelowOneKeepsItsLeadingZero()
{
    Set reply = {"values":[{"label":"a", "value":0.5}, {"label":"b", "value":-0.25}, {"label":"c", "value":12}, {"label":"d", "value":1.5}]}
    Set entries = ##class(OcuDocket.Product.Kpis).Entries(reply)
    Set values = ""
    For i = 0:1:entries.%Size() - 1 {
        Set values = values _ $Select(i: ",", 1: "") _ entries.%Get(i).value
    }
    Do $$$AssertEquals(values, "0.5,-0.25,12,1.5", "each value is a decimal string the formatter takes")
    Do $$$AssertEquals(##class(OcuDocket.Text.Formatter).Number(##class(OcuDocket.Text.Formatter).Scaled(entries.%Get(0).value, 0)), "1", "and the formatter takes it")
}

Method TestASlugIsLowerCaseWithOneHyphenForEachRunOfOtherCharacters()
{
    Set class = "OcuDocket.Ops.KpiDeclaration"
    Do $$$AssertEquals($ClassMethod(class, "Slug", "ZzPart7"), "zzpart7", "letters and digits in lower case")
    Do $$$AssertEquals($ClassMethod(class, "Slug", "North / South"), "north-south", "a run of other characters is one hyphen")
    Do $$$AssertEquals($ClassMethod(class, "Slug", " A-12 "), "a-12", "with no hyphen at either end")
}

Method TestTheGateGivesTheValuesThatReadGives()
{
    Set reads = []
    Do reads.%Push({"name":"OcuZzKpiLots", "dimension":""})
    Do reads.%Push({"name":"OcuZzKpiLots", "dimension":"part"})
    Do reads.%Push({"name":"OcuZzKpiShare", "dimension":"part"})
    Do reads.%Push({"name":"OcuZzKpiNothing", "dimension":""})
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Read(reads, .direct), "Read succeeds")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.KpiGate).Read(reads, .gated), "the gate's read succeeds")
    Do $$$AssertEquals(gated.%ToJSON(), direct.%ToJSON(), "the gate gives the same values")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning($Parameter("OcuDocket.Ops.KpiReaderItem", "ItemName")), "the reader item runs")
}

}
