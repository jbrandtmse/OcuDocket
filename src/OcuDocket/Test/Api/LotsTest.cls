/// Pins OcuDocket.Api.Lots.Answer on a real instance with step 1 on: the found case of the expected figures, a case that finds no
/// lot, a context whose minimum days setting differs, a product with no lot, the three coded errors, an empty lot that would
/// expire first, a lot of one unit, a lot with a fraction of a unit and the order of the checks. The tests that need a lot of
/// their own add it through the product's data API and remove it again. It needs the installed dataset (SC_Data.Product and
/// SC_Data.ProductInventory) and the Python packages, so it runs on a stack only. The install-time step list
/// ^OcuDocket.Config("steps") is put back as it was after each test. The expected figures are read through the bridge from the
/// package's expected/ folder, and no figure is written here. A sentence is compared with its Lots catalog entry, never with the
/// entry's wording. The task check (task 2) is pinned here too: on a fresh instance its one row holds the README's lot on both
/// sides and is marked matches, an earlier qualifying lot makes it differ, another as-of date compares nothing, and a part that no
/// product has, or one with no lot, gives the no-lot text. The action record ^OcuDocket.State("actionApplied") is cleared before each
/// test and put back after it.
Class OcuDocket.Test.Api.LotsTest Extends %UnitTest.TestCase
{

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSteps, ^||OcuDocketApplied
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketSteps = ^OcuDocket.Config("steps")
    If $Data(^OcuDocket.State("actionApplied")) Set ^||OcuDocketApplied = ^OcuDocket.State("actionApplied")
    Set ^OcuDocket.Config("steps") = "0 1"
    Kill ^OcuDocket.State("actionApplied")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If $Data(^||OcuDocketSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    If $Data(^||OcuDocketApplied) {
        Set ^OcuDocket.State("actionApplied") = ^||OcuDocketApplied
    } Else {
        Kill ^OcuDocket.State("actionApplied")
    }
    Kill ^||OcuDocketSteps, ^||OcuDocketApplied
    Quit $$$OK
}

/// The figures of the step 1 engine file of the install's dataset and as-of date, as an object of figure name to value.
Method ExpectedFigures() As %DynamicObject
{
    Set args = []
    Do args.%Push(##class(OcuDocket.Core.Config).PackageFolder() _ "expected/")
    Do args.%Push(##class(OcuDocket.Core.Config).Dataset(), "string")
    Do args.%Push(##class(OcuDocket.Core.Config).AsOf(), "string")
    Do args.%Push(["step-1-engine"])
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.expected:read", args, .found)
    Do $$$AssertStatusOK(sc, "the expected figures are read")
    Do $$$AssertEquals(found.%Size(), 1, "the engine file of the install's as-of date exists")
    Quit found.%Get(0).figures
}

/// The context of the install, loaded.
Method LoadedContext() As OcuDocket.Core.Context
{
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.context)
    Do $$$AssertStatusOK(sc, "the context loads")
    Quit context
}

/// A context of the install's dataset and as-of date whose settings are the object given.
Method ContextWith(settings As %DynamicObject) As OcuDocket.Core.Context
{
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).ContextWith(settings, .context)
    Do $$$AssertStatusOK(sc, "the context is made")
    Quit context
}

/// The code of the coded error that Answer throws for these values, else empty.
Method CodeOf(part As %String, asOf As %String, minimumDays As %String) As %String
{
    Set code = "", answered = 0
    Try {
        Do ##class(OcuDocket.Api.Lots).Answer(part, asOf, minimumDays, ..LoadedContext())
        Set answered = 1
    } Catch exception {
        Set code = $Select(exception.%IsA("OcuDocket.Api.CodedError"): exception.Code, 1: "not coded: " _ exception.DisplayString())
    }
    If answered Set code = "answered"
    Quit code
}

/// The number of rows of the inventory table.
Method InventoryCount() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.ProductInventory")
    Do result.%Next()
    Quit result.%Get("n")
}

/// Adds one lot of the part to the inventory through the product's data API, on the site of an existing row. The caller removes
/// it with RemoveLot, so no test leaves a row behind. The data API, not SQL, is the one way our code writes the product's tables.
/// An empty expiry leaves the lot with no expiry date (a NULL).
Method AddLot(uid As %String, part As %String, quantity As %String, expiry As %String)
{
    Set site = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 siteLocationId AS s FROM SC_Data.ProductInventory")
    Do site.%Next()
    Set record = {}
    Do record.%Set("uid", uid, "string")
    Do record.%Set("siteLocationId", site.%Get("s"), "string")
    Do record.%Set("productId", part, "string")
    Do record.%Set("quantity", quantity, "number")
    If expiry '= "" Do record.%Set("expirationDate", expiry, "string")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Create("productinventories", record, .reply), "the lot " _ uid _ " is added")
}

/// Removes a lot AddLot added; a lot that is not there is not an error.
Method RemoveLot(uid As %String)
{
    Do ##class(OcuDocket.Product.DataApi).Delete("productinventories", uid)
}

/// The day after an ISO date, as an ISO date.
Method NextDay(day As %String) As %String
{
    Quit $ZDate($ZDateH(day, 3) + 1, 3)
}

/// The sentence of the found form, rendered from the data's own fields.
Method FoundSentence(data As %DynamicObject) As %String
{
    Set formatter = ##class(OcuDocket.Text.Formatter).%New()
    Set unit = ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.unit")
    Set units = ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.units")
    Set params = {}
    Do params.%Set("units", formatter.Count(data.lot.units, unit, units), "string")
    Do params.%Set("expiry", formatter.Date(data.lot.expiry), "string")
    Do params.%Set("asOf", formatter.Date(data.asOf), "string")
    Do params.%Set("minimumDays", formatter.Number(data.minimumDays), "string")
    Quit ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.found", params)
}

/// The sentence of the none form, rendered from the data's own counts.
Method NoneSentence(data As %DynamicObject) As %String
{
    Set formatter = ##class(OcuDocket.Text.Formatter).%New()
    Set params = {}
    Do params.%Set("expired", formatter.Number(data.skipped.expired), "string")
    Do params.%Set("tooSoon", formatter.Number(data.skipped.tooSoon), "string")
    Do params.%Set("empty", formatter.Number(data.skipped.empty), "string")
    Quit ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.none", params)
}

/// The last ID of the event log, 0 when it is empty: the mark the entries of a test are counted after.
ClassMethod LogMark() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) AS m FROM Ens_Util.Log")
    Do result.%Next()
    Quit +result.%Get("m")
}

