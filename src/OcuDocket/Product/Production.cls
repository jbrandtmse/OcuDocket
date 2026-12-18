/// The product's production, the one place that changes its configuration or calls the director. An item is added to the
/// configuration only: the production's class is never edited. A story that needs an item running starts it with StartItem,
/// after the package manager's transaction has ended.
Class OcuDocket.Product.Production Extends %RegisteredObject
{

/// The product's default production.
Parameter Name = "SC.Core.BP.SCDefaultProduction";

/// Adds the item to the production's configuration when no item has its name, and saves the configuration. The settings are an
/// array of {target, name, value} or empty. A recompile of the product's class drops the item, so every run checks for it.
ClassMethod EnsureItem(name As %String, className As %String, poolSize As %Integer = 1, enabled As %Boolean = 1, settings As %DynamicArray = "") As %Status
{
    Set production = ##class(Ens.Config.Production).%OpenId(..#Name)
    If '$IsObject(production) Quit $$$ERROR($$$GeneralError, "The production " _ ..#Name _ " cannot be opened.")
    If ..HasItem(name) Quit $$$OK
    Set item = ##class(Ens.Config.Item).%New()
    Set item.Name = name, item.ClassName = className, item.PoolSize = poolSize, item.Enabled = enabled
    Do ..PutSettings(item, settings)
    Do production.Items.Insert(item)
    Quit production.%Save()
}

/// Puts each setting, an object {target, name, value}, on the item: the value of a setting the item holds is replaced, and a
/// setting it lacks is added. Returns 1 when anything changed. It saves nothing.
ClassMethod PutSettings(item As Ens.Config.Item, settings As %DynamicArray) As %Boolean [ Private ]
{
    Set changed = 0
    If '$IsObject(settings) Quit 0
    Set iterator = settings.%GetIterator()
    While iterator.%GetNext(.index, .setting) {
        Set found = 0
        For position = 1:1:item.Settings.Count() {
            Set entry = item.Settings.GetAt(position)
            If (entry.Target = setting.target) && (entry.Name = setting.name) {
                Set found = 1
                If entry.Value '= setting.value {
                    Set entry.Value = setting.value
                    Do item.Settings.SetAt(entry, position)
                    Set changed = 1
                }
                Quit
            }
        }
        If 'found {
            Set entry = ##class(Ens.Config.Setting).%New()
            Set entry.Target = setting.target, entry.Name = setting.name, entry.Value = setting.value
            Do item.Settings.Insert(entry)
            Set changed = 1
        }
    }
    Quit changed
}

/// Sets the settings, an array of {target, name, value}, on an item that the configuration holds: a value that differs is
/// replaced, a setting the item lacks is added, and the configuration is saved only when something changed. The running
/// production is not touched (UpdateIfNeeded applies the change). An item the configuration does not hold is refused.
ClassMethod SetItemSettings(name As %String, settings As %DynamicArray) As %Status
{
    Set production = ##class(Ens.Config.Production).%OpenId(..#Name)
    If '$IsObject(production) Quit $$$ERROR($$$GeneralError, "The production " _ ..#Name _ " cannot be opened.")
    Set item = ""
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = name Set item = production.Items.GetAt(i) Quit
    }
    If '$IsObject(item) Quit $$$ERROR($$$GeneralError, "The production holds no item " _ name _ ".")
    If '..PutSettings(item, settings) Quit $$$OK
    Set sc = item.%Save()
    If $$$ISOK(sc) Set sc = production.%Save()
    Quit sc
}

/// Applies the configuration to the running production when it needs an update (the director says so), and sets updated to 1
/// then. A production that needs none is left alone. timeout is the seconds the director's update waits for a job to stop: the
/// director's own wait (10 seconds) when it is empty.
ClassMethod UpdateIfNeeded(Output updated As %Boolean, timeout As %Integer = "") As %Status
{
    Set updated = 0
    If '##class(Ens.Director).ProductionNeedsUpdate() Quit $$$OK
    Set updated = 1
    If timeout = "" Quit ##class(Ens.Director).UpdateProduction()
    Quit ##class(Ens.Director).UpdateProduction(timeout)
}

/// Whether the production's configuration holds an item of that name. Whether that item is enabled is in enabled.
ClassMethod HasItem(name As %String, Output enabled As %Boolean) As %Boolean
{
    Set enabled = 0
    Set production = ##class(Ens.Config.Production).%OpenId(..#Name)
    If '$IsObject(production) Quit 0
    Set found = 0
    For i = 1:1:production.Items.Count() {
        If production.Items.GetAt(i).Name = name Set found = 1, enabled = production.Items.GetAt(i).Enabled Quit
    }
    Quit found
}

