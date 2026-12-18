/// What one request needs to know and nothing computed from the clock: the dataset, the as-of date, the dataset's horizon, the
/// settings, and the state version as it stood when the context was made. The router holds one for each request (Load, or
/// Recorded for an area whose FullContext is 0) and an area reads it with Area.Context(); everything computed from the dataset
/// takes its dates from it and never reads the clock.
Class OcuDocket.Core.Context Extends %RegisteredObject
{

/// The id of the dataset (Config.Dataset).
Property Dataset As %String;

/// The as-of date, YYYY-MM-DD (Config.AsOf).
Property AsOf As %String;

/// The last date the dataset covers, YYYY-MM-DD: the horizon of its manifest. Empty when the manifest names none.
Property Horizon As %String;

/// The settings: an object of setting uid to its settingValue, the text of the OcuSetting record.
Property Settings As %DynamicObject;

/// The state version (OcuDocket.Core.StateVersion.Current) as it stood when the context was made, read before anything else, so
/// that the envelope of an answer says the version from before the route ran. Reload leaves it.
Property StateVersion As %String;

/// Loads one context: the state version first, then the dataset and the as-of date from Config, the horizon from the dataset's manifest (read through
/// OcuDocket.Product.Dataset.Manifest), and the settings from the OcuSetting table (Reload). An unreadable manifest or table is
/// an error status, and the context is then empty.
ClassMethod Load(Output context As OcuDocket.Core.Context) As %Status
{
    Set context = ""
    Set loaded = ##class(OcuDocket.Core.Context).%New()
    Set loaded.StateVersion = ##class(OcuDocket.Core.StateVersion).Current()
    Set sc = loaded.Reload()
    If $$$ISOK(sc) Set context = loaded
    Quit sc
}

/// The context of a call that needs only what the install recorded: the state version, then the dataset and the as-of date from
/// Config. It queries no table and, once an install recorded the as-of date, reads no manifest (before that Config.AsOf falls
/// back to the manifest's date, and to its default when no manifest can be read), so it cannot fail on either; the horizon is
/// empty and the settings are an empty object. The status call holds this one, so that a missing manifest copy or a broken settings table does not stop the
/// screen's heartbeat.
ClassMethod Recorded() As OcuDocket.Core.Context
{
    Set context = ##class(OcuDocket.Core.Context).%New()
    Set context.StateVersion = ##class(OcuDocket.Core.StateVersion).Current()
    Set context.Dataset = ##class(OcuDocket.Core.Config).Dataset()
    Set context.AsOf = ##class(OcuDocket.Core.Config).AsOf()
    Set context.Horizon = ""
    Set context.Settings = {}
    Quit context
}

/// Loads the dataset, the as-of date, the horizon and the settings again, in place, from where Load reads them; the state version
/// stays as Load read it. A command that writes a setting calls it before it
/// continues, so that its context says what the setting now holds. The settings are read with %ExecDirectNoPriv, because the
/// account of the API holds the read of the data but no SQL privilege on the table. An unreadable manifest or table is an error
/// status and leaves the fields as they were.
Method Reload() As %Status
{
    Set sc = $$$OK
    Try {
        Set dataset = ##class(OcuDocket.Core.Config).Dataset()
        Set asOf = ##class(OcuDocket.Core.Config).AsOf()
        Set sc = ##class(OcuDocket.Product.Dataset).Manifest(dataset, .manifest)
        If $$$ISOK(sc) Set sc = ..ReadSettings(.settings)
        If $$$ISOK(sc) {
            Set ..Dataset = dataset
            Set ..AsOf = asOf
            Set ..Horizon = manifest.%Get("horizon", "")
            Set ..Settings = settings
        }
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// The four fields as plain data, for a call across the bridge: {dataset, asOf, horizon, settings}, the settings being an object
/// of setting uid to its text (an empty object while none is loaded).
Method Plain() As %DynamicObject
{
    Set settings = $Select($IsObject(..Settings): ..Settings, 1: {})
    Quit {"dataset":(..Dataset), "asOf":(..AsOf), "horizon":(..Horizon), "settings":(settings)}
}

/// The settings of the OcuSetting table as an object of uid to settingValue.
ClassMethod ReadSettings(Output settings As %DynamicObject) As %Status
{
    Set settings = {}
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT uid, settingValue FROM SC_Data.OcuSetting ORDER BY uid")
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The settings could not be read.")
    While result.%Next() {
        Do settings.%Set(result.%Get("uid"), result.%Get("settingValue"))
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The settings could not be read.")
    Quit $$$OK
}

}
