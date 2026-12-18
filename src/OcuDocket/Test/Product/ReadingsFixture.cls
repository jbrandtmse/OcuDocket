/// A test helper, not a test: what the tests that store readings and build contexts share. LoadedContext, ContextWith and
/// SettingsWith give a context of the install or one with other settings; Candidates gives the recompute's candidates of a kind and
/// source for a context; MakeReading stores one reading of the readings object
/// through the data API; DeleteWhere deletes records of an object by a condition; StepOne switches step 1 on for the tests that
/// need its declarations (pausing the reconciler first) and Restore puts the install's record back; SetWeather and PutWeatherBack
/// save, set and put back the weather source's address and minutes; Mark and DeleteSince remove what a test wrote since a mark.
/// It answers statuses and values
/// and asserts nothing, so a test class asserts what it returns. STACK ONLY, NEVER A DEVELOPMENT SLOT: StepOne runs the install's
/// declarations and the other calls write and delete product records.
Class OcuDocket.Test.Product.ReadingsFixture Extends %RegisteredObject
{

/// The context of the install, loaded.
ClassMethod LoadedContext(Output context As OcuDocket.Core.Context) As %Status
{
    Set context = ""
    Quit ##class(OcuDocket.Core.Context).Load(.context)
}

/// A context of the install's dataset and as-of date whose settings are the object given.
ClassMethod ContextWith(settings As %DynamicObject, Output context As OcuDocket.Core.Context) As %Status
{
    Set sc = ..LoadedContext(.loaded)
    Set context = ""
    If $$$ISERR(sc) Quit sc
    Set context = ##class(OcuDocket.Core.Context).%New()
    Set context.Dataset = loaded.Dataset
    Set context.AsOf = loaded.AsOf
    Set context.Horizon = loaded.Horizon
    Set context.StateVersion = loaded.StateVersion
    Set context.Settings = settings
    Quit $$$OK
}

/// The loaded settings, as an object that is the caller's own, with the key set to the text.
ClassMethod SettingsWith(key As %String, text As %String, Output settings As %DynamicObject) As %Status
{
    Set settings = ""
    Set sc = ..LoadedContext(.loaded)
    If $$$ISERR(sc) Quit sc
    Set settings = ##class(%DynamicAbstractObject).%FromJSON(loaded.Plain().settings.%ToJSON())
    Do settings.%Set(key, text)
    Quit $$$OK
}

/// The candidates of the kind (and of the source, every source when it is empty) that the recompute's Python call
/// (ocudocket_io.recompute:run) returns for the context, as an array in the order the call gives them. The call gets the install's
/// dataset folder, step list, the context and the stored readings. A status is answered for what fails; nothing is asserted.
ClassMethod Candidates(context As OcuDocket.Core.Context, kind As %String, source As %String, Output found As %DynamicArray) As %Status
{
    Set found = []
    Set args = []
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(context.Dataset))
    Do args.%Push(##class(OcuDocket.Core.Config).StepList())
    Do args.%Push(context.Plain())
    Set readings = ##class(OcuDocket.Flow.Recompute).Readings()
    If '$IsObject(readings) Quit $$$ERROR($$$GeneralError, "The readings object cannot be loaded.")
    Do args.%Push(readings)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:run", args, .result)
    If $$$ISERR(sc) Quit sc
    Set iterator = result.candidates.%GetIterator()
    While iterator.%GetNext(.index, .candidate) {
        If (candidate.kind = kind) && ((source = "") || (candidate.fields.source = source)) Do found.%Push(candidate)
    }
    Quit $$$OK
}

/// The figures of expected/supplied/<as-of>/humidity.json for the install's dataset and as-of date (owner humidity), read through
/// ocudocket_io.expected:read, as an object of figure name to value (empty when the read fails). A status is answered when the read
/// fails or does not find exactly that one file; nothing is asserted.
ClassMethod Stated(Output figures As %DynamicObject) As %Status
{
    Set figures = {}
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(##class(OcuDocket.Core.Config).Dataset(), "string")
    Do args.%Push(##class(OcuDocket.Core.Config).AsOf(), "string")
    Do args.%Push(["humidity"])
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found)
    If $$$ISERR(sc) Quit sc
    If found.%Size() '= 1 Quit $$$ERROR($$$GeneralError, "The Humidity area's expected file of the install's as-of date is found " _ found.%Size() _ " times, not once.")
    Set figures = found.%Get(0).figures
    Quit $$$OK
}

/// Stores one reading of the readings object: the source, the hour and the humidity, of the type (forecast by default) and the dataTime (2026-12-11T05:30:00Z by default).
ClassMethod MakeReading(uid As %String, source As %String, hour As %String, humidity As %Numeric, type As %String = "forecast", dataTime As %String = "2026-12-11T05:30:00Z") As %Status
{
    Set record = {"uid": (uid), "source": (source), "readingHour": (hour), "humidity": (humidity), "readingType": (type), "dataTime": (dataTime)}
    Quit ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf("OcuHumidityReading"), record, .reply)
}

/// Deletes every record of the object (the name of a custom object, such as OcuHumidityReading) that the condition (SQL) selects,
/// through the data API, and answers how many remain, or -1 when the table cannot be read. A value the condition compares with is a ?
/// in it, and its value one of args, in order.
ClassMethod DeleteWhere(object As %String, condition As %String, args...) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data." _ object _ " WHERE " _ condition, args...)
    If result.%SQLCODE < 0 Quit -1
    While result.%Next() {
        Set uids(result.%Get("uid")) = ""
    }
    Set uid = ""
    For {
        Set uid = $Order(uids(uid))
        Quit:uid=""
        Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(object), uid)
    }
    Set count = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data." _ object _ " WHERE " _ condition, args...)
    If 'count.%Next() Quit -1
    Quit count.n
}

