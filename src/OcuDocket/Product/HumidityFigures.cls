/// The figure rule of the humidity KPI, worked from the stored readings only and never from the clock. Each source (the weather
/// source and the recorded sample) has its own newest current reading and its own newest forecast fetch:
///
/// - NOW is the source's current row with the newest dataTime (a tie: the newest readingHour);
/// - AHEAD is a forecast row of the source's newest forecast fetch (the newest dataTime of its forecast rows) whose readingHour is
///   at or after that dataTime cut to the hour;
/// - every other row is OTHER.
///
/// FigureOf names the member of one row. It is the source expression of the figure dimension of the humidity cube
/// (OcuDocket.Product.Cubes, HumidityCubeSource) and is called while the cube is built, so it reads no clock. It reads only what
/// Hold kept for the build in progress (the newest rows of each source and type, looked up once), else the table. Hold and
/// Release bracket one build (OcuDocket.Product.Cubes.Build); nothing stays held after it.
/// Reading finds the row that a member's value came from.
Class OcuDocket.Product.HumidityFigures Extends %RegisteredObject
{

/// The weather source's reading of now and its forecast peak.
Parameter LiveNow = "live-now";

Parameter LiveAhead = "live-ahead";

/// The recorded sample's reading of now and its forecast peak.
Parameter RecordedNow = "recorded-now";

Parameter RecordedAhead = "recorded-ahead";

/// Every other row.
Parameter Other = "other";

/// The two sources.
Parameter LiveSource = "weather-source";

Parameter RecordedSource = "recorded-sample";

/// The reading types of a current reading and of a forecast hour.
Parameter CurrentType = "current";

Parameter ForecastType = "forecast";

/// The table of the readings.
Parameter Table = "SC_Data.OcuHumidityReading";

/// The logical name of the humidity cube, the one cube whose build holds the newest rows (OcuDocket.Product.Cubes.Build).
Parameter Cube = "OcuDocketHumidity";

/// The half of the smallest step of a humidity (two decimals): a stored humidity matches a figure within it.
Parameter Tolerance = 0.005;

/// The name of the member of a row. The source gives the pair of members; a source that is neither of the two, and a row that is
/// neither its source's newest current reading nor an hour of its newest forecast fetch from the data hour on, is OTHER.
ClassMethod FigureOf(source As %String, type As %String, hour As %String, dataTime As %String) As %String
{
    Set now = ..NowMember(source), ahead = ..AheadMember(source)
    If now = "" Quit ..#Other
    If type = ..#CurrentType {
        If '..Lookup(source, ..#CurrentType, .newestTime, .newestHour) Quit ..#Other
        Quit $Select((dataTime = newestTime) && (hour = newestHour): now, 1: ..#Other)
    }
    If type = ..#ForecastType {
        If '..Lookup(source, ..#ForecastType, .newestTime) Quit ..#Other
        Set cut = ..HourOf(dataTime)
        Quit $Select((dataTime = newestTime) && ((hour = cut) || (hour ] cut)): ahead, 1: ..#Other)
    }
    Quit ..#Other
}

