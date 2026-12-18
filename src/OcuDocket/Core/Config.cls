/// The only reader of the OCUDOCKET_ environment values.
/// The as-of date, the dataset, the steps that are on, the demo setting, the two restore intervals and the weather values are
/// recorded once, at install, and read from the record afterwards.
Class OcuDocket.Core.Config Extends %RegisteredObject
{

/// The as-of date used only when no dataset manifest can be read: the snapshot date of the supplied dataset. The default is
/// the snapshotDate of the dataset's manifest (ManifestAsOf).
Parameter DefaultAsOf = "2026-12-11";

/// The default of OCUDOCKET_DEMO: the demo setting is off.
Parameter DefaultDemo = 0;

/// The default of OCUDOCKET_FRESH_AFTER, in minutes: a demo restores this long after the latest counting press.
Parameter DefaultFreshAfter = 10;

/// The default of OCUDOCKET_FRESH_CAP, in minutes: a demo restores no later than this long after the first counting press.
Parameter DefaultFreshCap = 30;

/// The default of OCUDOCKET_WEATHER_MINUTES, in minutes: how often the weather source is read.
Parameter DefaultWeatherMinutes = 10;

/// The default of OCUDOCKET_WEATHER_SOURCE: the base address of the US National Weather Service API. It applies when the variable
/// is absent from the environment. A variable that is present with an empty value means no source: no fetch (WeatherSourceFromEnvironment).
Parameter DefaultWeatherSource = "https://api.weather.gov";

/// The id of the supplied dataset.
Parameter DefaultDataset = "supplied";

/// The default account name.
Parameter DefaultUser = "sam";

/// The default password of that account.
Parameter DefaultPassword = "ocudocket";

/// The names a step can have, space separated. Step 0 is the skeleton and is always on.
Parameter StepNames = "0 1 2a health-view second-dataset 3 soft-goods back-test";

/// The value of an OCUDOCKET_ environment variable, or the default when it is unset or empty.
ClassMethod Env(name As %String, default As %String) As %String
{
    Set value = $SYSTEM.Util.GetEnviron(name)
    Quit $Select(value '= "": value, 1: default)
}

/// Whether the process environment holds the variable, with a value that is empty or not. Env cannot tell an absent variable from an
/// empty one (both read as empty); this can. It answers through the Python standard library's os module and raises an error when
/// that cannot be read (embedded Python could not be used).
ClassMethod IsSet(name As %String) As %Boolean
{
    Quit +##class(%SYS.Python).Import("os").environ."__contains__"(name)
}

/// The weather source the environment gives: the default when OCUDOCKET_WEATHER_SOURCE is absent, empty (no source) when it is
/// present with an empty value, else its value. The source comes back in source. An error status, with source empty, when the
/// value is empty and the environment cannot be asked whether the variable is present (embedded Python could not be used): no guess is made between the default and no
/// source.
ClassMethod WeatherSourceFromEnvironment(Output source As %String) As %Status
{
    Set name = "OCUDOCKET_WEATHER_SOURCE"
    Set source = ..Env(name, "")
    If source '= "" Quit $$$OK
    Set present = "", cause = ""
    Try {
        Set present = ..IsSet(name)
    } Catch exception {
        Set present = "", cause = exception.DisplayString()
    }
    If present = "" Quit $$$ERROR($$$GeneralError, "The environment cannot be asked whether " _ name _ " is set: embedded Python could not be used (" _ cause _ "). It is not known whether the weather source is the default or empty.")
    Set source = $Select(present: "", 1: ..#DefaultWeatherSource)
    Quit $$$OK
}

/// The as-of date, YYYY-MM-DD: the date recorded at install, else the configured date, else the snapshot date of the manifest.
ClassMethod AsOf() As %String
{
    Set recorded = $Get(^OcuDocket.Config("asOf"))
    If recorded '= "" Quit recorded
    Set configured = ..Env("OCUDOCKET_AS_OF", "")
    If configured '= "" Quit configured
    Quit ..ManifestAsOf(..Dataset())
}

/// The snapshotDate of the dataset's manifest, read through OcuDocket.Product.Dataset.Manifest; DefaultAsOf when no manifest
/// can be read or its snapshotDate is not a date.
ClassMethod ManifestAsOf(dataset As %String) As %String
{
    Set date = ""
    Set sc = ##class(OcuDocket.Product.Dataset).Manifest(dataset, .manifest)
    If $$$ISOK(sc) Set date = manifest.%Get("snapshotDate")
    Quit $Select(..IsDate(date): date, 1: ..#DefaultAsOf)
}

/// Whether the demo setting is on (1) or off (0): the value recorded at install, else the configured value, else the default.
ClassMethod Demo() As %Boolean
{
    Quit +$Get(^OcuDocket.Config("demo"), ..Env("OCUDOCKET_DEMO", ..#DefaultDemo))
}

/// Minutes after the latest counting press that a demo restores: the value recorded at install, else the configured value, else DefaultFreshAfter.
ClassMethod FreshAfter() As %Integer
{
    Quit +$Get(^OcuDocket.Config("freshAfter"), ..Env("OCUDOCKET_FRESH_AFTER", ..#DefaultFreshAfter))
}

/// Minutes after the first counting press that a demo restores at the latest: the value recorded at install, else the
/// configured value, else 30.
ClassMethod FreshCap() As %Integer
{
    Quit +$Get(^OcuDocket.Config("freshCap"), ..Env("OCUDOCKET_FRESH_CAP", ..#DefaultFreshCap))
}

/// Minutes between two reads of the weather source: the value recorded at install, else the configured value, else 10.
ClassMethod WeatherMinutes() As %Integer
{
    Quit +$Get(^OcuDocket.Config("weatherMinutes"), ..Env("OCUDOCKET_WEATHER_MINUTES", ..#DefaultWeatherMinutes))
}

/// The address of the weather source: the value recorded at install (an empty record means no source), else the environment's
/// (WeatherSourceFromEnvironment: the default when the variable is absent, empty when it is present and empty), else empty when
/// the environment cannot be asked.
ClassMethod WeatherSource() As %String
{
    If $Data(^OcuDocket.Config("weatherSource"))#2 Quit ^OcuDocket.Config("weatherSource")
    If $$$ISERR(..WeatherSourceFromEnvironment(.source)) Quit ""
    Quit source
}

/// The dataset id: the one recorded at install, else the configured or default id.
ClassMethod Dataset() As %String
{
    Quit $Get(^OcuDocket.Config("dataset"), ..Env("OCUDOCKET_DATASET", ..#DefaultDataset))
}

/// The name of the local account.
ClassMethod UserName() As %String
{
    Quit ..Env("OCUDOCKET_USER", ..#DefaultUser)
}

/// The password of the local account. It is read from the environment and never stored.
ClassMethod Password() As %String
{
    Quit ..Env("OCUDOCKET_PASSWORD", ..#DefaultPassword)
}

/// The folder of the copied package files: the manager directory plus ocudocket/. The package's copies of data/, expected/
/// and release/ in module.xml target the same place.
ClassMethod PackageFolder() As %String
{
    Quit ##class(%File).NormalizeDirectory($SYSTEM.Util.ManagerDirectory() _ "ocudocket")
}

/// The steps that are on, space separated, step 0 first: the list recorded at install, else the live computation (LiveSteps).
ClassMethod Steps() As %String
{
    Set recorded = $Get(^OcuDocket.Config("steps"))
    Quit $Select(recorded '= "": recorded, 1: ..LiveSteps())
}

/// The steps that are on (Steps) as an array of names, step 0 first.
ClassMethod StepList() As %DynamicArray
{
    Set list = []
    Set text = ..Steps()
    For i = 1:1:$Length(text, " ") {
        If $Piece(text, " ", i) '= "" Do list.%Push($Piece(text, " ", i))
    }
    Quit list
}

/// Whether the step is on. Step 0 is always on and an empty step is off. The steps may be given when the caller already holds them.
ClassMethod IsOn(step As %String, steps As %String = "") As %Boolean
{
    If step = "" Quit 0
    If step = "0" Quit 1
    If steps = "" Set steps = ..Steps()
    Quit ((" " _ steps _ " ") [ (" " _ step _ " "))
}

/// The steps from their sources: 0, then the lines of the copied release/steps, then the names in OCUDOCKET_STEPS (separated
/// by commas or spaces). Each name appears once, in that order.
ClassMethod LiveSteps() As %String
{
    Set steps = "0"
    Set text = ..ReleaseSteps() _ " " _ ..Env("OCUDOCKET_STEPS", "")
    Set text = $Translate(text, "," _ $Char(9, 10, 13), "    ")
    For i = 1:1:$Length(text, " ") {
        Set name = $Piece(text, " ", i)
        If (name '= "") && ((" " _ steps _ " ") '[ (" " _ name _ " ")) Set steps = steps _ " " _ name
    }
    Quit steps
}

/// The text of the copied release/steps, empty when the file is not there.
ClassMethod ReleaseSteps() As %String
{
    Set file = ..PackageFolder() _ "release/steps"
    If '##class(%File).Exists(file) Quit ""
    Set stream = ##class(%Stream.FileCharacter).%New()
    If $$$ISERR(stream.LinkToFile(file)) Quit ""
    Quit stream.Read(stream.Size)
}

/// The first name of the steps that is not one of the StepNames, or empty when every name is.
ClassMethod UnknownStep(steps As %String) As %String
{
    Set unknown = ""
    For i = 1:1:$Length(steps, " ") {
        Set name = $Piece(steps, " ", i)
        If (name '= "") && ((" " _ ..#StepNames _ " ") '[ (" " _ name _ " ")) {
            Set unknown = name
            Quit
        }
    }
    Quit unknown
}

/// Records the configured as-of date, dataset, steps, demo setting, restore intervals and weather values. An as-of date that is
/// not a calendar date YYYY-MM-DD is an error, and so is a step name outside StepNames, a demo value that is not 0 or 1, a
/// minutes value that is not a whole number of 1 or more, and a weather source that is neither empty nor an http:// or https://
/// address, or that cannot be told from the default (WeatherSourceFromEnvironment). A weather source that is absent from the
/// environment is recorded as the default, https://api.weather.gov; one that is present and empty is recorded empty, and the live
/// feed makes no fetch. Nothing is recorded when there is an error.
ClassMethod Record() As %Status
{
    Set dataset = ..Env("OCUDOCKET_DATASET", ..#DefaultDataset)
    Set asOf = ..Env("OCUDOCKET_AS_OF", "")
    If asOf = "" Set asOf = ..ManifestAsOf(dataset)
    If '..IsDate(asOf) {
        Quit $$$ERROR($$$GeneralError, "OCUDOCKET_AS_OF must be a date written YYYY-MM-DD.")
    }
    Set steps = ..LiveSteps()
    Set unknown = ..UnknownStep(steps)
    If unknown '= "" {
        Quit $$$ERROR($$$GeneralError, "The step " _ unknown _ " does not exist. The steps are " _ $Replace(..#StepNames, " ", ", ") _ ". Check OCUDOCKET_STEPS.")
    }
    Set demo = ..Env("OCUDOCKET_DEMO", ..#DefaultDemo)
    If (demo '= 0) && (demo '= 1) {
        Quit $$$ERROR($$$GeneralError, "OCUDOCKET_DEMO must be 0 or 1.")
    }
    Set freshAfter = ..Env("OCUDOCKET_FRESH_AFTER", ..#DefaultFreshAfter)
    Set freshCap = ..Env("OCUDOCKET_FRESH_CAP", ..#DefaultFreshCap)
    Set weatherMinutes = ..Env("OCUDOCKET_WEATHER_MINUTES", ..#DefaultWeatherMinutes)
    If '..IsMinutes(freshAfter) Quit ..MinutesError("OCUDOCKET_FRESH_AFTER")
    If '..IsMinutes(freshCap) Quit ..MinutesError("OCUDOCKET_FRESH_CAP")
    If '..IsMinutes(weatherMinutes) Quit ..MinutesError("OCUDOCKET_WEATHER_MINUTES")
    Set status = ..WeatherSourceFromEnvironment(.weatherSource)
    If $$$ISERR(status) Quit status
    If (weatherSource '= "") && ($Extract($ZConvert(weatherSource, "L"), 1, 7) '= "http://") && ($Extract($ZConvert(weatherSource, "L"), 1, 8) '= "https://") {
        Quit $$$ERROR($$$GeneralError, "OCUDOCKET_WEATHER_SOURCE must be empty or an address that starts with http:// or https://.")
    }
    Set ^OcuDocket.Config("asOf") = asOf
    Set ^OcuDocket.Config("dataset") = dataset
    Set ^OcuDocket.Config("steps") = steps
    Set ^OcuDocket.Config("demo") = +demo
    Set ^OcuDocket.Config("freshAfter") = +freshAfter
    Set ^OcuDocket.Config("freshCap") = +freshCap
    Set ^OcuDocket.Config("weatherMinutes") = +weatherMinutes
    Set ^OcuDocket.Config("weatherSource") = weatherSource
    Quit $$$OK
}

/// Records that the installer has ended: the instant, ISO 8601 UTC. It is the installer's last step.
ClassMethod RecordInstallEnded() As %Status
{
    Set ^OcuDocket.Config("installEnded") = ##class(OcuDocket.Core.Clock).Now()
    Quit $$$OK
}

/// The instant the installer ended, ISO 8601 UTC, or empty when it has not.
ClassMethod InstallEnded() As %String
{
    Quit $Get(^OcuDocket.Config("installEnded"))
}

/// Records that the installer has started: the instant, ISO 8601 UTC. Install() records it first, so that the
/// wait for the head objects can tell the rows written since the install started from the rows of an earlier life of the instance.
/// An instant recorded earlier stays while the install that ended last has no passed step after it (AfterInstallOutcome() is not
/// passed): an install that stopped, or that has not ended or not been judged yet, gave the instance no life, so a repeat on its
/// volume still judges that install's rows, and a candidate that failed in it still stops the repeat.
ClassMethod RecordInstallStarted() As %Status
{
    If (..InstallStarted() '= ""), (..AfterInstallOutcome() '= "passed") Quit $$$OK
    Set ^OcuDocket.Config("installStarted") = ##class(OcuDocket.Core.Clock).Now()
    Quit $$$OK
}

/// The instant RecordInstallStarted() recorded, ISO 8601 UTC: the start of the first install, or of the first install after an
/// install whose step after it passed. Empty when none was recorded.
ClassMethod InstallStarted() As %String
{
    Quit $Get(^OcuDocket.Config("installStarted"))
}

/// What the step after the install recorded for the install that ended last: passed or failed, or empty when the install has not
/// ended, when the step has recorded nothing, or when its record names an earlier install (a repeat install has ended since). The
/// record is written by OcuDocket.Ops.AfterInstall alone; this method only reads it.
ClassMethod AfterInstallOutcome() As %String
{
    Set ended = ..InstallEnded()
    If ended = "" Quit ""
    If $Get(^OcuDocket.Config("afterInstall", "for")) '= ended Quit ""
    Set outcome = $Get(^OcuDocket.Config("afterInstall"))
    Quit $Select((outcome = "passed") || (outcome = "failed"): outcome, 1: "")
}

/// Records the full name the installer gave an account it made, so that a press can show it: the API's process cannot read the
/// security tables. A full name recorded earlier is replaced, and an empty full name takes the record away.
ClassMethod RecordFullName(name As %String, fullName As %String)
{
    If name = "" Quit
    If fullName = "" {
        Kill ^OcuDocket.Config("fullName", name)
    } Else {
        Set ^OcuDocket.Config("fullName", name) = fullName
    }
}

/// The full name recorded for the account, or empty when none is.
ClassMethod FullName(name As %String) As %String
{
    If name = "" Quit ""
    Quit $Get(^OcuDocket.Config("fullName", name))
}

/// Records the plug-in features the install's scan found (OcuDocket.Rules.Bridge.RecordFeatures): the ids, and soft-goods once when
/// a plug-in names that step or a soft goods provider is loaded, as JSON text in one node. The status call reads them with PluginFeatures and never scans.
ClassMethod RecordPluginFeatures(features As %DynamicArray)
{
    Set ^OcuDocket.Config("pluginFeatures") = $Select($IsObject(features): features.%ToJSON(), 1: "[]")
}

/// The plug-in features the install recorded, as a list of text. An empty list when none is recorded or the record cannot be
/// read.
ClassMethod PluginFeatures() As %DynamicArray
{
    Set features = []
    Set text = $Get(^OcuDocket.Config("pluginFeatures"))
    If text = "" Quit features
    Try {
        Set read = [].%FromJSON(text)
        If read.%IsA("%Library.DynamicArray") {
            Set kept = []
            For i = 0:1:read.%Size() - 1 {
                If (read.%GetTypeOf(i) = "string") && (read.%Get(i) '= "") Do kept.%Push(read.%Get(i))
            }
            Set features = kept
        }
    } Catch {
        Set features = []
    }
    Quit features
}

/// Whether the text is a whole number of minutes, 1 or more.
ClassMethod IsMinutes(text As %String) As %Boolean
{
    Quit (text ? 1.N) && (+text >= 1)
}

/// The refusal of a minutes value, naming its variable.
ClassMethod MinutesError(name As %String) As %Status
{
    Quit $$$ERROR($$$GeneralError, name _ " must be a whole number of minutes, 1 or more.")
}

/// Whether the text is a calendar date written YYYY-MM-DD.
ClassMethod IsDate(text As %String) As %Boolean
{
    If text '? 4N1"-"2N1"-"2N Quit 0
    Set valid = 0
    Try {
        Set horolog = $ZDateH(text, 3)
        Set valid = 1
    } Catch {
        Set valid = 0
    }
    Quit valid
}

}
