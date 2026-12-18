Include %occErrors

/// The retention of the weather feed's data: what a feed command (OcuDocket.Flow.Feed) removes once its writes have succeeded and
/// before its recompute (a command whose write failed prunes nothing), so that the feed's readings and messages do not grow without
/// bound; its events do, one for each attempt (see below). Prune removes three kinds, in this order:
///
/// - the readings of the weather source older than 14 days before the instant of the attempt (never the recorded sample's, and
///   never a humid period record), through the data API;
/// - whatever their age, the weather source's forecast rows that the storm warning no longer needs (PruneForecasts, below),
///   through the data API;
/// - the completed feed messages of the interoperability message store older than 14 days before the instant: the request (the
///   feed command), its reply and both bodies, with the command's rows.
///
/// The forecast rows (U-120, U-110). Each good fetch of the live feed writes its own forecast rows (its uid names the fetch), so the
/// stored readings keep the previous good fetch beside the newest, and the storm warning (storm_warning.detect) works both. A
/// fetch is one distinct dataTime among the source's forecast rows. PruneForecasts keeps every forecast row of the newest two
/// fetches and, of the older fetches, for each hour before the newest fetch's time, only the newest row that holds that hour (the
/// hours that a view of a fetch takes from the fetches before it). It removes every other forecast row of the source. A current
/// row, a recorded-sample row, a feed event and a humid period record are never removed by it, so the rows kept are at most those
/// of two fetches and one for each past hour within the 14 days.
///
/// A feed event is never removed (the counts of OcuDocket.Ops.FeedHealthKpi are of every stored event), nor a message that is not
/// completed, a message of any other class, or an entry of the event log. A row exactly 14 days old stays. The cutoff comes from
/// the instant given, never from the clock. Each kind is removed in batches of at most Batch rows for each call, so a store that
/// grew before the prune existed is caught up over a few attempts.
Class OcuDocket.Product.FeedRetention Extends %RegisteredObject
{

/// The days of data that stay, in seconds.
Parameter KeepSeconds = 1209600;

/// The most rows of each kind (old readings, forecast rows, messages) that one Prune removes.
Parameter Batch = 500;

/// The source whose readings are removed, and the object that holds them.
Parameter Source = "weather-source";

Parameter ReadingsObject = "OcuHumidityReading";

/// The reading type of the rows PruneForecasts works.
Parameter Forecast = "forecast";

/// The classes of the messages that are removed: the feed command and its reply.
Parameter RequestClass = "OcuDocket.Flow.Feed";

Parameter ReplyClass = "OcuDocket.Flow.Outcome";

/// The status of a completed message header ($$$eMessageStatusCompleted).
Parameter Completed = 9;

/// Removes the readings older than 14 days before the instant (YYYY-MM-DDTHH:MM:SSZ), then the forecast rows no longer needed,
/// then the messages older than 14 days. It stops at the first error and answers it.
ClassMethod Prune(instant As %String) As %Status
{
    Set sc = $$$OK
    Try {
        Set cutoff = ..Cutoff(instant)
        Set sc = ..PruneReadings(cutoff)
        If $$$ISOK(sc) Set sc = ..PruneForecasts()
        If $$$ISOK(sc) Set sc = ..PruneMessages($Translate($Extract(cutoff, 1, 19), "T", " "))
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Quit sc
}

/// The instant 14 days before the instant, in the form of the instant.
ClassMethod Cutoff(instant As %String) As %String
{
    Set h = $ZDateTimeH($Translate($Extract(instant, 1, 19), "T", " "), 3)
    Set total = ($Piece(h, ",", 1) * 86400) + $Piece(h, ",", 2) - ..#KeepSeconds
    Quit $Translate($ZDateTime((total \ 86400) _ "," _ (total # 86400), 3, 1), " ", "T") _ "Z"
}

/// Deletes the weather source's readings whose dataTime is before the cutoff (YYYY-MM-DDTHH:MM:SSZ), at most Batch of them.
ClassMethod PruneReadings(cutoff As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP ? uid FROM SC_Data." _ ..#ReadingsObject _ " WHERE source = ? AND dataTime < ?", ..#Batch, ..#Source, cutoff)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The old readings cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set uids($Increment(count)) = result.%GetData(1)
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The old readings cannot be read: SQLCODE " _ result.%SQLCODE)
    Quit ..DeleteReadings(.uids, +$Get(count))
}

/// Deletes the weather source's forecast rows that no storm warning view needs (see the class description), at most Batch of
/// them. One read of the source's forecast rows, worked in memory (the instants are ISO text, so they compare as text).
ClassMethod PruneForecasts() As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT uid, readingHour, dataTime FROM SC_Data." _ ..#ReadingsObject _ " WHERE source = ? AND readingType = ?", ..#Source, ..#Forecast)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The forecast readings cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set count = $Increment(count)
        Set rows(count) = result.%GetData(1), hours(count) = result.%GetData(2), times(count) = result.%GetData(3)
        Set fetches(result.%GetData(3)) = ""
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The forecast readings cannot be read: SQLCODE " _ result.%SQLCODE)
    If '$Get(count) Quit $$$OK
    Set newest = $Order(fetches(""), -1)
    Set previous = $Order(fetches(newest), -1)
    // The newest row of each past hour among the older fetches. ] compares as text, which is how the instants order.
    For i = 1:1:count {
        If (times(i) = newest) || (times(i) = previous) Continue
        If newest ] hours(i) {
            If ('$Data(latest(hours(i)))) || (times(i) ] latest(hours(i))) Set latest(hours(i)) = times(i)
        }
    }
    Set removed = 0
    For i = 1:1:count {
        If (times(i) = newest) || (times(i) = previous) Continue
        If (newest ] hours(i)) && (times(i) = latest(hours(i))) Continue
        If removed >= ..#Batch Quit
        Set uids($Increment(removed)) = rows(i)
    }
    Quit ..DeleteReadings(.uids, removed)
}

/// Deletes the readings with the uids uids(1) to uids(count), through the data API. It stops at the first error and answers it.
ClassMethod DeleteReadings(ByRef uids, count As %Integer) As %Status [ Private ]
{
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#ReadingsObject)
    Set sc = $$$OK
    For i = 1:1:count {
        Set sc = ##class(OcuDocket.Product.DataApi).Delete(path, uids(i))
        If $$$ISERR(sc) Quit
    }
    Quit sc
}

/// Deletes the completed feed commands created before the cutoff (YYYY-MM-DD HH:MM:SS, UTC), at most Batch of them, with their
/// replies and the bodies of both. A header that is not completed stays.
ClassMethod PruneMessages(cutoff As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP ? ID, MessageBodyId, SessionId FROM Ens.MessageHeader WHERE MessageBodyClassName = ? AND Status = ? AND TimeCreated < ?", ..#Batch, ..#RequestClass, ..#Completed, cutoff)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The old feed messages cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set count = $Increment(count)
        Set ids(count) = result.%GetData(1), bodies(count) = result.%GetData(2), sessions(count) = result.%GetData(3)
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The old feed messages cannot be read: SQLCODE " _ result.%SQLCODE)
    Set sc = $$$OK
    For i = 1:1:+$Get(count) {
        Set sc = ..DeleteReplies(ids(i), sessions(i))
        If $$$ISOK(sc) Set sc = ..DeleteMessage(ids(i), ..#RequestClass, bodies(i))
        If $$$ISERR(sc) Quit
    }
    Quit sc
}

/// Deletes the replies of the request header (the headers of the reply class in the request's session whose CorrespondingMessageId
/// is its ID) and their bodies. The session narrows the read: the header table has no index on CorrespondingMessageId.
ClassMethod DeleteReplies(requestId As %String, sessionId As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT ID, MessageBodyId FROM Ens.MessageHeader WHERE SessionId = ? AND CorrespondingMessageId = ? AND MessageBodyClassName = ?", sessionId, requestId, ..#ReplyClass)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The replies of the feed message " _ requestId _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set count = $Increment(count)
        Set ids(count) = result.%GetData(1), bodies(count) = result.%GetData(2)
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The replies of the feed message " _ requestId _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    Set sc = $$$OK
    For i = 1:1:+$Get(count) {
        Set sc = ..DeleteMessage(ids(i), ..#ReplyClass, bodies(i))
        If $$$ISERR(sc) Quit
    }
    Quit sc
}

/// Deletes the body of a message (a body that is already gone is not an error: the shared extent of message bodies answers that a
/// missing ID is not an instance of the class) and then its header.
ClassMethod DeleteMessage(headerId As %String, bodyClass As %String, bodyId As %String) As %Status
{
    If bodyId '= "" {
        Set sc = $ClassMethod(bodyClass, "%DeleteId", bodyId)
        If $$$ISERR(sc) && '$System.Status.Equals(sc, $$$DeleteObjectNotFound, $$$NotAnInstanceError) Quit sc
    }
    Set sc = ##class(Ens.MessageHeader).%DeleteId(headerId)
    If $$$ISERR(sc) && '$System.Status.Equals(sc, $$$DeleteObjectNotFound) Quit sc
    Quit $$$OK
}

}
