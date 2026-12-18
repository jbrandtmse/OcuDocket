/// Test helpers for the warehouse KPI tests (InventoryTest, SalesAndShipmentsTest), not tests: the figures of the reference file
/// of the engine, the engine's figures worked over the live tables, the tiles of the list that the Kpi area answers, and the raw
/// values of the KPI reader.
Class OcuDocket.Test.BI.Reference Extends %RegisteredObject
{

/// The figures of the reference file of the engine for the as-of date, read through the rules bridge
/// (ocudocket_io.expected:read), or an empty string when the install's dataset is not the supplied one or the date has no file.
ClassMethod FileFigures(asOf As %String) As %DynamicObject
{
    Set dataset = ##class(OcuDocket.Core.Config).Dataset()
    If dataset '= "supplied" Quit ""
    Set args = [(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/"), (dataset), (asOf), ["step-1-engine"]]
    If $$$ISERR(##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found)) Quit ""
    If '$IsObject(found) || (found.%Size() = 0) Quit ""
    Quit found.%Get(0).figures
}

/// The engine's figures worked over the live tables, as {figure name: value}, through the rules core (the route that the
/// install's own figure comparison takes). A figure is in the answer when what the engine worked equals the reference file's, and
/// the first figure that differs ends the answer and is in difference. The status says whether they could be worked.
ClassMethod Worked(Output figures As %DynamicObject, Output difference As %DynamicObject) As %Status
{
    Set figures = {}, difference = ""
    Set sc = ##class(OcuDocket.Rules.Bridge).Plugins(.list)
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit sc
    Set context.Settings = ##class(OcuDocket.Ops.SettingDeclaration).Defaults()
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(context.Dataset))
    Do args.%Push(context.Dataset)
    Do args.%Push(context.AsOf)
    Do args.%Push(list)
    Do args.%Push(##class(OcuDocket.Core.Config).StepList())
    Do args.%Push(context.Plain())
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:compare_steps", args, .result)
    If $$$ISERR(sc) Quit sc
    Set iterator = result.compared.%GetIterator()
    While iterator.%GetNext(.index, .passed) {
        Do figures.%Set($Piece(passed.figure, "/", 2, *), passed.value)
    }
    If $IsObject(result.difference) Set difference = result.difference
    Quit $$$OK
}

/// The Kpi of the id in the list that the Kpi area answers, or an empty string.
ClassMethod Tile(id As %String) As %DynamicObject
{
    Set data = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List")).data
    Set iterator = data.%GetIterator()
    While iterator.%GetNext(.index, .kpi) {
        If kpi.id = id Quit
    }
    Quit $Select($IsObject($Get(kpi)) && (kpi.id = id): kpi, 1: "")
}

/// The raw value of one KPI as the reader gives it (the text of its one value), or "?" when it cannot be read or has none.
ClassMethod Raw(name As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.KpiGate).Read([{"name":(name), "dimension":""}], .values)
    If $$$ISERR(sc) Quit "?"
    Set entries = values.%Get(name _ "|")
    Quit $Select($IsObject(entries) && ($ClassName(entries) = "%Library.DynamicArray") && (entries.%Size() > 0): entries.%Get(0).value, 1: "?")
}

/// The expanded read of one KPI by its dimension as {label: value}, an object, or an empty string when it cannot be read.
ClassMethod Members(name As %String, dimension As %String) As %DynamicObject
{
    Set sc = ##class(OcuDocket.Product.KpiGate).Read([{"name":(name), "dimension":(dimension)}], .values)
    If $$$ISERR(sc) Quit ""
    Set found = {}
    Set entries = values.%Get(name _ "|" _ dimension)
    If '$IsObject(entries) || ($ClassName(entries) '= "%Library.DynamicArray") Quit found
    Set iterator = entries.%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        Do found.%Set(entry.label, entry.value)
    }
    Quit found
}

}
