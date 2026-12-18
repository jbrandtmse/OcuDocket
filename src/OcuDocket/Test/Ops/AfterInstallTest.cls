/// Pins the step after the install on an installed instance of the install tier (a stack, never the dev slot): it is refused inside
/// a transaction, sending no install-time command, leaving the transaction open and recording nothing, and refused before an
/// install has ended, writing nothing; the install-time commands and the wait for the candidates pass at once on an empty list
/// and say so; the install-time commands are sent once each in the list's order, and a command that does not end applied stops
/// the step and is named; an item that runs already (the change item, the KPI reader, the analysis item, the reconciler, the
/// weather item, which runs a slow attempt too) is restarted, a new job in place of the one before; the weather item starts, with its step line, once
/// its declaration is loaded and is not touched when it is not; and the job of the package manager's path runs
/// nothing when the installer's process stays in its transaction until the job's polls run out; a change item whose first
/// production update is refused because a stand-in service of the test is busy (its job does not stop within the update's 10
/// seconds) is started by a later update inside the same wait, with a step line that says how long and why, and a running change
/// item that cannot be restarted for the same reason stops the step with the production's answer and the seconds; a start
/// that is bounded by a wait of 5 seconds (a subclass of AfterInstall that sets the wait) stops with the answer and the seconds
/// for an item the configuration does not hold (at once, with no retry), with the number of seconds for an item whose job never
/// appears, and with the answer of a refused update that outlasts the wait; the production update of the step is tried again, one
/// second apart and at most twice, only when every error it answers is the stop of a job that did not stop (a stand-in of the
/// test, a subclass of AfterInstall, answers it for the first tries), once for a changed setting that is then applied and once
/// when nothing changed, with one report line for each try again, and fails after the third refused try with the cause of that
/// try (a refusal that names two jobs counts as one, and its line is one line); any other error, alone or together with the stop
/// error, ends it after the first try with no line; a service whose job is busy for 15 seconds does not fail the update; and the
/// director's own refusal of that busy job, to the start probe whose tries wait 2 seconds, is tried again twice and then fails
/// with it. The tests of the production update settle the production with that update before and after. The test commands, one
/// of them marked for the install, the busy stand-in service and the subclasses of AfterInstall are made at run time and removed
/// again. The record ^OcuDocket.Config and ^OcuDocket.Test are put back as they were, and the change item runs at the end of each
/// test.
Class OcuDocket.Test.Ops.AfterInstallTest Extends %UnitTest.TestCase
{

/// A command that logs that it was sent and ends as @RESULT@ says: applied (ok), failed (fail) or refused with not-open (refuse).
/// Its install order is @ORDER@.
XData SendSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Command
    {
    Parameter Step = "@STEP@";
    Parameter InstallOrder = @ORDER@;
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 0
        Set ^OcuDocket.Test("sent", $Increment(^OcuDocket.Test("sent"))) = $ClassName()
        If "@RESULT@" = "refuse" Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
        If "@RESULT@" = "fail" Quit $$$ERROR($$$GeneralError, "ZZ-AFTER-FAILURE-TEXT")
        Quit $$$OK
    }
    }
}

/// A service of the production that is busy for 15 seconds, while ^OcuDocket.Test("busy") is set, once its call has begun: its job
/// does not stop within a production update's 10 seconds. ^OcuDocket.Test("busyIn") holds its job while it is busy.
XData BusySource [ MimeType = text/plain ]
{
    Class @NAME@ Extends Ens.BusinessService
    {
    Parameter ADAPTER = "Ens.InboundAdapter";
    Method OnProcessInput(pInput As %RegisteredObject, Output pOutput As %RegisteredObject, ByRef pHint As %String) As %Status
    {
        Set pOutput = ""
        If '$Data(^OcuDocket.Test("busy")) Quit $$$OK
        Set ^OcuDocket.Test("busyIn") = $Job
        Set began = ##class(OcuDocket.Core.Clock).Ticks()
        While $Data(^OcuDocket.Test("busy")) && ((##class(OcuDocket.Core.Clock).Ticks() - began) < 15) {
            Hang 0.2
        }
        Kill ^OcuDocket.Test("busyIn")
        Quit $$$OK
    }
    }
}

/// A subclass of AfterInstall whose wait is 5 seconds: the inherited StartItem reads the wait of the class it runs in. Probe is
/// the way a test reaches that private start. Each try of its production update waits 2 seconds for a job to stop.
XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.AfterInstall
    {
    Parameter ChangesWait = 5;
    Parameter ProductionUpdateTimeout = 2;
    ClassMethod Probe(item As %String, label As %String, message As %String, Output report) As %Status
    {
        Quit ..StartItem(item, label, .report, message)
    }
    }
}

/// A subclass of AfterInstall whose tries of the production update are counted in ^OcuDocket.Test("tries"). Up to
/// ^OcuDocket.Test("refuse") tries it answers what ^OcuDocket.Test("answer") says: "stop" (a job that did not stop within 20
/// seconds, numbered 4466 plus the try), "multi" (the stop errors of that job and of job 5466 plus the try), "other" (an error of
/// another kind) or "both" (the stop error together with the other one). Later tries are the inherited update.
XData UpdateProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.AfterInstall
    {
    ClassMethod TryUpdate(Output updated As %Boolean) As %Status [ Private ]
    {
        Set updated = 0
        Set tries = $Increment(^OcuDocket.Test("tries"))
        If tries > +$Get(^OcuDocket.Test("refuse")) Quit ##super(.updated)
        Set answer = $Get(^OcuDocket.Test("answer"))
        Set stop = ##class(Ens.Util.Error).EnsError($ClassName(), "TryUpdate", "<Ens>ErrJobNotStopped", 4466 + tries, 20)
        Set other = $$$ERROR($$$GeneralError, "ZZ-UPDATE-OTHER")
        If answer = "other" Quit other
        If answer = "multi" Quit $System.Status.AppendStatus(stop, ##class(Ens.Util.Error).EnsError($ClassName(), "TryUpdate", "<Ens>ErrJobNotStopped", 5466 + tries, 20))
        If answer = "both" Quit $System.Status.AppendStatus(stop, other)
        Quit stop
    }
    }
}

Parameter Applied = "OcuDocket.Test.Ops.ZzAfterApplied";

Parameter Second = "OcuDocket.Test.Ops.ZzAfterSecond";

Parameter Failing = "OcuDocket.Test.Ops.ZzAfterFailing";

Parameter Refusing = "OcuDocket.Test.Ops.ZzAfterRefusing";

