/// Pins the stock cube OcuDocket.BI.Inventory and the two KPIs over it on an installed instance of the install tier (never on a
/// development slot), with step 1 switched on and the loaded declarations applied (Test.BI.DeclaredKpis.Ready): the expiry level
/// at its boundaries, the fact count that leaves out the lot of quantity 0, check (b) (the raw KPI values and the cube's lot count
/// equal the engine's stock figures worked over the live tables, and the tiles of the list equal what is worked from them), the
/// tiles against the reference file of the install's as-of date, and the build-time rule (a change of the as-of date shows only
/// after a rebuild, and a rebuild changes nothing else). Every recompute builds the cubes (Recompute.BuildOwnCubes, through
/// Product.Cubes.Build); BI.BuildCubes.Build is the one-cube build with lock retries that these tests call. The step list and
/// the as-of record are put back after, and so are the definitions that Ready created.
Class OcuDocket.Test.BI.InventoryTest Extends OcuDocket.Test.BI.StepOneCase
{

/// The logical name of the cube.
Parameter Cube = "OcuDocketInventory";

/// The figures of the reference file of the engine for the as-of date, read through the rules bridge
/// (ocudocket_io.expected:read), or an empty string when the install's dataset is not the supplied one or the date has no file.
ClassMethod FileFigures(asOf As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.BI.Reference).FileFigures(asOf)
}

/// The four raw values of the stock KPIs as one text: the expiring units, all units, the expired units and the expired lots, read
/// through the KPI reader. An unreadable value is "?".
ClassMethod Raw() As %String
{
    Set reads = []
    For name = "OcuExpiringUnits", "OcuStockUnits", "OcuExpiredUnits", "OcuExpiredLots" {
        Do reads.%Push({"name":(name), "dimension":""})
    }
    Set sc = ##class(OcuDocket.Product.KpiGate).Read(reads, .values)
    If $$$ISERR(sc) Quit "?"
    Set text = ""
    For name = "OcuExpiringUnits", "OcuStockUnits", "OcuExpiredUnits", "OcuExpiredLots" {
        Set entries = values.%Get(name _ "|")
        Set text = text _ $Select(text = "": "", 1: "|") _ $Select($IsObject(entries) && ($ClassName(entries) = "%Library.DynamicArray") && (entries.%Size() > 0): +entries.%Get(0).value, 1: "?")
    }
    Quit text
}

/// The same four values as the reference file gives them.
ClassMethod Reference(figures As %DynamicObject) As %String
{
    Quit +figures.%Get("stock.expiring.21.units") _ "|" _ +figures.%Get("stock.on-hand.units") _ "|" _ +figures.%Get("stock.expired.units") _ "|" _ +figures.%Get("stock.expired.lots")
}

/// The engine's stock figures worked over the live tables, as {figure name: value}, through the rules core (the route that the
/// install's own figure comparison takes). A figure is in the answer when what the engine worked equals the reference file's, and
/// the first figure that differs ends the answer and is in difference. The status says whether they could be worked.
ClassMethod Worked(Output figures As %DynamicObject, Output difference As %DynamicObject) As %Status
{
    Quit ##class(OcuDocket.Test.BI.Reference).Worked(.figures, .difference)
}

/// The Kpi of the id in the list that the Kpi area answers, or an empty string.
ClassMethod Tile(id As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.BI.Reference).Tile(id)
}

