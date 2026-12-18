/// The status area: GET /v1/status answers the envelope around the status payload.
Class OcuDocket.Api.Status Extends OcuDocket.Api.Area
{

Parameter Prefix = "status";

Parameter Step = "0";

/// The status call is the screen's heartbeat, so it holds the recorded context only (OcuDocket.Core.Context.Recorded): a missing
/// manifest copy or an unreadable settings table does not stop it.
Parameter FullContext = 0;

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="GetStatus"/>
</Routes>
}

/// GET /v1/status: the envelope around the payload.
ClassMethod GetStatus() As %Status
{
    Quit ..Reply(..Get())
}

/// {stateVersion, capturedAt, resetNumber, restoredAt, startsFreshAt, changesStopped, serverTime, features}. A time that
/// does not exist is JSON null. startsFreshAt is the instant the list starts fresh (OcuDocket.Store.State.StartsFreshAt, worked from
/// the stored press times and the demo setting's two intervals), null while nothing is due, and changesStopped is the instance's
/// flag (OcuDocket.Store.State).
/// The state version is the one the context was made with, which is the version the envelope carries.
/// The features are the loaded areas' prefixes and the plug-ins' ids as the install recorded them (OcuDocket.Rules.Bridge.Features),
/// sorted, each once.
ClassMethod Get() As %DynamicObject
{
    Set data = {}
    Set data.stateVersion = ..Context().StateVersion
    Do ..SetOrNull(data, "capturedAt", ##class(OcuDocket.Core.SavedCopy).CapturedAt())
    Set data.resetNumber = ##class(OcuDocket.Core.SavedCopy).ResetNumber()
    Do ..SetOrNull(data, "restoredAt", ##class(OcuDocket.Core.SavedCopy).RestoredAt())
    Do ..SetOrNull(data, "startsFreshAt", ##class(OcuDocket.Store.State).StartsFreshAt(##class(OcuDocket.Core.Config).Demo(), ##class(OcuDocket.Core.Config).FreshAfter(), ##class(OcuDocket.Core.Config).FreshCap()))
    Do data.%Set("changesStopped", ##class(OcuDocket.Store.State).ChangesStopped(), "boolean")
    Set data.serverTime = ##class(OcuDocket.Core.Clock).Now()
    Set data.features = ..Features()
    Quit data
}

/// The sorted, de-duplicated union of the loaded areas' prefixes (read live) and the plug-ins' ids (the install's record).
ClassMethod Features() As %DynamicArray
{
    Kill union
    For list = ##class(OcuDocket.Api.Area).Prefixes(), ##class(OcuDocket.Rules.Bridge).Features() {
        Set iterator = list.%GetIterator()
        While iterator.%GetNext(.index, .feature) {
            Set union(feature) = ""
        }
    }
    Set features = [], feature = ""
    For {
        Set feature = $Order(union(feature))
        Quit:feature=""
        Do features.%Push(feature)
    }
    Quit features
}

/// Sets a property to the text, or to JSON null when the text is empty.
ClassMethod SetOrNull(object As %DynamicObject, name As %String, text As %String)
{
    If text = "" {
        Do object.%Set(name, "", "null")
    } Else {
        Do object.%Set(name, text)
    }
}

}
