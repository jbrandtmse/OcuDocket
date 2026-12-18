/// The recorded weather sample as a seed: the readings of data/weather-sample-readings.json (one humid period of the National
/// Weather Service's forecast and the station's current reading, source recorded-sample) that the readings object holds from the
/// install on, so the storm warning has a period to raise before any live feed is read. It is on with step 1, beside
/// OcuDocket.Ops.StormWarningKpi, the issue KPI that lists the period's warning: one without the other would leave a warning with
/// no issue to list it, or an issue KPI with no period. Only the rows of its own Source count for Count and for Inspect
/// (Condition), so a live reading of another source, stored after the install, never stops a repeat install that finds the
/// sample's rows all there, or some of them missing.
Class OcuDocket.Ops.WeatherSampleSeed Extends OcuDocket.Ops.SeedDeclaration
{

Parameter Step = "1";

Parameter ObjectName = "OcuHumidityReading";

Parameter File = "weather-sample-readings.json";

/// The source of the sample's rows, and the only source this declaration counts.
Parameter Source = "recorded-sample";

/// The rows that Inspect compares with the file: those of the sample's source.
ClassMethod Condition() As %String
{
    Quit "source = '" _ ..#Source _ "'"
}

/// The number of rows of the readings object that hold this declaration's source, by SQL. A count that fails throws an error that
/// holds the SQL code and message, and so does a fetch that fails or finds no row.
ClassMethod Count() As %Integer
{
    Set table = "SC_Data." _ ..#ObjectName
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM " _ table _ " WHERE source = ?", ..#Source)
    If result.%SQLCODE < 0 {
        $$$ThrowStatus($$$ERROR($$$GeneralError, "The table " _ table _ " could not be counted: SQLCODE " _ result.%SQLCODE _ ": " _ result.%Message))
    }
    Set fetched = $$$OK
    Set found = result.%Next(.fetched)
    If $$$ISERR(fetched) {
        $$$ThrowStatus(fetched)
    }
    If 'found {
        $$$ThrowStatus($$$ERROR($$$GeneralError, "The count of the table " _ table _ " returned no row: SQLCODE " _ result.%SQLCODE _ ": " _ result.%Message))
    }
    Quit +result.n
}

}
