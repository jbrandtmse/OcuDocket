/// A test helper, not a test: the issue KPI of the storm warning for the tests that raise live warnings. It is IssueKpiFixture
/// with the kind storm-warning (the kind of the storm warning plug-in, so the recompute's own candidates are listed) and a KPI of
/// its own name, OcuZzStormWarning. Load pauses the reconciler, switches steps 0 and 1 on and runs the declarations
/// (IssueKpiFixture.LoadHeads); when a loaded issue KPI declaration of the kind exists (Real) the product's own declaration is
/// used and nothing is compiled, and otherwise it compiles a catalog and a declaration for the kind and runs the declarations
/// again. Unload takes it all away, in the order of IssueKpiFixture.Unload. The methods that name the KPI, the kind or the
/// classes are this class's own, so a test never reaches the test kind of the parent. STACK ONLY, NEVER A DEVELOPMENT SLOT: it
/// deletes product issues and records, those of the source weather-source only: the recorded sample's warning and its issue stay.
Class OcuDocket.Test.Product.StormKpiFixture Extends OcuDocket.Test.Product.IssueKpiFixture
{

Parameter Kind = "storm-warning";

Parameter KpiName = "OcuZzStormWarning";

Parameter Catalog = "OcuDocket.Test.Product.ZzStormCatalog";

Parameter Declaration = "OcuDocket.Test.Product.ZzStormKpi";

XData CatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "storm-warning";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "storm-warning.issue.name": "Storm warnings: the humid periods that are open or confirmed, counted for one issue each.",
        "storm-warning.issue.counted": "A humid period is open or confirmed, so the product holds one issue for it until the period is withdrawn, settled or failed.",
        "storm-warning.issue.text": "The humid period {subject} starts {start}. Keep the soft goods dry and check the stored lots for damp.",
        "storm-warning.warning.title": "Storm warning: high humidity for {length}, up to {highest}.",
        "storm-warning.warning.assumption": "The readings of the weather source hold for the whole period.",
        "storm-warning.start.name": "Start of the period",
        "storm-warning.length.name": "Length of the period",
        "storm-warning.length.one": "hour",
        "storm-warning.length.many": "hours",
        "storm-warning.highest.name": "Highest humidity",
        "storm-warning.highest.note": "The highest reading of the period."
    }
    }
    }
}

XData DeclarationSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.IssueKpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KindId = "storm-warning";
    Parameter HeadObject = "OcuDocket.Ops.OcuHumidPeriodObject";
    ClassMethod KpiNameOf() As %String
    {
        Quit "OcuZzStormWarning"
    }
    }
}

/// The class name of the loaded issue KPI declaration of the kind that is not this fixture's own, or empty when there is none.
ClassMethod Real() As %String
{
    Set found = ""
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If ($Parameter(class, "KindId") = ..#Kind) && (class '= ..#Declaration) Set found = class
    }
    Quit found
}

/// The name of the KPI of the kind: the loaded declaration's own, else the fixture's.
ClassMethod Name() As %String
{
    Set real = ..Real()
    Quit $Select(real '= "": $ClassMethod(real, "KpiNameOf"), 1: ..#KpiName)
}

/// The class of the declaration in use: the loaded one's own, else the fixture's.
ClassMethod Used() As %String
{
    Set real = ..Real()
    Quit $Select(real '= "": real, 1: ..#Declaration)
}

/// As IssueKpiFixture.Load, for the kind storm-warning.
ClassMethod Load() As %Status
{
    Set sc = ..PauseReconciler()
    If $$$ISERR(sc) {
        Do ..ResumeReconciler()
        Quit sc
    }
    Set sc = ..LoadHeads()
    If $$$ISOK(sc) && (..Real() = "") {
        Set fixture = "OcuDocket.Test.Core.ClassFixture"
        Set sc = $ClassMethod(fixture, "Create", ..#Catalog, $ClassMethod(fixture, "Source", $ClassName(), "CatalogSource", ..#Catalog, "", "1"))
        If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Create", ..#Declaration, $ClassMethod(fixture, "Source", $ClassName(), "DeclarationSource", ..#Declaration, "", "1"))
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    }
    If $$$ISERR(sc) Do ..Unload()
    Quit sc
}

/// As IssueKpiFixture.Unload, for the kind storm-warning. The real declaration is worked out before the heads are unloaded. With
/// it, the KPI stays (it is the install's own and holds the recorded warning's issue) and only the weather-source records and
/// their issues are removed; without it, the fixture's own KPI is removed first.
ClassMethod Unload()
{
    If '$Get(^||OcuDocketIssueKpiSaved) {
        Do ..ResumeReconciler()
        Quit
    }
    Set real = ..Real()
    If real = "" Do ##class(OcuDocket.Product.Kpis).Remove(..Name())
    Do ..PurgeRecords()
    Try {
        Do ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
    } Catch {
    }
    Do ..PurgeIssues()
    For name = ..#Declaration, ..#Catalog {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    }
    Do ..UnloadHeads()
    Do ..ResumeReconciler()
}

/// As IssueKpiFixture.Reset, for the kind storm-warning. The weather-source records go first, then the head cube is built again
/// without them, then their issues and analyses go, then the declaration applies again. With the real declaration the KPI
/// definition is never removed: it stays held by the product, and the recorded warning stays listed.
ClassMethod Reset() As %Status
{
    Set real = ..Real()
    If real = "" Do ##class(OcuDocket.Product.Kpis).Remove(..Name())
    Do ..PurgeRecords()
    Set sc = ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
    If $$$ISERR(sc) Quit sc
    Do ..PurgeIssues()
    Quit $ClassMethod(..Used(), "Apply")
}

/// Deletes the analyses of the issues of the KPI that were raised for a weather-source record, then those issues. The issue of
/// the recorded sample's warning is never touched.
ClassMethod PurgeIssues()
{
    Set name = ..Name()
    Set prefix = ..#Kind _ "__weather-source_"
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE triggerObjectId = ? AND impactedObjectId %STARTSWITH ?)", name, prefix)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM SC_Data.Issue WHERE triggerObjectId = ? AND impactedObjectId %STARTSWITH ?", name, prefix)
}

/// Deletes the records of the kind of the head object whose source is weather-source through the data API. The record of the
/// recorded sample is never deleted.
ClassMethod PurgeRecords()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data." _ ..#Object _ " WHERE kind = ? AND source = 'weather-source'", ..#Kind)
    While result.%Next() {
        Set uids(result.%Get("uid")) = ""
    }
    Set uid = ""
    For {
        Set uid = $Order(uids(uid))
        Quit:uid=""
        Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(..#Object), uid)
    }
}

}
