/// The type base of the KPI declarations (rank 6): a raw KPI of the product's KPI framework over a cube of OcuDocket.BI, and,
/// for a share, the raw KPI of its total. A subclass sets the parameters; this class creates the definitions (Apply, through
/// OcuDocket.Product.Kpis), says which reads the KPI needs (Reads), builds the contract's Kpi from the values that came back
/// (Answer) and the rows of its task check (CheckRows). A subclass whose KPI is of another shape overrides Reads, Answer or
/// CheckRows. A KPI whose row compares more than one figure overrides CheckRows and ExpectedOf: ExpectedOf builds the README's
/// answer of a row from the owner's figures and the row's expectedKey. Every sentence comes from the catalog named by CatalogKeys and every figure from OcuDocket.Text.Formatter.
///
/// The catalog of a KPI holds, under the key prefix CatalogKeys (<catalog prefix>.<area>): .name, .units, .counted, .against and
/// .left-out, and, when the KPI has one, .line (a sentence that takes the settings).
Class OcuDocket.Ops.KpiDeclaration Extends OcuDocket.Core.Declaration [ Abstract ]
{

Parameter Rank = 6;

Parameter TypeName = "KPI";

/// The KPI's name: Ocu and letters.
Parameter KpiName;

/// The logical name of the cube, which is a class of OcuDocket.BI.
Parameter CubeName;

/// The name of the cube's measure that the KPI reads (its count measure for a count). It has no default: the product answers an
/// error for a name that is not a measure of the cube.
Parameter Measure;

/// The MDX filter members of the KPI, separated by semicolons. All of them apply to a value.
Parameter Conditions;

/// The name of the KPI's one dimension, which names its expanded read, and the MDX of its level. Both are set, or neither.
Parameter DimensionName;

Parameter DimensionLevel;

/// The name of the raw KPI that holds the total of a share, and its MDX filter members (separated by semicolons). It reads the
/// same cube and measure, and the dimension of this KPI. A KPI that is not a share leaves them empty.
Parameter TotalKpiName;

Parameter TotalConditions;

/// How the value of a KPI that is not a share is written: count, number or money. A share ignores it.
Parameter Format = "count";

/// The prefix of the KPI's catalog keys: <catalog prefix>.<area>.
Parameter CatalogKeys;

/// The place of the KPI in the grid, a whole number. KPIs are served in ascending order of it, then by class name.
Parameter GridPlace;

/// The task whose check holds the KPI's rows, a whole number; empty when no task checks it.
Parameter Task;

/// The owner (the name of the file under expected/<dataset>/<as-of>/) and the figure name that hold the README's answer. The
/// figure name is KpiName in lower case when it is left empty. A row of a member adds .<member key in lower case, other
/// characters as hyphens>; the key is the member's name in the product's read, which MemberName turns into the name shown.
Parameter ExpectedOwner;

Parameter ExpectedFigure;

/// The refusal of a KPI name that is not Ocu and letters.
Parameter BadNameMessage = "{class} declares the KPI {name}, which is not Ocu and letters.";

/// The refusal of a cube that is not a cube of OcuDocket.BI.
Parameter NotBiMessage = "{class} declares the cube {cube}, which is not a cube of OcuDocket.BI.";

/// The refusal of a declaration that names no measure.
Parameter NoMeasureMessage = "{class} declares no measure.";

/// The refusal of a dimension that has a name or a level but not both.
Parameter DimensionMessage = "{class} declares a dimension that has a name or a level but not both.";

/// The refusal of a dimension name that is not letters and digits.
Parameter BadDimensionMessage = "{class} declares the dimension {name}, which is not letters and digits.";

/// The package of the cubes a KPI may read.
Parameter BiPackage = "OcuDocket.BI.";

/// The four values that name a KPI, its cube, its filter and its catalog entries. Each is its parameter, and a subclass whose
/// values follow from other parameters overrides it (OcuDocket.Ops.IssueKpiDeclaration). Everything in this class reads them
/// through these methods, never through the parameters.
ClassMethod KpiNameOf() As %String
{
    Quit ..#KpiName
}

ClassMethod CubeNameOf() As %String
{
    Quit ..#CubeName
}

ClassMethod ConditionsOf() As %String
{
    Quit ..#Conditions
}

ClassMethod CatalogKeysOf() As %String
{
    Quit ..#CatalogKeys
}

/// Creates the raw KPI definition, and the total's when the KPI is a share, in the product's KPI framework. A repeat leaves them
/// as they are. A KPI name that is not Ocu and letters, a cube that is not a class of OcuDocket.BI, no measure, a
/// dimension with only one of its two parts and a dimension name that is not letters and digits are refused with a message that names the class.
ClassMethod Apply() As %Status
{
    Set sc = ..Check()
    If $$$ISERR(sc) Quit sc
    Set sc = ##class(OcuDocket.Product.Kpis).Define(..Definition(..KpiNameOf(), ..ConditionsOf(), ".counted"))
    If $$$ISOK(sc) && (..#TotalKpiName '= "") Set sc = ##class(OcuDocket.Product.Kpis).Define(..Definition(..#TotalKpiName, ..#TotalConditions, ".against"))
    Quit sc
}

/// The refusals of Apply, as a status.
ClassMethod Check() As %Status
{
    If '$Match(..KpiNameOf(), "^" _ $Parameter("OcuDocket.Product.Kpis", "NamePattern") _ "$") Quit ..Refusal(..#BadNameMessage, ..KpiNameOf())
    If (..#TotalKpiName '= "") && '$Match(..#TotalKpiName, "^" _ $Parameter("OcuDocket.Product.Kpis", "NamePattern") _ "$") Quit ..Refusal(..#BadNameMessage, ..#TotalKpiName)
    If ..#Measure = "" Quit ..Refusal(..#NoMeasureMessage, "")
    If (..#DimensionName = "") '= (..#DimensionLevel = "") Quit ..Refusal(..#DimensionMessage, "")
    If '$Match(..#DimensionName _ "", "[A-Za-z0-9]*") Quit ..Refusal(..#BadDimensionMessage, ..#DimensionName)
    Set cubeClass = ""
    If ##class(%DeepSee.Utils).%CubeExists(..CubeNameOf()) Set cubeClass = ##class(%DeepSee.Utils).%GetCubeClass(..CubeNameOf())
    If $Extract(cubeClass, 1, $Length(..#BiPackage)) '= ..#BiPackage Quit ..Refusal(..#NotBiMessage, ..CubeNameOf())
    Quit $$$OK
}

/// The status of a refusal that names the class, and the KPI name or the cube.
ClassMethod Refusal(message As %String, subject As %String) As %Status [ Private ]
{
    Quit $$$ERROR($$$GeneralError, $Replace($Replace($Replace(message, "{class}", $ClassName()), "{name}", subject), "{cube}", subject))
}

/// The product's definition of a raw KPI of this declaration: the label is the catalog's name, the description is the catalog's
/// text for descriptionKey (.counted or .against).
ClassMethod Definition(name As %String, conditions As %String, descriptionKey As %String) As %DynamicObject
{
    Set spec = {"cube":(..CubeNameOf()), "kpiMeasure":(..#Measure), "valueType":"raw"}
    If conditions '= "" {
        Set list = []
        For i = 1:1:$Length(conditions, ";") {
            If $Piece(conditions, ";", i) '= "" Do list.%Push($Piece(conditions, ";", i))
        }
        Do spec.%Set("kpiConditions", list)
    }
    If ..#DimensionName '= "" {
        Do spec.%Set("kpiDimensions", [{"name":(..#DimensionName), "label":(..#DimensionName), "cubeDimension":(..#DimensionLevel)}])
    }
    Quit {"name":(name), "label":(..Say(".name")), "description":(..Say(descriptionKey)), "type":"DeepSee", "deepseeKpiSpec":(spec)}
}

/// The reads that the KPI needs, an array of {name, dimension}: the KPI's value, its members when it has a dimension, and the
/// same two for its total.
ClassMethod Reads() As %DynamicArray
{
    Set reads = []
    For name = ..KpiNameOf(), ..#TotalKpiName {
        If name '= "" {
            Do reads.%Push({"name":(name), "dimension":""})
            If ..#DimensionName '= "" Do reads.%Push({"name":(name), "dimension":(..#DimensionName)})
        }
    }
    Quit reads
}

/// The contract's Kpi, from the values that the reads gave (the object of OcuDocket.Product.Kpis.Read) and the context.
ClassMethod Answer(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
{
    Set kpi = {"id":(..KpiNameOf()), "name":(..Say(".name")), "figure":(..Figure(values)), "units":(..Say(".units"))}
    If ..HasText(..CatalogKeysOf() _ ".line") {
        Do kpi.%Set("setting", ..Say(".line", $Select($IsObject(context.Settings): context.Settings, 1: {})))
    }
    If ..#DimensionName '= "" {
        Set rows = []
        Set members = ..Members(values)
        Set iterator = members.%GetIterator()
        While iterator.%GetNext(.index, .member) {
            Set row = {"name":(member.label), "value":(member.figure)}
            If member.%IsDefined("counts") Do row.%Set("counts", member.counts)
            Do rows.%Push(row)
        }
        Do kpi.%Set("rows", rows)
    }
    Do kpi.%Set("definition", {"counted":(..Say(".counted")), "against":(..Say(".against")), "leftOut":(..Say(".left-out"))})
    Quit kpi
}

/// The rows of the KPI's task check, an array of {checked, now, expectedKey}: the KPI itself, then one row for each member when
/// it has a dimension. now is a Figure; expectedKey is the figure name in the owner's file.
ClassMethod CheckRows(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicArray
{
    Set key = $Select(..#ExpectedFigure '= "": ..#ExpectedFigure, 1: $ZConvert(..KpiNameOf(), "L"))
    Set rows = [{"checked":(..Say(".name")), "now":(..Figure(values)), "expectedKey":(key)}]
    If ..#DimensionName '= "" {
        Set iterator = ..Members(values).%GetIterator()
        While iterator.%GetNext(.index, .member) {
            Do rows.%Push({"checked":(member.label), "now":(member.figure), "expectedKey":(key _ "." _ ..Slug(member.key))})
        }
    }
    Quit rows
}

/// The README's answer of a task-check row, from the owner's figures (an object of figure name to value) and the row's expectedKey:
/// the figure of the one value the key names, written as ExpectedFigureOf writes it, or an empty string when figures is not an
/// object or does not define the key. A declaration whose row compares more than one figure overrides it.
ClassMethod ExpectedOf(figures As %DynamicObject, key As %String) As %DynamicObject
{
    If '$IsObject(figures) || 'figures.%IsDefined(key) Quit ""
    Quit ..ExpectedFigureOf(figures.%Get(key) _ "")
}

/// The figure of a README answer for this KPI, written as a value of the KPI is: {text, value}. A share is a percent.
ClassMethod ExpectedFigureOf(raw As %String) As %DynamicObject
{
    If ..#TotalKpiName '= "" {
        Set text = ##class(OcuDocket.Text.Formatter).Percent(raw)
        Quit ##class(OcuDocket.Text.Formatter).Figure(text, $Extract(text, 1, *-1))
    }
    Quit ..Plain(raw)
}

/// The KPI's figure from the values: a share of the two counts, or the value as the Format says. A share whose total is 0, or
/// that has no value, is the catalog's no-value text with an empty value. A KPI that is not a share and has no value answers
/// internal.
ClassMethod Figure(values As %DynamicObject) As %DynamicObject
{
    Set count = ..One(values, ..KpiNameOf(), .countGone)
    If ..#TotalKpiName = "" {
        If countGone Throw ##class(OcuDocket.Api.CodedError).%New("internal")
        Quit ..Plain(count)
    }
    Set total = ..One(values, ..#TotalKpiName, .totalGone)
    Quit ..ShareOf(count, total, countGone || totalGone)
}

/// The figure of a share from the counts, or the no-value figure.
ClassMethod ShareOf(count As %String, total As %String, gone As %Boolean) As %DynamicObject
{
    If gone Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Renderer).Render("kpis.share.no-value"), "")
    Set whole = ##class(OcuDocket.Text.Formatter).Scaled(total, 0)
    If +whole = 0 Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Renderer).Render("kpis.share.no-value"), "")
    Quit ##class(OcuDocket.Text.Formatter).ShareFigure(##class(OcuDocket.Text.Formatter).Scaled(count, 0), whole)
}

/// The figure of a value that is not a share: a whole number, or money, as the Format says.
ClassMethod Plain(value As %String) As %DynamicObject
{
    If ..#Format = "money" Quit ##class(OcuDocket.Text.Formatter).MoneyFigure(value)
    Set whole = ##class(OcuDocket.Text.Formatter).Scaled(value, 0)
    Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Number(whole), whole)
}

/// The one value of the KPI the name gives; gone is 1 when the read had no value.
ClassMethod One(values As %DynamicObject, name As %String, Output gone As %Boolean) As %String
{
    Set gone = 1
    Set entries = values.%Get(name _ "|")
    If '$IsObject(entries) || ($ClassName(entries) '= "%Library.DynamicArray") Quit ""
    If entries.%Size() = 0 Quit ""
    Set gone = 0
    Quit entries.%Get(0).value
}

/// The members of the KPI's dimension: an array of {key, label, figure} and, for a share, counts {share, count, total}. The key is
/// the member's name in the product's read, the label is MemberName of it, and there are no members when the KPI has no
/// dimension. A KPI that is not a share has a member for each member of its read. A share has a member for each member of its
/// total's read (of its count's read when the total has no value), in the order of the read; a member that an answered count
/// read lacks counts 0, and a share whose read has no value is the no-value figure.
ClassMethod Members(values As %DynamicObject) As %DynamicArray
{
    Set members = []
    If ..#DimensionName = "" Quit members
    Set counts = ..ReadOf(values, ..KpiNameOf())
    If ..#TotalKpiName = "" {
        If '$IsObject(counts) Quit members
        Set iterator = counts.%GetIterator()
        While iterator.%GetNext(.index, .entry) {
            Do members.%Push({"key":(entry.label), "label":(..MemberName(entry.label)), "figure":(..Plain(entry.value))})
        }
        Quit members
    }
    Set wholes = ..ReadOf(values, ..#TotalKpiName)
    If '$IsObject(counts) && '$IsObject(wholes) Quit members
    Set countOf = {}
    If $IsObject(counts) {
        Set iterator = counts.%GetIterator()
        While iterator.%GetNext(.index, .entry) {
            Do countOf.%Set(entry.label, entry.value)
        }
    }
    Set totalOf = {}
    If $IsObject(wholes) {
        Set iterator = wholes.%GetIterator()
        While iterator.%GetNext(.index, .entry) {
            Do totalOf.%Set(entry.label, entry.value)
        }
    }
    Set gone = '$IsObject(counts) || '$IsObject(wholes)
    Set iterator = $Select($IsObject(wholes): wholes, 1: counts).%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        Set key = entry.label
        Set count = $Select($IsObject(counts): countOf.%Get(key, 0), 1: 0)
        Set whole = $Select($IsObject(wholes): totalOf.%Get(key, 0), 1: 0)
        Set share = ..ShareOf(count, whole, gone)
        Do members.%Push({"key":(key), "label":(..MemberName(key)), "figure":(share), "counts":{"share":(share), "count":(..Plain(count)), "total":(..Plain(whole))}})
    }
    Quit members
}

/// The members of the expanded read of the KPI named: a dynamic array of {label, value}, or an empty string when the read has no
/// value.
ClassMethod ReadOf(values As %DynamicObject, name As %String) [ Private ]
{
    Set read = values.%Get(name _ "|" _ ..#DimensionName)
    If '$IsObject(read) || ($ClassName(read) '= "%Library.DynamicArray") Quit ""
    Quit read
}

/// The name that shows a member of the dimension, from its key (the member's name in the product's read). A subclass whose
/// dimension has a level named by key overrides it.
ClassMethod MemberName(key As %String) As %String
{
    Quit key
}

/// The text of the catalog entry <CatalogKeys><suffix>, with the parameters when there are any.
ClassMethod Say(suffix As %String, params As %DynamicObject = "") As %String
{
    Quit ##class(OcuDocket.Text.Renderer).Render(..CatalogKeysOf() _ suffix, params)
}

/// Whether a catalog holds the key.
ClassMethod HasText(key As %String) As %Boolean
{
    Set class = ##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Text.Catalog").%Get($Piece(key, ".", 1))
    If class = "" Quit 0
    Quit $ClassMethod(class, "Entries").%IsDefined(key)
}

/// The text in lower case with each run of characters that are not letters or digits as one hyphen, and no hyphen at either end.
ClassMethod Slug(text As %String) As %String
{
    Set slug = ""
    Set lower = $ZConvert(text, "L")
    For i = 1:1:$Length(lower) {
        Set char = $Extract(lower, i)
        If $Match(char, "[a-z0-9]") {
            Set slug = slug _ char
        } ElseIf ($Extract(slug, $Length(slug)) '= "-") && (slug '= "") {
            Set slug = slug _ "-"
        }
    }
    If $Extract(slug, $Length(slug)) = "-" Set slug = $Extract(slug, 1, $Length(slug) - 1)
    Quit slug
}

}
