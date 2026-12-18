/// The type base of the production item declarations (rank 4): an item added to the product's production through the
/// production's configuration, or, for an item the product ships (Shipped), the settings of that item. The item is not started
/// here: a story that needs it running starts it after the package manager's transaction ends. A recompile of the product's
/// production class drops the item, so every run checks for it. The settings, when there are any, are the XData Settings, a JSON
/// array of {target, name, value}.
Class OcuDocket.Ops.ProductionItemDeclaration Extends OcuDocket.Core.Declaration [ Abstract ]
{

Parameter Rank = 4;

Parameter TypeName = "production item";

/// The item's name, which starts with OcuDocket and a space, or the product's own name of a shipped item.
Parameter ItemName;

/// The item's class.
Parameter ItemClass;

/// Whether the item is one the product ships (1): it keeps the product's own name, and the declaration only sets its settings, on
/// an item that the configuration holds. 0 means the item is ours: it has a name that starts with OcuDocket and a space, and is
/// added.
Parameter Shipped As BOOLEAN = 0;

/// The number of jobs of the item.
Parameter PoolSize = 1;

/// Whether the item is enabled.
Parameter Enabled = 1;

/// Adds the item to the production's configuration when no item has its name, or, for a shipped item, sets its settings.
ClassMethod Apply() As %Status
{
    If ..#Shipped Quit ##class(OcuDocket.Product.Production).SetItemSettings(..#ItemName, ..Settings())
    Quit ##class(OcuDocket.Product.Production).EnsureItem(..#ItemName, ..#ItemClass, ..#PoolSize, ..#Enabled, ..Settings())
}

/// The item's settings, as a JSON array; empty when the declaration has no XData Settings.
ClassMethod Settings() As %DynamicArray
{
    Set settings = ""
    Try {
        If ##class(%Dictionary.CompiledXData).%ExistsId($ClassName() _ "||Settings") {
            Set parsed = {}.%FromJSON(##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||Settings").Data)
            If $ClassName(parsed) = "%Library.DynamicArray" Set settings = parsed
        }
    } Catch {
        Set settings = ""
    }
    Quit settings
}

}