/// The one command of the class marked for the install (install order 1): AfterInstall would send it.
Parameter Marked = "OcuDocket.Test.Ops.ZzAfterMarked";

/// The busy service of the test, and its item in the production.
Parameter BusyClass = "OcuDocket.Test.Ops.ZzBusyService";

Parameter BusyItem = "OcuDocket ZzBusy";

/// The start probe of the test (a subclass of AfterInstall with a wait of 5 seconds, and 2 seconds for a job to stop in each try
/// of its production update), and the items it is pointed at: one the
/// configuration does not hold, and one the production starts but that has no job (a pool size of 0).
Parameter ProbeClass = "OcuDocket.Test.Ops.ZzStartProbe";

Parameter MissingItem = "OcuDocket ZzNoSuchItem";

/// The update probe of the test (a subclass of AfterInstall whose production update answers the stop error for the tries it is told to).
Parameter UpdateProbe = "OcuDocket.Test.Ops.ZzUpdateProbe";

Parameter NoJobItem = "OcuDocket ZzNoJob";

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketTestSaved
    Merge ^||OcuDocketTestSaved = ^OcuDocket.Test
    Kill ^OcuDocket.Test
    For name = ..#Applied, ..#Second, ..#Failing, ..#Refusing, ..#Marked {
        Set result = $Select(name = ..#Failing: "fail", name = ..#Refusing: "refuse", 1: "ok")
        Set text = $Replace(##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "SendSource", name, "", "0"), "@RESULT@", result)
        Set text = $Replace(text, "@ORDER@", $Select(name = ..#Marked: 1, 1: 0))
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(name, text), name _ " compiles")
    }
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "BusySource", ..#BusyClass, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#BusyClass, text), "the busy service compiles")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ProbeSource", ..#ProbeClass, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#ProbeClass, text), "the start probe compiles")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "UpdateProbeSource", ..#UpdateProbe, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#UpdateProbe, text), "the update probe compiles")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Kill ^OcuDocket.Test("busy")
    Do ##class(OcuDocket.Test.Product.ProductionTest).RemoveItem(..#BusyItem)
    Do ##class(OcuDocket.Test.Product.ProductionTest).RemoveItem(..#NoJobItem)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#UpdateProbe)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ProbeClass)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#BusyClass)
    For name = ..#Applied, ..#Second, ..#Failing, ..#Refusing, ..#Marked {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    }
    Kill ^OcuDocket.Test
    Merge ^OcuDocket.Test = ^||OcuDocketTestSaved
    Kill ^||OcuDocketTestSaved
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketConfigSaved
    Merge ^||OcuDocketConfigSaved = ^OcuDocket.Config
    Kill ^OcuDocket.Test("sent"), ^OcuDocket.Test("tries"), ^OcuDocket.Test("refuse"), ^OcuDocket.Test("answer")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketConfigSaved
    Kill ^||OcuDocketConfigSaved
    Quit $$$OK
}

/// The command marked for the install would be sent by a step that ran; a send through the gate would also commit the open
/// transaction. The record is read before the rollback, which would undo it.
Method TestItIsRefusedInsideATransactionAndStartsNothing()
{
    Do $$$AssertTrue(##class(OcuDocket.Ops.AfterInstall).InstallCommands().%ToJSON() [ ..#Marked, "a command marked for the install is declared")
    Kill ^OcuDocket.Config("afterInstall")
    TSTART
    Set sc = ##class(OcuDocket.Ops.Installer).AfterInstall()
    Set level = $TLevel, recorded = $Data(^OcuDocket.Config("afterInstall"))
    TROLLBACK
    Do $$$AssertStatusNotOK(sc, "it is refused")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ ##class(OcuDocket.Ops.AfterInstall).#InTransactionMessage, "with the message that names the transaction")
    Do $$$AssertEquals(..Sent(), "", "the install-time command is not sent")
    Do $$$AssertEquals(level, 1, "the transaction is still open when it answers: nothing was sent through the gate")
    Do $$$AssertEquals(recorded, 0, "and nothing is recorded")
    Do $$$AssertEquals($TLevel, 0, "no transaction is left open")
}

/// A job whose installer's process stays in its transaction for all of the job's polls (2 here) gives up and runs nothing: the
/// marked command is not sent and the step is not recorded. The transaction holds one write, so that the process reads as in a
/// transaction; it is rolled back after the job has ended.
Method TestTheJobRunsNothingWhenTheInstallerStaysInItsTransaction()
{
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on the stack")
    Kill ^OcuDocket.Config("afterInstall")
    TSTART
    Set ^OcuDocket.Test("held") = 1
    Job ##class(OcuDocket.Ops.Installer).AfterInstallJob($Job, 2)
    Set child = $ZChild
    For tries = 1:1:60 {
        If '$Data(^$Job(child)) Quit
        Hang 0.5
    }
    Set ended = '$Data(^$Job(child)), recorded = $Data(^OcuDocket.Config("afterInstall")), sent = ..Sent()
    TROLLBACK
    Do $$$AssertTrue(child > 0, "the job started")
    Do $$$AssertTrue(ended, "and ended after its polls")
    Do $$$AssertEquals(sent, "", "it sent no install-time command")
    Do $$$AssertEquals(recorded, 0, "and recorded no step after the install")
}

Method TestItIsRefusedBeforeAnInstallHasEndedAndWritesNothing()
{
    Kill ^OcuDocket.Config("installEnded"), ^OcuDocket.Config("afterInstall")
    Set sc = ##class(OcuDocket.Ops.Installer).AfterInstall()
    Do $$$AssertStatusNotOK(sc, "it is refused")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ ##class(OcuDocket.Ops.AfterInstall).#NotEndedMessage, "with the message that names the install")
    Do $$$AssertEquals($Data(^OcuDocket.Config("afterInstall")), 0, "and ^OcuDocket.Config(""afterInstall"") is not written")
}

Method TestNoInstallTimeCommandPassesAtOnceAndSaysSo()
{
    Set sc = ##class(OcuDocket.Ops.AfterInstall).SendInstallCommands(.report, [])
    Do $$$AssertStatusOK(sc, "an empty list passes")
    Do $$$AssertEquals($Get(report(1)), "STEP install-commands none declared", "and says that none is declared")
}

Method TestNoHeadObjectPassesAtOnceAndSaysSo()
{
    Set sc = ##class(OcuDocket.Ops.AfterInstall).WaitListed(5, .report, [])
    Do $$$AssertStatusOK(sc, "an empty list passes")
    Do $$$AssertEquals($Get(report(1)), "STEP listed none declared", "and says that none is declared")
}

/// The names of the commands that were sent, in the order they ran.
ClassMethod Sent() As %String
{
    Set sent = "", i = ""
    For {
        Set i = $Order(^OcuDocket.Test("sent", i), 1, name)
        If i = "" Quit
        Set sent = sent _ $Select(sent = "": "", 1: ",") _ name
    }
    Quit sent
}

Method TestEachInstallTimeCommandIsSentOnceInTheOrderOfTheList()
{
    Set sc = ##class(OcuDocket.Ops.AfterInstall).SendInstallCommands(.report, [(..#Second), (..#Applied)])
    Do $$$AssertStatusOK(sc, "two commands that end applied pass")
    Do $$$AssertEquals(..Sent(), ..#Second _ "," _ ..#Applied, "each ran once, in the order of the list and not by name")
    Do $$$AssertEquals($Get(report(1)), "STEP install-commands sent " _ ..#Second _ " applied", "the first line names the first command")
    Do $$$AssertEquals($Get(report(2)), "STEP install-commands sent " _ ..#Applied _ " applied", "the second line names the second")
    Do $$$AssertEquals($Get(report), 2, "and there are two lines")
}

Method TestACommandThatDoesNotEndAppliedStopsTheStepAndIsNamed()
{
    Set sc = ##class(OcuDocket.Ops.AfterInstall).SendInstallCommands(.report, [(..#Applied), (..#Failing), (..#Second)])
    Do $$$AssertStatusNotOK(sc, "a command that fails stops the step")
    Do $$$AssertEquals($System.Status.GetOneStatusText(sc), $Replace(##class(OcuDocket.Ops.AfterInstall).#CommandMessage, "{class}", ..#Failing), "the message names it")
    Do $$$AssertEquals($System.Status.GetErrorText(sc) [ "ZZ-AFTER-FAILURE-TEXT", 0, "and carries none of its text")
    Do $$$AssertEquals(..Sent(), ..#Applied _ "," _ ..#Failing, "the command after it is not sent")
    Do $$$AssertEquals($Get(report), 1, "only the command that ended applied has a line")
    Kill ^OcuDocket.Test("sent")
    Set sc = ##class(OcuDocket.Ops.AfterInstall).SendInstallCommands(.report2, [(..#Refusing), (..#Applied)])
    Do $$$AssertStatusNotOK(sc, "a command that is refused stops it too")
    Do $$$AssertEquals($System.Status.GetOneStatusText(sc), $Replace(##class(OcuDocket.Ops.AfterInstall).#CommandMessage, "{class}", ..#Refusing), "and is named")
    Do $$$AssertEquals(..Sent(), ..#Refusing, "the command after it is not sent")
}

/// The item's job numbers, sorted and joined with commas, or empty when it has no job (the rows IsItemRunning reads).
ClassMethod Jobs(item As %String) As %String
{
    Set result = ##class(%ResultSet).%New("Ens.Util.Statistics:EnumerateJobStatus")
    If $$$ISERR(result.Execute(item)) Quit ""
    While result.Next() {
        Set job = result.Get("Job")
        If job '= "" Set jobs(job) = ""
    }
    Set list = "", job = ""
    For {
        Set job = $Order(jobs(job))
        Quit:job=""
        Set list = list _ $Select(list = "": "", 1: ",") _ job
    }
    Quit list
}

/// Whether the item runs with a job other than the jobs before: asserted, and the jobs named in the description.
Method AssertNewJob(item As %String, before As %String) As %Boolean
{
    Set after = ..Jobs(item)
    Quit $$$AssertTrue((after '= "") && (after '= before), "a new job runs in place of the one before (" _ before _ ", then " _ after _ ")")
}

Method TestAChangeItemThatRunsAlreadyIsRestarted()
{
    Set item = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "the change item runs on the stack")
    Set before = ..Jobs(item)
    Set sc = ##class(OcuDocket.Ops.AfterInstall).StartChanges(.report)
    Do $$$AssertStatusOK(sc, "starting it again passes")
    Do $$$AssertEquals($Get(report(1)), "STEP changes restarted", "and says that it was restarted")
    Do ..AssertNewJob(item, before)
}

Method TestAKpiReaderThatRunsAlreadyIsRestarted()
{
    Set item = $Parameter("OcuDocket.Ops.KpiReaderItem", "ItemName")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "the KPI reader runs on the stack")
    Set before = ..Jobs(item)
    Set sc = ##class(OcuDocket.Ops.AfterInstall).StartKpiReader(.report)
    Do $$$AssertStatusOK(sc, "starting it again passes")
    Do $$$AssertEquals($Get(report(1)), "STEP kpi-reader restarted", "and says that it was restarted")
    Do ..AssertNewJob(item, before)
}

Method TestAnAnalysisItemThatRunsAlreadyIsRestarted()
{
    Set item = $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "the analysis item runs on the stack")
    Set before = ..Jobs(item)
    Set sc = ##class(OcuDocket.Ops.AfterInstall).StartAnalysis(.report)
    Do $$$AssertStatusOK(sc, "starting it again passes")
    Do $$$AssertEquals($Get(report(1)), "STEP analysis restarted", "and says that it was restarted")
    Do ..AssertNewJob(item, before)
}

Method TestAReconcilerThatRunsAlreadyIsRestarted()
{
    Set item = $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.AfterInstall).StartReconciler(), "the reconciler is started, or runs already")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "the reconciler runs on the stack")
    Set before = ..Jobs(item)
    Set sc = ##class(OcuDocket.Ops.AfterInstall).StartReconciler(.report)
    Do $$$AssertStatusOK(sc, "starting it again passes")
    Do $$$AssertEquals($Get(report(1)), "STEP reconciler restarted", "and says that it was restarted")
    Do ..AssertNewJob(item, before)
}

/// With step 1 off the weather declaration is not loaded: nothing starts and the report stays empty.
Method TestNothingStartsAndNothingIsReportedWhenTheWeatherItemIsNotLoaded()
{
    Set item = $Parameter("OcuDocket.Ops.WeatherItem", "ItemName")
    Set ^OcuDocket.Config("steps") = "0"
    Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(item), 0, "the weather item does not run before")
    Set sc = ##class(OcuDocket.Ops.AfterInstall).StartWeather(.report)
    Do $$$AssertStatusOK(sc, "the step passes")
    Do $$$AssertEquals(+$Get(report), 0, "and reports nothing")
    Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(item), 0, "the weather item was not started")
}

/// With step 1 on and its declarations run the weather item starts, with its step line; started again, it is restarted and says so.
/// The weather address is empty for the test, so the item asks no source.
Method TestTheWeatherItemIsStartedOnceItsDeclarationIsLoadedAndReportsItsStep()
{
    Set item = $Parameter("OcuDocket.Ops.WeatherItem", "ItemName")
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on the stack")
    Do $ClassMethod(fixture, "SetWeather", "", 10)
    Set sc = $ClassMethod(fixture, "StepOne")
    Do $$$AssertStatusOK(sc, "step 1 is on and its declarations ran")
    If $$$ISOK(sc) {
        Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(item), 0, "the weather item does not run before")
        Set sc = ##class(OcuDocket.Ops.AfterInstall).StartWeather(.report)
        Do $$$AssertStatusOK(sc, "starting it passes")
        Do $$$AssertEquals($Get(report(1)), "STEP weather started", "and reports its step line")
        Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(item), 1, "the weather item runs")
        Set before = ..Jobs(item)
        Set sc = ##class(OcuDocket.Ops.AfterInstall).StartWeather(.again)
        Do $$$AssertStatusOK(sc, "starting it again passes")
        Do $$$AssertEquals($Get(again(1)), "STEP weather restarted", "and says that it was restarted")
        Do ..AssertNewJob(item, before)
    }
    If ##class(OcuDocket.Product.Production).IsItemRunning(item) Do ##class(OcuDocket.Product.Production).StopItem(item)
    Do $ClassMethod(fixture, "Restore")
    Do $ClassMethod(fixture, "PutWeatherBack")
}

/// A weather item in the middle of an attempt that lasts longer than the production's own update timeout (10 seconds) and the
/// restart's poll (60 seconds) is restarted: the stand-in serves the forecast and a list of three stations and holds every
/// observation request, so the attempt in flight lasts about 135 seconds (three stations, each 20 seconds, a pause of 5 and 20
/// seconds again). The weather address is emptied before the restart, so the new job makes no attempt. The attempt in flight ends
/// good (an observation of no station is a forecast alone) and writes its rows: they are removed at the end
/// (WeatherTest.CleanSince). The stand-in is stopped before the item, which ends a held request.
Method TestAWeatherItemOnASlowAttemptIsRestarted()
{
    Set item = $Parameter("OcuDocket.Ops.WeatherItem", "ItemName")
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set weather = "OcuDocket.Test.Flow.WeatherTest"
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on the stack")
    Set sc = $ClassMethod(fixture, "StepOne")
    Do $$$AssertStatusOK(sc, "step 1 is on and its declarations ran")
    If $$$ISOK(sc) {
        Set eventMark = $ClassMethod(fixture, "Mark", "OcuFeedEvent"), readingMark = $ClassMethod(fixture, "Mark", "OcuHumidityReading"), periodMark = $ClassMethod(fixture, "Mark", "OcuHumidPeriod")
        Set sc = $ClassMethod(standIn, "Start")
        Do $$$AssertStatusOK(sc, "the stand-in runs")
    }
    If $$$ISOK(sc) {
        Set now = $ClassMethod(weather, "Now")
        Do $ClassMethod(weather, "Serve", $ClassMethod(weather, "HourAt", now, -2), 50, $ClassMethod(weather, "Shift", now, -3000), 88)
        Do $ClassMethod(standIn, "SetBody", "stations", {"features": [{"properties": {"stationIdentifier": "KCXY"}}, {"properties": {"stationIdentifier": "KAAA"}}, {"properties": {"stationIdentifier": "KBBB"}}]}.%ToJSON())
        For station = "KCXY", "KAAA", "KBBB" {
            Do $ClassMethod(standIn, "SetPathMode", "obs-" _ station, "hold")
        }
        Do $ClassMethod(fixture, "SetWeather", "", 10)
        Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(item), 0, "the weather item does not run before")
        Do $ClassMethod(fixture, "SetWeather", $ClassMethod(standIn, "Address"), 10)
        Set sc = ##class(OcuDocket.Ops.AfterInstall).StartWeather(.report)
        Do $$$AssertStatusOK(sc, "the weather item is started")
        Do $$$AssertEquals($Get(report(1)), "STEP weather started", "and reports its step line")
        Set inFlight = 0
        For tries = 1:1:90 {
            Set inFlight = $ClassMethod(standIn, "Count", $Parameter(weather, "Observation")) > 0
            Quit:inFlight
            Hang 1
        }
        Do $$$AssertTrue(inFlight, "the item's attempt is held at its first observation request")
        If inFlight {
            Do $ClassMethod(fixture, "SetWeather", "", 10)
            Set before = ..Jobs(item)
            Set sc = ##class(OcuDocket.Ops.AfterInstall).StartWeather(.again)
            Do $$$AssertStatusOK(sc, "restarting it in the middle of the attempt passes")
            Do $$$AssertEquals($Get(again(1)), "STEP weather restarted", "and says that it was restarted")
            Do ..AssertNewJob(item, before)
        }
    }
    Do $ClassMethod(standIn, "Stop")
    If ##class(OcuDocket.Product.Production).IsItemRunning(item) Do ##class(OcuDocket.Product.Production).StopItem(item, 60, 60)
    If $Data(eventMark) Do $ClassMethod(weather, "CleanSince", eventMark, readingMark, periodMark)
    Do $ClassMethod(fixture, "Restore")
    Do $ClassMethod(fixture, "PutWeatherBack")
}

/// Adds the busy service as an item that calls every second, waits until its job runs and the production matches its configuration
/// (the production's own schedule handler makes an update of its own right after the one that starts an item, and ignores a job
/// that does not stop), then, with stopChanges 1, stops the change item. It then makes the service busy, waits for its job to be
/// in its call, and sets its call interval to 2 in the configuration, so that the next production update has to stop that busy
/// job. 1 when all of it was done.
Method Busy(stopChanges As %Boolean) As %Boolean
{
    Set production = "OcuDocket.Product.Production"
    Set item = ..#BusyItem
    Kill ^OcuDocket.Test("busy"), ^OcuDocket.Test("busyIn")
    Set sc = $ClassMethod(production, "EnsureItem", item, ..#BusyClass, 1, 1, [{"target":"Adapter", "name":"CallInterval", "value":"1"}])
    If $$$ISOK(sc) Set sc = $ClassMethod(production, "UpdateIfNeeded")
    If '$$$AssertStatusOK(sc, "the busy service is added and the production is updated") Quit 0
    Set runs = 0
    For tries = 1:1:60 {
        Set runs = $ClassMethod(production, "IsItemRunning", item)
        Quit:runs
        Hang 0.5
    }
    If '$$$AssertTrue(runs, "the busy service runs") Quit 0
    If stopChanges {
        Set sc = $ClassMethod(production, "StopItem", $Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
        If '$$$AssertStatusOK(sc, "the change item is stopped") Quit 0
    }
    Set calm = 0
    For tries = 1:1:120 {
        If ##class(Ens.Director).ProductionNeedsUpdate() {
            Set calm = 0
        } Else {
            Set calm = calm + 1
        }
        If calm >= 6 Quit
        Hang 0.5
    }
    If '$$$AssertTrue(calm >= 6, "the production matches its configuration for 3 seconds") Quit 0
    Set ^OcuDocket.Test("busy") = 1
    For tries = 1:1:25 {
        Quit:$Data(^OcuDocket.Test("busyIn"))
        Hang 0.2
    }
    If '$$$AssertTrue($Data(^OcuDocket.Test("busyIn")), "the busy service's job is in its call") Quit 0
    Set sc = $ClassMethod(production, "SetItemSettings", item, [{"target":"Adapter", "name":"CallInterval", "value":"2"}])
    Quit $$$AssertStatusOK(sc, "its call interval is set to 2, so the next update has to stop its busy job")
}

/// Ends what Busy began: the busy flag is killed, the busy item is taken out of the configuration, the production is updated, and
/// the change item is started when it does not run. Asserts that the change item runs.
Method Unbusy()
{
    Kill ^OcuDocket.Test("busy")
    Do ##class(OcuDocket.Test.Product.ProductionTest).RemoveItem(..#BusyItem)
    Do ##class(OcuDocket.Product.Production).UpdateIfNeeded()
    Set runs = ..ChangesRunning()
    Kill ^OcuDocket.Test("busyIn")
    Do $$$AssertTrue(runs, "the change item runs at the end")
}

/// Starts the change item when it does not run (a failed restart leaves it stopped and disabled) and waits up to 30 seconds for
/// its job. 1 when it runs. UnplantStatusTest uses it too.
ClassMethod ChangesRunning() As %Boolean
{
    Set production = "OcuDocket.Product.Production"
    Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    If '$ClassMethod(production, "IsItemRunning", changes) {
        Do $ClassMethod(production, "StartItem", changes)
        For tries = 1:1:30 {
            Quit:$ClassMethod(production, "IsItemRunning", changes)
            Hang 1
        }
    }
    Quit $ClassMethod(production, "IsItemRunning", changes)
}

/// The highest id of the Ensemble log, the mark that LogRows counts from.
ClassMethod LogMark() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) FROM Ens_Util.Log")
    If result.%Next() Quit +result.%GetData(1)
    Quit 0
}