Method TestExpiryStatusBoundaries()
{
    Set cube = "OcuDocket.BI.Inventory"
    Set asOf = ..#Friday
    Do $$$AssertEquals($ClassMethod(cube, "ExpiryStatus", "2026-12-10", asOf), "Expired", "the day before the as-of date is expired")
    Do $$$AssertEquals($ClassMethod(cube, "ExpiryStatus", "2026-12-11", asOf), "Within21", "the as-of date itself is not expired")
    Do $$$AssertEquals($ClassMethod(cube, "ExpiryStatus", "2026-12-11 00:00:00", asOf), "Within21", "a time of day is left out")
    Do $$$AssertEquals($ClassMethod(cube, "ExpiryStatus", "2027-01-01", asOf), "Within21", "day 21 counts")
    Do $$$AssertEquals($ClassMethod(cube, "ExpiryStatus", "2027-01-02", asOf), "Later", "day 22 is later")
    Do $$$AssertEquals($ClassMethod(cube, "ExpiryStatus", "", asOf), "None", "no expiry date is none")
    Do $$$AssertEquals($ClassMethod(cube, "ExpiryStatus", ..Home), "Within21", "an empty as-of date is the install's recorded one: its own day is not expired")
    Do $$$AssertEquals($ClassMethod(cube, "ExpiryStatus", $ZDate($ZDateH(..Home, 3) - 1, 3)), "Expired", "an empty as-of date is the install's recorded one: the day before is expired")
}

Method TestTheFactCountLeavesOutTheLotsOfQuantityZero()
{
    Set row = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) n FROM SC_Data.ProductInventory WHERE quantity > 0")
    Do row.%Next()
    Set stock = row.n
    Set row = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) n FROM SC_Data.ProductInventory")
    Do row.%Next()
    Set all = row.n
    Do $$$AssertEquals(##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Lots", "", ..#Cube), stock, "the cube holds one fact for each lot of quantity above 0")
    Do $$$AssertTrue(all > stock, "the data holds a lot of quantity 0, which the cube leaves out")
    Set statuses = ##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Lots", "[Expiry].[H1].[Status].&[Expired]", ..#Cube) + ##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Lots", "[Expiry].[H1].[Status].&[Within21]", ..#Cube) + ##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Lots", "[Expiry].[H1].[Status].&[Later]", ..#Cube) + ##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Lots", "[Expiry].[H1].[Status].&[None]", ..#Cube)
    Do $$$AssertEquals(statuses, stock, "every fact has one of the four statuses")
}

