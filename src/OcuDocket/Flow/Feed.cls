/// The feed command: the one command of one attempt of the weather service (OcuDocket.Flow.Weather), sent to the change item with
/// no press and no log entry. Run, in this order,
///
/// 1. checks the command before it writes anything: the outcome is good, no-answer, refused-connection or unreadable-answer, the
///    instant is of the form YYYY-MM-DDTHH:MM:SSZ, and, for a good attempt, every row is of the source weather-source with the
///    instant as its dataTime and a uid that starts with the source;
/// 2. creates one OcuFeedEvent with the instant and the outcome, for every outcome;
/// 3. for a good attempt, creates or updates the weather-source rows of OcuHumidityReading by uid: a uid the table holds for the
///    source is updated (humidity and dataTime), any other is created. A failed attempt writes no reading, and a row of any other
///    source is never written, updated or deleted;
/// 4. once the event and, for a good attempt, the readings are written, prunes through OcuDocket.Product.FeedRetention.Prune: the
///    readings older than 14 days, the forecast rows PruneForecasts no longer needs (Story 20.5) and the completed feed messages
///    older than 14 days. A failed write prunes nothing, and no feed event is ever removed;
/// 5. recomputes (Recompute.Apply: the plug-in detect, the own cubes, the candidate writer and the reconcile it queues), also
///    when a write of step 3 failed: the event and the rows written before the failure stay, so the recompute reads them, and the
///    failed write's error is the answer. When Apply answers an error (a bridge call that fails builds no cube), the command
///    builds the own cubes itself (Recompute.BuildOwnCubes), so the feed-health cube counts the event of every command whose event
///    was written; the answer is Apply's error with a build error added after it. A prune that failed is answered after the
///    recompute.
///
/// Rows holds the JSON array of the rows ocudocket_io.weather_feed answers: {uid, source, readingHour, humidity, readingType,
/// dataTime}, the humidity as numeric text. The command keeps its writes (KeepsWrites 1): once the event is written the state
/// version moves, also when a later write or the recompute fails. The change item refuses it while the instance is not ready.
Class OcuDocket.Flow.Feed Extends OcuDocket.Flow.Command
{

Parameter Step = "1";

Parameter KeepsWrites As BOOLEAN = 1;

/// The source of every row this command writes, and the only source it reads, updates or creates.
Parameter Source = "weather-source";

/// The custom object of the readings and the custom object of the events.
Parameter ReadingsObject = "OcuHumidityReading";

Parameter EventObject = "OcuFeedEvent";

/// The outcomes an attempt can end with.
Parameter Outcomes = "good,no-answer,refused-connection,unreadable-answer";

/// The reading types a row can hold.
Parameter ReadingTypes = "current,forecast";

/// The instant of the attempt, YYYY-MM-DDTHH:MM:SSZ: the event's attemptedAt and every row's dataTime.
Property AttemptedAt As %String;

/// The outcome of the attempt.
Property Outcome As %String;

/// The rows of a good attempt, as the JSON text of an array.
Property Rows As %Stream.GlobalCharacter;

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Set changed = 0
    Set sc = ..Check(.rows)
    If $$$ISERR(sc) Quit sc
    Set sc = ..WriteEvent()
    If $$$ISERR(sc) Quit sc
    Set changed = 1
    If ..Outcome = "good" {
        Set sc = ..WriteReadings(rows)
        If $$$ISERR(sc) {
            Do ..Recompute(context)
            Quit sc
        }
    }
    Set pruned = ##class(OcuDocket.Product.FeedRetention).Prune(..AttemptedAt)
    Set sc = ..Recompute(context)
    If $$$ISERR(sc) Quit sc
    Quit pruned
}