/// How many error entries of the event log after the mark hold the text, character for character (no wildcard).
ClassMethod ErrorsLogged(mark As %Integer, text As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND Type = 2 AND Text [ ?", mark, text)
    Do result.%Next()
    Quit +result.%Get("n")
}

/// The uid of a product with an inventory row that is not the part, the first in uid order.
Method OtherPart(part As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 productId AS p FROM SC_Data.ProductInventory WHERE productId <> ? ORDER BY productId", part)
    Do $$$AssertTrue(result.%Next(), "another part holds a lot")
    Quit result.%Get("p")
}

Method TestTheFoundCaseEqualsItsExpectedFigures()
{
    Set figures = ..ExpectedFigures()
    Set part = figures.%Get("next-expiring.found.part")
    Set data = ##class(OcuDocket.Api.Lots).Answer(part, "", "", ..LoadedContext())
    Do $$$AssertEquals(data.part, part, "the part")
    Do $$$AssertEquals(data.lot.uid, figures.%Get("next-expiring.found.uid"), "the lot's uid")
    Do $$$AssertEquals(data.lot.units, figures.%Get("next-expiring.found.units"), "the lot's units")
    Do $$$AssertEquals(data.lot.expiry, figures.%Get("next-expiring.found.expiry"), "the lot's expiry")
    Do $$$AssertEquals(data.asOf, figures.%Get("next-expiring.found.as-of"), "the as-of date")
    Do $$$AssertEquals(data.minimumDays, figures.%Get("next-expiring.found.minimum-days"), "the minimum days")
    Do $$$AssertEquals(data.cutoff, figures.%Get("next-expiring.found.cutoff"), "the cutoff")
    Do $$$AssertEquals(data.skipped.expired, figures.%Get("next-expiring.found.skipped-expired"), "the expired count")
    Do $$$AssertEquals(data.skipped.tooSoon, figures.%Get("next-expiring.found.skipped-too-soon"), "the too-soon count")
    Do $$$AssertEquals(data.skipped.empty, figures.%Get("next-expiring.found.skipped-empty"), "the empty count")
    Do $$$AssertEquals(data.skippedLots.%Size(), data.skipped.expired + data.skipped.tooSoon + data.skipped.empty, "every skipped lot is listed")
    Do $$$AssertEquals(data.skippedLots.%Get(0).uid, figures.%Get("next-expiring.found.skipped-empty.1.uid"), "the empty lot's uid")
    Do $$$AssertEquals(data.skippedLots.%Get(0).reason, "empty", "the reason is named as the contract names it")
    Do $$$AssertNotTrue(data.%IsDefined("currentSetting"), "the setting equals the days used, so none is stated")
    Do $$$AssertEquals(data.sentence, ..FoundSentence(data), "the sentence is the found form, rendered from the Lots catalog")
}

Method TestADateAfterEveryExpiryAnswersNoLotWithTheNoneSentence()
{
    Set part = ..ExpectedFigures().%Get("next-expiring.found.part")
    Set data = ##class(OcuDocket.Api.Lots).Answer(part, "2099-01-01", "7", ..LoadedContext())
    Do $$$AssertEquals(data.%GetTypeOf("lot"), "null", "no lot qualifies in 2099")
    Do $$$AssertEquals(data.asOf, "2099-01-01", "the given date is used and echoed")
    Do $$$AssertEquals(data.minimumDays, 7, "the given days are used and echoed")
    Do $$$AssertEquals(data.skipped.tooSoon, 0, "no lot is too soon")
    Do $$$AssertEquals(data.sentence, ..NoneSentence(data), "the sentence is the none form, rendered from the Lots catalog")
}

Method TestASettingOfFourteenIsStatedAndNeverUsed()
{
    Set figures = ..ExpectedFigures()
    Set part = figures.%Get("next-expiring.found.part")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).ReadSettings(.before), "the settings are read before the call")
    Set context = ..ContextWith({"minimum-days":"14"})
    Set data = ##class(OcuDocket.Api.Lots).Answer(part, "", "", context)
    Do $$$AssertEquals(data.minimumDays, figures.%Get("next-expiring.found.minimum-days"), "the days used are the default, not the setting")
    Do $$$AssertEquals(data.currentSetting, 14, "the setting is stated")
    Set given = ##class(OcuDocket.Api.Lots).Answer(part, "", "14", context)
    Do $$$AssertEquals(given.minimumDays, 14, "given days are used")
    Do $$$AssertNotTrue(given.%IsDefined("currentSetting"), "no setting is stated when days are given")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).ReadSettings(.after), "the settings are read after the call")
    Do $$$AssertEquals(after.%ToJSON(), before.%ToJSON(), "the instance's settings are unchanged")
}