Method TestRawValuesAndTilesEqualTheEnginesFiguresOverTheLiveTables()
{
    Do $$$AssertStatusOK(..Worked(.worked, .difference), "the engine's figures are worked over the live tables")
    Do $$$AssertEquals($IsObject(difference), 0, "none of them differs from its reference file")
    Set engine = +worked.%Get("stock.expiring.21.units") _ "|" _ +worked.%Get("stock.on-hand.units") _ "|" _ +worked.%Get("stock.expired.units") _ "|" _ +worked.%Get("stock.expired.lots")
    For name = "stock.expiring.21.units", "stock.on-hand.units", "stock.expired.units", "stock.expired.lots" {
        Do $$$AssertTrue(worked.%IsDefined(name), "the engine worked " _ name)
    }
    Do $$$AssertEquals(..Raw(), engine, "the raw KPI values equal the engine's expiring units, all units, expired units and expired lots")
    Do $$$AssertEquals(##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Lots", "[Expiry].[H1].[Status].&[Expired]", ..#Cube), +worked.%Get("stock.expired.lots"), "the cube's expired lots equal the engine's")
    Set expiring = +worked.%Get("stock.expiring.21.units"), onHand = +worked.%Get("stock.on-hand.units"), expired = +worked.%Get("stock.expired.units"), lots = +worked.%Get("stock.expired.lots")
    Set tile = ..Tile("OcuExpiringUnits")
    Do $$$AssertTrue($IsObject(tile), "the list holds the expiring tile")
    If $IsObject(tile) {
        Set share = ##class(OcuDocket.Text.Formatter).ShareFigure(expiring, onHand)
        Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, share.text _ "|" _ share.value, "its figure is the share of the two raw values")
        Set withExpired = ##class(OcuDocket.Text.Formatter).ShareFigure(expired + expiring, onHand).text
        Do $$$AssertTrue(tile.setting [ ##class(OcuDocket.Text.Formatter).Number(expiring), "its line serves the expiring units")
        Do $$$AssertTrue(tile.setting [ ##class(OcuDocket.Text.Formatter).Number(onHand), "its line serves all units")
        Do $$$AssertTrue(tile.setting [ ##class(OcuDocket.Text.Formatter).Number(expired), "its line serves the expired units")
        Do $$$AssertTrue(tile.setting [ withExpired, "its line serves the share with the expired units counted too")
        Do $$$AssertTrue(tile.definition.leftOut [ withExpired, "its definition says the same of what is left out")
    }
    Set tile = ..Tile("OcuExpiredUnits")
    Do $$$AssertTrue($IsObject(tile), "the list holds the expired tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.figure.text, ##class(OcuDocket.Text.Formatter).Count(lots, "lot", "lots") _ " " _ $Char(183) _ " " _ ##class(OcuDocket.Text.Formatter).Count(expired, "unit", "units"), "its figure holds the lots and the units")
        Do $$$AssertEquals(tile.figure.value, expired, "its value is the units")
        Do $$$AssertEquals(tile.units, "", "its units are empty, the words are in the figure")
    }
}

Method TestTilesEqualTheReferenceFileOfTheAsOfDate()
{
    Set figures = ..FileFigures(..Home)
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Do $$$AssertEquals(..Raw(), ..Reference(figures), "the raw values equal the reference file of " _ ..Home)
    Set tile = ..Tile("OcuExpiringUnits")
    Do $$$AssertEquals($Select($IsObject(tile): tile.figure.value, 1: ""), figures.%Get("stock.expiring.21.share"), "the share equals the file's")
    If $IsObject(tile) {
        Do $$$AssertTrue(tile.setting [ (figures.%Get("stock.expiring.21.share-with-expired") _ "%"), "the share with the expired units equals the file's")
        Do $$$AssertTrue(tile.setting [ ##class(OcuDocket.Text.Formatter).Number(figures.%Get("stock.expired.units")), "the expired units equal the file's")
    }
    Set tile = ..Tile("OcuExpiredUnits")
    Do $$$AssertEquals($Select($IsObject(tile): tile.figure.value, 1: ""), figures.%Get("stock.expired.units"), "the expired units equal the file's")
    Do $$$AssertEquals($Select($IsObject(tile): tile.figure.text, 1: ""), ##class(OcuDocket.Text.Formatter).Count(figures.%Get("stock.expired.lots"), "lot", "lots") _ " " _ $Char(183) _ " " _ ##class(OcuDocket.Text.Formatter).Count(figures.%Get("stock.expired.units"), "unit", "units"), "the expired figure equals the file's lots and units")
}

Method TestTheTwoTilesAreFirstInTheList()
{
    Set data = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List")).data
    Do $$$AssertEquals(data.%Get(0).id _ "," _ data.%Get(1).id, "OcuExpiringUnits,OcuExpiredUnits", "the expiring tile and the expired tile come first")
    Do $$$AssertEquals(data.%Get(0).name _ "|" _ data.%Get(1).name, ##class(OcuDocket.Text.Renderer).Render("warehouse.expiring.name") _ "|" _ ##class(OcuDocket.Text.Renderer).Render("warehouse.expired.name"), "their names are the catalog's")
    Do $$$AssertEquals(data.%Get(0).units, ##class(OcuDocket.Text.Renderer).Render("warehouse.expiring.units"), "the share reads with the catalog's unit words")
    For i = 0, 1 {
        Set definition = data.%Get(i).definition
        Do $$$AssertTrue(definition.%IsDefined("counted") && definition.%IsDefined("against") && definition.%IsDefined("leftOut"), "each has its three terms")
    }
}

/// The raw values of the three KPIs of the expiring tile as the reader gives them, from the three numbers.
ClassMethod Values(expiring As %String, total As %String, expired As %String) As %DynamicObject
{
    Quit {"OcuExpiringUnits|":[{"label":"kpi", "value":(expiring)}], "OcuStockUnits|":[{"label":"kpi", "value":(total)}], "OcuExpiredUnits|":[{"label":"kpi", "value":(expired)}]}
}

Method TestAZeroTotalGivesTheNoValueShare()
{
    Set noValue = ##class(OcuDocket.Text.Renderer).Render("kpis.share.no-value")
    Set tile = ##class(OcuDocket.Ops.ExpiringStockKpi).Answer(..Values(0, 0, 0), ##class(OcuDocket.Core.Context).Recorded())
    Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, noValue _ "|", "a total of 0 gives the catalog's no-share text and an empty value")
    Do $$$AssertTrue(tile.setting [ noValue, "the share with the expired units counted too has no value either")
    Do $$$AssertEquals($Extract(tile.setting, *-$Length(noValue) + 1, *), noValue, "and the line ends with the no-value sentence, once")
    Set tile = ##class(OcuDocket.Ops.ExpiringStockKpi).Answer({"OcuExpiringUnits|":{"noValue":true}, "OcuStockUnits|":{"noValue":true}, "OcuExpiredUnits|":{"noValue":true}}, ##class(OcuDocket.Core.Context).Recorded())
    Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, noValue _ "|", "no value at all gives the same")
    Set tile = ##class(OcuDocket.Ops.ExpiringStockKpi).Answer({"OcuExpiringUnits|":{"noValue":true}, "OcuStockUnits|":[{"label":"kpi", "value":"4"}], "OcuExpiredUnits|":[{"label":"kpi", "value":"1"}]}, ##class(OcuDocket.Core.Context).Recorded())
    Do $$$AssertTrue(tile.setting [ noValue, "with no value for the expiring units, the share with the expired units has no value either")
    Set tile = ##class(OcuDocket.Ops.ExpiringStockKpi).Answer(..Values(1, 4, 1), ##class(OcuDocket.Core.Context).Recorded())
    Do $$$AssertEquals(tile.figure.value, "25.0", "a share of a total above 0 is worked from the two counts")
    Do $$$AssertTrue(tile.setting [ "50.0%", "and the share with the expired units counted too is worked from the three")
    Do $$$AssertTrue(tile.setting [ ("1 " _ ##class(OcuDocket.Text.Renderer).Render("warehouse.expiring.one-expired-unit") _ " "), "one expired unit is written with the singular word")
    Do $$$AssertNotTrue(tile.setting [ ("1 " _ ##class(OcuDocket.Text.Renderer).Render("warehouse.expiring.many-expired-units")), "and not with the plural")
}

Method TestLevelsAreWorkedAtBuildTimeFromTheRecordedAsOfDate()
{
    Set figures = ..FileFigures(..Home)
    If '$IsObject(figures) {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
        Quit
    }
    Set other = ..Other(), otherFigures = ..FileFigures(other)
    Set before = ..Raw()
    Do $$$AssertEquals(before, ..Reference(figures), "the values equal the file of " _ ..Home _ " before the date changes")
    Set failure = ""
    Try {
        Set ^OcuDocket.Config("asOf") = other
        Do $$$AssertEquals(..Raw(), before, "a change of the as-of date leaves the values as they were: nothing reads the date at query time")
        Do $$$AssertStatusOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube), "the cube is built again")
        Do $$$AssertEquals(..Raw(), ..Reference(otherFigures), "after the rebuild the values equal the file of " _ other)
        Do $$$AssertStatusOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube), "and built once more")
        Do $$$AssertEquals(..Raw(), ..Reference(otherFigures), "a second rebuild on the same date gives the same values")
    } Catch exception {
        Set failure = exception
    }
    Do ..PutBackAsOf()
    Set sc = ##class(OcuDocket.BI.BuildCubes).Build(..#Cube)
    Do $$$AssertStatusOK(sc, "the cube is built again on the install's own date")
    Do $$$AssertEquals(..Raw(), before, "and the values are the install's again")
    If $IsObject(failure) Throw failure
}

Method TestABuildLockedByTheProductIsTriedAgain()
{
    Set stub = "OcuDocket.Test.BI.LockedBuild"
    Do $ClassMethod(stub, "Plan", 2)
    Do $$$AssertStatusOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube, stub, 0), "a build that is locked twice ends OK on the third try")
    Do $$$AssertEquals($ClassMethod(stub, "Calls"), 3, "the build was tried three times")
    Do $ClassMethod(stub, "Plan", "always")
    Do $$$AssertStatusNotOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube, stub, 0), "a build that stays locked ends failed")
    Do $$$AssertEquals($ClassMethod(stub, "Calls"), ##class(OcuDocket.BI.BuildCubes).#Tries, "after the tries of the command, and no more")
    Do $ClassMethod(stub, "Plan", 0, "the cube is broken")
    Do $$$AssertStatusNotOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube, stub, 0), "a failure that is not the lock ends failed")
    Do $$$AssertEquals($ClassMethod(stub, "Calls"), 1, "at the first try")
    Do $ClassMethod(stub, "Plan", 0, "ERROR #20005: the text of a lock, not its code")
    Do $$$AssertStatusNotOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube, stub, 0), "a failure whose text holds 20005 but whose code differs ends failed")
    Do $$$AssertEquals($ClassMethod(stub, "Calls"), 1, "at the first try: the text is not a lock")
}

/// Sets up its own state: every definition is applied with nothing recorded, then only the total of the share is taken away, so
/// Ready creates that one alone. The record of the run is put back as it was after.
Method TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated()
{
    Set kpis = "OcuDocket.Product.Kpis", helper = "OcuDocket.Test.BI.DeclaredKpis", gone = "OcuStockUnits"
    Set names = $ClassMethod(helper, "Names")
    Do $$$AssertTrue(names.%Size() > 1, "the loaded declarations name more than one KPI definition")
    Merge before = ^OcuDocketTest("declared")
    Kill ^OcuDocketTest("declared")
    Set failure = ""
    Try {
        Do $$$AssertStatusOK(##class(OcuDocket.Core.Declaration).Run(5, 6), "every loaded declaration is applied, and nothing is recorded")
        Do $ClassMethod(kpis, "Remove", gone)
        Do $$$AssertStatusOK($ClassMethod(helper, "Ready"), "Ready applies them again")
        Do $ClassMethod(helper, "Unready")
        Set iterator = names.%GetIterator()
        While iterator.%GetNext(.index, .name) {
            Do $$$AssertEquals($$$ISERR($ClassMethod(kpis, "Get", name)), (name = gone), name _ " is gone when Ready created it, and stays when it was there before")
        }
    } Catch exception {
        Set failure = exception
    }
    Do $$$AssertStatusOK($ClassMethod(helper, "Ready"), "Ready applies the declarations again")
    Kill ^OcuDocketTest("declared")
    Merge ^OcuDocketTest("declared") = before
    If $IsObject(failure) Throw failure
}

/// The cube's lot counts of the four statuses (Expired, Within21, Later, None) as one text, "<n>|<n>|<n>|<n>". A status that no
/// lot has has no member in the cube and counts 0.
ClassMethod CubeCounts() As %String
{
    Set text = ""
    For status = "Expired", "Within21", "Later", "None" {
        Set text = text _ $Select(text = "": "", 1: "|") _ +##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Lots", "[Expiry].[H1].[Status].&[" _ status _ "]", ..#Cube)
    }
    Quit text
}

/// The same four counts worked by SQL over the live lots from the dates alone (the date part of the expiry date against the as-of
/// date and the as-of date plus 21 days), as an oracle that shares no code with ExpiryStatus. Only the lots of quantity above 0,
/// unless all is 1.
ClassMethod SqlCounts(asOf As %String, all As %Boolean = 0) As %String
{
    Set limit = $ZDate($ZDateH(asOf, 3) + 21, 3)
    Set day = "SUBSTRING(expirationDate, 1, 10)"
    Set sql = "SELECT SUM(CASE WHEN " _ day _ " < ? THEN 1 ELSE 0 END), SUM(CASE WHEN " _ day _ " >= ? AND " _ day _ " <= ? THEN 1 ELSE 0 END), SUM(CASE WHEN " _ day _ " > ? THEN 1 ELSE 0 END), SUM(CASE WHEN expirationDate IS NULL OR expirationDate = '' THEN 1 ELSE 0 END) FROM SC_Data.ProductInventory" _ $Select(all: "", 1: " WHERE quantity > 0")
    Set row = ##class(%SQL.Statement).%ExecDirect(, sql, asOf, asOf, limit, limit)
    Do row.%Next()
    Quit +row.%GetData(1) _ "|" _ +row.%GetData(2) _ "|" _ +row.%GetData(3) _ "|" _ +row.%GetData(4)
}

/// The distinct expiry dates (date part) of the lots of quantity above 0, in order, as an array.
ClassMethod Days() As %DynamicArray
{
    Set days = []
    Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT DISTINCT SUBSTRING(expirationDate, 1, 10) FROM SC_Data.ProductInventory WHERE quantity > 0 AND expirationDate IS NOT NULL AND expirationDate <> '' ORDER BY 1")
    While rows.%Next() {
        Do days.%Push(rows.%GetData(1))
    }
    Quit days
}

/// The number of lots of quantity above 0 that expire on the day.
ClassMethod LotsOn(day As %String) As %Integer
{
    Set row = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.ProductInventory WHERE quantity > 0 AND SUBSTRING(expirationDate, 1, 10) = ?", day)
    Do row.%Next()
    Quit +row.%GetData(1)
}

/// Records the as-of date of the install and builds the cube again through the one-cube build with lock retries
/// (BI.BuildCubes.Build).
Method Rebuilt(asOf As %String) As %Status
{
    Set ^OcuDocket.Config("asOf") = asOf
    Quit ##class(OcuDocket.BI.BuildCubes).Build(..#Cube)
}

/// Puts the install's own as-of date back and builds the cube again on it.
Method Restore()
{
    Do ..PutBackAsOf()
    Do $$$AssertStatusOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube), "the cube is built again on the install's own date")
}

Method TestTheSameInstallGivesTheSameFiguresOnTwoCalendarDays()
{
    Set before = ..Raw()
    Set listBefore = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List"))
    Do $$$AssertTrue(listBefore.data.%Size() > 1, "the list holds the two tiles")
    Set had = $Data(^OcuDocket.Clock("testOffset")), offsetBefore = $Get(^OcuDocket.Clock("testOffset"))
    Set failure = ""
    Try {
        For offset = 86400, 3456000 {
            Set ^OcuDocket.Clock("testOffset") = offset
            Do $$$AssertStatusOK(##class(OcuDocket.BI.BuildCubes).Build(..#Cube), "the cube is built on a day " _ (offset \ 86400) _ " days on")
            Do $$$AssertEquals(..Raw(), before, "the raw values are the same " _ (offset \ 86400) _ " days on")
            Set list = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List"))
            Do $$$AssertEquals(list.data.%ToJSON(), listBefore.data.%ToJSON(), "the tiles are the same " _ (offset \ 86400) _ " days on")
            Do $$$AssertEquals(list.asOf, listBefore.asOf, "so is the as-of date of the answer")
        }
    } Catch exception {
        Set failure = exception
    }
    If had {
        Set ^OcuDocket.Clock("testOffset") = offsetBefore
    } Else {
        Kill ^OcuDocket.Clock("testOffset")
    }
    If $IsObject(failure) Throw failure
}

Method TestTheCubeFollowsTheBoundariesOverTheLiveLots()
{
    Set days = ..Days()
    Do $$$AssertTrue(days.%Size() > 3, "the data holds lots of several expiry dates")
    Set day = days.%Get(days.%Size() \ 2)
    Set onDay = ..LotsOn(day)
    Do $$$AssertTrue(onDay > 0, "a lot expires on " _ day)
    Set failure = ""
    Try {
        For offset = 0, 21, 22 {
            Set asOf = $ZDate($ZDateH(day, 3) - offset, 3)
            Do $$$AssertStatusOK(..Rebuilt(asOf), "the cube is built with the as-of date " _ asOf)
            Set counts = ..CubeCounts()
            Do $$$AssertEquals(counts, ..SqlCounts(asOf), "the four counts equal the SQL counts from the dates, as-of " _ asOf _ " (the lots of " _ day _ " are " _ offset _ " days on)")
            Do $$$AssertTrue($Piece(counts, "|", 1) > 0, "some lots are expired")
            If offset < 22 {
                Do $$$AssertTrue($Piece(counts, "|", 2) '< onDay, "the lots on day " _ offset _ " are within 21 days")
            } Else {
                Do $$$AssertTrue($Piece(counts, "|", 3) '< onDay, "the lots on day 22 are later")
            }
        }
    } Catch exception {
        Set failure = exception
    }
    Do ..Restore()
    If $IsObject(failure) Throw failure
}

Method TestTheLotOfQuantityZeroIsInNoStatusCountAndNoUnits()
{
    Do $$$AssertNotEquals(..SqlCounts(..Home, 1), ..SqlCounts(..Home), "the lot of quantity 0 would change a count if it were a fact")
    Do $$$AssertEquals(..CubeCounts(), ..SqlCounts(..Home), "the cube's counts are those of the lots of quantity above 0")
    Set row = ##class(%SQL.Statement).%ExecDirect(, "SELECT SUM(quantity) FROM SC_Data.ProductInventory WHERE quantity > 0")
    Do row.%Next()
    Do $$$AssertEquals(##class(OcuDocket.Test.Product.KpiFixture).MdxValue("Units", "", ..#Cube), +row.%GetData(1), "the units of the cube are the quantities above 0")
    Do $$$AssertEquals($Piece(..Raw(), "|", 2), +row.%GetData(1), "and so is the raw total of the share")
}

Method TestTheTwoTilesStayFirstBesideOtherDeclaredKpis()
{
    Set failure = ""
    Try {
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.KpiFixture).Load(), "the fixture's KPIs (grid places 10 to 30) are declared too")
        Set data = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Kpi", "List")).data
        Do $$$AssertTrue(data.%Size() > 2, "the list holds more than the two tiles")
        Do $$$AssertEquals(data.%Get(0).id _ "," _ data.%Get(1).id, "OcuExpiringUnits,OcuExpiredUnits", "the two stock tiles still come first")
        Do $$$AssertEquals($Parameter("OcuDocket.Ops.ExpiringStockKpi", "GridPlace") _ "," _ $Parameter("OcuDocket.Ops.ExpiredStockKpi", "GridPlace"), "1,2", "their grid places are 1 and 2")
    } Catch exception {
        Set failure = exception
    }
    Do ##class(OcuDocket.Test.Product.KpiFixture).Unload()
    Do $$$AssertStatusOK(##class(OcuDocket.Test.BI.DeclaredKpis).Ready(), "the loaded declarations are applied again")
    If $IsObject(failure) Throw failure
}

Method TestTheDefinitionTermsAreTheWarehouseCatalogEntries()
{
    Set renderer = "OcuDocket.Text.Renderer"
    Set raw = ..Raw()
    Set expiring = +$Piece(raw, "|", 1), onHand = +$Piece(raw, "|", 2), expired = +$Piece(raw, "|", 3)
    Set expiredText = ##class(OcuDocket.Text.Formatter).Count(expired, $ClassMethod(renderer, "Render", "warehouse.expiring.one-expired-unit"), $ClassMethod(renderer, "Render", "warehouse.expiring.many-expired-units"))
    Set withExpired = $ClassMethod(renderer, "Render", "warehouse.expiring.with-expired", {"expired":(expiredText), "share":(##class(OcuDocket.Text.Formatter).ShareFigure(expired + expiring, onHand).text)})
    Set tile = ..Tile("OcuExpiringUnits")
    Do $$$AssertTrue($IsObject(tile), "the list holds the expiring tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.definition.counted, $ClassMethod(renderer, "Render", "warehouse.expiring.counted"), "the expiring term of what is counted is the catalog's")
        Do $$$AssertEquals(tile.definition.against, $ClassMethod(renderer, "Render", "warehouse.expiring.against"), "the expiring term of the date is the catalog's")
        Do $$$AssertEquals(tile.definition.leftOut, $ClassMethod(renderer, "Render", "warehouse.expiring.left-out") _ " " _ withExpired, "the expiring term of what is left out is the catalog's, then the sentence about expired stock")
        Do $$$AssertTrue(tile.definition.leftOut [ "Expired stock is not in this figure and is shown separately", "it says that expired stock is not in the figure and is shown separately (U-41)")
        Do $$$AssertTrue(tile.definition.leftOut [ (##class(OcuDocket.Text.Formatter).Number(expired) _ " expired units counted too, the share is " _ ##class(OcuDocket.Text.Formatter).ShareFigure(expired + expiring, onHand).text), "it gives the expired units and the share with them counted, worked from the raw values")
    }
    Set tile = ..Tile("OcuExpiredUnits")
    Do $$$AssertTrue($IsObject(tile), "the list holds the expired tile")
    If $IsObject(tile) {
        Do $$$AssertEquals(tile.definition.counted, $ClassMethod(renderer, "Render", "warehouse.expired.counted"), "the expired term of what is counted is the catalog's")
        Do $$$AssertEquals(tile.definition.against, $ClassMethod(renderer, "Render", "warehouse.expired.against"), "the expired term of the date is the catalog's")
        Do $$$AssertEquals(tile.definition.leftOut, $ClassMethod(renderer, "Render", "warehouse.expired.left-out"), "the expired term of what is left out is the catalog's")
    }
}

Method TestWithNoExpiredLotsAndWithNoLotsExpiringBothTilesStillAnswer()
{
    Set days = ..Days()
    Set first = days.%Get(0), last = days.%Get(days.%Size() - 1)
    Set failure = ""
    Try {
        Do $$$AssertStatusOK(..Rebuilt($ZDate($ZDateH(first, 3) - 1, 3)), "the cube is built with an as-of date before every expiry date")
        Set raw = ..Raw()
        Do $$$AssertEquals($Piece(raw, "|", 3) _ "|" _ $Piece(raw, "|", 4), "0|0", "the reader answers 0, not no value, for the expired units and lots that no lot has")
        Do $$$AssertEquals($Piece(..CubeCounts(), "|", 1), 0, "no lot is expired")
        Set tile = ..Tile("OcuExpiredUnits")
        Do $$$AssertTrue($IsObject(tile), "the list answers with no expired lot")
        If $IsObject(tile) {
            Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, ##class(OcuDocket.Text.Formatter).Count(0, "lot", "lots") _ " " _ $Char(183) _ " " _ ##class(OcuDocket.Text.Formatter).Count(0, "unit", "units") _ "|0", "the expired tile reads no lots and no units")
        }
        Set tile = ..Tile("OcuExpiringUnits")
        Do $$$AssertTrue($IsObject(tile), "the list holds the expiring tile")
        If $IsObject(tile) {
            Set share = ##class(OcuDocket.Text.Formatter).ShareFigure($Piece(raw, "|", 1), $Piece(raw, "|", 2))
            Do $$$AssertEquals(tile.figure.text, share.text, "the expiring tile is the share of the raw values")
            Do $$$AssertTrue(tile.setting [ ("With the 0 expired units counted too, the share is " _ share.text), "the share with expired stock is the plain share when none is expired")
        }
        Do $$$AssertStatusOK(..Rebuilt($ZDate($ZDateH(last, 3) + 1, 3)), "the cube is built with an as-of date after every expiry date")
        Set raw = ..Raw()
        Do $$$AssertEquals($Piece(raw, "|", 1), 0, "no unit is expiring when every lot is expired")
        Set tile = ..Tile("OcuExpiringUnits")
        Do $$$AssertTrue($IsObject(tile), "the list answers with no lot expiring")
        If $IsObject(tile) Do $$$AssertEquals(tile.figure.text _ "|" _ tile.figure.value, "0.0%|0.0", "the expiring tile reads 0.0%")
        Set tile = ..Tile("OcuExpiredUnits")
        Do $$$AssertTrue($IsObject(tile), "the list holds the expired tile when every lot is expired")
        If $IsObject(tile) Do $$$AssertEquals(tile.figure.value, $Piece(raw, "|", 2), "every unit is expired")
    } Catch exception {
        Set failure = exception
    }
    Do ..Restore()
    If $IsObject(failure) Throw failure
}

}
