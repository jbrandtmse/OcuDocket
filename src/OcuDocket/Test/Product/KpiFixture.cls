/// A test helper, not a test: the KPIs of the KPI tests and of ci/tier2/kpis.test.sh. Load compiles a test cube of OcuDocket.BI
/// over the product's lots, a catalog and three KPI declarations, applies the declarations (the product then holds their raw KPI
/// definitions), builds the cube, and writes the README file of the test owner (expected/supplied/2026-12-11/zz-kpi.json) from the
/// cube's own MDX answers, with one value changed so that one row differs. Unload takes all of it away again. No figure is
/// written in this source: every one comes from the cube. Declared, which Load calls first and which every test that reads the
/// Kpi area with step 1 on calls, applies the loaded real cube and KPI declarations and builds their cubes; Unload leaves that.
///
/// The three declarations are a share of the lots of one part over all lots, with the lots of each part as its rows (task 901,
/// grid place 10), a count of lots with a row for each part (task 902, grid place 20), and a share whose total matches no lot
/// (no task, grid place 30).
Class OcuDocket.Test.Product.KpiFixture Extends %RegisteredObject
{

Parameter Cube = "OcuDocket.BI.ZzKpiCube";

Parameter CubeName = "OcuZzKpi";

Parameter Catalog = "OcuDocket.Test.Product.ZzKpiCatalog";

Parameter Lots = "OcuDocket.Test.Product.ZzKpiLots";

Parameter Share = "OcuDocket.Test.Product.ZzKpiShare";

Parameter None = "OcuDocket.Test.Product.ZzKpiNone";

/// The KPI names of the three declarations and the two totals.
Parameter KpiNames = "OcuZzKpiLots,OcuZzKpiShare,OcuZzKpiAll,OcuZzKpiNone,OcuZzKpiNothing";

/// The owner of the test README file.
Parameter Owner = "zz-kpi";

/// The tasks of the share declaration and of the count declaration (the Task parameter of ShareSource and LotsSource). They are far
/// from the tasks that a real declaration has, so that the fixture's rows never mix with a real task's.
Parameter ShareTask = 901;

Parameter LotsTask = 902;

/// The part that the share counts, as the filter of the cube's Part level.
Parameter PartFilter = "[Part].[H1].[Part].&[PART002]";

XData CubeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.ProductInventory ]
    {
    XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
    {
    <cube xmlns="http://www.intersystems.com/deepsee" name="OcuZzKpi" displayName="OcuZzKpi" sourceClass="SC.Data.ProductInventory" owner="_SYSTEM" countMeasureName="LotCount" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
      <dimension name="Part" displayName="Part" hasAll="true" allCaption="All parts" allDisplayName="All parts">
        <hierarchy name="H1">
          <level name="Part" displayName="Part" sourceProperty="productId" />
        </hierarchy>
      </dimension>
      <measure name="Quantity" displayName="Quantity" sourceProperty="quantity" aggregate="SUM" />
    </cube>
    }
    }
}

XData CatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zzkpi";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zzkpi.lots.name": "Lots in the test cube",
        "zzkpi.lots.units": "lots",
        "zzkpi.lots.counted": "Every lot of the test cube",
        "zzkpi.lots.against": "Nothing, it is a count",
        "zzkpi.lots.left-out": "Nothing is left out",
        "zzkpi.share.name": "Share of the test part",
        "zzkpi.share.units": "of the lots",
        "zzkpi.share.line": "The test minimum is {minimum-days} days.",
        "zzkpi.share.counted": "The lots of one test part",
        "zzkpi.share.against": "All lots of the test cube",
        "zzkpi.share.left-out": "The lots of every other part",
        "zzkpi.none.name": "Share of nothing",
        "zzkpi.none.units": "of the lots",
        "zzkpi.none.counted": "Every lot of the test cube",
        "zzkpi.none.against": "A total that matches no lot",
        "zzkpi.none.left-out": "Nothing is left out"
    }
    }
    }
}

XData LotsSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.KpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KpiName = "OcuZzKpiLots";
    Parameter CubeName = "OcuZzKpi";
    Parameter Measure = "LotCount";
    Parameter DimensionName = "part";
    Parameter DimensionLevel = "[Part].[H1].[Part]";
    Parameter CatalogKeys = "zzkpi.lots";
    Parameter GridPlace = 20;
    Parameter Task = 902;
    Parameter ExpectedOwner = "zz-kpi";
    Parameter ExpectedFigure = "zz-lots";
    }
}

XData ShareSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.KpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KpiName = "OcuZzKpiShare";
    Parameter CubeName = "OcuZzKpi";
    Parameter Measure = "LotCount";
    Parameter Conditions = "[Part].[H1].[Part].&[PART002]";
    Parameter DimensionName = "part";
    Parameter DimensionLevel = "[Part].[H1].[Part]";
    Parameter TotalKpiName = "OcuZzKpiAll";
    Parameter CatalogKeys = "zzkpi.share";
    Parameter GridPlace = 10;
    Parameter Task = 901;
    Parameter ExpectedOwner = "zz-kpi";
    Parameter ExpectedFigure = "zz-share";
    }
}