/// The recompute of step 5: Recompute.Apply, and when it answers an error, the build of the own cubes (Apply builds none after an
/// error of the bridge call). The answer is Apply's error, with the build's error added after it.
ClassMethod Recompute(context As OcuDocket.Core.Context) As %Status
{
    Set sc = ##class(OcuDocket.Flow.Recompute).Apply(context, .changed, .queued)
    If $$$ISERR(sc) Set sc = $$$ADDSC(sc, ##class(OcuDocket.Flow.Recompute).BuildOwnCubes())
    Quit sc
}

/// OK when the command is well formed, and rows the array of its rows (empty for a failed attempt). The error names the first
/// thing that is wrong. Nothing is written.
Method Check(Output rows As %DynamicArray) As %Status
{
    Set rows = []
    If '$ListFind($ListFromString(..#Outcomes), ..Outcome) Quit $$$ERROR($$$GeneralError, "The feed outcome " _ ..Outcome _ " is none of " _ ..#Outcomes _ ".")
    If '(..AttemptedAt?4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z") Quit $$$ERROR($$$GeneralError, "The feed instant " _ ..AttemptedAt _ " is not YYYY-MM-DDTHH:MM:SSZ.")
    If ..Outcome '= "good" Quit $$$OK
    Set sc = $$$OK
    Try {
        Do ..Rows.Rewind()
        Set parsed = ##class(%DynamicAbstractObject).%FromJSON(..Rows)
        If $ClassName(parsed) '= "%Library.DynamicArray" {
            Set sc = $$$ERROR($$$GeneralError, "The feed rows are not a JSON array.")
        } Else {
            Set iterator = parsed.%GetIterator()
            While $$$ISOK(sc) && iterator.%GetNext(.index, .row) {
                Set sc = ..CheckRow(row, index)
            }
            If $$$ISOK(sc) Set rows = parsed
        }
    } Catch exception {
        Set sc = $$$ERROR($$$GeneralError, "The feed rows cannot be read: " _ exception.DisplayString())
    }
    Quit sc
}

/// OK when the row is an object of this command's source, with a uid that starts with the source, this command's instant as its
/// dataTime, a reading type of the list, and an hour and a humidity.
Method CheckRow(row As %DynamicAbstractObject, index As %Integer) As %Status [ Private ]
{
    Set where = "The feed row " _ index
    If $IsObject(row) = 0 || ($ClassName(row) '= "%Library.DynamicObject") Quit $$$ERROR($$$GeneralError, where _ " is not an object.")
    If row.%Get("source") '= ..#Source Quit $$$ERROR($$$GeneralError, where _ " is of the source " _ row.%Get("source") _ ", and only " _ ..#Source _ " is written.")
    If $Extract(row.%Get("uid"), 1, $Length(..#Source) + 1) '= (..#Source _ "-") Quit $$$ERROR($$$GeneralError, where _ " has a uid that does not start with " _ ..#Source _ "-.")
    If row.%Get("dataTime") '= ..AttemptedAt Quit $$$ERROR($$$GeneralError, where _ " has a dataTime that is not the instant of the attempt.")
    If '$ListFind($ListFromString(..#ReadingTypes), row.%Get("readingType")) Quit $$$ERROR($$$GeneralError, where _ " has the reading type " _ row.%Get("readingType") _ ".")
    If '(row.%Get("readingHour")?4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z") Quit $$$ERROR($$$GeneralError, where _ " has an hour that is not YYYY-MM-DDTHH:MM:SSZ.")
    If '$IsValidNum(row.%Get("humidity")) Quit $$$ERROR($$$GeneralError, where _ " has a humidity that is not a number.")
    Quit $$$OK
}

/// Creates the event of the attempt.
Method WriteEvent() As %Status [ Private ]
{
    Set compact = $Translate(..AttemptedAt, "-:")
    Set uid = "feed-" _ compact _ "-" _ $Extract($Translate($System.Util.CreateGUID(), "{}-"), 1, 8)
    Set event = {"uid": (uid), "attemptedAt": (..AttemptedAt), "outcome": (..Outcome)}
    Quit ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf(..#EventObject), event, .reply)
}

/// Creates or updates the rows by uid: the uids the table holds for the source are read once, and a held uid gets its humidity and
/// dataTime updated while any other row is created. It stops at the first error.
Method WriteReadings(rows As %DynamicArray) As %Status [ Private ]
{
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#ReadingsObject)
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT uid FROM SC_Data." _ ..#ReadingsObject _ " WHERE source = ?", ..#Source)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The rows of " _ ..#ReadingsObject _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set held(result.%GetData(1)) = ""
    }
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The rows of " _ ..#ReadingsObject _ " cannot be read: SQLCODE " _ result.%SQLCODE)
    Set sc = $$$OK
    Set iterator = rows.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .row) {
        Set uid = row.%Get("uid")
        Set humidity = +row.%Get("humidity")
        If $Data(held(uid)) {
            Set changes = {}
            Do changes.%Set("humidity", humidity, "number")
            Do changes.%Set("dataTime", ..AttemptedAt, "string")
            Set sc = ##class(OcuDocket.Product.DataApi).Update(path, uid, changes)
        } Else {
            Set record = {"uid": (uid), "source": (..#Source), "readingHour": (row.%Get("readingHour")), "readingType": (row.%Get("readingType")), "dataTime": (..AttemptedAt)}
            Do record.%Set("humidity", humidity, "number")
            Set sc = ##class(OcuDocket.Product.DataApi).Create(path, record, .reply)
        }
    }
    Quit sc
}

}
