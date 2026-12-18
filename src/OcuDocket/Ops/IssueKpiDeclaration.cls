/// The type base of an issue KPI (rank 6): the raw KPI that raises the product's issue for each open or confirmed record of one
/// kind of a head object (a custom object that carries a candidate list). A kind subclasses it and sets only Step, KindId and
/// HeadObject, and may override Replaced (a record that replaces another, such as the storm warning's) and Shown (a parameter
/// its issue text writes as the screen formats it, such as the storm warning's highest); this class fixes the rest, so no kind
/// chooses a name, a cube, a filter, a catalog key or an issue field:
///
/// - the KPI name is Ocu and each hyphen-separated part of the kind id with a capital first letter (zz-test-warning gives
///   OcuZzTestWarning);
/// - the cube is the one loaded cube declaration whose HeadObject is the kind's head object, and the measure is the head cube's
///   count (Records);
/// - the filter is the kind, and counted, which means open or confirmed;
/// - the catalog keys are <kind id>.issue.name, .counted (the title of every issue of the KPI) and .text (the text of an
///   issue's analysis, with the record's attributes as its parameters), and, for a kind whose Replaced names a record, .replaces
///   (the sentence that ends the text of a record that replaces another, with that record's start as its replaced parameter);
/// - the issue fields are issueKpi, the default severity (IssueSeverity), the analysis service (OcuDocket Analysis), the
///   head object as the base object, and the status Active;
/// - Check refuses a KPI whose cube has no listing (NoListingMessage), as it refuses a head object that names no cube (NoCubeMessage).
///
/// KpiName stays empty on purpose: the KPIs area serves a tile and a task-check row for each KPI declaration whose KpiName is
/// not empty, and an issue KPI is neither. The label and the description are the record form of the catalog text, cut to 128
/// characters.
Class OcuDocket.Ops.IssueKpiDeclaration Extends OcuDocket.Ops.KpiDeclaration [ Abstract ]
{

/// The kind of the records the KPI counts: lower-case letters and hyphens.
Parameter KindId;

/// The class of the custom object declaration that holds the records.
Parameter HeadObject;

/// The head cube's count measure.
Parameter Measure = "Records";

/// The severity the product gives each issue of the KPI.
Parameter IssueSeverity = 3;

/// The refusal of a head object that no one loaded cube declaration names.
Parameter NoCubeMessage = "{class} declares the head object {object}, which no one loaded cube declaration names as its HeadObject.";

/// The refusal of a head cube that has no <listing>: the product's analysis reads an issue's records from the cube's listing, and an
/// issue KPI over a cube without one stops the product's task that raises and analyzes issues (DW-424).
Parameter NoListingMessage = "{class} reads the cube {cube}, which has no listing, so the product cannot read the records of an issue over it.";

/// The KPI's name, from the kind id.
ClassMethod KpiNameOf() As %String
{
    Set name = "Ocu"
    For i = 1:1:$Length(..#KindId, "-") {
        Set part = $Piece(..#KindId, "-", i)
        Set name = name _ $ZConvert($Extract(part), "U") _ $Extract(part, 2, *)
    }
    Quit name
}

/// The logical name of the head cube of the head object: the cube of the one loaded cube declaration whose HeadObject it is.
/// Empty when none or more than one names it, or when its class is not compiled yet.
ClassMethod CubeNameOf() As %String
{
    Set found = "", count = 0
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .declaration) {
        If (..#HeadObject '= "") && ($Parameter(declaration, "HeadObject") = ..#HeadObject) Set count = count + 1, found = declaration
    }
    If count '= 1 Quit ""
    Set name = ""
    Try {
        Set name = $ClassMethod($Parameter(found, "CubeClass"), "%GetCubeName")
    } Catch {
        Set name = ""
    }
    Quit name
}

/// The filter: the kind, and counted.
ClassMethod ConditionsOf() As %String
{
    Quit "[Kind].[H1].[Kind].&[" _ ..#KindId _ "];[Counted].[H1].[Counted].&[yes]"
}

ClassMethod CatalogKeysOf() As %String
{
    Quit ..#KindId _ ".issue"
}

/// The refusals of KpiDeclaration, a head object that no one loaded cube declaration names, and a cube that has no listing.
ClassMethod Check() As %Status
{
    If ..CubeNameOf() = "" Quit $$$ERROR($$$GeneralError, $Replace($Replace(..#NoCubeMessage, "{class}", $ClassName()), "{object}", ..#HeadObject))
    Kill listings
    Set listed = ##class(%DeepSee.Utils).%GetCubeListings(..CubeNameOf(), .listings)
    If $$$ISERR(listed) || '$Data(listings) Quit $$$ERROR($$$GeneralError, $Replace($Replace(..#NoListingMessage, "{class}", $ClassName()), "{cube}", ..CubeNameOf()))
    Quit ##super()
}

/// The product's definition of the KPI: the raw definition of KpiDeclaration, with its label and description in the record form
/// cut to 128, and the issue fields.
ClassMethod Definition(name As %String, conditions As %String, descriptionKey As %String) As %DynamicObject
{
    Set definition = ##super(name, conditions, descriptionKey)
    Do definition.%Set("label", ##class(OcuDocket.Text.Renderer).RenderForRecord(..CatalogKeysOf() _ ".name", {}, 128))
    Do definition.%Set("description", ##class(OcuDocket.Text.Renderer).RenderForRecord(..CatalogKeysOf() _ descriptionKey, {}, 128))
    Do definition.%Set("issueKpi", 1, "boolean")
    Do definition.%Set("defaultIssueSeverity", ..#IssueSeverity, "number")
    Do definition.%Set("analysisService", $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName"))
    Do definition.%Set("baseObject", $Parameter(..#HeadObject, "ObjectName"))
    Do definition.%Set("status", "Active")
    Quit definition
}

/// The label a kind adds to the analysis text of a record that replaces another: the instant the replaced record names, written
/// as the record's own text, or empty when it replaces none (the default). A kind that has such a relation overrides it and adds
/// <kind>.issue.replaces to its catalog (the storm warning's, OcuDocket.Ops.StormWarningKpi). params are the record's attributes
/// as text.
ClassMethod Replaced(params As %DynamicObject) As %String
{
    Quit ""
}

/// The parameters as the issue text shows them: params itself by default. A kind whose text writes a figure the screen formats
/// overrides it and answers a copy with that figure formatted (the storm warning's highest, OcuDocket.Ops.StormWarningKpi), so the
/// text and the screen never show two numbers for one stored value.
ClassMethod Shown(params As %DynamicObject) As %DynamicObject
{
    Quit params
}

/// The parameters as the loaded issue KPI declaration of the kind shows them (Shown), or params itself when no declaration has the
/// kind.
ClassMethod ShownOf(kind As %String, params As %DynamicObject) As %DynamicObject [ Private ]
{
    Set found = ""
    Set classes = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration")
    Set iterator = classes.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If (kind '= "") && ($Parameter(class, "KindId") = kind) Set found = class
    }
    If found = "" Quit params
    Quit $ClassMethod(found, "Shown", params)
}

/// The text of an issue's analysis, <kind>.issue.text in the record form, cut to 512 characters. The parameters are the record's
/// attributes as text, first as the kind's declaration shows them (Shown: the storm warning's highest 95.6 is written 95). A
/// string parameter whose value names an entry <kind>.<parameter>.<value> of the kind's catalog is written as that entry's text
/// (the storm warning's source id recorded-sample is written "Recorded sample"); any other value is written as Shown gives it,
/// and an instant is written in the record form. When params holds a non-empty replaced and the catalog has
/// <kind>.issue.replaces, the text is the issue text, a space and that sentence, filled the same way, then cut to 512.
ClassMethod Text(kind As %String, params As %DynamicObject) As %String
{
    If '$IsObject(params) Quit ##class(OcuDocket.Text.Renderer).RenderForRecord(kind _ ".issue.text", params, 512)
    Set filled = ..ShownOf(kind, {}.%FromJSON(params.%ToJSON()))
    Set iterator = params.%GetIterator()
    While iterator.%GetNext(.name, .value) {
        If params.%GetTypeOf(name) '= "string" Continue
        Set key = kind _ "." _ name _ "." _ value
        If ##class(OcuDocket.Text.Renderer).Has(key) Do filled.%Set(name, ##class(OcuDocket.Text.Renderer).Render(key))
    }
    If (params.%Get("replaced") '= "") && ##class(OcuDocket.Text.Renderer).Has(kind _ ".issue.replaces") {
        Set text = ##class(OcuDocket.Text.Renderer).RenderForRecord(kind _ ".issue.text", filled, 512)
        Set text = text _ " " _ ##class(OcuDocket.Text.Renderer).RenderForRecord(kind _ ".issue.replaces", filled, 512)
        Quit ##class(OcuDocket.Text.Renderer).Cut(text, 512)
    }
    Quit ##class(OcuDocket.Text.Renderer).RenderForRecord(kind _ ".issue.text", filled, 512)
}

}
