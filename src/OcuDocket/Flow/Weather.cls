/// The weather service: the timer of the production item OcuDocket Weather (OcuDocket.Ops.WeatherItem). On each tick of its
/// adapter it reads the clock once (Clock.Now()) and, when Due answers 1, makes one attempt: it asks the National Weather Service
/// through ocudocket_io.weather_feed (Bridge.Call) at the address the install recorded (Config.WeatherSource()), and queues one
/// OcuDocket.Flow.Feed to the change item with the outcome and the rows. The instant is the attempt's attemptedAt and the dataTime
/// of every row. An attempt is due when the address is not empty, the instance is ready (SavedCopy.IsReady()), no install is under
/// way (Config.InstallStarted() sorts after Config.InstallEnded()), and no attempt has been made, or Config.WeatherMinutes()
/// minutes (at least 1) have passed since the start of the last one. The start of the last attempt is kept in the private memory
/// of the item's job, so a restarted item attempts at once.
/// Nothing raises past the service: a bridge or Python error, or an answer of the bridge that is not the answer of
/// ocudocket_io.weather_feed, makes the attempt a no-answer one; the event log holds a warning with the failure text of every
/// attempt that did not end good, and a failure to send is a warning too. The tick always returns OK. The service writes nothing
/// itself.
Class OcuDocket.Flow.Weather Extends Ens.BusinessService
{

Parameter ADAPTER = "Ens.InboundAdapter";

/// The seconds one request waits for an answer.
Parameter Timeout = 20;

/// The seconds between a request that failed and its one more try.
Parameter Pause = 5;

/// Whether an attempt is due at now: the address is not empty, the instance is ready, no install is under way, and no attempt has
/// been made (last is empty) or the minutes have passed since its start; minutes below 1, or that are not a number, count as 1.
/// last and now are instants in the form of Clock.Now(). It reads no clock.
ClassMethod Due(source As %String, ready As %Boolean, installing As %Boolean, last As %String, now As %String, minutes As %Integer) As %Boolean
{
    If (source = "") || 'ready || installing Quit 0
    If last = "" Quit 1
    Set minutes = $Select(+minutes >= 1: +minutes, 1: 1)
    Quit (##class(OcuDocket.Flow.Reconcile).Elapsed(last, now) >= (minutes * 60))
}

/// Whether an attempt is due at now, from the instance's own state: Due over Config.WeatherSource(), Ready(), whether an install is
/// under way (Config.InstallStarted() sorts after Config.InstallEnded()) and Config.WeatherMinutes(). last is the start of the
/// last attempt, or empty. It reads no clock.
ClassMethod DueNow(last As %String, now As %String) As %Boolean
{
    Set installing = (##class(OcuDocket.Core.Config).InstallStarted() ] ##class(OcuDocket.Core.Config).InstallEnded())
    Quit ..Due(##class(OcuDocket.Core.Config).WeatherSource(), ..Ready(), installing, last, now, ##class(OcuDocket.Core.Config).WeatherMinutes())
}

/// Whether the instance is ready, by the one ready method (SavedCopy.IsReady).
ClassMethod Ready() As %Boolean
{
    Quit ##class(OcuDocket.Core.SavedCopy).IsReady()
}

/// Makes one attempt at the instant and builds the command that records it (Build over the bridge's answer). The command is always
/// built. A not-good attempt gives its failure text in detail, and a bridge or Python error or a malformed answer is the error
/// status, for the caller's warning.
ClassMethod Attempt(source As %String, attemptedAt As %String, timeout As %Numeric, pause As %Numeric, Output command As OcuDocket.Flow.Feed, Output detail As %String) As %Status
{
    Set args = []
    Do args.%Push(source)
    Do args.%Push(attemptedAt)
    Do args.%Push(timeout)
    Do args.%Push(pause)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.weather_feed:fetch", args, .result)
    Quit ..Build(sc, result, attemptedAt, .command, .detail)
}

/// The command that records the bridge's answer of one attempt at the instant: status is the bridge's status and result its
/// answer. A good answer (an object with the outcome good and a rows array) gives a good command holding the rows; any other of
/// the four outcomes gives a command of that outcome with no rows, and detail holds the answer's text of the failure. A bridge
/// error, or an answer that is not an object, holds no outcome of the four, or is good with no rows array, gives a no-answer
/// command with no rows, its text in detail, and the error status.
ClassMethod Build(status As %Status, result, attemptedAt As %String, Output command As OcuDocket.Flow.Feed, Output detail As %String) As %Status
{
    Set detail = ""
    Set command = ##class(OcuDocket.Flow.Feed).%New()
    Set command.AttemptedAt = attemptedAt
    Set command.Outcome = "no-answer"
    If $$$ISERR(status) {
        Set detail = $System.Status.GetOneStatusText(status)
        Quit status
    }
    Set outcome = "", rows = ""
    If $IsObject(result) && ($ClassName(result) = "%Library.DynamicObject") {
        If result.%GetTypeOf("outcome") = "string" Set outcome = result.%Get("outcome")
        Set rows = result.%Get("rows")
        If result.%GetTypeOf("detail") = "string" Set detail = result.%Get("detail")
    }
    If '$ListFind($ListFromString($Parameter("OcuDocket.Flow.Feed", "Outcomes")), outcome) {
        Set detail = "The weather answer holds no outcome of the four."
        Quit $$$ERROR($$$GeneralError, detail)
    }
    If outcome '= "good" {
        Set command.Outcome = outcome
        Quit $$$OK
    }
    If '$IsObject(rows) || ($ClassName(rows) '= "%Library.DynamicArray") {
        Set detail = "The weather answer is good and holds no rows array."
        Quit $$$ERROR($$$GeneralError, detail)
    }
    Set detail = ""
    Set command.Outcome = outcome
    Do command.Rows.Write(rows.%ToJSON())
    Quit $$$OK
}

/// Starts the job's memory empty: a restarted item attempts at once.
Method OnInit() As %Status
{
    Kill ^||OcuDocketWeather
    Quit $$$OK
}

/// On each tick: when DueNow, makes one attempt and queues its Feed to the change item, as the class description says. An attempt
/// that did not end good is a warning with its outcome and its failure text. Returns OK.
Method OnProcessInput(pInput As %RegisteredObject, Output pOutput As %RegisteredObject, ByRef pHint As %String) As %Status
{
    Set pOutput = ""
    Try {
        Set now = ##class(OcuDocket.Core.Clock).Now()
        If ..DueNow($Get(^||OcuDocketWeather("last")), now) {
            Set ^||OcuDocketWeather("last") = now
            Set sc = ..Attempt(##class(OcuDocket.Core.Config).WeatherSource(), now, ..#Timeout, ..#Pause, .command, .detail)
            If command.Outcome '= "good" {
                $$$LOGWARNING("The weather attempt at " _ now _ " ended " _ command.Outcome _ ": " _ detail)
            }
            Set sc = ..SendRequestAsync($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"), command)
            If $$$ISERR(sc) {
                $$$LOGWARNING("The weather attempt at " _ now _ " could not be sent to the change item: " _ $System.Status.GetOneStatusText(sc))
            }
        }
    } Catch exception {
        $$$LOGWARNING("The weather service failed: " _ exception.DisplayString())
    }
    Quit $$$OK
}

}