XData NoneSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.KpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KpiName = "OcuZzKpiNone";
    Parameter CubeName = "OcuZzKpi";
    Parameter Measure = "LotCount";
    Parameter TotalKpiName = "OcuZzKpiNothing";
    Parameter TotalConditions = "[Part].[H1].[Part].&[NOPE]";
    Parameter CatalogKeys = "zzkpi.none";
    Parameter GridPlace = 30;
    }
}

/// The classes of the fixture, the declarations last: the name of each and the XData that makes it.
ClassMethod Sources() As %List
{
    Quit $ListBuild($ListBuild(..#Cube, "CubeSource"), $ListBuild(..#Catalog, "CatalogSource"), $ListBuild(..#Lots, "LotsSource"), $ListBuild(..#Share, "ShareSource"), $ListBuild(..#None, "NoneSource"))
}

/// Applies every loaded cube and KPI declaration of the product (those not under OcuDocket.Test.), in run order, and builds the
/// cube of each cube declaration, so that the KPI reads of a step 1 instance have definitions and a built cube whether the
/// install ran with step 1 on or the step was switched on at run time. The step list must hold step 1 when it is called. It
/// leaves the KPI definitions and built cubes that a step 1 install and a recompute leave; nothing here undoes it, and no cube of
/// the product is killed. A declaration over a head object (HeadObject set: a head cube, or an issue KPI over one) is skipped: its
/// custom object comes from a custom object declaration, which this helper does not apply, and only the reconcile builds its cube
/// (Test.Product.IssueKpiFixture loads those). A declaration that fails is named in the error.
ClassMethod Declared() As %Status
{
    Set sc = $$$OK
    Try {
        Kill cubes
        Set cubeRank = $Parameter("OcuDocket.Ops.CubeDeclaration", "Rank"), kpiRank = $Parameter("OcuDocket.Ops.KpiDeclaration", "Rank")
        Set names = ##class(OcuDocket.Core.Declaration).Ordered(cubeRank, kpiRank)
        Set iterator = names.%GetIterator()
        While $$$ISOK(sc) && iterator.%GetNext(.index, .name) {
            If $Extract(name, 1, 15) = "OcuDocket.Test." Continue
            If $Parameter(name, "HeadObject") '= "" Continue
            Set sc = $ClassMethod(name, "Apply")
            If $$$ISERR(sc) Set sc = $$$ERROR($$$GeneralError, "The declaration " _ name _ " did not apply: " _ $SYSTEM.Status.GetOneStatusText(sc))
            If $$$ISOK(sc) && ($Parameter(name, "Rank") = cubeRank) && ($Parameter(name, "CubeClass") '= "") Set cubes($Parameter(name, "CubeClass")) = ""
        }
        Set class = ""
        For {
            Set class = $Order(cubes(class))
            If (class = "") || $$$ISERR(sc) Quit
            Set sc = ..Build($ClassMethod(class, "%GetCubeName"))
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Compiles the classes (the declarations on the step), applies the declarations, builds the cube and writes the test owner's file,
/// after Declared has put the instance's own loaded declarations to work, so they work beside the fixture's. Everything that was
/// there is taken away first, except what Declared leaves.
ClassMethod Load(step As %String = "1") As %Status
{
    Do ..Unload()
    Set sc = ..Declared()
    If $$$ISERR(sc) Quit sc
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sources = ..Sources()
    Set sc = $$$OK
    For i = 1:1:$ListLength(sources) {
        If $$$ISERR(sc) Quit
        Set source = $ListGet(sources, i)
        Set sc = $ClassMethod(fixture, "Create", $ListGet(source, 1), $ClassMethod(fixture, "Source", $ClassName(), $ListGet(source, 2), $ListGet(source, 1), "", step))
    }
    If $$$ISOK(sc) Set sc = ..Build()
    If $$$ISOK(sc) Set sc = ..CheckData()
    If $$$ISOK(sc) Set sc = ..ApplyAll()
    If $$$ISOK(sc) Set sc = ..WriteExpected()
    If $$$ISERR(sc) Do ..Unload()
    Quit sc
}

/// Builds the cube in full (the fixture's own cube when no name is given), through the one-cube build of OcuDocket.BI.BuildCubes
/// (it tries again after a lock that the product's own task holds, error 20005).
ClassMethod Build(cubeName As %String = "") As %Status
{
    If cubeName = "" Set cubeName = ..#CubeName
    Quit ##class(OcuDocket.BI.BuildCubes).Build(cubeName)
}

/// The data the tests read: a built cube that holds lots, the test part among them, and at least three parts (the third one's
/// figure is the one that differs). Anything less is an error that says so.
ClassMethod CheckData() As %Status
{
    If +..MdxValue() = 0 Quit $$$ERROR($$$GeneralError, "the test cube holds no lot: load the supplied dataset first")
    If +..MdxValue("LotCount", ..#PartFilter) = 0 Quit $$$ERROR($$$GeneralError, "the test cube holds no lot of the test part")
    If ..Parts().%Size() < 3 Quit $$$ERROR($$$GeneralError, "the test data holds fewer than three parts")
    Quit $$$OK
}

/// Applies the three declarations, as the installer does at its rank 6.
ClassMethod ApplyAll() As %Status
{
    Set sc = $$$OK
    Try {
        For class = ..#Lots, ..#Share, ..#None {
            If $$$ISOK(sc) Set sc = $ClassMethod(class, "Apply")
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Takes away the definitions that Ready created, the test owner's file, the KPI definitions, the classes and the cube. Nothing
/// fails when a part is not there.
ClassMethod Unload()
{
    Do ##class(OcuDocket.Test.BI.DeclaredKpis).Unready()
    Do ##class(%File).Delete(..ExpectedPath())
    For i = 1:1:$Length(..#KpiNames, ",") {
        Do ##class(OcuDocket.Product.Kpis).Remove($Piece(..#KpiNames, ",", i))
    }
    If ##class(%DeepSee.Utils).%CubeExists(..#CubeName) Do ##class(%DeepSee.Utils).%KillCube(..#CubeName)
    Set sources = ..Sources()
    For i = $ListLength(sources):-1:1 {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove($ListGet($ListGet(sources, i), 1))
    }
}

/// The path of the test owner's file for the supplied dataset on the default as-of date.
ClassMethod ExpectedPath() As %String
{
    Quit ##class(OcuDocket.Core.Config).PackageFolder() _ "expected/" _ ##class(OcuDocket.Core.Config).#DefaultDataset _ "/" _ ##class(OcuDocket.Core.Config).#DefaultAsOf _ "/" _ ..#Owner _ ".json"
}

/// The cube's value of the measure over the filter, as MDX answers it: a canonical numeric string, or an empty string when MDX
/// fails. The filter is an MDX member or empty; the cube is the fixture's own unless a cube name is given.
ClassMethod MdxValue(measure As %String = "LotCount", filter As %String = "", cubeName As %String = "") As %String
{
    If cubeName = "" Set cubeName = ..#CubeName
    Set mdx = "SELECT {[Measures].[" _ measure _ "]} ON 0 FROM [" _ cubeName _ "]" _ $Select(filter = "": "", 1: " %FILTER " _ filter)
    Set result = ##class(%DeepSee.ResultSet).%New()
    Set sc = result.%PrepareMDX(mdx)
    If $$$ISOK(sc) Set sc = result.%Execute()
    If $$$ISERR(sc) Quit ""
    Quit result.%GetOrdinalValue(1) + 0
}

/// The parts of the cube's source, in order.
ClassMethod Parts() As %DynamicArray
{
    Set parts = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT DISTINCT productId FROM SC_Data.ProductInventory ORDER BY productId")
    While result.%Next() {
        Do parts.%Push(result.%Get("productId"))
    }
    Quit parts
}

/// The filter of one part.
ClassMethod PartFilter(part As %String) As %String
{
    Quit "[Part].[H1].[Part].&[" _ part _ "]"
}

/// The lowercase name that a README figure of a part has.
ClassMethod Slug(part As %String) As %String
{
    Quit ##class(OcuDocket.Ops.KpiDeclaration).Slug(part)
}

/// The test owner's figures, from the cube: the lots in all and of each part, and the share of the test part in all and of each
/// part. The figure of the lots of the third part is one more than the cube says, so that its row differs.
ClassMethod Figures() As %DynamicObject
{
    Set figures = {}
    Set all = ..MdxValue()
    Do figures.%Set("zz-lots", all _ "")
    Set shareAll = ##class(OcuDocket.Text.Formatter).ShareFigure(..MdxValue("LotCount", ..#PartFilter), all)
    Do figures.%Set("zz-share", shareAll.value)
    Set iterator = ..Parts().%GetIterator()
    While iterator.%GetNext(.index, .part) {
        Set lots = ..MdxValue("LotCount", ..PartFilter(part))
        Set counted = $Select(..PartFilter(part) = ..#PartFilter: lots, 1: 0)
        Do figures.%Set("zz-lots." _ ..Slug(part), $Select(index = 2: lots + 1, 1: lots) _ "")
        Do figures.%Set("zz-share." _ ..Slug(part), ##class(OcuDocket.Text.Formatter).ShareFigure(counted, lots).value)
    }
    Quit figures
}

/// Writes the test owner's file.
ClassMethod WriteExpected() As %Status
{
    Set stream = ##class(%Stream.FileCharacter).%New()
    Set sc = stream.LinkToFile(..ExpectedPath())
    If $$$ISOK(sc) Set sc = stream.Write({"figures":(..Figures())}.%ToJSON())
    If $$$ISOK(sc) Set sc = stream.%Save()
    Quit sc
}

}
