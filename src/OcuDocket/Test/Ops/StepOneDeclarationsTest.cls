/// Pins the six declarations of step 1 on an installed instance of the install tier: the installer's declaration step creates
/// the three custom objects OcuHumidityReading, OcuHumidPeriod and OcuFeedEvent (rank 2) and the three setting records, the
/// definitions the product answers hold every declared attribute, a repeat creates and replaces nothing and leaves a changed
/// setting as it is, and the settings and the head object are read by Context.Load and AfterInstall. STACK ONLY, NEVER A
/// DEVELOPMENT SLOT: the objects it creates are permanent on the instance, which is a stack made to be removed. Each test that
/// writes first asserts that an install has ended and stops there otherwise, before any account, data model or data API
/// call. The install's record ^OcuDocket.Config is put back as it was after each test, and so are the setting records; every
/// record a test writes is made through Make and deleted after it, and a cleanup that fails turns the test red.
Class OcuDocket.Test.Ops.StepOneDeclarationsTest Extends %UnitTest.TestCase
{

/// The keys of the three setting records, separated by commas.
Parameter Keys = "humidity-threshold,shortest-humid-period,storm-look-ahead";

/// The default of each key, in the order of the keys.
Parameter Defaults = "90,12,48";

/// The classes of the three custom objects, separated by commas.
Parameter Objects = "OcuDocket.Ops.OcuHumidityReadingObject,OcuDocket.Ops.OcuHumidPeriodObject,OcuDocket.Ops.OcuFeedEventObject";

/// The uid of the readings record the round trip writes, and the one written with three decimals.
Parameter ReadingUid = "step-one-round-trip-reading";

Parameter PreciseUid = "step-one-round-trip-precise";

/// The uid of the periods record the round trip writes: the kind, two underscores, the subject.
Parameter PeriodUid = "storm-warning__roundtrip_20261211T0900Z";

/// The uid of the feed events record the round trip writes, and of the one that lacks a required attribute.
Parameter FeedUid = "step-one-round-trip-feed";

Parameter BareUid = "step-one-round-trip-bare";

/// On an instance whose install has ended: brings the instance to the state a step 1 install leaves (the seed's rows stored and
/// the recorded storm warning listed: ReadingsFixture.StepOne, then Restore) so that the first declaration run of a test seeds
/// nothing and waits for nothing, and pauses the reconciler for the class, because the storm warning's issue KPI is loaded with
/// step 1 and the timer would raise issues for the open storm-warning records the tests write. On any other instance it touches
/// nothing.
Method OnBeforeAllTests() As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
    Set restored = ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    If $$$ISERR(sc) Quit sc
    If $$$ISERR(restored) Quit restored
    Set ^||OcuDocketStepOnePaused = 1
    Quit ##class(OcuDocket.Test.Product.IssueKpiFixture).PauseReconciler()
}

/// Resumes the reconciler that OnBeforeAllTests paused.
Method OnAfterAllTests() As %Status
{
    If '$Get(^||OcuDocketStepOnePaused) Quit $$$OK
    Kill ^||OcuDocketStepOnePaused
    Quit ##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler()
}

/// On an instance whose install has ended: the setting records that exist are noted, the install's record is saved, and step 1
/// is switched on in it, last, so that a read that fails writes nothing. On any other instance it touches nothing.
Method OnBeforeOneTest(testname As %String) As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Kill ^||OcuDocketStepOneConfig, ^||OcuDocketStepOneHad, ^||OcuDocketStepOneMade, ^||OcuDocketStepOneSaved
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, settingValue FROM SC_Data.OcuSetting")
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "the setting records cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        If $ListFind($ListFromString(..#Keys), result.uid) Set ^||OcuDocketStepOneHad(result.uid) = result.settingValue
    }
    Merge ^||OcuDocketStepOneConfig = ^OcuDocket.Config
    Set ^||OcuDocketStepOneSaved = 1
    Set ^OcuDocket.Config("steps") = "0 1"
    Quit $$$OK
}

