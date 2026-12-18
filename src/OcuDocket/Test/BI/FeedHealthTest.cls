/// Pins the weather feed's health cube and KPI (OcuDocket.Ops.FeedHealthCube, OcuDocket.Ops.FeedHealthKpi) and the retention of the
/// feed's data (OcuDocket.Product.FeedRetention) on an installed instance of a stack, with feed commands sent through the gate;
/// nothing asks a weather service. The KPI read through the KPI gate gives the attempts, the errors and each failed outcome
/// as the SQL counts of OcuFeedEvent give them; the feed command's own recompute builds the cube (one more fact for one more
/// attempt); an attempt recorded good with no rows is an attempt and not an error; a stack with no event reads 0 and 0; with the
/// step health-view off nothing is loaded or built and the tile list is the same. A feed command prunes rows older than 14 days
/// before its instant, before its recompute builds the cubes: the weather source's readings and the completed feed messages (with
/// their bodies) of 15 days and of 14 days and a second are gone, those of exactly 14 days and of 13 days stay, every feed event,
/// the recorded sample and the storm warning stay (task check 3 still matches), and the command's own message, which is not
/// completed while it runs, stays. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 0, 1 and health-view on and runs the
/// declarations (ReadingsFixture.StepOne, put back when the class ends), changes the step record in one test (put back),
/// back-dates message headers by SQL and writes and deletes readings, feed events, humid period records and feed messages. The two
/// tests of a feed command's prune send a feed command 15 days ahead (of the newest recorded reading, and of the clock), so the
/// prune also removes the weather-source readings and the completed feed messages that the stack already held (a restore of the
/// stack brings them back). The direct prunes work at an instant in 2000, so they remove only the rows the tests store in 1999. It
/// runs only where an install has ended, and it asserts that no feed event is stored where a test says the instance is fresh. Each
/// test removes what it wrote.
///
/// The retention is also pinned where it fails or is capped, through the test subclasses of OcuDocket.Product.FeedRetention
/// (OcuDocket.Test.Product.SeamSmallBatchRetention, OcuDocket.Test.Product.SeamNoReadingsRetention): a prune removes at most one
/// batch of each kind, leaves a message of another class, prunes a message whose body is already gone, stops at and answers its
/// first error and removes nothing for an instant that is not a date; and a feed command whose prune fails answers that error after
/// its recompute has built the cube, with its event stored.
///
/// The forecast rows (U-120): each good fetch of the live feed writes forecast rows of its own, and a feed command's prune keeps
/// every forecast row of the newest two fetches and, of the older fetches, the newest row of each hour before the newest fetch's
/// time, and nothing else of the weather source's forecast rows; a current row, a row of another source, the recorded sample and
/// the feed events are untouched (TestAFeedKeepsTheNewestTwoFetchesAndThePastHoursOfOlderOnes). Of two older fetches that hold
/// the same past hour, the row kept is the newer fetch's, and one PruneForecasts removes at most Batch rows
/// (TestAForecastPruneRemovesAtMostOneBatch...).
Class OcuDocket.Test.BI.FeedHealthTest Extends %UnitTest.TestCase
{

/// The uids of the readings the tests store start with this.
Parameter Prefix = "zz201-fh-";

/// The helper that holds the feed command, rows and clean-up of the weather tests.
Parameter Weather = "OcuDocket.Test.Flow.WeatherTest";

/// The instant of the direct prunes: 14 days before it is 2000-01-01, so the rows the tests store in 1999 are older than the
/// cutoff, and no row of the stack's own is.
Parameter Instant = "2000-01-15T00:00:00Z";

/// The body class of the message headers that are not the feed's (a header of another class is never pruned).
Parameter Foreign = "OcuDocket.Test.Foreign";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// The marks of the feed events, the readings, the humid period records and the message headers before the class ran.
Property EventMark As %Integer;

Property ReadingMark As %Integer;

Property PeriodMark As %Integer;

Property HeaderMark As %Integer;

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set sc = $ClassMethod(fixture, "StepOne")
    If $$$ISERR(sc) Quit sc
    Set ^OcuDocket.Config("steps") = "0 1 health-view"
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    If $$$ISERR(sc) {
        Do $ClassMethod(fixture, "Restore")
        Quit sc
    }
    Set ..EventMark = $ClassMethod(fixture, "Mark", "OcuFeedEvent")
    Set ..ReadingMark = $ClassMethod(fixture, "Mark", "OcuHumidityReading")
    Set ..PeriodMark = $ClassMethod(fixture, "Mark", "OcuHumidPeriod")
    Set ..HeaderMark = ..HeaderTop()
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If ..Ready {
        Do ..Clean()
    }
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Puts back the bytes of ocudocket/plain.py when a test left them changed (BridgeTest.ChangeFile, also when the test raised before
/// its own UnchangeFile), so no later bridge call is refused, then cleans.
Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Rules.BridgeTest).UnchangeFile("ocudocket/plain.py")
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Removes the feed events, the readings and the humid period records of the weather source written since the class began, the
/// class's own readings of any source (uid Prefix), the feed messages and their replies, then builds the own cubes again without
/// them.
Method Clean()
{
    Set weather = ..#Weather
    Do $ClassMethod(weather, "CleanSince", ..EventMark, ..ReadingMark, ..PeriodMark)
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).DeleteSince("OcuHumidityReading", ..ReadingMark, "uid LIKE '" _ ..#Prefix _ "%'")
    Do ..DeleteMessages()
    Do ..Build()
}

/// The highest ID of the message headers, 0 when there is none.
ClassMethod HeaderTop() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) AS n FROM Ens.MessageHeader")
    If 'result.%Next() Quit 0
    Quit +result.n
}