/// Whether the product's production is running in this namespace.
ClassMethod IsRunning() As %Boolean
{
    Set running = ##class(Ens.Director).IsProductionRunning(.name)
    Quit running && (name = ..#Name)
}

/// Starts the item: an item that is disabled is enabled (which updates the running production), and an item that is enabled
/// already gets an update of the production, which starts the jobs it lacks. Returns an error status for an item the
/// configuration does not hold.
ClassMethod StartItem(name As %String) As %Status
{
    If '##class(Ens.Config.Production).%ExistsId(..#Name) Quit $$$ERROR($$$GeneralError, "The production " _ ..#Name _ " cannot be opened.")
    If '..HasItem(name, .enabled) Quit $$$ERROR($$$GeneralError, "The production holds no item " _ name _ ".")
    If enabled Quit ##class(Ens.Director).UpdateProduction()
    Quit ##class(Ens.Director).EnableConfigItem(name, 1, 1)
}

/// Disables the item and waits up to wait seconds until it has no job. With update empty the disable updates the running
/// production with the production's own update timeout (its UpdateTimeout setting, 10 seconds when it sets none). With update a
/// number, the disable only marks the item and the production is then updated for up to update seconds, which is how long the
/// update waits for the item's busy job to go down; the wait seconds of the poll start after it. An error status for an item the
/// configuration does not hold, or when the item does not stop (it is enabled again; an update that returns an error leaves the item
/// disabled, as the error is returned at once).
ClassMethod StopItem(name As %String, wait As %Integer = 30, update As %Integer = "") As %Status
{
    If '..HasItem(name) Quit $$$ERROR($$$GeneralError, "The production holds no item " _ name _ ".")
    If update = "" {
        Set sc = ##class(Ens.Director).EnableConfigItem(name, 0, 1)
    } Else {
        Set sc = ##class(Ens.Director).EnableConfigItem(name, 0, 0)
        If $$$ISOK(sc) Set sc = ##class(Ens.Director).UpdateProduction(update)
    }
    If $$$ISERR(sc) Quit sc
    For tries = 1:1:wait {
        If '..IsItemRunning(name) Quit
        Hang 1
    }
    If ..IsItemRunning(name) {
        Do ##class(Ens.Director).EnableConfigItem(name, 1, 1)
        Quit $$$ERROR($$$GeneralError, "The item " _ name _ " did not stop within " _ wait _ " seconds.")
    }
    Quit $$$OK
}

/// Replaces the item's jobs: stops the item (StopItem), enables it, and waits up to wait seconds until it runs again, so that
/// only that item's new job loads the Python files changed since its old job loaded them (the test plug-in files a tier 2 test
/// planted, or the files an install over a running instance copied: OcuDocket.Ops.AfterInstall). Every other process keeps the
/// files it loaded and the bridge refuses it, so this is no substitute for the restart of the instance that AD-1 requires after
/// the packages change. update is passed to StopItem: empty keeps the production's own update timeout, a number bounds the update
/// that waits for the item's busy job to go down. An error status for an item the configuration does not hold, or when the item
/// does not stop (it is enabled again) or does not run again in time.
ClassMethod RestartItem(name As %String, wait As %Integer = 30, update As %Integer = "") As %Status
{
    Set sc = ..StopItem(name, wait, update)
    If $$$ISERR(sc) Quit sc
    Set sc = ##class(Ens.Director).EnableConfigItem(name, 1, 1)
    If $$$ISERR(sc) Quit sc
    For tries = 1:1:wait {
        If ..IsItemRunning(name) Quit
        Hang 1
    }
    If '..IsItemRunning(name) Quit $$$ERROR($$$GeneralError, "The item " _ name _ " did not run again within " _ wait _ " seconds.")
    Quit $$$OK
}

/// Whether the running item has at least one job: each running item lists one row for each job of its pool. Only a row that names
/// a job counts. An uncompleted business process instance is listed under its bare id with an empty Job, so a waiting analysis is
/// no job of its item.
ClassMethod IsItemRunning(name As %String) As %Boolean
{
    Set result = ##class(%ResultSet).%New("Ens.Util.Statistics:EnumerateJobStatus")
    If $$$ISERR(result.Execute(name)) Quit 0
    Set found = 0
    While 'found && result.Next() {
        If result.Get("Job") '= "" Set found = 1
    }
    Quit found
}

/// A business service object of the registered, enabled item, from which code outside the production sends. An error status
/// when the production does not run, the item is not registered or not enabled, or the production is quiescent.
ClassMethod CreateService(name As %String, Output service As Ens.BusinessService) As %Status
{
    Set service = ""
    Quit ##class(Ens.Director).CreateBusinessService(name, .service)
}

}