/// Saves the install's record of the weather source's address and of the minutes between two reads (^OcuDocket.Config
/// weatherSource and weatherMinutes, each saved as set or as not set), then sets them to the address and the minutes. The
/// record is saved once: a second call before PutWeatherBack sets the values again and keeps the first save.
ClassMethod SetWeather(source As %String, minutes As %Integer)
{
    If '$Data(^||OcuDocketWeatherSaved) {
        For key = "weatherSource", "weatherMinutes" {
            Set ^||OcuDocketWeatherSaved(key) = $Data(^OcuDocket.Config(key))
            If $Data(^OcuDocket.Config(key)) Set ^||OcuDocketWeatherSaved(key, "value") = ^OcuDocket.Config(key)
        }
    }
    Set ^OcuDocket.Config("weatherSource") = source
    Set ^OcuDocket.Config("weatherMinutes") = minutes
}

/// Puts the record of the weather source's address and minutes back as SetWeather saved it. Nothing happens when none is saved.
ClassMethod PutWeatherBack()
{
    If '$Data(^||OcuDocketWeatherSaved) Quit
    For key = "weatherSource", "weatherMinutes" {
        If ^||OcuDocketWeatherSaved(key) {
            Set ^OcuDocket.Config(key) = ^||OcuDocketWeatherSaved(key, "value")
        } Else {
            Kill ^OcuDocket.Config(key)
        }
    }
    Kill ^||OcuDocketWeatherSaved
}

/// The mark of an object (the name of a custom object, such as OcuFeedEvent): the highest row ID its table holds, 0 when none. The
/// rows written after the mark have a higher ID. -1 when the table cannot be read.
ClassMethod Mark(object As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(%ID) AS n FROM SC_Data." _ object)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.n
}

/// Deletes the rows of the object written after the mark that the condition (SQL) selects, through the data API, and answers how
/// many rows after the mark remain that it selects (DeleteWhere), or -1 when the table cannot be read.
ClassMethod DeleteSince(object As %String, mark As %Integer, condition As %String = "1 = 1") As %Integer
{
    Quit ..DeleteWhere(object, "%ID > " _ +mark _ " AND (" _ condition _ ")")
}

/// Pauses the reconciler, then saves the install's record (^OcuDocket.Config), switches steps 0 and 1 on and runs the declarations
/// through IssueKpiFixture.LoadHeads, which keeps the one saved copy. A failure, or an error thrown by the declarations, puts
/// everything back before it answers. A call while a saved copy is held (StepOne again before Restore, or IssueKpiFixture's Load)
/// answers an error and changes nothing, so the saved record is never overwritten by the switched one. The caller guards that an
/// install has ended and calls Restore when it is done.
ClassMethod StepOne() As %Status
{
    If ##class(OcuDocket.Test.Product.IssueKpiFixture).HeadsLoaded() Quit $$$ERROR($$$GeneralError, "StepOne was called while the install's record is already saved: call Restore first, which puts it back.")
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).PauseReconciler()
    If $$$ISERR(sc) {
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler()
        Quit sc
    }
    Try {
        Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).LoadHeads()
    } Catch ex {
        Set sc = ex.AsStatus()
    }
    If $$$ISERR(sc) Do ..Restore()
    Quit sc
}

/// Puts the install's record back (IssueKpiFixture.UnloadHeads), then resumes the reconciler. It does nothing when no record is
/// saved.
ClassMethod Restore() As %Status
{
    If '##class(OcuDocket.Test.Product.IssueKpiFixture).HeadsLoaded() Quit $$$OK
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).UnloadHeads()
    Quit ##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler()
}

}
