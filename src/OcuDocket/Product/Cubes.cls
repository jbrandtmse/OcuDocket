/// The cube side of the adapter: the one build method, the grant that lets the service account read a cube's listing
/// table, and the generator of a cube class from a template (a head cube, the humidity cube, the feed health cube). The only caller of the product's
/// cube utilities.
Class OcuDocket.Product.Cubes Extends %RegisteredObject
{

/// The name of the count measure of a head cube, which an issue KPI reads (OcuDocket.Ops.IssueKpiDeclaration, Measure).
Parameter HeadCount = "Records";

/// The package a head cube is made in.
Parameter HeadPackage = "OcuDocket.BI.";

/// The refusal of a head cube class that is not in the package of the cubes.
Parameter NotBiMessage = "The head cube class {class} is not a class of OcuDocket.BI.";

/// The head cube of a custom object that carries a candidate list: one cube over the object's records, with the dimensions Kind,
/// State and Counted (yes for an open or a confirmed record, else no), and a listing of the head columns. The placeholders are
/// the class name, the cube's logical name (the last piece of the class name), the object's name and the count measure's name
/// (HeadCount).
XData HeadCubeSource [ MimeType = text/plain ]
{
    Class @CLASS@ Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.@OBJECT@ ]
    {
    XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
    {
    <cube xmlns="http://www.intersystems.com/deepsee" name="@CUBE@" displayName="@CUBE@" sourceClass="SC.Data.@OBJECT@" owner="_SYSTEM" countMeasureName="@COUNT@" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
      <dimension name="Kind" displayName="Kind" hasAll="false">
        <hierarchy name="H1">
          <level name="Kind" displayName="Kind" sourceProperty="kind" />
        </hierarchy>
      </dimension>
      <dimension name="State" displayName="State" hasAll="false">
        <hierarchy name="H1">
          <level name="State" displayName="State" sourceProperty="state" />
        </hierarchy>
      </dimension>
      <dimension name="Counted" displayName="Counted" hasAll="false">
        <hierarchy name="H1">
          <level name="Counted" displayName="Counted" sourceExpression="$Select(%source.state=&quot;open&quot;:&quot;yes&quot;,%source.state=&quot;confirmed&quot;:&quot;yes&quot;,1:&quot;no&quot;)" />
        </hierarchy>
      </dimension>
      <listing name="Heads" displayName="Heads" listingType="table" fieldList="uid,kind,subject,state,issueUid,listedAt" />
    </cube>
    }
    }
}

/// The humidity cube: one cube over the weather readings, with the count measure Readings, the measure Humidity (the highest
/// humidity of the facts), the dimensions Source and Figure (the member OcuDocket.Product.HumidityFigures.FigureOf gives a
/// reading) and a listing of the reading columns. The placeholders are the class name, the cube's logical name and the object's
/// name.
XData HumidityCubeSource [ MimeType = text/plain ]
{
    Class @CLASS@ Extends %DeepSee.CubeDefinition [ DependsOn = (SC.Data.@OBJECT@, OcuDocket.Product.HumidityFigures) ]
    {
    XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
    {
    <cube xmlns="http://www.intersystems.com/deepsee" name="@CUBE@" displayName="@CUBE@" sourceClass="SC.Data.@OBJECT@" owner="_SYSTEM" countMeasureName="Readings" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
      <dimension name="Source" displayName="Source" hasAll="false">
        <hierarchy name="H1">
          <level name="Source" displayName="Source" sourceProperty="source" />
        </hierarchy>
      </dimension>
      <dimension name="Figure" displayName="Figure" hasAll="false">
        <hierarchy name="H1">
          <level name="Figure" displayName="Figure" sourceExpression="##class(OcuDocket.Product.HumidityFigures).FigureOf(%source.source,%source.readingType,%source.readingHour,%source.dataTime)" />
        </hierarchy>
      </dimension>
      <measure name="Humidity" displayName="Humidity" sourceProperty="humidity" aggregate="MAX" type="number" scale="2" />
      <listing name="Readings" displayName="Readings" listingType="table" fieldList="uid,source,readingType,readingHour,humidity,dataTime" />
    </cube>
    }
    }
}

/// The feed health cube: one cube over the weather feed's events, with the count measure Attempts (one fact for each event), the
/// dimension Outcome (the outcome of the attempt) and a listing of the event columns. The placeholders are the class name, the
/// cube's logical name and the object's name.
XData FeedHealthCubeSource [ MimeType = text/plain ]
{
    Class @CLASS@ Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.@OBJECT@ ]
    {
    XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
    {
    <cube xmlns="http://www.intersystems.com/deepsee" name="@CUBE@" displayName="@CUBE@" sourceClass="SC.Data.@OBJECT@" owner="_SYSTEM" countMeasureName="Attempts" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disabled="false">
      <dimension name="Outcome" displayName="Outcome" hasAll="false">
        <hierarchy name="H1">
          <level name="Outcome" displayName="Outcome" sourceProperty="outcome" />
        </hierarchy>
      </dimension>
      <listing name="Events" displayName="Events" listingType="table" fieldList="uid,attemptedAt,outcome" />
    </cube>
    }
    }
}