/// The members of a source: its now member and its ahead member, empty for a source that has none.
ClassMethod NowMember(source As %String) As %String
{
    Quit $Case(source, ..#LiveSource: ..#LiveNow, ..#RecordedSource: ..#RecordedNow, : "")
}

ClassMethod AheadMember(source As %String) As %String
{
    Quit $Case(source, ..#LiveSource: ..#LiveAhead, ..#RecordedSource: ..#RecordedAhead, : "")
}

/// The source of a member (empty for OTHER), and whether it is the member of a forecast peak.
ClassMethod SourceOf(member As %String, Output ahead As %Boolean) As %String
{
    Set ahead = 0
    If member = ..#LiveNow Quit ..#LiveSource
    If member = ..#RecordedNow Quit ..#RecordedSource
    Set ahead = 1
    If member = ..#LiveAhead Quit ..#LiveSource
    If member = ..#RecordedAhead Quit ..#RecordedSource
    Set ahead = 0
    Quit ""
}

/// The instant cut to its hour: the form of a readingHour (YYYY-MM-DDTHH:00:00Z).
ClassMethod HourOf(instant As %String) As %String
{
    Quit $Extract(instant, 1, 13) _ ":00:00Z"
}

/// The newest row of the source and the type, as Newest answers it, from what Hold kept when it kept the source and the type,
/// else from the table.
ClassMethod Lookup(source As %String, type As %String, Output dataTime As %String, Output hour As %String) As %Boolean [ Private ]
{
    If '$Data(^||OcuDocket.HumidityNewest(source, type)) Quit ..Newest(source, type, .dataTime, .hour)
    Set held = ^||OcuDocket.HumidityNewest(source, type)
    Set dataTime = $ListGet(held, 2), hour = $ListGet(held, 3)
    Quit +$ListGet(held, 1)
}

/// Looks up the newest row of each source and type once and keeps the answers for the build in progress, in the process-private
/// ^||OcuDocket.HumidityNewest(source, type) as a list of found, dataTime and readingHour. A lookup that fails holds nothing and
/// answers an error that names it. Release ends the hold.
ClassMethod Hold() As %Status
{
    Kill ^||OcuDocket.HumidityNewest
    Set sc = $$$OK
    Set sources = $ListBuild(..#LiveSource, ..#RecordedSource), types = $ListBuild(..#CurrentType, ..#ForecastType)
    For i = 1:1:$ListLength(sources) {
        For j = 1:1:$ListLength(types) {
            If $$$ISERR(sc) Continue
            Set source = $List(sources, i), type = $List(types, j)
            Set found = ..Newest(source, type, .dataTime, .hour, .lookup)
            If $$$ISERR(lookup) {
                Set sc = $$$ERROR($$$GeneralError, "The newest " _ type _ " reading of the source " _ source _ " cannot be looked up: " _ $Piece($System.Status.GetErrorText(lookup), ": ", 2, *))
            } Else {
                Set ^||OcuDocket.HumidityNewest(source, type) = $ListBuild(found, dataTime, hour)
            }
        }
    }
    If $$$ISERR(sc) Kill ^||OcuDocket.HumidityNewest
    Quit sc
}

/// Ends the hold: FigureOf reads the table again.
ClassMethod Release()
{
    Kill ^||OcuDocket.HumidityNewest
}

/// The newest row of the source and the type: its dataTime, and, when it is a current reading, its readingHour (the newest of
/// the rows with that dataTime). 0 when the source holds none, and 0 with an error in sc when the lookup fails. It reads no clock.
ClassMethod Newest(source As %String, type As %String, Output dataTime As %String, Output hour As %String, Output sc As %Status) As %Boolean
{
    Set dataTime = "", hour = "", sc = $$$OK
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP 1 dataTime, readingHour FROM " _ ..#Table _ " WHERE source = ? AND readingType = ? ORDER BY dataTime DESC, readingHour DESC", source, type)
    If result.%SQLCODE < 0 {
        Set sc = $$$ERROR($$$GeneralError, "The readings cannot be read: SQLCODE " _ result.%SQLCODE)
        Quit 0
    }
    If 'result.%Next() {
        If result.%SQLCODE < 0 Set sc = $$$ERROR($$$GeneralError, "The readings cannot be read: SQLCODE " _ result.%SQLCODE)
        Quit 0
    }
    Set dataTime = result.%GetData(1), hour = result.%GetData(2)
    Quit 1
}

/// Finds the row that a member's value came from: reading is {at, dataTime, source}, the row's readingHour, dataTime and source.
/// A now member gives its source's newest current reading; an ahead member gives the earliest hour of the newest forecast fetch
/// (from the data hour on) that holds the value. 0, and no reading, when the member is OTHER, the value is not a number or no row
/// is found.
ClassMethod Reading(member As %String, value As %String, Output reading As %DynamicObject) As %Boolean
{
    Set reading = ""
    Set source = ..SourceOf(member, .ahead)
    If (source = "") || '$Match(value _ "", "-?(\d+(\.\d+)?|\.\d+)") Quit 0
    If 'ahead {
        If '..Newest(source, ..#CurrentType, .dataTime, .hour) Quit 0
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP 1 readingHour, dataTime FROM " _ ..#Table _ " WHERE source = ? AND readingType = ? AND dataTime = ? AND readingHour = ? AND humidity >= ? AND humidity <= ? ORDER BY uid", source, ..#CurrentType, dataTime, hour, value - ..#Tolerance, value + ..#Tolerance)
    } Else {
        If '..Newest(source, ..#ForecastType, .dataTime) Quit 0
        Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP 1 readingHour, dataTime FROM " _ ..#Table _ " WHERE source = ? AND readingType = ? AND dataTime = ? AND readingHour >= ? AND humidity >= ? AND humidity <= ? ORDER BY readingHour, uid", source, ..#ForecastType, dataTime, ..HourOf(dataTime), value - ..#Tolerance, value + ..#Tolerance)
    }
    If (result.%SQLCODE < 0) || 'result.%Next() Quit 0
    Set reading = {"at":(result.%GetData(1)), "dataTime":(result.%GetData(2)), "source":(source)}
    Quit 1
}

}