Method TestAProductWithNoLotAnswersNoLotAndZeroCounts()
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP 1 uid FROM SC_Data.Product WHERE uid NOT IN (SELECT productId FROM SC_Data.ProductInventory) ORDER BY uid")
    Do $$$AssertTrue(result.%Next(), "the dataset has a product with no inventory row")
    Set part = result.%Get("uid")
    Set data = ##class(OcuDocket.Api.Lots).Answer(part, "", "", ..LoadedContext())
    Do $$$AssertEquals(data.%GetTypeOf("lot"), "null", "no lot")
    Do $$$AssertEquals(data.skipped.expired _ "," _ data.skipped.tooSoon _ "," _ data.skipped.empty, "0,0,0", "every count is 0")
    Do $$$AssertEquals(data.skippedLots.%Size(), 0, "no lot is listed")
    Do $$$AssertEquals(data.sentence, ..NoneSentence(data), "the sentence is the none form with its counts of 0")
}

Method TestAnUnknownPartAnInvalidDateAndInvalidDaysThrowTheirCodes()
{
    Set part = ..ExpectedFigures().%Get("next-expiring.found.part")
    Do $$$AssertEquals(..CodeOf("", "", ""), "unknown-part", "an empty part")
    Do $$$AssertEquals(..CodeOf($Extract(part, 1, 4) _ "999", "", ""), "unknown-part", "a part that no product has")
    Do $$$AssertEquals(..CodeOf($ZConvert(part, "L"), "", ""), "unknown-part", "a part in the wrong letter case")
    Do $$$AssertEquals(..CodeOf(part, "2026-13-01", ""), "invalid-date", "a month of 13")
    Do $$$AssertEquals(..CodeOf(part, "20261211", ""), "invalid-date", "a date without hyphens")
    Do $$$AssertEquals(..CodeOf(part, "abc", ""), "invalid-date", "text")
    Do $$$AssertEquals(..CodeOf(part, "1800-06-01", ""), "invalid-date", "a date long before 1841 (DW-137)")
    Do $$$AssertEquals(..CodeOf(part, "1840-12-31", ""), "invalid-date", "the day before 1841-01-01 (DW-137)")
    Do $$$AssertEquals(..CodeOf(part, "1841-01-01", ""), "answered", "1841-01-01 is taken")
    Do $$$AssertEquals(..CodeOf(part, "", "-1"), "invalid-minimum-days", "negative days")
    Do $$$AssertEquals(..CodeOf(part, "", "1.5"), "invalid-minimum-days", "days with a fraction")
    Do $$$AssertEquals(..CodeOf(part, "9999-12-31", "1"), "invalid-minimum-days", "days that take the cutoff past the last date")
    Do $$$AssertEquals(..CodeOf(part, "", ""), "answered", "the plain request is answered")
}