/// Lets the service account select from the listing table of the cube class: GRANT SELECT ON <schema>.Listing, where the
/// schema is the class name with an underscore for each dot.
ClassMethod GrantListing(cubeClass As %String) As %Status
{
    Set sc = ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    If $$$ISERR(sc) Quit sc
    Set schema = $Translate(cubeClass, ".", "_")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "GRANT SELECT ON " _ schema _ ".Listing TO " _ user)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The listing table of " _ cubeClass _ " could not be granted to the service account.")
    Quit $$$OK
}

/// Makes the head cube class of an object from HeadCubeSource (MakeCube).
ClassMethod MakeHeadCube(cubeClass As %String, objectName As %String) As %Status
{
    Quit ..MakeCube(cubeClass, "HeadCubeSource", objectName)
}

/// Makes a cube class over an object: writes the class text of the template (the name of an XData block of this class) and
/// compiles it. A class that exists, is compiled and has the same text (whitespace aside) is left alone, so a repeat does not
/// compile it again. The class must be in OcuDocket.BI. Its logical name is the last piece of the class name.
ClassMethod MakeCube(cubeClass As %String, template As %String, objectName As %String) As %Status
{
    If $Extract(cubeClass, 1, $Length(..#HeadPackage)) '= ..#HeadPackage Quit $$$ERROR($$$GeneralError, $Replace(..#NotBiMessage, "{class}", cubeClass))
    Set text = ..HeadCubeText(cubeClass, objectName, template)
    If ##class(%Dictionary.CompiledClass).%ExistsId(cubeClass) {
        Set sc = ##class(%Compiler.UDL.TextServices).GetTextAsString($Namespace, cubeClass, .existing)
        If $$$ISOK(sc) && (..Squeezed(existing) = ..Squeezed(text)) Quit $$$OK
    }
    Set sc = ##class(%Compiler.UDL.TextServices).SetTextFromString($Namespace, cubeClass, text, $Char(10))
    If $$$ISERR(sc) Quit sc
    Quit $SYSTEM.OBJ.Compile(cubeClass, "ck-d")
}

/// The class text of the cube of the object: the template (HeadCubeSource unless another is named) with its placeholders filled.
ClassMethod HeadCubeText(cubeClass As %String, objectName As %String, template As %String = "HeadCubeSource") As %String
{
    Set stream = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||" _ template).Data
    Set raw = stream.Read(stream.Size)
    Set text = ""
    For i = 1:1:$Length(raw, $Char(10)) {
        Set line = $Translate($Piece(raw, $Char(10), i), $Char(13))
        If $Extract(line, 1, 4) = "    " Set line = $Extract(line, 5, *)
        Set text = text _ line _ $Char(10)
    }
    Set text = $Replace(text, "@CLASS@", cubeClass)
    Set text = $Replace(text, "@CUBE@", $Piece(cubeClass, ".", $Length(cubeClass, ".")))
    Set text = $Replace(text, "@COUNT@", ..#HeadCount)
    Quit $Replace(text, "@OBJECT@", objectName)
}

/// The text with every space, tab and line break taken out.
ClassMethod Squeezed(text As %String) As %String [ Private ]
{
    Quit $Translate(text, $Char(9, 10, 13, 32))
}

/// The class that holds the newest readings around the build of its cube (Hold, Release, Cube). A subclass of this class names
/// another class here to give a test a lookup that fails or a build that does.
Parameter Figures = "OcuDocket.Product.HumidityFigures";

/// The one full build of a cube, by its logical name: synchronous, in the calling process, and not verbose. No installer step
/// calls it. The humidity cube is built with the newest readings held (HumidityFigures.Hold), looked up once for the build and
/// released on every path; a lookup that fails is the answer and nothing is built. Every other cube builds as it is.
ClassMethod Build(cubeName As %String) As %Status
{
    Set figures = ..#Figures
    If cubeName '= $Parameter(figures, "Cube") Quit ##class(%DeepSee.Utils).%BuildCube(cubeName, 0, 0)
    Set sc = $ClassMethod(figures, "Hold")
    If $$$ISERR(sc) Quit sc
    Try {
        Set sc = ##class(%DeepSee.Utils).%BuildCube(cubeName, 0, 0)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Do $ClassMethod(figures, "Release")
    Quit sc
}

}