/// Deletes the feed commands and the replies written after the class began, with their bodies.
Method DeleteMessages()
{
    Do ..DeleteMessagesAfter(..HeaderMark, ..#Foreign)
}

/// Deletes the feed commands and their replies whose header is after the mark, with their bodies, and the messages of the class
/// foreign as well when one is given.
ClassMethod DeleteMessagesAfter(headerMark As %Integer, foreign As %String = "")
{
    Set names = "'OcuDocket.Flow.Feed', 'OcuDocket.Flow.Outcome'" _ $Select(foreign '= "": ", '" _ foreign _ "'", 1: "")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT ID, MessageBodyClassName, MessageBodyId FROM Ens.MessageHeader WHERE ID > ? AND MessageBodyClassName IN (" _ names _ ")", headerMark)
    While result.%Next() {
        Set count = $Increment(count)
        Set ids(count) = result.%Get("ID"), classes(count) = result.%Get("MessageBodyClassName"), bodies(count) = result.%Get("MessageBodyId")
    }
    For i = 1:1:+$Get(count) {
        If bodies(i) '= "" Do $ClassMethod(classes(i), "%DeleteId", bodies(i))
        Do ##class(Ens.MessageHeader).%DeleteId(ids(i))
    }
}

/// The recompute's build of the own cubes.
Method Build() As %Status
{
    Quit ##class(OcuDocket.Flow.Recompute).BuildCubes(0)
}

/// The instant of the clock, to the second.
ClassMethod Now() As %String
{
    Quit ##class(OcuDocket.Core.Clock).Now()
}

/// The instant that many seconds after the instant.
ClassMethod Shift(instant As %String, seconds As %Integer) As %String
{
    Quit $ClassMethod(..#Weather, "Shift", instant, seconds)
}

/// The instant in the form of a message header's TimeCreated.
ClassMethod Created(instant As %String) As %String
{
    Quit $Translate($Extract(instant, 1, 19), "T", " ") _ ".000"
}

/// Sends a feed command of the outcome at the instant (with the rows, none by default) through the gate, asserts that the change
/// item applied it, and answers the outcome of the gate.
Method Send(outcome As %String, instant As %String, rows As %DynamicArray = "") As OcuDocket.Flow.Outcome
{
    If '$IsObject(rows) Set rows = []
    Set command = $ClassMethod(..#Weather, "Feed", instant, outcome, rows)
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .reply, 120)
    Do $$$AssertStatusOK(sc, "the gate answers the " _ outcome _ " feed command")
    Do $$$AssertEquals($Select($IsObject($Get(reply)): reply.Outcome, 1: "none"), "applied", "the change item applies the " _ outcome _ " feed command")
    Quit $Get(reply)
}

/// The rows of a good attempt: hourly forecast readings of a low humidity from the instant's hour.
ClassMethod Rows(instant As %String) As %DynamicArray
{
    Quit $ClassMethod(..#Weather, "Humid", $Extract(instant, 1, 13) _ ":00:00Z", 3, 40, instant)
}

/// The KPI's counts, read through the KPI gate: {attempts, errors, types}.
Method Counts() As %DynamicObject
{
    Set sc = ##class(OcuDocket.Product.KpiGate).Read(##class(OcuDocket.Ops.FeedHealthKpi).Reads(), .values)
    Do $$$AssertStatusOK(sc, "the KPI gate reads the feed health KPI")
    Quit ##class(OcuDocket.Ops.FeedHealthKpi).Counts(values)
}

/// The number of feed events the table holds, of the outcome when one is given (an exact match).
ClassMethod Events(outcome As %String = "") As %Integer
{
    If outcome = "" {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuFeedEvent")
    } Else {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuFeedEvent WHERE %EXACT(outcome) = ?", outcome)
    }
    Do result.%Next()
    Quit +result.n
}

/// The number of facts the feed health cube holds.
ClassMethod Facts() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM " _ $Translate($Parameter("OcuDocket.Ops.FeedHealthCube", "CubeClass"), ".", "_") _ ".Fact")
    Do result.%Next()
    Quit +result.n
}

/// The number of readings with the uid.
ClassMethod Readings(uid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE uid = ?", uid)
    Do result.%Next()
    Quit +result.n
}

/// The number of readings of the source.
ClassMethod SourceRows(source As %String) As %Integer
{
    Quit $ClassMethod(..#Weather, "Rows", source)
}

/// The ID of the newest header of a feed command after the mark, and the ID of its reply, as id|replyId ("|" when there is none).
ClassMethod Header(mark As %Integer) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 ID FROM Ens.MessageHeader WHERE ID > ? AND MessageBodyClassName = 'OcuDocket.Flow.Feed' ORDER BY ID DESC", mark)
    If 'result.%Next() Quit "|"
    Set id = result.%Get("ID")
    Set reply = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 ID FROM Ens.MessageHeader WHERE CorrespondingMessageId = ?", id)
    Quit id _ "|" _ $Select(reply.%Next(): reply.%Get("ID"), 1: "")
}

/// Deletes a reply header with its body, so that the request is left with no reply.
ClassMethod DropReply(replyId As %String)
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MessageBodyId FROM Ens.MessageHeader WHERE ID = ?", replyId)
    If 'result.%Next() Quit
    Set body = result.%Get("MessageBodyId")
    If body '= "" Do ##class(OcuDocket.Flow.Outcome).%DeleteId(body)
    Do ##class(Ens.MessageHeader).%DeleteId(replyId)
}

/// Whether the header exists.
ClassMethod Exists(id As %String) As %Boolean
{
    Quit $Select(id = "": 0, 1: ##class(Ens.MessageHeader).%ExistsId(id))
}

/// The ID of the body of the header, "" when there is none.
ClassMethod Body(id As %String) As %String
{
    If id = "" Quit ""
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MessageBodyId FROM Ens.MessageHeader WHERE ID = ?", id)
    If 'result.%Next() Quit ""
    Quit result.%Get("MessageBodyId")
}

/// The number of rows of the table.
ClassMethod Count(table As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM " _ table)
    Do result.%Next()
    Quit +result.n
}

Method TestTheKpiCountsEveryAttemptAndEachFailedType()
{
    If '..Guard() Quit
    Set now = ..Now()
    Set before = ..Events()
    Do ..Send("good", ..Shift(now, 1), ..Rows(..Shift(now, 1)))
    Do ..Send("good", ..Shift(now, 2), ..Rows(..Shift(now, 2)))
    Do ..Send("no-answer", ..Shift(now, 3))
    Do ..Send("no-answer", ..Shift(now, 4))
    Do ..Send("refused-connection", ..Shift(now, 5))
    Do ..Send("unreadable-answer", ..Shift(now, 6))
    Set counts = ..Counts()
    Do $$$AssertEquals(..Events(), before + 6, "six events are stored")
    Do $$$AssertEquals(counts.attempts, ..Events() _ "", "the attempts are the SQL count of the events")
    Do $$$AssertEquals(counts.types.%Get("no-answer"), ..Events("no-answer") _ "", "no-answer is the SQL count of its events")
    Do $$$AssertEquals(counts.types.%Get("refused-connection"), ..Events("refused-connection") _ "", "refused-connection is the SQL count of its events")
    Do $$$AssertEquals(counts.types.%Get("unreadable-answer"), ..Events("unreadable-answer") _ "", "unreadable-answer is the SQL count of its events")
    Do $$$AssertEquals(counts.errors, (..Events("no-answer") + ..Events("refused-connection") + ..Events("unreadable-answer")) _ "", "the errors are the sum of the three failed types")
    Do $$$AssertNotTrue(counts.types.%IsDefined("good"), "a good attempt is not a failed type")
}

Method TestTheFeedCommandsOwnRecomputeBuildsTheCube()
{
    If '..Guard() Quit
    Set now = ..Now()
    Do ..Send("no-answer", now)
    Set facts = ..Facts(), attempts = ..Counts().attempts
    Do $$$AssertEquals(facts, ..Events(), "the cube holds one fact for each stored event")
    Do ..Send("refused-connection", ..Shift(now, 1))
    Do $$$AssertEquals(..Facts(), facts + 1, "one more feed command: one more fact")
    Do $$$AssertEquals(..Counts().attempts, (attempts + 1) _ "", "and one more attempt in the KPI")
}

Method TestAnAttemptRecordedGoodWithNoRowsIsAnAttemptAndNotAnError()
{
    If '..Guard() Quit
    Set now = ..Now()
    Do ..Send("no-answer", now)
    Set counts = ..Counts()
    Do ..Send("good", ..Shift(now, 1), [])
    Set after = ..Counts()
    Do $$$AssertEquals(after.attempts, (counts.attempts + 1) _ "", "the attempt is counted")
    Do $$$AssertEquals(after.errors, counts.errors, "and it is not an error")
    Do $$$AssertNotTrue(after.types.%IsDefined("good"), "and not a failed type")
}

Method TestAnInstanceWithNoEventReadsZeroAttemptsAndZeroErrors()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..Events(), 0, "no feed event is stored")
    Do $$$AssertStatusOK(..Build(), "the own cubes build")
    Set counts = ..Counts()
    Do $$$AssertEquals(counts.attempts, "0", "0 attempts")
    Do $$$AssertEquals(counts.errors, "0", "0 errors")
    Do $$$AssertEquals(counts.types.%ToJSON(), "{}", "no failed type")
}

Method TestWithTheStepOffNothingIsLoadedOrBuiltAndTheTilesAreTheSame()
{
    If '..Guard() Quit
    Set cube = "OcuDocket.Ops.FeedHealthCube", kpi = "OcuDocket.Ops.FeedHealthKpi", catalog = "OcuDocket.Text.Feeds"
    Set now = ..Now()
    Set saved = $Get(^OcuDocket.Config("steps"))
    Set tiles = ##class(OcuDocket.Api.Kpi).Declarations(0).%ToJSON()
    Do $$$AssertTrue(..Holds("OcuDocket.Ops.CubeDeclaration", cube), "with the step on the cube declaration is loaded")
    Do $$$AssertTrue(..Holds("OcuDocket.Ops.KpiDeclaration", kpi), "and the KPI declaration")
    Do $$$AssertTrue(..Holds("OcuDocket.Text.Catalog", catalog), "and the catalog of the feed")
    Set facts = ..Facts()
    Try {
        Set ^OcuDocket.Config("steps") = "0 1"
        Do $$$AssertNotTrue(..Holds("OcuDocket.Ops.CubeDeclaration", cube), "with the step off no cube declaration of the feed is loaded")
        Do $$$AssertNotTrue(..Holds("OcuDocket.Ops.KpiDeclaration", kpi), "and no KPI declaration")
        Do $$$AssertNotTrue(..Holds("OcuDocket.Text.Catalog", catalog), "and no catalog of the feed")
        Do $$$AssertEquals(##class(OcuDocket.Api.Kpi).Declarations(0).%ToJSON(), tiles, "the tile list is the same")
        Do ..Send("no-answer", now)
        Do $$$AssertEquals(..Facts(), facts, "a feed command builds no feed health cube")
    } Catch exception {
        Do $$$AssertEquals(exception.DisplayString(), "", "no exception with the step off")
    }
    Set ^OcuDocket.Config("steps") = saved
    Do $$$AssertStatusOK(..Build(), "the own cubes build with the step on again")
    Do $$$AssertEquals(..Facts(), facts + 1, "and the cube catches up")
}

/// Whether the loaded subclasses of the base hold the class.
ClassMethod Holds(base As %String, class As %String) As %Boolean
{
    Set found = 0
    Set iterator = ##class(OcuDocket.Core.Subclasses).Loaded(base).%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = class Set found = 1
    }
    Quit found
}

Method TestAFeedCommandPrunesWhatIsOlderThan14DaysAndKeepsTheRest()
{
    If '..Guard() Quit
    Set weather = ..#Weather, fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set clock = ..Now()
    Set newest = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(dataTime) AS t FROM SC_Data.OcuHumidityReading WHERE source = 'recorded-sample'")
    Do newest.%Next()
    Set base = $Select(newest.t ] clock: newest.t, 1: clock)
    Set instant = ..Shift(base, 15 * 86400)
    Set ages = $ListBuild(-15 * 86400, -14 * 86400 - 1, -14 * 86400, -13 * 86400, -16 * 86400, -17 * 86400)
    Set names = $ListBuild("15d", "14d1s", "14d", "13d", "16dnoreply", "17dqueued")
    Set recorded = ..SourceRows("recorded-sample"), events = ..Events()
    Do $$$AssertTrue(recorded > 0, "the recorded sample is stored")
    Do $$$AssertEquals($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "RecordedState", .uid, .listedAt), "listed", "the recorded storm warning is listed before")
    // Six feed messages, back-dated to the six ages, and six readings of the same ages. The fifth message has no reply, as a feed
    // the business service sends has none; the sixth is not completed.
    For i = 1:1:6 {
        Set mark = ..HeaderTop()
        Do ..Send("no-answer", ..Shift(clock, i))
        Set header(i) = ..Header(mark)
        Set body(i) = ..Body($Piece(header(i), "|", 1)), replyBody(i) = ..Body($Piece(header(i), "|", 2))
        Do $$$AssertTrue((body(i) '= "") && (replyBody(i) '= ""), "the message " _ $List(names, i) _ " and its reply have bodies")
        Set when = ..Shift(instant, $List(ages, i))
        Set update = ##class(%SQL.Statement).%ExecDirect(, "UPDATE Ens.MessageHeader SET TimeCreated = ? WHERE ID = ?", ..Created(when), $Piece(header(i), "|", 1))
        Do $$$AssertEquals(update.%SQLCODE, 0, "the message " _ $List(names, i) _ " is back-dated")
        Do $$$AssertStatusOK($ClassMethod(fixture, "MakeReading", ..#Prefix _ $List(names, i), "weather-source", $Extract(when, 1, 13) _ ":00:00Z", 40, "forecast", when), "the reading " _ $List(names, i) _ " is stored")
        If i = 6 {
            Set queued = ##class(%SQL.Statement).%ExecDirect(, "UPDATE Ens.MessageHeader SET Status = 2 WHERE ID = ?", $Piece(header(i), "|", 1))
            Do $$$AssertEquals(queued.%SQLCODE, 0, "the message " _ $List(names, i) _ " is not completed")
        }
        Do $$$AssertTrue($Piece(header(i), "|", 2) '= "", "the message " _ $List(names, i) _ " has a reply")
        If i = 5 Do ..DropReply($Piece(header(i), "|", 2))
    }
    // The command whose instant is 15 days later prunes. The sixth message is then completed again, so that the clean-up does not
    // wait for it as for a command in flight.
    Do ..Send("no-answer", instant)
    Set completed = ##class(%SQL.Statement).%ExecDirect(, "UPDATE Ens.MessageHeader SET Status = 9 WHERE ID = ?", $Piece(header(6), "|", 1))
    Do $$$AssertEquals(completed.%SQLCODE, 0, "the message " _ $List(names, 6) _ " is completed again after the prune")
    Set humidity = $Translate($Parameter("OcuDocket.Ops.OcuHumidityReadingCube", "CubeClass"), ".", "_") _ ".Fact"
    Do $$$AssertEquals(..Count(humidity), ..Count("SC_Data.OcuHumidityReading"), "the command pruned before its recompute: the humidity cube holds one fact for each reading left")
    For i = 1:1:2, 5 {
        Do $$$AssertEquals(..Readings(..#Prefix _ $List(names, i)), 0, "the reading of " _ $List(names, i) _ " is gone")
        Do $$$AssertNotTrue(..Exists($Piece(header(i), "|", 1)), "the message of " _ $List(names, i) _ " is gone")
        Do $$$AssertNotTrue(##class(OcuDocket.Flow.Feed).%ExistsId(body(i)), "with the body of its feed command")
        If i = 5 Continue
        Do $$$AssertNotTrue(..Exists($Piece(header(i), "|", 2)), "and its reply")
        Do $$$AssertNotTrue(##class(OcuDocket.Flow.Outcome).%ExistsId(replyBody(i)), "with the reply's body")
    }
    Do $$$AssertEquals(..Readings(..#Prefix _ $List(names, 6)), 0, "the reading of " _ $List(names, 6) _ " is gone")
    Do $$$AssertTrue(..Exists($Piece(header(6), "|", 1)), "a message that is not completed stays, however old")
    Do $$$AssertTrue(##class(OcuDocket.Flow.Feed).%ExistsId(body(6)), "with its body")
    For i = 3:1:4 {
        Do $$$AssertEquals(..Readings(..#Prefix _ $List(names, i)), 1, "the reading of " _ $List(names, i) _ " stays")
        Do $$$AssertTrue(..Exists($Piece(header(i), "|", 1)), "the message of " _ $List(names, i) _ " stays")
        Do $$$AssertTrue(##class(OcuDocket.Flow.Feed).%ExistsId(body(i)), "with the body of its feed command")
        Do $$$AssertTrue(..Exists($Piece(header(i), "|", 2)), "and its reply")
        Do $$$AssertTrue(##class(OcuDocket.Flow.Outcome).%ExistsId(replyBody(i)), "with the reply's body")
    }
    Do $$$AssertEquals(..Events(), events + 7, "every feed event stays")
    Do $$$AssertEquals(..SourceRows("recorded-sample"), recorded, "every reading of the recorded sample stays, though older than 14 days")
    Do $$$AssertEquals($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "RecordedState", .uid, .listedAt), "listed", "the recorded storm warning stays listed")
    Do $$$AssertStatusOK($ClassMethod(fixture, "LoadedContext", .context), "the context loads")
    Set check = ##class(OcuDocket.Api.Humidity).TaskCheck(context).check
    Do $$$AssertTrue(check.rows.%Size() >= 3, "task check 3 holds its rows")
    Set unmarked = 0
    Set iterator = check.rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If row.mark '= "matches" Set unmarked = unmarked + 1
    }
    Do $$$AssertEquals(unmarked, 0, "and each row still matches the README")
}

/// The number of forecast rows of the weather source that hold the fetch time.
ClassMethod ForecastRows(fetch As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND readingType = 'forecast' AND dataTime = ?", fetch)
    Do result.%Next()
    Quit +result.n
}

/// KEEP_TWO and RECORDED: three good fetches an hour apart, each with 75 forecast hours from two hours before its time to 72 hours
/// after it, sent through the gate at instants after every stored weather-source row. After the second fetch every row is there;
/// after the third, the rows of the second and the third stay and of the first only its hours before the third's time stay. A
/// current row on an hour the first fetch holds, a forecast row of another source at an hour after every fetch's time (so the
/// source filter is pinned whatever the date) and every recorded-sample row are untouched. A fourth fetch leaves two older
/// fetches that hold the same past hours: of each such hour the row of the newer of them stays, and the older one keeps only the
/// hour that no later fetch holds.
Method TestAFeedKeepsTheNewestTwoFetchesAndThePastHoursOfOlderOnes()
{
    If '..Guard() Quit
    Set weather = ..#Weather
    Set latest = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(dataTime) AS t FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source'")
    Do latest.%Next()
    Set clock = ..Now()
    Set base = $Select(latest.t ] clock: latest.t, 1: clock)
    Set zero = $ClassMethod(weather, "HourAt", base, 1)
    Set one = zero, two = ..Shift(zero, 3600), three = ..Shift(zero, 7200)
    Set recorded = ..SourceRows("recorded-sample")
    Do $$$AssertTrue(recorded > 0, "the recorded sample is stored")
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.ReadingsFixture", "MakeReading", ..#Prefix _ "current", "weather-source", $ClassMethod(weather, "HourAt", one, -2), 70, "current", ..Shift(zero, -1800)), "a current row is stored, on the first fetch's first hour")
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.ReadingsFixture", "MakeReading", ..#Prefix _ "foreign", "zz-test", ..Shift(zero, 6 * 3600), 40, "forecast", ..Shift(zero, -3600)), "a forecast row of another source is stored, at an hour after every fetch's time")
    Set events = ..Events()
    Do ..Send("good", one, $ClassMethod(weather, "Humid", $ClassMethod(weather, "HourAt", one, -2), 75, 40, one))
    Do ..Send("good", two, $ClassMethod(weather, "Humid", $ClassMethod(weather, "HourAt", two, -2), 75, 40, two))
    Do $$$AssertEquals(..ForecastRows(one) _ "|" _ ..ForecastRows(two), "75|75", "after the second fetch every row of both fetches is there")
    Do ..Send("good", three, $ClassMethod(weather, "Humid", $ClassMethod(weather, "HourAt", three, -2), 75, 40, three))
    Do $$$AssertEquals(..ForecastRows(three), 75, "every row of the newest fetch stays")
    Do $$$AssertEquals(..ForecastRows(two), 75, "and every row of the one before it")
    Do $$$AssertEquals(..ForecastRows(one), 4, "of the first fetch only the hours before the third fetch's time stay")
    Set past = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n, MAX(readingHour) AS lastHour FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND readingType = 'forecast' AND dataTime = ?", one)
    Do past.%Next()
    Do $$$AssertEquals(past.lastHour, $ClassMethod(weather, "HourAt", three, -1), "the last of them is the hour just before the third fetch's time")
    Set four = ..Shift(zero, 3 * 3600)
    Do ..Send("good", four, $ClassMethod(weather, "Humid", $ClassMethod(weather, "HourAt", four, -2), 75, 40, four))
    Do $$$AssertEquals(..ForecastRows(four) _ "|" _ ..ForecastRows(three), "75|75", "after the fourth fetch every row of the newest two stays")
    Do $$$AssertEquals(..ForecastRows(two), 4, "of the second fetch the four past hours that the first holds too stay")
    Do $$$AssertEquals(..ForecastRows(one), 1, "of the first fetch only the one past hour that no later fetch holds")
    Do $$$AssertEquals(..ForecastFetches(zero, one, two), "1|" _ two, "the one row kept of the past hour that both older fetches hold is the newer fetch's")
    Do $$$AssertEquals(..ForecastFetches($ClassMethod(weather, "HourAt", one, -2), one, two), "1|" _ one, "and an hour only the first of them holds keeps the first's row")
    Do $$$AssertEquals(..Readings(..#Prefix _ "current"), 1, "the current row is untouched, though a fetch's forecast row holds its hour")
    Do $$$AssertEquals(..Readings(..#Prefix _ "foreign"), 1, "the forecast row of another source is untouched, whatever its hour")
    Do $$$AssertEquals(..SourceRows("recorded-sample"), recorded, "every row of the recorded sample is untouched")
    Do $$$AssertEquals(..Events(), events + 4, "and every feed event stays")
}

/// The number of forecast rows of the weather source for the hour that the fetches first or second hold, and the newest of their
/// fetch times, as count|dataTime.
ClassMethod ForecastFetches(hour As %String, first As %String, second As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT dataTime FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND readingType = 'forecast' AND readingHour = ? AND dataTime IN (?, ?) ORDER BY dataTime DESC", hour, first, second)
    Set count = 0, newest = ""
    While result.%Next() {
        Set count = count + 1
        If count = 1 Set newest = result.%GetData(1)
    }
    Quit count _ "|" _ newest
}

/// The number of forecast rows the weather source holds, of every fetch.
ClassMethod AllForecastRows() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND readingType = 'forecast'")
    Do result.%Next()
    Quit +result.n
}

/// The batch of the forecast prune: with a batch of 2, one PruneForecasts removes two forecast rows however many are prunable,
/// and the next removes two more; the product's own prune then catches up, and the newest two fetches stay whole. The fetches are
/// stored directly, at instants after every stored weather-source row: an old one with five rows at hours that no view needs,
/// then the newest two with one row each.
Method TestAForecastPruneRemovesAtMostOneBatchAndTheNextRemovesMore()
{
    If '..Guard() Quit
    Set seam = "OcuDocket.Test.Product.SeamSmallBatchRetention"
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set latest = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(dataTime) AS t FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source'")
    Do latest.%Next()
    Set clock = ..Now()
    Set base = $Select(latest.t ] clock: latest.t, 1: clock)
    Set old = $ClassMethod(..#Weather, "HourAt", base, 1)
    Set newer = ..Shift(old, 3600), newest = ..Shift(old, 7200)
    Set late = ..Shift(old, 10 * 3600)
    For i = 1:1:5 {
        Do $$$AssertStatusOK($ClassMethod(fixture, "MakeReading", ..#Prefix _ "batch" _ i, "weather-source", ..Shift(late, i * 3600), 40, "forecast", old), "the old fetch's row " _ i _ " is stored")
    }
    Do $$$AssertStatusOK($ClassMethod(fixture, "MakeReading", ..#Prefix _ "batchn1", "weather-source", late, 40, "forecast", newer), "the second newest fetch's row is stored")
    Do $$$AssertStatusOK($ClassMethod(fixture, "MakeReading", ..#Prefix _ "batchn2", "weather-source", late, 40, "forecast", newest), "the newest fetch's row is stored")
    Do $$$AssertEquals($Parameter(seam, "Batch"), 2, "the seam's batch is 2")
    Set rows = ..AllForecastRows()
    Do $$$AssertTrue(rows >= 7, "the seven rows are stored")
    Do $$$AssertStatusOK($ClassMethod(seam, "PruneForecasts"), "the first forecast prune answers OK")
    Do $$$AssertEquals(..AllForecastRows(), rows - 2, "it removed two forecast rows, no more")
    Do $$$AssertStatusOK($ClassMethod(seam, "PruneForecasts"), "the second forecast prune answers OK")
    Do $$$AssertEquals(..AllForecastRows(), rows - 4, "the next removed two more")
    For tries = 1:1:50 {
        Set before = ..AllForecastRows()
        Do $$$AssertStatusOK(##class(OcuDocket.Product.FeedRetention).PruneForecasts(), "the product's forecast prune answers OK")
        If ..AllForecastRows() = before Quit
    }
    Do $$$AssertEquals(..ForecastRows(old), 0, "the product's prune catches up: no row of the old fetch is left")
    Do $$$AssertEquals(..ForecastRows(newer) _ "|" _ ..ForecastRows(newest), "1|1", "and the newest two fetches stay")
}

Method TestAFeedCommandsOwnMessageIsNotPrunedWhileItRuns()
{
    If '..Guard() Quit
    Set clock = ..Now()
    Set instant = ..Shift(clock, 15 * 86400)
    Set mark = ..HeaderTop()
    Do ..Send("no-answer", instant)
    Set header = ..Header(mark)
    Do $$$AssertTrue($Piece(header, "|", 1) '= "", "the command has a header")
    Do $$$AssertTrue(..Exists($Piece(header, "|", 1)), "the command's own header was created before the cutoff and is not deleted")
    Do $$$AssertEquals(..Events() _ "", ..Counts().attempts, "and its event is stored and counted")
}

/// Stores a message header of the body class with the status and the body ID (none by default; no body is stored), created at the
/// instant of the header's form (YYYY-MM-DD HH:MM:SS.fff, UTC), and answers its ID.
ClassMethod MakeHeader(class As %String, status As %Integer, created As %String, body As %String = "") As %String
{
    Set header = ##class(Ens.MessageHeader).%New()
    Set header.MessageBodyClassName = class
    Set header.MessageBodyId = body
    Set header.Status = status
    Set sc = header.%Save()
    If $$$ISERR(sc) Quit ""
    Set id = header.%Id()
    Set update = ##class(%SQL.Statement).%ExecDirect(, "UPDATE Ens.MessageHeader SET TimeCreated = ? WHERE ID = ?", created, id)
    Quit $Select(update.%SQLCODE = 0: id, 1: "")
}

/// Stores count readings of the weather source and count completed feed headers, all older than the cutoff of the instant of the
/// direct prunes, and answers the header IDs in ids.
Method StoreOld(count As %Integer, Output ids)
{
    Kill ids
    For i = 1:1:count {
        Set second = $Extract(100 + i, 2, 3)
        Set when = "1999-12-01T08:00:" _ second _ "Z"
        Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.ReadingsFixture", "MakeReading", ..#Prefix _ "old" _ i, "weather-source", "1999-12-01T08:00:00Z", 40, "forecast", when), "the old reading " _ i _ " is stored")
        Set ids(i) = ..MakeHeader("OcuDocket.Flow.Feed", 9, "1999-12-01 08:00:" _ second _ ".000")
        Do $$$AssertTrue(ids(i) '= "", "the old completed feed header " _ i _ " is stored")
    }
}

/// The weather source's readings older than the cutoff of the instant of the direct prunes.
ClassMethod OldReadings() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND dataTime < ?", ##class(OcuDocket.Product.FeedRetention).Cutoff(..#Instant))
    Do result.%Next()
    Quit +result.n
}

/// The completed feed headers created before the cutoff of the instant of the direct prunes.
ClassMethod OldHeaders() As %Integer
{
    Set cutoff = $Translate($Extract(##class(OcuDocket.Product.FeedRetention).Cutoff(..#Instant), 1, 19), "T", " ")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE MessageBodyClassName = 'OcuDocket.Flow.Feed' AND Status = 9 AND TimeCreated < ?", cutoff)
    Do result.%Next()
    Quit +result.n
}

Method TestAPruneRemovesAtMostOneBatchOfEachKind()
{
    If '..Guard() Quit
    Set seam = "OcuDocket.Test.Product.SeamSmallBatchRetention"
    Do $$$AssertEquals($Parameter(seam, "Batch"), 2, "the seam's batch is 2")
    Do ..StoreOld(3, .ids)
    Set readings = ..OldReadings(), headers = ..OldHeaders()
    Do $$$AssertTrue((readings >= 3) && (headers >= 3), "at least three old readings and three old feed headers are stored")
    Do $$$AssertStatusOK($ClassMethod(seam, "Prune", ..#Instant), "the prune with a batch of 2 answers OK")
    Do $$$AssertEquals(..OldReadings(), readings - 2, "it removed two old readings, no more")
    Do $$$AssertEquals(..OldHeaders(), headers - 2, "and two old feed messages, no more")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.FeedRetention).Prune(..#Instant), "the prune of the product catches up")
    Do $$$AssertEquals(..OldReadings(), 0, "and no old reading is left")
    Do $$$AssertEquals(..OldHeaders(), 0, "and no old feed message")
}

Method TestAMessageOfAnotherClassStaysHoweverOld()
{
    If '..Guard() Quit
    Do ..StoreOld(1, .ids)
    Set foreign = ..MakeHeader(..#Foreign, 9, "1999-12-01 08:00:00.000")
    Do $$$AssertTrue(foreign '= "", "an old completed header of another class is stored")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.FeedRetention).Prune(..#Instant), "the prune answers OK")
    Do $$$AssertNotTrue(..Exists(ids(1)), "the old feed message is gone")
    Do $$$AssertTrue(..Exists(foreign), "the message of another class stays")
}

/// A completed old feed message whose body is already gone (a prune that deleted the body and then failed on the header leaves
/// one) is pruned with no error.
Method TestAnOldFeedMessageWhoseBodyIsGoneIsPrunedWithNoError()
{
    If '..Guard() Quit
    Set missing = 999999999
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.Feed).%ExistsId(missing), "no feed command's body has the ID")
    Set id = ..MakeHeader("OcuDocket.Flow.Feed", 9, "1999-12-01 08:00:00.000", missing)
    Do $$$AssertTrue(id '= "", "an old completed feed header that names the body is stored")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.FeedRetention).Prune(..#Instant), "the prune answers OK")
    Do $$$AssertNotTrue(..Exists(id), "and the header is gone")
}

Method TestAPruneThatCannotReadTheReadingsStopsAndAnswersTheError()
{
    If '..Guard() Quit
    Do ..StoreOld(1, .ids)
    Set sc = $ClassMethod("OcuDocket.Test.Product.SeamNoReadingsRetention", "Prune", ..#Instant)
    Do $$$AssertStatusNotOK(sc, "the prune answers the error")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ "old readings cannot be read", "the error names the read")
    Do $$$AssertTrue(..Exists(ids(1)), "it stopped at the first error: the messages were not touched")
    Do $$$AssertEquals(..Readings(..#Prefix _ "old1"), 1, "and the reading stays")
}

Method TestAnInstantThatIsNotADateRemovesNothingAndAnswersTheError()
{
    If '..Guard() Quit
    Do ..StoreOld(1, .ids)
    Set sc = ##class(OcuDocket.Product.FeedRetention).Prune("2026-02-30T00:00:00Z")
    Do $$$AssertStatusNotOK(sc, "the prune answers an error")
    Do $$$AssertTrue(..Exists(ids(1)), "the old feed message stays")
    Do $$$AssertEquals(..Readings(..#Prefix _ "old1"), 1, "and the old reading")
}

Method TestAFeedCommandAnswersTheErrorOfItsPruneAfterItsRecompute()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..Build(), "the own cubes build")
    Set events = ..Events(), facts = ..Facts()
    // The instant has the form of an attempt and is not a date, so the event is stored and the prune cannot work out its cutoff.
    Set command = $ClassMethod(..#Weather, "Feed", "2026-02-30T00:00:00Z", "refused-connection", [])
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .reply, 120)
    Do $$$AssertStatusOK(sc, "the gate answers the feed command")
    Do $$$AssertEquals($Select($IsObject($Get(reply)): reply.Outcome, 1: "none"), "failed", "the prune's error is the command's answer")
    Do $$$AssertEquals($Select($IsObject($Get(reply)): reply.Changed, 1: "none"), 1, "the command kept its writes")
    Do $$$AssertEquals(..Events(), events + 1, "its event is stored")
    Do $$$AssertEquals(..Facts(), facts + 1, "and its recompute built the cube before the error was answered")
    Do $$$AssertEquals(..Counts().attempts, ..Events() _ "", "and the KPI counts it")
}

/// DW-442: a good feed command whose recompute fails at the bridge call (a file of the package holds other bytes than the change
/// item loaded, so the restart refusal) answers that error, and its event is counted all the same: the command builds the own
/// cubes itself, because the recompute builds none after a bridge error.
Method TestAFeedCommandWhoseBridgeCallFailsStillCountsItsEvent()
{
    If '..Guard() Quit
    Set bridge = "OcuDocket.Test.Rules.BridgeTest"
    Set now = ..Now()
    Do ..Send("no-answer", now)
    Set events = ..Events(), facts = ..Facts(), attempts = ..Counts().attempts
    Do $$$AssertEquals(facts, events, "the cube holds one fact for each stored event")
    Do $$$AssertStatusOK($ClassMethod(bridge, "ChangeFile", "ocudocket/plain.py"), "a file of the package now holds other bytes than the change item loaded")
    Set instant = ..Shift(now, 1)
    Set command = $ClassMethod(..#Weather, "Feed", instant, "good", ..Rows(instant))
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .reply, 120)
    Do $ClassMethod(bridge, "UnchangeFile", "ocudocket/plain.py")
    Do $$$AssertStatusOK(sc, "the gate answers the feed command")
    Do $$$AssertEquals($Select($IsObject($Get(reply)): reply.Outcome, 1: "none"), "failed", "the bridge's error is the command's answer")
    Do $$$AssertEquals($Select($IsObject($Get(reply)): reply.Changed, 1: "none"), 1, "the command kept its writes")
    Do $$$AssertEquals(..Events(), events + 1, "its event is stored")
    Do $$$AssertEquals(..Facts(), facts + 1, "and the cube counts it")
    Do $$$AssertEquals(..Counts().attempts, (attempts + 1) _ "", "and the KPI counts it")
}

/// DW-460: a good feed command whose write of the readings fails (the same uid twice in one command makes its second create fail)
/// and whose recompute also fails at the bridge call answers an error, and its event is counted all the same: the first call site
/// of the recompute in Feed.Run builds the own cubes after the failed Apply, as the second does. The old reading the test stores
/// stays, because a failed write prunes nothing (it shows that the first site was the one reached).
Method TestAFeedCommandWhoseReadingsWriteAndBridgeCallBothFailStillCountsItsEvent()
{
    If '..Guard() Quit
    Set bridge = "OcuDocket.Test.Rules.BridgeTest"
    Set now = ..Now()
    Do ..Send("no-answer", now)
    Do ..StoreOld(1, .ids)
    Set events = ..Events(), facts = ..Facts(), attempts = ..Counts().attempts
    Do $$$AssertEquals(facts, events, "the cube holds one fact for each stored event")
    Do $$$AssertEquals(..Readings(..#Prefix _ "old1"), 1, "an old reading is stored")
    Set instant = ..Shift(now, 1)
    Set rows = ..Rows(instant)
    Do rows.%Push(rows.%Get(0))
    Do $$$AssertStatusOK($ClassMethod(bridge, "ChangeFile", "ocudocket/plain.py"), "a file of the package now holds other bytes than the change item loaded")
    Set sc = ##class(OcuDocket.Flow.Gate).Send($ClassMethod(..#Weather, "Feed", instant, "good", rows), .reply, 120)
    Do $ClassMethod(bridge, "UnchangeFile", "ocudocket/plain.py")
    Do $$$AssertStatusOK(sc, "the gate answers the feed command")
    Do $$$AssertEquals($Select($IsObject($Get(reply)): reply.Outcome, 1: "none"), "failed", "the command ends failed")
    Do $$$AssertEquals($Select($IsObject($Get(reply)): reply.Changed, 1: "none"), 1, "the command kept its writes")
    Do $$$AssertEquals(..Readings(..#Prefix _ "old1"), 1, "a failed write prunes nothing: the old reading stays")
    Do $$$AssertEquals(..Events(), events + 1, "its event is stored")
    Do $$$AssertEquals(..Facts(), facts + 1, "and the cube counts it")
    Do $$$AssertEquals(..Counts().attempts, (attempts + 1) _ "", "and the KPI counts it")
}

Method TestTheCutoffIs14DaysBeforeTheInstantAcrossMonthsYearsAndALeapDay()
{
    Set retention = "OcuDocket.Product.FeedRetention"
    Do $$$AssertEquals($ClassMethod(retention, "Cutoff", "2026-12-20T08:15:30Z"), "2026-12-06T08:15:30Z", "within a month")
    Do $$$AssertEquals($ClassMethod(retention, "Cutoff", "2027-01-10T12:30:45Z"), "2026-12-27T12:30:45Z", "across a year")
    Do $$$AssertEquals($ClassMethod(retention, "Cutoff", "2028-03-05T00:00:00Z"), "2028-02-20T00:00:00Z", "across a leap day")
    Do $$$AssertEquals($ClassMethod(retention, "Cutoff", "2027-03-05T00:00:00Z"), "2027-02-19T00:00:00Z", "across the end of a short February")
    Do $$$AssertEquals($ClassMethod(retention, "Cutoff", "2026-12-15T00:00:00Z"), "2026-12-01T00:00:00Z", "to the second")
}

}