Method TestAnEmptyLotThatWouldExpireFirstIsNeverReturned()
{
    Set figures = ..ExpectedFigures()
    Set part = figures.%Get("next-expiring.found.part")
    Do ..RemoveLot("qa-empty-lot")
    Set context = ..LoadedContext()
    Set base = ##class(OcuDocket.Api.Lots).Answer(part, "", "", context)
    Set count = ..InventoryCount()
    Set day = ..NextDay(base.cutoff)
    Do $$$AssertTrue((day ] base.cutoff), "the day is after the cutoff")
    Do $$$AssertTrue((base.lot.expiry ] day), "the day is before the lot's expiry, so the added lot would win if it counted")
    Set failure = ""
    Try {
        Do ..AddLot("qa-empty-lot", part, 0, day _ "T00:00:00Z")
        Set data = ##class(OcuDocket.Api.Lots).Answer(part, "", "", context)
        Do $$$AssertEquals(data.lot.uid, base.lot.uid, "the lot of quantity above 0 is still the answer")
        Do $$$AssertEquals(data.skipped.empty, base.skipped.empty + 1, "the empty lot is counted")
        Set found = 0
        Set iterator = data.skippedLots.%GetIterator()
        While iterator.%GetNext(, .lot) {
            If lot.uid = "qa-empty-lot" {
                Set found = 1
                Do $$$AssertEquals(lot.units, 0, "the empty lot is listed with its 0 units")
                Do $$$AssertEquals(lot.expiry, day, "the empty lot is listed with its expiry")
                Do $$$AssertEquals(lot.reason, "empty", "the reason is empty")
            }
        }
        Do $$$AssertTrue(found, "the empty lot is listed among the skipped lots")
    } Catch exception {
        Set failure = exception.DisplayString()
    }
    Do ..RemoveLot("qa-empty-lot")
    Do $$$AssertEquals(failure, "", "no error: " _ failure)
    Do $$$AssertEquals(..InventoryCount(), count, "the inventory is as it was")
}

