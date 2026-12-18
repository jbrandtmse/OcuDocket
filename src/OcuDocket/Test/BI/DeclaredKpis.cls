/// A test helper, not a test: puts the loaded KPI and cube declarations to work on an instance whose install did not apply them,
/// which is a step 0 install that a test then switches to step 1 (^OcuDocket.Config("steps")). The real declarations are loaded
/// but never applied there, so a KPI that is declared has no definition in the product and the list of KPIs would fail as a whole.
/// Ready records which KPI definitions it creates (^OcuDocketTest("declared", <KPI name>)), then applies the declarations and builds
/// their cubes through Test.Product.KpiFixture.Declared, as a step 1 install leaves them. Unready removes only the definitions that
/// Ready created. A definition that was there before (an install with step 1) stays.
Class OcuDocket.Test.BI.DeclaredKpis Extends %RegisteredObject
{

/// The names of the KPI definitions of the loaded KPI declarations: the KPI, its total and its lots KPI, as an array of names.
ClassMethod Names() As %DynamicArray
{
    Kill seen
    Set names = []
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.KpiDeclaration")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        For parameter = "KpiName", "TotalKpiName", "LotsKpiName" {
            Set name = ""
            Try {
                Set name = $Parameter(class, parameter)
            } Catch {
                Set name = ""
            }
            If (name '= "") && '$Data(seen(name)) Set seen(name) = "" Do names.%Push(name)
        }
    }
    Quit names
}

/// Notes the name of each KPI definition that the product answers not-found for, for Unready, then applies the loaded declarations
/// and builds their cubes (Test.Product.KpiFixture.Declared). A repeat applies again and notes nothing twice.
ClassMethod Ready() As %Status
{
    Set sc = $$$OK
    Try {
        Set iterator = ..Names().%GetIterator()
        While iterator.%GetNext(.index, .name) {
            Set held = ##class(OcuDocket.Product.Kpis).Get(name)
            If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^OcuDocketTest("declared", name) = ""
        }
        Set sc = ##class(OcuDocket.Test.Product.KpiFixture).Declared()
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// Removes the KPI definitions that Ready created, and the record of them. Nothing fails when a definition is already gone.
ClassMethod Unready()
{
    Set name = ""
    For {
        Set name = $Order(^OcuDocketTest("declared", name))
        Quit:name=""
        Do ##class(OcuDocket.Product.Kpis).Remove(name)
    }
    Kill ^OcuDocketTest("declared")
}

}