/// How many rows of the Ensemble log after the mark say that the job of the item failed to stop.
ClassMethod LogRows(mark As %Integer, name As %String) As %Integer
{
    Set statement = ##class(%SQL.Statement).%New()
    Set sc = statement.%Prepare("SELECT COUNT(*) FROM Ens_Util.Log WHERE ID > ? AND Text LIKE ?")
    If $$$ISERR(sc) Quit -1
    Set result = statement.%Execute(mark, name _ ": Failed to stop job%")
    If result.%Next() Quit +result.%GetData(1)
    Quit 0
}

/// The change item is stopped, and the production's first update (the one that enables it) is refused because the busy service's
/// job does not stop within 10 seconds. The start retries the update inside its wait: the item starts once the job is free, and
/// the report says that one update was refused, and why, and then that the item started.
Method TestAChangeItemStartsWhenTheFirstUpdateMeetsABusyJob()
{
    Set production = "OcuDocket.Product.Production"
    Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    Set mark = ..LogMark()
    Try {
        If ..Busy(1) {
            Do $$$AssertNotTrue($ClassMethod(production, "IsItemRunning", changes), "the change item does not run before")
            Set sc = ##class(OcuDocket.Ops.AfterInstall).StartChanges(.report)
            Do $$$AssertStatusOK(sc, "the change item starts")
            Do ..AssertWaited($Get(report(1)), "changes")
            Do $$$AssertEquals($Get(report(2)), "STEP changes started", "and then that the item started")
            Do $$$LogMessage($Get(report(1)))
            Do $$$AssertTrue($ClassMethod(production, "IsItemRunning", changes), "the change item runs")
            Do $$$AssertTrue(..LogRows(mark, ..#BusyItem) > 0, "the log holds a failed stop of the busy service's job")
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..Unbusy()
}

/// The change item runs, and the production's update that its restart needs is refused because the busy service's job does not
/// stop within 10 seconds: the restart fails, and the stop message holds the production's answer and the seconds. The change
/// item is started again at the end.
Method TestAChangeItemThatDoesNotRestartNamesTheProductionsAnswerAndTheSeconds()
{
    Set production = "OcuDocket.Product.Production"
    Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    Set after = "OcuDocket.Ops.AfterInstall"
    Try {
        If ..Busy(0) {
            Do $$$AssertTrue($ClassMethod(production, "IsItemRunning", changes), "the change item runs before")
            Set sc = $ClassMethod(after, "StartChanges", .report)
            Do $$$AssertStatusNotOK(sc, "the restart fails")
            Do ..AssertFailedDetail($System.Status.GetOneStatusText(sc), $Parameter(after, "ChangesMessage"), changes, .cause, .seconds)
            Do $$$AssertTrue(cause [ "failed to stop within 10 seconds", "and the answer is the job that did not stop")
            Do $$$AssertTrue((seconds >= 10) && (seconds < 60), "and the seconds since the start began (" _ seconds _ ")")
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..Unbusy()
}

/// What the start of the probe says after the message of the item, with {item} filled and a space, or "" when the text does not
/// begin so.
ClassMethod Detail(text As %String, message As %String, item As %String) As %String
{
    Set prefix = $Replace(message, "{item}", item) _ " "
    If $Extract(text, 1, $Length(prefix)) '= prefix Quit ""
    Quit $Extract(text, $Length(prefix) + 1, *)
}

/// Asserts the text of a start that gave up on an error answer of the production: the message of the item, then StartFailedDetail
/// with a cause and the seconds. Returns the cause and the seconds in cause and seconds.
Method AssertFailedDetail(text As %String, message As %String, item As %String, Output cause As %String, Output seconds As %Integer)
{
    Set detail = ..Detail(text, message, item)
    Set template = ##class(OcuDocket.Ops.AfterInstall).#StartFailedDetail
    Set head = $Piece(template, "{cause}", 1)
    Do $$$AssertTrue(detail '= "", "the text begins with the message of the item (" _ text _ ")")
    Do $$$AssertEquals($Extract(detail, 1, $Length(head)), head, "and then names the production's last answer")
    Set seconds = +$Piece($Piece(detail, "(", *), " s after", 1)
    Set tail = " (" _ seconds _ " s after the start began)."
    Set cause = $Extract(detail, $Length(head) + 1, $Length(detail) - $Length(tail))
    Do $$$AssertEquals(detail, $Replace($Replace(template, "{cause}", cause), "{seconds}", seconds), "and nothing else")
}

/// Asserts the line a start writes after refused updates, "STEP <label> waited <s> s: the production refused <n> update(s):
/// <cause>": the line filled in, s at least the 10 seconds of the first refused update and under the wait, n at least 1, and a
/// cause that names the job that did not stop.
Method AssertWaited(line As %String, label As %String)
{
    Set head = "STEP " _ label _ " waited "
    Do $$$AssertEquals($Extract(line, 1, $Length(head)), head, "the report says that the start waited (" _ line _ ")")
    Set seconds = +$Extract(line, $Length(head) + 1, *)
    Set rest = $Piece(line, " s: the production refused ", 2, *)
    Set refused = +rest
    Set cause = $Piece(rest, " update(s): ", 2, *)
    Do $$$AssertEquals(line, head _ seconds _ " s: the production refused " _ refused _ " update(s): " _ cause, "and is the waited line filled in")
    Do $$$AssertTrue((seconds >= 10) && (seconds < 60), "with the seconds of at least the first refused update (" _ seconds _ ")")
    Do $$$AssertTrue(refused >= 1, "and the number of refused updates (" _ refused _ ")")
    Do $$$AssertTrue(cause [ "failed to stop", "and names the answer of the production")
}

/// Takes a stand-in item out of the configuration and updates the production, so that none of it stays.
ClassMethod DropItem(item As %String)
{
    Do ##class(OcuDocket.Test.Product.ProductionTest).RemoveItem(item)
    Do ##class(OcuDocket.Product.Production).UpdateIfNeeded()
}

/// An item the configuration does not hold: the start stops at once, with the production's answer and the seconds, and does not
/// try the update again (a wait of 5 seconds that was used up would show in the clock).
Method TestAnItemTheConfigurationDoesNotHoldStopsAtOnceWithTheProductionsAnswer()
{
    Set message = ##class(OcuDocket.Ops.AfterInstall).#ChangesMessage
    Set item = ..#MissingItem
    Try {
        Do $$$AssertNotTrue(##class(OcuDocket.Product.Production).HasItem(item), "the configuration holds no such item")
        Set began = ##class(OcuDocket.Core.Clock).Ticks()
        Set sc = $ClassMethod(..#ProbeClass, "Probe", item, "missing", message, .report)
        Set elapsed = ##class(OcuDocket.Core.Clock).Ticks() - began
        Do $$$AssertStatusNotOK(sc, "the start fails")
        Do ..AssertFailedDetail($System.Status.GetOneStatusText(sc), message, item, .cause, .seconds)
        Do $$$AssertTrue(cause [ item, "the answer names the item (" _ cause _ ")")
        Do $$$AssertTrue(seconds < 5, "after fewer seconds than the wait (" _ seconds _ ")")
        Do $$$AssertTrue(elapsed < 5, "and the call ended before the wait did (" _ elapsed _ " s)")
        Do $$$AssertEquals($Get(report), "", "and the report says nothing")
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
}

/// An item that the production starts and that has no job (a pool size of 0): the updates pass, the wait of 5 seconds runs out,
/// and the text says how many seconds that took, with no answer of the production in it.
Method TestAnItemWhoseJobNeverAppearsNamesTheSeconds()
{
    Set production = "OcuDocket.Product.Production"
    Set message = ##class(OcuDocket.Ops.AfterInstall).#ChangesMessage
    Set item = ..#NoJobItem
    Try {
        Set sc = $ClassMethod(production, "EnsureItem", item, ..#BusyClass, 0, 1, [{"target":"Adapter", "name":"CallInterval", "value":"1"}])
        If $$$ISOK(sc) Set sc = $ClassMethod(production, "UpdateIfNeeded")
        If $$$AssertStatusOK(sc, "the item with no pool is added and the production is updated") {
            Do $$$AssertNotTrue($ClassMethod(production, "IsItemRunning", item), "the item has no job")
            Set sc = $ClassMethod(..#ProbeClass, "Probe", item, "nojob", message, .report)
            Do $$$AssertStatusNotOK(sc, "the start fails")
            Set text = $System.Status.GetOneStatusText(sc)
            Set detail = ..Detail(text, message, item)
            Set template = ##class(OcuDocket.Ops.AfterInstall).#NoJobDetail
            Do $$$AssertTrue(detail '= "", "the text begins with the message of the item (" _ text _ ")")
            Set seconds = +$Piece($Extract(detail, $Length($Piece(template, "{seconds}", 1)) + 1, *), " s", 1)
            Do $$$AssertEquals(detail, $Replace(template, "{seconds}", seconds), "and then says that no job ran, with the seconds")
            Do $$$AssertTrue((seconds >= 5) && (seconds < 30), "the seconds are those of the wait (" _ seconds _ ")")
            Do $$$AssertNotTrue(detail [ "last answer", "and names no answer of the production")
            Do $$$AssertEquals($Get(report), "", "the report says nothing")
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..DropItem(item)
}

/// The change item is stopped, and the production's first update is refused because the busy service's job does not stop within
/// 10 seconds, as in the test of the start that recovers; here the wait of the start is 5 seconds, which that update outlasts. The
/// text names the production's last answer and the seconds, 10 or more.
Method TestRefusalsPastTheWaitNameTheLastAnswerAndTheSeconds()
{
    Set production = "OcuDocket.Product.Production"
    Set changes = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    Set message = ##class(OcuDocket.Ops.AfterInstall).#ChangesMessage
    Try {
        If ..Busy(1) {
            Do $$$AssertNotTrue($ClassMethod(production, "IsItemRunning", changes), "the change item does not run before")
            Set sc = $ClassMethod(..#ProbeClass, "Probe", changes, "changes", message, .report)
            Do $$$AssertStatusNotOK(sc, "the start fails")
            Do ..AssertFailedDetail($System.Status.GetOneStatusText(sc), message, changes, .cause, .seconds)
            Do $$$AssertTrue(cause [ "failed to stop within 10 seconds", "the answer is the job that did not stop")
            Do $$$AssertTrue((seconds >= 10) && (seconds < 60), "the seconds are those of the refused update (" _ seconds _ ")")
            Do $$$AssertEquals($Get(report), "", "and the report says nothing")
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..Unbusy()
}

/// Runs the update probe's UpdateProduction with its first refuse tries answering answer ("stop", "multi", "other" or "both"). tries is the
/// number of tries it made, seconds the whole seconds it took, and report its lines.
Method ProbeUpdate(refuse As %Integer, answer As %String, Output tries As %Integer, Output seconds As %Integer, Output report) As %Status
{
    Kill report
    Kill ^OcuDocket.Test("tries")
    Set ^OcuDocket.Test("refuse") = refuse, ^OcuDocket.Test("answer") = answer
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = $ClassMethod(..#UpdateProbe, "UpdateProduction", .report)
    Set seconds = (##class(OcuDocket.Core.Clock).Ticks() - began) \ 1
    Set tries = +$Get(^OcuDocket.Test("tries"))
    Kill ^OcuDocket.Test("tries"), ^OcuDocket.Test("refuse"), ^OcuDocket.Test("answer")
    Quit sc
}

/// The line that UpdateProduction writes for the try again that is the number k of 2, without its cause.
ClassMethod RetryLine(k As %Integer) As %String
{
    Quit "STEP production-update tried again (" _ k _ " of 2): "
}

/// Asserts that every report line before the last begins as a try again does, and logs them.
Method AssertRetryLines(ByRef report)
{
    For i = 1:1:+$Get(report) {
        Do $$$LogMessage("report(" _ i _ ")=" _ report(i))
        If i < report Do $$$AssertEquals($Extract(report(i), 1, $Length(..RetryLine(i))), ..RetryLine(i), "line " _ i _ " is the try again number " _ i)
    }
}

/// Runs AfterInstall's UpdateProduction, logs its seconds and how many times it tried again (with the first try again's line) in
/// one production_update_seconds= message, and asserts the lines as AssertRetryLines does.
Method TimedUpdate(Output report) As %Status
{
    Kill report
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ##class(OcuDocket.Ops.AfterInstall).UpdateProduction(.report)
    Set seconds = ##class(OcuDocket.Core.Clock).Ticks() - began
    Set again = +$Get(report) - $$$ISOK(sc)
    Do $$$LogMessage("production_update_seconds=" _ $FNumber(seconds, "", 3) _ " tried_again=" _ again _ $Select(again > 0: " " _ $Get(report(1)), 1: ""))
    Do ..AssertRetryLines(.report)
    Quit sc
}

/// Brings the running production to its configuration with the step's own update, which tries again when a job does not stop in
/// time, so that a busy job cannot leave an unsettled production to the test that follows. 1 when it passed.
Method Settle(label As %String) As %Boolean
{
    Quit $$$AssertStatusOK(##class(OcuDocket.Ops.AfterInstall).UpdateProduction(.report), label)
}

/// Sets the call interval of Queue Issue Analysis in the configuration (the running production keeps its own until it is updated). 1 when it was set.
Method SetInterval(value As %Integer) As %Boolean
{
    Set production = "OcuDocket.Product.Production"
    Quit $$$AssertStatusOK($ClassMethod(production, "SetItemSettings", "Queue Issue Analysis", [{"target":"Adapter", "name":"CallInterval", "value":(value _ "")}]), "the interval is set to " _ value _ " in the configuration")
}

Method TestAStopRefusedOnceIsTriedAgainAndTheChangedSettingIsApplied()
{
    Set item = "Queue Issue Analysis"
    Try {
        Do ..Settle("the production is settled first")
        If ..SetInterval(2) {
            Set sc = ..ProbeUpdate(1, "stop", .tries, .seconds, .report)
            Do $$$AssertStatusOK(sc, "the update passes after the stop was refused once")
            Do $$$AssertTrue(tries >= 2, "it tried at least twice (" _ tries _ ")")
            Do $$$AssertEquals($Get(report(1)), ..RetryLine(1) _ "ERROR <Ens>ErrJobNotStopped: Job '4467' failed to stop within 20 seconds", "the first line says that it tried again, and why")
            Do $$$AssertEquals($Get(report(+$Get(report))), "STEP production updated", "the last line says that the production was updated")
            Do ..AssertRetryLines(.report)
            Do $$$AssertNotTrue(##class(Ens.Director).ProductionNeedsUpdate(), "the running production matches its configuration")
            Do $$$AssertEquals(##class(Ens.Director).GetAdapterSettingValue(item, "CallInterval"), 2, "and the configured interval is 2")
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..SetInterval(1)
    Do ..Settle("the production is settled at the end")
}

Method TestAStopRefusedOnceIsTriedAgainAndNothingIsUpdatedWhenNothingChanged()
{
    Try {
        Do ..Settle("the production is settled first")
        Do $$$AssertNotTrue(##class(Ens.Director).ProductionNeedsUpdate(), "the running production matches its configuration")
        Set sc = ..ProbeUpdate(1, "stop", .tries, .seconds, .report)
        Do $$$AssertStatusOK(sc, "the update passes after the stop was refused once")
        Do $$$AssertTrue(tries >= 2, "it tried at least twice (" _ tries _ ")")
        Do $$$AssertEquals($Extract($Get(report(1)), 1, $Length(..RetryLine(1))), ..RetryLine(1), "the first line says that it tried again")
        Do $$$AssertEquals($Get(report(+$Get(report))), "STEP production up to date", "the last line says that the production is up to date")
        Do ..AssertRetryLines(.report)
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..Settle("the production is settled at the end")
}

Method TestAStopRefusedOnEveryTryFailsAfterTwoTriesAgain()
{
    Try {
        Do ..Settle("the production is settled first")
        For answer = "stop", "multi" {
            Set sc = ..ProbeUpdate(3, answer, .tries, .seconds, .report)
            Do $$$AssertStatusNotOK(sc, answer _ ": the update fails when every try is refused")
            Set text = $System.Status.GetOneStatusText(sc)
            Do $$$AssertTrue(text [ ##class(OcuDocket.Ops.AfterInstall).#UpdateMessage, answer _ ": with the update message")
            Do $$$AssertTrue(text [ "<Ens>ErrJobNotStopped", answer _ ": and the stop error")
            Do $$$AssertTrue(text [ "Job '4469'", answer _ ": of the last try (job 4469)")
            Do $$$AssertEquals(tries, 3, answer _ ": it made 3 tries")
            Do $$$AssertEquals(+$Get(report), 2, answer _ ": and wrote 2 lines")
            Do $$$AssertEquals($Extract($Get(report(1)), 1, $Length(..RetryLine(1))), ..RetryLine(1), answer _ ": the first is the try again 1 of 2")
            Do $$$AssertEquals($Extract($Get(report(2)), 1, $Length(..RetryLine(2))), ..RetryLine(2), answer _ ": the second is the try again 2 of 2")
            Do $$$AssertTrue($Get(report(2)) [ "Job '4468'", answer _ ": the second names the stop of the second try (job 4468)")
            Do $$$AssertEquals($Translate($Get(report(1)) _ $Get(report(2)), $Char(13, 10)), $Get(report(1)) _ $Get(report(2)), answer _ ": each is one line")
            Do $$$LogMessage(answer _ ": report(1)=" _ $Get(report(1)))
            Do $$$LogMessage(answer _ ": report(2)=" _ $Get(report(2)))
            Do $$$AssertTrue(seconds >= 2, answer _ ": the tries were a second apart, so it took 2 seconds or more (" _ seconds _ ")")
            Do $$$AssertTrue(seconds < 10, answer _ ": it ended in under 10 seconds (" _ seconds _ ")")
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..Settle("the production is settled at the end")
}

Method TestAnotherErrorOrAStopWithAnotherErrorIsNotTriedAgain()
{
    Try {
        Do ..Settle("the production is settled first")
        For answer = "other", "both" {
            Set sc = ..ProbeUpdate(3, answer, .tries, .seconds, .report)
            Do $$$AssertStatusNotOK(sc, answer _ ": the update fails")
            Set text = $System.Status.GetOneStatusText(sc)
            Do $$$AssertTrue(text [ ##class(OcuDocket.Ops.AfterInstall).#UpdateMessage, answer _ ": with the update message")
            Do $$$AssertTrue(text [ "ZZ-UPDATE-OTHER", answer _ ": and the other error")
            Do $$$AssertEquals(tries, 1, answer _ ": after one try")
            Do $$$AssertEquals($Get(report), "", answer _ ": with no line")
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..Settle("the production is settled at the end")
}

Method TestAJobBusyPastTenSecondsDoesNotFailTheUpdate()
{
    Try {
        If ..Busy(0) {
            Set began = ##class(OcuDocket.Core.Clock).Ticks()
            Set sc = ##class(OcuDocket.Ops.AfterInstall).UpdateProduction(.report)
            Set seconds = ##class(OcuDocket.Core.Clock).Ticks() - began
            Do $$$LogMessage("production_update_seconds=" _ $FNumber(seconds, "", 3))
            Do $$$AssertStatusOK(sc, "the update passes while a job is busy past 10 seconds")
            Do $$$AssertEquals(+$Get(report), 1, "with one line")
            Do $$$AssertEquals($Get(report(1)), "STEP production updated", "that says the production was updated")
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..Unbusy()
}

Method TestTheDirectorsOwnStopRefusalIsTriedAgain()
{
    Try {
        If ..Busy(0) {
            Set sc = $ClassMethod(..#ProbeClass, "UpdateProduction", .report)
            Do $$$AssertStatusNotOK(sc, "the update fails while the busy job outlasts the three tries of 2 seconds")
            Set text = $System.Status.GetOneStatusText(sc)
            Do $$$AssertTrue(text [ ##class(OcuDocket.Ops.AfterInstall).#UpdateMessage, "with the update message")
            Do $$$AssertTrue(text [ "failed to stop within 2 seconds", "and the director's own stop error, with the probe's 2 seconds")
            Do $$$AssertEquals(+$Get(report), 2, "it tried again twice, with a line each")
            For k = 1:1:2 {
                Do $$$LogMessage("report(" _ k _ ")=" _ $Get(report(k)))
                Set want = ..RetryLine(k) _ "ERROR <Ens>ErrJobNotStopped"
                Do $$$AssertEquals($Extract($Get(report(k)), 1, $Length(want)), want, "line " _ k _ " is the try again number " _ k _ ", for the director's stop error")
            }
        }
    } Catch exception {
        Do $$$AssertFailure("an error was raised: " _ exception.DisplayString())
    }
    Do ..Unbusy()
}

Method TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise()
{
    Set item = "Queue Issue Analysis"
    Set production = "OcuDocket.Product.Production"
    Do ..Settle("the production is settled first")
    Do $$$AssertNotTrue(##class(Ens.Director).ProductionNeedsUpdate(), "the running production matches its configuration")
    Set sc = ..TimedUpdate(.report)
    Do $$$AssertStatusOK(sc, "the update passes when the production needs none")
    Do $$$AssertEquals($Get(report(+$Get(report))), "STEP production up to date", "and says that it is up to date")
    Do $$$AssertStatusOK($ClassMethod(production, "SetItemSettings", item, [{"target":"Adapter", "name":"CallInterval", "value":"2"}]), "the interval is set to 2 in the configuration")
    Do $$$AssertTrue(##class(Ens.Director).ProductionNeedsUpdate(), "the running production no longer matches it")
    Set sc = ..TimedUpdate(.report)
    Do $$$AssertStatusOK(sc, "the update passes")
    Do $$$AssertEquals($Get(report(+$Get(report))), "STEP production updated", "and says that it updated the production")
    Do $$$AssertNotTrue(##class(Ens.Director).ProductionNeedsUpdate(), "the running production matches its configuration again")
    Do $$$AssertStatusOK($ClassMethod(production, "SetItemSettings", item, [{"target":"Adapter", "name":"CallInterval", "value":"1"}]), "the interval is set back to 1 in the configuration")
    Set sc = ..TimedUpdate(.report)
    Do $$$AssertStatusOK(sc, "the update passes again")
    Do $$$AssertEquals($Get(report(+$Get(report))), "STEP production updated", "and updates the production")
    Do $$$AssertNotTrue(##class(Ens.Director).ProductionNeedsUpdate(), "the running production matches its configuration at the end")
    Do $$$AssertEquals(##class(Ens.Director).GetAdapterSettingValue(item, "CallInterval"), 1, "the configured interval is 1 again")
    // Whatever failed above, the production ends settled.
    Do ..Settle("the production is settled at the end")
}

}