/// When OnBeforeOneTest saved the install's record: a setting record the test created is deleted, a value it changed is put
/// back, every record noted by Make is deleted, and the install's record is restored. It answers the first of these calls that
/// failed for another reason than a missing record, so a cleanup that fails turns the test red. When nothing was saved it
/// touches nothing.
Method OnAfterOneTest(testname As %String) As %Status
{
    If '$Get(^||OcuDocketStepOneSaved) Quit $$$OK
    Set sc = $$$OK, path = ..Path()
    For position = 1:1:3 {
        Set key = $Piece(..#Keys, ",", position)
        If '$Data(^||OcuDocketStepOneHad(key)) {
            Set sc = ..Kept(sc, ##class(OcuDocket.Product.DataApi).Delete(path, key))
        } ElseIf ..Value(key) '= ^||OcuDocketStepOneHad(key) {
            Set sc = ..Kept(sc, ##class(OcuDocket.Product.DataApi).Update(path, key, {"settingValue": (^||OcuDocketStepOneHad(key))}))
        }
    }
    Set path = "", uid = ""
    For {
        Set path = $Order(^||OcuDocketStepOneMade(path))
        Quit:path=""
        Set uid = ""
        For {
            Set uid = $Order(^||OcuDocketStepOneMade(path, uid))
            Quit:uid=""
            Set sc = ..Kept(sc, ##class(OcuDocket.Product.DataApi).Delete(path, uid))
        }
    }
    Kill ^||OcuDocketStepOneMade
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketStepOneConfig
    Kill ^||OcuDocketStepOneConfig, ^||OcuDocketStepOneHad, ^||OcuDocketStepOneSaved
    Quit sc
}

/// The status so far, or the next one when the status so far is OK and the next one failed for another reason than a missing
/// record.
ClassMethod Kept(sc As %Status, next As %Status) As %Status
{
    If $$$ISOK(sc) && $$$ISERR(next) && (##class(OcuDocket.Api.CodedError).CodeOf(next) '= "not-found") Quit next
    Quit sc
}

/// The row of the table with the uid, as an object that holds the columns (a comma separated list, named as the table names
/// them) and found: 1, or found: 0 with the message of the failure or of the missing row.
ClassMethod SqlRow(object As %String, columns As %String, uid As %String) As %DynamicObject
{
    Set row = {"found": 0, "message": ""}
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT " _ columns _ " FROM SC_Data." _ object _ " WHERE uid = ?", uid)
    If result.%SQLCODE < 0 {
        Set row.message = "SQLCODE " _ result.%SQLCODE _ " " _ result.%Message
    } ElseIf 'result.%Next() {
        Set row.message = "no row"
    } Else {
        Set row.found = 1
        For position = 1:1:$Length(columns, ",") {
            Set name = $ZStrip($Piece(columns, ",", position), "<>W")
            Do row.%Set(name, result.%Get(name))
        }
    }
    Quit row
}

/// Notes the record (an object with its uid) as one the test made, so that OnAfterOneTest deletes it, then creates it.
ClassMethod Make(path As %String, record As %DynamicObject) As %Status
{
    Set ^||OcuDocketStepOneMade(path, record.uid) = ""
    Quit ##class(OcuDocket.Product.DataApi).Create(path, record, .reply)
}

/// How many records the table of the custom object holds, all of them, or only those with the uid.
ClassMethod Rows(object As %String, uid As %String = "") As %Integer
{
    If uid = "" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data." _ object)
    } Else {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data." _ object _ " WHERE uid = ?", uid)
    }
    Do result.%Next()
    Quit result.n
}

/// A record read through the data API, as JSON text, or <code> when the data API does not answer it.
ClassMethod Text(path As %String, uid As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(path, uid, .record)
    Quit $Select($$$ISOK(sc): record.%ToJSON(), 1: "<" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ">")
}

/// The data API's path of the setting records.
ClassMethod Path() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf(##class(OcuDocket.Ops.OcuSettingObject).#ObjectName)
}

/// The value of the setting record, or <code> when the data API does not answer it.
ClassMethod Value(key As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(..Path(), key, .record)
    Quit $Select($$$ISOK(sc): record.settingValue, 1: "<" _ ##class(OcuDocket.Api.CodedError).CodeOf(sc) _ ">")
}

/// How many records of the key the table holds.
ClassMethod Count(key As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuSetting WHERE uid = ?", key)
    Do result.%Next()
    Quit result.n
}

/// The product's definition of each object, as JSON text, in a local array by object name; the status of the first read that
/// failed, else OK.
ClassMethod Definitions(Output json) As %Status
{
    Kill json
    Set sc = $$$OK
    For position = 1:1:3 {
        Set class = $Piece(..#Objects, ",", position)
        Set read = ##class(OcuDocket.Product.DataModel).Definition($Parameter(class, "ObjectName"), .definition)
        If $$$ISERR(read) {
            If $$$ISOK(sc) Set sc = read
            Continue
        }
        Set json($Parameter(class, "ObjectName")) = definition.%ToJSON()
        Set json($Parameter(class, "ObjectName"), "mismatch") = ##class(OcuDocket.Test.Ops.StepOneShapesTest).Mismatch(class, definition)
    }
    Quit sc
}

/// A record in each declared object goes in and comes out through the data API and through SQL with every instant byte for
/// byte, the column names start, state, source, hours and kind are usable unquoted, a decimal humidity is kept, a create that
/// lacks a required attribute is refused, and the installer's wait for the head object follows a period's listedAt and state.
Method TestRowsRoundTripThroughTheDataApiAndSql()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Set readings = ##class(OcuDocket.Product.DataApi).PathOf("OcuHumidityReading")
    Set periods = ##class(OcuDocket.Product.DataApi).PathOf("OcuHumidPeriod")
    Set feeds = ##class(OcuDocket.Product.DataApi).PathOf("OcuFeedEvent")
    Set hour = "2026-12-11T06:00:00Z", fetched = "2026-12-11T05:30:00Z", started = "2026-12-11T09:00:00Z", listed = "2026-12-11T09:05:00Z"

    Set bare = {"uid": (..#BareUid), "attemptedAt": (fetched)}
    Do $$$AssertStatusNotOK(..Make(feeds, bare), "a feed events record without its required outcome is refused")

    Set reading = {"uid": (..#ReadingUid), "source": "weather-source", "readingHour": (hour), "humidity": 93.5, "readingType": "forecast", "dataTime": (fetched)}
    Do $$$AssertStatusOK(..Make(readings, reading), "a readings record is created")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(readings, ..#ReadingUid, .got), "the readings record is read through the data API")
    Do $$$AssertEquals(got.readingHour, hour, "the readings hour comes back byte for byte")
    Do $$$AssertEquals(got.dataTime, fetched, "the readings data time comes back byte for byte")
    Do $$$AssertEquals(got.humidity, 93.5, "the humidity reads 93.5")
    Do $$$AssertEquals(got.%GetTypeOf("humidity"), "number", "the data API answers the humidity as a JSON number")
    Do $$$AssertEquals(got.source _ " " _ got.readingType, "weather-source forecast", "the source and the type come back")
    Set row = ..SqlRow("OcuHumidityReading", "uid, source, readingHour, humidity, readingType, dataTime", ..#ReadingUid)
    Do $$$AssertTrue(row.found, "the readings record is read by SQL: " _ row.message)
    Do $$$AssertEquals(row.readingHour, hour, "SQL gives the readings hour byte for byte")
    Do $$$AssertEquals(row.dataTime, fetched, "SQL gives the readings data time byte for byte")
    Do $$$AssertEquals(+row.humidity, 93.5, "SQL gives the humidity 93.5")
    Do $$$AssertEquals(row.source _ " " _ row.readingType, "weather-source forecast", "SQL gives the source and the type")

    Set reading.uid = ..#PreciseUid, reading.humidity = 93.456
    Do $$$AssertStatusOK(..Make(readings, reading), "a readings record with three decimals is created")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(readings, ..#PreciseUid, .got), "it is read through the data API")
    Set row = ..SqlRow("OcuHumidityReading", "humidity", ..#PreciseUid)
    Do $$$AssertEquals(got.humidity, 93.46, "the data API keeps 93.456 as 93.46, the scale of a Numeric")
    Do $$$AssertEquals(+row.humidity, 93.46, "SQL keeps 93.456 as 93.46")

    Set period = {"uid": (..#PeriodUid), "kind": "storm-warning", "subject": "roundtrip_20261211T0900Z", "state": "open", "source": "weather-source", "start": (started), "hours": 14, "highest": 95.5, "dataTime": (fetched)}
    Do $$$AssertStatusOK(..Make(periods, period), "a periods record is created")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(periods, ..#PeriodUid, .got), "the periods record is read through the data API")
    Do $$$AssertEquals(got.start, started, "the period's start comes back byte for byte")
    Do $$$AssertEquals(got.dataTime, fetched, "the period's data time comes back byte for byte")
    Do $$$AssertEquals(got.hours, 14, "the hours read 14")
    Do $$$AssertEquals(got.highest, 95.5, "the highest humidity reads 95.5")
    Do $$$AssertEquals(got.%GetTypeOf("hours") _ " " _ got.%GetTypeOf("highest"), "number number", "the data API answers the hours and the highest humidity as JSON numbers")
    Do $$$AssertEquals(got.kind _ " " _ got.state _ " " _ got.source, "storm-warning open weather-source", "the kind, the state and the source come back")
    Set row = ..SqlRow("OcuHumidPeriod", "uid, kind, subject, state, issueUid, listedAt, cause, source, start, hours, highest, dataTime", ..#PeriodUid)
    Do $$$AssertTrue(row.found, "the periods record is read by SQL with every column unquoted: " _ row.message)
    Do $$$AssertEquals(row.start, started, "SQL gives the period's start byte for byte")
    Do $$$AssertEquals(row.dataTime, fetched, "SQL gives the period's data time byte for byte")
    Do $$$AssertEquals(+row.hours, 14, "SQL gives the hours 14")
    Do $$$AssertEquals(+row.highest, 95.5, "SQL gives the highest humidity 95.5")
    Do $$$AssertEquals(row.kind _ " " _ row.state _ " " _ row.source, "storm-warning open weather-source", "SQL gives the kind, the state and the source")

    Do $$$AssertEquals(##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedState(), "listed", "the recorded sample's record is there, listed (the class's baseline)")
    Do $$$AssertEquals(..Rows("OcuHumidPeriod"), 2, "the round trip's period and the recorded sample's listed one are the only rows of the periods table the wait reads")
    Set head = ["OcuHumidPeriod"]
    Do $$$AssertStatusNotOK(##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head), "the wait fails while one open candidate has no listedAt")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(periods, ..#PeriodUid, {"listedAt": (listed)}), "the period is listed")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head), "the wait passes once listedAt is set")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(periods, ..#PeriodUid, .got), "the listed period is read")
    Do $$$AssertEquals(got.listedAt, listed, "listedAt comes back byte for byte")
    Do $$$AssertEquals(got.state _ " " _ got.start _ " " _ got.hours _ " " _ got.dataTime, "open " _ started _ " 14 " _ fetched, "the PATCH of listedAt keeps every attribute it does not name")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(periods, ..#PeriodUid, {"state": "failed", "cause": "action"}), "the period fails")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head), "the wait fails with a failed candidate")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(periods, ..#PeriodUid, .got), "the failed period is read")
    Do $$$AssertEquals(got.state _ " " _ got.cause _ " " _ got.listedAt _ " " _ got.start _ " " _ got.highest, "failed action " _ listed _ " " _ started _ " 95.5", "the PATCH of state and cause keeps every attribute it does not name")

    Set feed = {"uid": (..#FeedUid), "attemptedAt": (fetched), "outcome": "no-answer"}
    Do $$$AssertStatusOK(..Make(feeds, feed), "a feed events record is created")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(feeds, ..#FeedUid, .got), "the feed events record is read through the data API")
    Do $$$AssertEquals(got.attemptedAt, fetched, "the attempt time comes back byte for byte")
    Do $$$AssertEquals(got.outcome, "no-answer", "the outcome comes back")
    Set row = ..SqlRow("OcuFeedEvent", "uid, attemptedAt, outcome", ..#FeedUid)
    Do $$$AssertTrue(row.found, "the feed events record is read by SQL: " _ row.message)
    Do $$$AssertEquals(row.attemptedAt _ " " _ row.outcome, fetched _ " no-answer", "SQL gives the attempt time byte for byte and the outcome")
}

/// The installer's wait for the head object judges only the rows written since the install started: a failed period and an open
/// period with no listedAt, both written before the instant, pass the wait, and either kind written since stops it with its
/// message, as does the older open period once it is updated after the instant. An empty instant counts every row, and the
/// default instant is the record of the install's start. It needs none of its own uids to exist before it runs.
Method TestTheWaitJudgesOnlyRowsWrittenSinceTheInstallStarted()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Set periods = ##class(OcuDocket.Product.DataApi).PathOf("OcuHumidPeriod")
    Set head = ["OcuHumidPeriod"]
    Set failedMessage = $Replace(##class(OcuDocket.Ops.AfterInstall).#FailedMessage, "{object}", "OcuHumidPeriod")
    Set notListedMessage = $Replace($Replace(##class(OcuDocket.Ops.AfterInstall).#NotListedMessage, "{object}", "OcuHumidPeriod"), "{seconds}", 5)
    Set started = "2026-12-11T09:00:00Z", fetched = "2026-12-11T05:30:00Z"
    For uid = "storm-warning__sincefailed_20261211T0900Z", "storm-warning__sinceopen_20261211T0900Z", "storm-warning__sincenew_20261211T0900Z", "storm-warning__sincefailednew_20261211T0900Z" {
        Do $$$AssertEquals(..Rows("OcuHumidPeriod", uid), 0, "no period with the test's uid " _ uid _ " exists before the test writes it")
    }

    Set old = {"uid": "storm-warning__sincefailed_20261211T0900Z", "kind": "storm-warning", "subject": "sincefailed_20261211T0900Z", "state": "failed", "cause": "action", "source": "weather-source", "start": (started), "hours": 14, "highest": 95.5, "dataTime": (fetched)}
    Do $$$AssertStatusOK(..Make(periods, old), "a failed period is created")
    Set old = {"uid": "storm-warning__sinceopen_20261211T0900Z", "kind": "storm-warning", "subject": "sinceopen_20261211T0900Z", "state": "open", "source": "weather-source", "start": (started), "hours": 14, "highest": 95.5, "dataTime": (fetched)}
    Do $$$AssertStatusOK(..Make(periods, old), "an open period with no listedAt is created")
    Hang 2
    Set since = ##class(OcuDocket.Core.Clock).Now()

    Do $$$AssertStatusOK(##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head, since), "a failed row and an unlisted row written before the instant pass the wait")
    Do $$$AssertEquals($Get(report($Get(report))), "STEP listed every candidate is listed", "and the report says every candidate is listed")
    Kill report
    Set sc = ##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head, "2026-01-01T00:00:00Z")
    Do $$$AssertEquals($System.Status.GetErrorText(sc), "ERROR #5001: " _ failedMessage, "with an instant from before the rows the failed row stops the wait with its message")
    Set sc = ##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head, "")
    Do $$$AssertEquals($System.Status.GetErrorText(sc), "ERROR #5001: " _ failedMessage, "with no instant every row counts")

    Set ^OcuDocket.Config("installStarted") = since
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head), "with no argument the wait reads the install's recorded start, and passes")

    Hang 2
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(periods, "storm-warning__sinceopen_20261211T0900Z", {"hours": 15}), "the older open period is updated after the instant")
    Set sc = ##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head)
    Do $$$AssertEquals($System.Status.GetErrorText(sc), "ERROR #5001: " _ notListedMessage, "an older unlisted row updated since counts as written since, and stops the wait with its message")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(periods, "storm-warning__sinceopen_20261211T0900Z", {"listedAt": (fetched)}), "the updated period is listed")

    Hang 2
    Set new = {"uid": "storm-warning__sincenew_20261211T0900Z", "kind": "storm-warning", "subject": "sincenew_20261211T0900Z", "state": "open", "source": "weather-source", "start": (started), "hours": 14, "highest": 95.5, "dataTime": (fetched)}
    Do $$$AssertStatusOK(..Make(periods, new), "an open period with no listedAt is created after the instant")
    Set sc = ##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head)
    Do $$$AssertEquals($System.Status.GetErrorText(sc), "ERROR #5001: " _ notListedMessage, "an unlisted row written since stops the wait with its message")
    Set new = {"uid": "storm-warning__sincefailednew_20261211T0900Z", "kind": "storm-warning", "subject": "sincefailednew_20261211T0900Z", "state": "failed", "cause": "action", "source": "weather-source", "start": (started), "hours": 14, "highest": 95.5, "dataTime": (fetched)}
    Do $$$AssertStatusOK(..Make(periods, new), "a failed period is created after the instant")
    Set sc = ##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, head)
    Do $$$AssertEquals($System.Status.GetErrorText(sc), "ERROR #5001: " _ failedMessage, "a failed row written since stops the wait with its message")
}

Method TestTheDeclarationsRunInTheirRanks()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set ordered = ##class(OcuDocket.Core.Declaration).Ordered(1, 7)
    Kill position
    Set iterator = ordered.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        Set position(class) = index
        Set rank = +$Parameter(class, "Rank")
        If rank = 1 Set lastOne = index
        If (rank >= 3) && '$Data(firstLater) Set firstLater = index
    }
    Set lastOne = $Get(lastOne, -1), firstLater = $Get(firstLater, ordered.%Size() + 1)
    For number = 1:1:3 {
        Set class = $Piece(..#Objects, ",", number)
        Do $$$AssertTrue($Data(position(class)), class _ " is listed with step 1 on")
        Do $$$AssertTrue($Get(position(class)) > lastOne, class _ " follows every declaration of rank 1")
        Do $$$AssertTrue($Get(position(class)) < firstLater, class _ " precedes every declaration of rank 3 or more")
    }
    For number = 1:1:3 {
        Set key = $Piece(..#Keys, ",", number)
        Set found = 0
        Set iterator = ordered.%GetIterator()
        While iterator.%GetNext(.index, .class) {
            If (+$Parameter(class, "Rank") = 7) && ($Parameter(class, "Key") = key) Set found = 1
        }
        Do $$$AssertTrue(found, key _ " is declared among the settings")
    }
}

Method TestTheInstallerCreatesTheObjectsAndTheRecordsAndARepeatChangesNothing()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Do $$$AssertStatusOK(..Definitions(.first), "the definitions of the three objects are read")
    For number = 1:1:3 {
        Set class = $Piece(..#Objects, ",", number)
        Set name = $Parameter(class, "ObjectName")
        Do $$$AssertEquals($Get(first(name, "mismatch"), "<not read>"), "", name _ " holds every declared attribute")
    }
    For number = 1:1:3 {
        Set key = $Piece(..#Keys, ",", number)
        If '$Data(^||OcuDocketStepOneHad(key)) Do $$$AssertEquals(..Value(key), $Piece(..#Defaults, ",", number), key _ " holds its default")
        Do $$$AssertNotEquals($Extract(..Value(key)), "<", key _ " has a record")
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(..Path(), "humidity-threshold", {"settingValue": "85"}), "the threshold is changed")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs again")
    Do $$$AssertStatusOK(..Definitions(.second), "the definitions are read again")
    For number = 1:1:3 {
        Set name = $Parameter($Piece(..#Objects, ",", number), "ObjectName")
        Do $$$AssertEquals($Get(second(name), "<not read>"), $Get(first(name)), name _ " reads back the same after the repeat")
    }
    Do $$$AssertEquals(..Value("humidity-threshold"), "85", "the changed value stays")
    For number = 1:1:3 {
        Set key = $Piece(..#Keys, ",", number)
        Do $$$AssertEquals(..Count(key), 1, "one record of " _ key)
    }
}

Method TestContextAndTheHeadObjectReadWhatTheInstallerDeclared()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "the context loads")
    For number = 1:1:3 {
        Set key = $Piece(..#Keys, ",", number)
        Do $$$AssertEquals(context.Settings.%Get(key), ..Value(key), "the context's settings hold " _ key _ " with the text of its record")
        If '$Data(^||OcuDocketStepOneHad(key)) Do $$$AssertEquals(context.Settings.%Get(key), $Piece(..#Defaults, ",", number), key _ " is its default")
    }
    Set heads = ##class(OcuDocket.Ops.AfterInstall).HeadObjects()
    Set found = 0
    Set iterator = heads.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = "OcuHumidPeriod" Set found = 1
    }
    Do $$$AssertTrue(found, "OcuHumidPeriod is a head object with step 1 on")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, ["OcuHumidPeriod"]), "no candidate of the periods object waits to be listed")
    Set defaults = ##class(OcuDocket.Ops.SettingDeclaration).Defaults()
    For number = 1:1:3 {
        Set key = $Piece(..#Keys, ",", number)
        Do $$$AssertEquals(defaults.%GetTypeOf(key) _ " " _ defaults.%Get(key), "string " _ $Piece(..#Defaults, ",", number), "the declared defaults hold " _ key _ " as text with step 1 on")
    }
    Set ^OcuDocket.Config("steps") = "0"
    Set defaults = ##class(OcuDocket.Ops.SettingDeclaration).Defaults()
    Do $$$AssertEquals(defaults.%IsDefined("humidity-threshold") + defaults.%IsDefined("shortest-humid-period") + defaults.%IsDefined("storm-look-ahead"), 0, "the declared defaults hold none of the three with step 1 off")
    Set heads = ##class(OcuDocket.Ops.AfterInstall).HeadObjects()
    Set found = 0
    Set iterator = heads.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = "OcuHumidPeriod" Set found = 1
    }
    Do $$$AssertNotTrue(found, "and it is not with step 1 off")
}

/// Every value code the declarations name is accepted by the product and comes back through the data API and SQL as written
/// (both sources with both reading types, and the four outcomes of a feed event), and a value one character longer than the
/// attribute allows is refused: the declared maxLength is what keeps the codes to their forms.
Method TestEveryValueCodeIsKeptAndALongerOneIsRefused()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Set readings = ##class(OcuDocket.Product.DataApi).PathOf("OcuHumidityReading")
    Set feeds = ##class(OcuDocket.Product.DataApi).PathOf("OcuFeedEvent")
    Set when = "2026-12-11T06:00:00Z"
    Set sources = $ListBuild("weather-source", "recorded-sample"), types = $ListBuild("current", "forecast")
    For one = 1:1:2 {
        For two = 1:1:2 {
            Set uid = "step-one-code-r" _ one _ two, source = $List(sources, one), type = $List(types, two)
            Set record = {"uid": (uid), "source": (source), "readingHour": (when), "humidity": 90, "readingType": (type), "dataTime": (when)}
            Do $$$AssertStatusOK(..Make(readings, record), "a reading of " _ source _ " and " _ type _ " is created")
            Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(readings, uid, .got), "it is read through the data API")
            Do $$$AssertEquals(got.source _ " " _ got.readingType, source _ " " _ type, "the data API gives " _ source _ " and " _ type _ " as written")
            Set row = ..SqlRow("OcuHumidityReading", "source, readingType", uid)
            Do $$$AssertEquals(row.source _ " " _ row.readingType, source _ " " _ type, "SQL gives " _ source _ " and " _ type _ " as written")
        }
    }
    Set outcomes = $ListBuild("good", "no-answer", "refused-connection", "unreadable-answer")
    For number = 1:1:4 {
        Set uid = "step-one-code-f" _ number, outcome = $List(outcomes, number)
        Do $$$AssertStatusOK(..Make(feeds, {"uid": (uid), "attemptedAt": (when), "outcome": (outcome)}), "a feed event of outcome " _ outcome _ " is created")
        Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(feeds, uid, .got), "it is read through the data API")
        Do $$$AssertEquals(got.outcome, outcome, "the data API gives the outcome " _ outcome _ " as written")
        Set row = ..SqlRow("OcuFeedEvent", "outcome", uid)
        Do $$$AssertEquals(row.outcome, outcome, "SQL gives the outcome " _ outcome _ " as written")
    }
    Set long = $Justify("", 33), long = $Translate(long, " ", "x")
    Do $$$AssertStatusNotOK(..Make(feeds, {"uid": "step-one-code-long-f", "attemptedAt": (when), "outcome": ($Extract(long, 1, 33))}), "an outcome of 33 characters is refused")
    Do $$$AssertStatusOK(..Make(feeds, {"uid": "step-one-code-edge-f", "attemptedAt": (when), "outcome": ($Extract(long, 1, 32))}), "an outcome of 32 characters is kept")
    Set record = {"uid": "step-one-code-long-r", "source": ($Extract(long, 1, 17)), "readingHour": (when), "humidity": 90, "readingType": "current", "dataTime": (when)}
    Do $$$AssertStatusNotOK(..Make(readings, record), "a source of 17 characters is refused")
    Set record = {"uid": "step-one-code-long-t", "source": "weather-source", "readingHour": (when), "humidity": 90, "readingType": ($Extract(long, 1, 17)), "dataTime": (when)}
    Do $$$AssertStatusNotOK(..Make(readings, record), "a reading type of 17 characters is refused")
    Do $$$AssertEquals(..Rows("OcuFeedEvent", "step-one-code-long-f") + ..Rows("OcuHumidityReading", "step-one-code-long-r") + ..Rows("OcuHumidityReading", "step-one-code-long-t"), 0, "no refused record is in a table")
}

/// A repeat of the declaration step creates nothing, replaces nothing and rewrites nothing: a record in each of the three
/// objects reads back the same (its stamps included) and each table holds the rows it held, every one of the three settings
/// that was changed keeps its value and its record, and the definitions read back the same.
Method TestARepeatLeavesEveryRowAndEverySettingAsItIs()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Set readings = ##class(OcuDocket.Product.DataApi).PathOf("OcuHumidityReading")
    Set periods = ##class(OcuDocket.Product.DataApi).PathOf("OcuHumidPeriod")
    Set feeds = ##class(OcuDocket.Product.DataApi).PathOf("OcuFeedEvent")
    Set when = "2026-12-11T06:00:00Z", started = "2026-12-11T09:00:00Z", listed = "2026-12-11T09:05:00Z"
    Set reading = {"uid": "step-one-repeat-reading", "source": "weather-source", "readingHour": (when), "humidity": 88.5, "readingType": "current", "dataTime": (when)}
    Set period = {"uid": "storm-warning__repeat_20261211T0900Z", "kind": "storm-warning", "subject": "repeat_20261211T0900Z", "state": "open", "listedAt": (listed), "source": "recorded-sample", "start": (started), "hours": 13, "highest": 91.5, "dataTime": (when)}
    Set feed = {"uid": "step-one-repeat-feed", "attemptedAt": (when), "outcome": "good"}
    Do $$$AssertStatusOK(..Make(readings, reading), "a reading is created")
    Do $$$AssertStatusOK(..Make(periods, period), "a period is created")
    Do $$$AssertStatusOK(..Make(feeds, feed), "a feed event is created")
    Set values = $ListBuild("85", "10", "40")
    For number = 1:1:3 {
        Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(..Path(), $Piece(..#Keys, ",", number), {"settingValue": ($List(values, number))}), "setting " _ number _ " is changed")
    }
    Do $$$AssertStatusOK(..Definitions(.first), "the definitions are read")
    Set paths = $ListBuild(readings, periods, feeds), uids = $ListBuild(reading.uid, period.uid, feed.uid)
    Set objects = $ListBuild("OcuHumidityReading", "OcuHumidPeriod", "OcuFeedEvent")
    For number = 1:1:3 {
        Set before(number) = ..Text($List(paths, number), $List(uids, number))
        Set total(number) = ..Rows($List(objects, number))
        Do $$$AssertNotEquals($Extract(before(number)), "<", $List(objects, number) _ " record is there before the repeat")
    }
    For number = 1:1:3 {
        Set setting(number) = ..Text(..Path(), $Piece(..#Keys, ",", number))
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs again")
    For number = 1:1:3 {
        Do $$$AssertEquals(..Text($List(paths, number), $List(uids, number)), before(number), $List(objects, number) _ " record reads back the same")
        Do $$$AssertEquals(..Rows($List(objects, number)), total(number), $List(objects, number) _ " holds the rows it held")
        Do $$$AssertEquals(..Text(..Path(), $Piece(..#Keys, ",", number)), setting(number), $Piece(..#Keys, ",", number) _ " record reads back the same")
        Do $$$AssertEquals(..Value($Piece(..#Keys, ",", number)), $List(values, number), $Piece(..#Keys, ",", number) _ " keeps the changed value")
        Do $$$AssertEquals(..Count($Piece(..#Keys, ",", number)), 1, "one record of " _ $Piece(..#Keys, ",", number))
    }
    Do $$$AssertStatusOK(..Definitions(.second), "the definitions are read again")
    For number = 1:1:3 {
        Set name = $List(objects, number)
        Do $$$AssertEquals($Get(second(name), "<not read>"), $Get(first(name)), name _ " reads back the same after the repeat")
    }
}

/// The declaration step of steps 0 and 1 writes no setting record about soft goods or their categories, and the declared
/// defaults of those steps hold none: Epic 27 adds that setting with its own step, so a record of it is not counted here.
Method TestNoSoftGoodsCategoriesRecordIsDeclared()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set before = ..SoftKeys(.count)
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declaration step runs")
    Set after = ..SoftKeys(.count)
    Do $$$AssertEquals(after, before, "the declaration step writes no setting record about soft goods or categories")
    Do $$$AssertTrue(count >= 4, "the four records of steps 0 and 1 are there")
    Set iterator = ##class(OcuDocket.Ops.SettingDeclaration).Defaults().%GetIterator()
    Set bad = ""
    While iterator.%GetNext(.key) {
        If ($ZConvert(key, "L") [ "soft") || ($ZConvert(key, "L") [ "categor") Set bad = bad _ key _ " "
    }
    Do $$$AssertEquals(bad, "", "the declared defaults of steps 0 and 1 hold none about soft goods or categories")
}

/// The uids of the setting records about soft goods or categories, in uid order, separated by spaces; count is how many records
/// the table holds.
ClassMethod SoftKeys(Output count As %Integer) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.OcuSetting ORDER BY uid")
    Set count = 0, keys = ""
    While result.%Next() {
        Set count = count + 1
        Set key = $ZConvert(result.uid, "L")
        If (key [ "soft") || (key [ "categor") Set keys = keys _ result.uid _ " "
    }
    Quit keys
}

/// Where no install has ended, OnBeforeOneTest saves nothing and writes nothing: with installEnded taken away for the call, the
/// install's record keeps its steps and the copy the hooks saved for this test is as it was. It writes no product data.
Method TestTheHooksTouchNothingWhereNoInstallHasEnded()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set ended = ##class(OcuDocket.Core.Config).InstallEnded(), steps = $Get(^OcuDocket.Config("steps"))
    Set copied = $Get(^||OcuDocketStepOneConfig("installEnded")), saved = $Get(^||OcuDocketStepOneSaved)
    Kill ^OcuDocket.Config("installEnded")
    Set ^OcuDocket.Config("steps") = "probe"
    Set sc = ..OnBeforeOneTest("probe")
    Set stepsAfter = $Get(^OcuDocket.Config("steps")), copiedAfter = $Get(^||OcuDocketStepOneConfig("installEnded"))
    Set savedAfter = $Get(^||OcuDocketStepOneSaved)
    Set ^OcuDocket.Config("steps") = steps, ^OcuDocket.Config("installEnded") = ended
    Do $$$AssertStatusOK(sc, "the hook answers OK")
    Do $$$AssertEquals(stepsAfter, "probe", "the hook leaves the steps of the install's record as they were")
    Do $$$AssertEquals(copiedAfter, copied, "the hook saves no copy of the install's record")
    Do $$$AssertEquals(savedAfter, saved, "the hook notes no save")
}

}