Method TestALotOfOneUnitIsCountedInTheSingular()
{
    Set part = ..ExpectedFigures().%Get("next-expiring.found.part")
    Do ..RemoveLot("qa-one-unit-lot")
    Set context = ..LoadedContext()
    Set count = ..InventoryCount()
    Set day = ..NextDay(##class(OcuDocket.Api.Lots).Answer(part, "", "", context).cutoff)
    Set failure = ""
    Try {
        Do ..AddLot("qa-one-unit-lot", part, 1, day _ "T00:00:00Z")
        Set data = ##class(OcuDocket.Api.Lots).Answer(part, "", "", context)
        Do $$$AssertEquals(data.lot.uid, "qa-one-unit-lot", "the lot of one unit can ship and expires first, so it is the answer")
        Do $$$AssertEquals(data.lot.units, 1, "the lot's one unit")
        Set params = {}
        Do params.%Set("units", "1 " _ ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.unit"), "string")
        Do params.%Set("expiry", ##class(OcuDocket.Text.Formatter).Date(data.lot.expiry), "string")
        Do params.%Set("asOf", ##class(OcuDocket.Text.Formatter).Date(data.asOf), "string")
        Do params.%Set("minimumDays", ##class(OcuDocket.Text.Formatter).Number(data.minimumDays), "string")
        Do $$$AssertEquals(data.sentence, ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.found", params), "one unit takes the singular noun")
    } Catch exception {
        Set failure = exception.DisplayString()
    }
    Do ..RemoveLot("qa-one-unit-lot")
    Do $$$AssertEquals(failure, "", "no error: " _ failure)
    Do $$$AssertEquals(..InventoryCount(), count, "the inventory is as it was")
}

Method TestALotWithAFractionOfAUnitAnswersInternalAndIsNeverRounded()
{
    Set part = ..ExpectedFigures().%Get("next-expiring.found.part")
    Do ..RemoveLot("qa-fraction-lot")
    Set count = ..InventoryCount()
    Set code = ""
    Set day = ..NextDay(##class(OcuDocket.Api.Lots).Answer(part, "", "", ..LoadedContext()).cutoff)
    Set mark = ..LogMark()
    Try {
        Do ..AddLot("qa-fraction-lot", part, 10.5, day _ "T00:00:00Z")
        Set code = ..CodeOf(part, "", "")
    } Catch exception {
        Set code = "failed: " _ exception.DisplayString()
    }
    Do ..RemoveLot("qa-fraction-lot")
    Do $$$AssertEquals(code, "internal", "a quantity that is not a whole number answers internal")
    Do $$$AssertEquals(..ErrorsLogged(mark, "The next-expiring call failed: "), 1, "one new error entry of the event log opens with the call's own words (DW-166)")
    Do $$$AssertEquals(..ErrorsLogged(mark, "a lot of 10.5 units is not a whole number of units"), 1, "and holds the bridge's plain text")
    Do $$$AssertEquals(..ErrorsLogged(mark, "The next-expiring call failed: ERROR #"), 0, "and the call's entry has no ERROR # prefix after its own words")
    Do $$$AssertEquals(..InventoryCount(), count, "the inventory is as it was")
    Do $$$AssertEquals(..CodeOf(part, "", ""), "answered", "with the row gone the call is answered again")
}

/// DW-166: the answer and task check 2 for the part depend on the part's own inventory rows. A row of another part with no
/// expiry date changes neither. The row is deleted at the end, even after a failure.
Method TestARowOfAnotherPartWithNoExpiryChangesNeitherTheAnswerNorTheTaskCheck()
{
    Set part = ..ExpectedFigures().%Get("next-expiring.found.part")
    Set other = ..OtherPart(part)
    Set context = ..LoadedContext()
    Do ..RemoveLot("qa-other-null-lot")
    Set count = ..InventoryCount()
    Set answerBefore = ##class(OcuDocket.Api.Lots).Answer(part, "", "", context).%ToJSON()
    Set checkBefore = ##class(OcuDocket.Api.Lots).TaskCheck(context).%ToJSON()
    Set failure = ""
    Try {
        Do ..AddLot("qa-other-null-lot", other, 5, "")
        Do $$$AssertEquals(..InventoryCount(), count + 1, "the row is there")
        Do $$$AssertEquals(##class(OcuDocket.Api.Lots).Answer(part, "", "", context).%ToJSON(), answerBefore, "the call's answer is as without the row")
        Do $$$AssertEquals(##class(OcuDocket.Api.Lots).TaskCheck(context).%ToJSON(), checkBefore, "task check 2 is as without the row")
        Do $$$AssertEquals(..CodeOf(part, "", ""), "answered", "the call is answered")
    } Catch exception {
        Set failure = exception.DisplayString()
    }
    Do ..RemoveLot("qa-other-null-lot")
    Do $$$AssertEquals(failure, "", "no error: " _ failure)
    Do $$$AssertEquals(..InventoryCount(), count, "the inventory is as it was")
}

/// U-56: a part id with a quote, a semicolon or a percent sign is bound, never joined into the SQL, so it is an unknown part.
Method TestAHostilePartAnswersUnknownPartWithNoSqlError()
{
    Set part = ..ExpectedFigures().%Get("next-expiring.found.part")
    Do $$$AssertEquals(..CodeOf(part _ "';DROP%", "", ""), "unknown-part", "a quote, a semicolon and a percent sign")
    Do $$$AssertEquals(..CodeOf("%", "", ""), "unknown-part", "a percent sign alone is not a pattern")
    Do $$$AssertEquals(..CodeOf(part _ ";", "", ""), "unknown-part", "a semicolon")
}

Method TestAnUnknownPartIsRefusedBeforeABadDateOrBadDays()
{
    Do $$$AssertEquals(..CodeOf("", "abc", "abc"), "unknown-part", "no part, a bad date and bad days")
    Do $$$AssertEquals(..CodeOf("NOSUCHPART", "2026-13-01", "-1"), "unknown-part", "an unknown part, a bad date and bad days")
}

/// The text of the row's lot from the found case's own figures, formatted through the Formatter.
Method LotText(units As %String, expiry As %String) As %String
{
    Set params = {}
    Do params.%Set("units", ##class(OcuDocket.Text.Formatter).Count(units, ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.unit"), ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.units")), "string")
    Do params.%Set("expiry", ##class(OcuDocket.Text.Formatter).Date(expiry), "string")
    Quit ##class(OcuDocket.Text.Renderer).Render("lots.task.lot", params)
}

Method TestTheTaskCheckOnAFreshInstanceMatchesTheReadmesLot()
{
    Set figures = ..ExpectedFigures()
    Set check = ##class(OcuDocket.Api.Lots).TaskCheck(..LoadedContext())
    Do $$$AssertEquals(check.task, 2, "task 2")
    Do $$$AssertTrue(check.compared, "the README's data compares")
    Do $$$AssertEquals(check.rows.%Size(), 1, "one row")
    Set row = check.rows.%Get(0)
    Set uid = figures.%Get("next-expiring.found.uid")
    Set text = ..LotText(figures.%Get("next-expiring.found.units"), figures.%Get("next-expiring.found.expiry"))
    Do $$$AssertEquals(row.checked, ##class(OcuDocket.Text.Renderer).Render("lots.task.checked"), "the row's label")
    Do $$$AssertEquals(row.now.value, uid, "the lot now is the README's lot")
    Do $$$AssertEquals(row.now.text, text, "its text is the units and the expiry")
    Do $$$AssertEquals(row.expected.value, uid, "the README's lot")
    Do $$$AssertEquals(row.expected.text, text, "its text is the same")
    Do $$$AssertEquals(row.mark, "matches", "the mark")
    Do $$$AssertEquals(##class(OcuDocket.Api.Lots).Answer(figures.%Get("next-expiring.found.part"), "", "", ..LoadedContext()).lot.uid, uid, "the row's lot is the call's lot")
}

Method TestAnEarlierQualifyingLotMakesTheTaskCheckDiffer()
{
    Set figures = ..ExpectedFigures()
    Set part = figures.%Get("next-expiring.found.part")
    Do ..RemoveLot("qa-task-earlier-lot")
    Set context = ..LoadedContext()
    Set count = ..InventoryCount()
    Set day = ..NextDay(##class(OcuDocket.Api.Lots).Answer(part, "", "", context).cutoff)
    Set failure = ""
    Try {
        Do ..AddLot("qa-task-earlier-lot", part, 5, day _ "T00:00:00Z")
        Set row = ##class(OcuDocket.Api.Lots).TaskCheck(context).rows.%Get(0)
        Do $$$AssertEquals(row.now.value, "qa-task-earlier-lot", "the lot now is the added lot")
        Do $$$AssertEquals(row.expected.value, figures.%Get("next-expiring.found.uid"), "the README's lot stays")
        Do $$$AssertEquals(row.mark, "differs", "the mark")
    } Catch exception {
        Set failure = exception.DisplayString()
    }
    Do ..RemoveLot("qa-task-earlier-lot")
    Do $$$AssertEquals(failure, "", "no error: " _ failure)
    Do $$$AssertEquals(..InventoryCount(), count, "the inventory is as it was")
}

Method TestTheTaskCheckOnAnotherAsOfDateComparesNothing()
{
    Set context = ..LoadedContext()
    Set context.AsOf = $Select(context.AsOf = "2026-12-12": "2026-12-13", 1: "2026-12-12")
    Set check = ##class(OcuDocket.Api.Lots).TaskCheck(context)
    Do $$$AssertEquals(check.task, 2, "task 2")
    Do $$$AssertNotTrue(check.compared, "nothing is compared")
    Do $$$AssertTrue(check.%IsDefined("notCompared"), "the reason is stated")
    Do $$$AssertEquals(check.rows.%Size(), 1, "one row")
    Set row = check.rows.%Get(0)
    Do $$$AssertEquals(row.checked, ##class(OcuDocket.Text.Renderer).Render("lots.task.checked"), "the row's label")
    Do $$$AssertTrue(row.%IsDefined("now"), "the lot now is shown")
    Do $$$AssertNotTrue(row.%IsDefined("expected"), "no expected value")
    Do $$$AssertNotTrue(row.%IsDefined("mark"), "no mark")
}

Method TestAPartThatIsNoProductOrHasNoLotGivesTheNoLotText()
{
    Set context = ..LoadedContext()
    Set noLot = ##class(OcuDocket.Text.Renderer).Render("lots.task.no-lot")
    Set now = ##class(OcuDocket.Api.Lots).NowOf("NOSUCHPART", context)
    Do $$$AssertEquals(now.text, noLot, "a part that no product has: the no-lot text")
    Do $$$AssertEquals(now.value, "", "and no value")
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT TOP 1 uid FROM SC_Data.Product WHERE uid NOT IN (SELECT productId FROM SC_Data.ProductInventory) ORDER BY uid")
    Do $$$AssertTrue(result.%Next(), "the dataset has a product with no inventory row")
    Set now = ##class(OcuDocket.Api.Lots).NowOf(result.%Get("uid"), context)
    Do $$$AssertEquals(now.text, noLot, "a part with no lot: the no-lot text")
    Do $$$AssertEquals(now.value, "", "and no value")
}

}
