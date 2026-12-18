/// The base of a text catalog. A catalog class holds the sentences of one area under its Prefix, as JSON in its XData
/// Entries, so that ci/catalogs.py reads them from the source without an instance. The renderer finds a catalog by its
/// Prefix: the first segment of a key.
Class OcuDocket.Text.Catalog Extends %RegisteredObject [ Abstract ]
{

/// The first segment of every key of this catalog.
Parameter Prefix As STRING;

/// The step that switches this catalog on (OcuDocket.Core.Config.StepNames). A catalog with no step is off: the renderer
/// does not find it.
Parameter Step As STRING;

/// The class's own entries: a JSON object whose values are the text, or {"text": ..., "allow": [...]}.
ClassMethod Entries() As %DynamicObject
{
    Set xdata = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||Entries")
    If '$IsObject(xdata) Quit {}
    Quit {}.%FromJSON(xdata.Data)
}

}
