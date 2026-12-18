/// The step after the install: it starts the change item, the KPI reader item, the analysis item and the reconciler item, applies the production's
/// configuration, sends the install-time commands and waits for the candidates to be listed. An item's fresh start waits for its job
/// up to ChangesWait seconds and the update in flight when they end, and retries a production update that the production refuses
/// inside them; a restart waits as StartItem says. The production update that applies the configuration (UpdateProduction) waits
/// ProductionUpdateTimeout seconds for a job to stop and is tried again, at most ProductionUpdateRetries times, when the
/// production refuses it only because a job did not stop. Run by OcuDocket.Ops.Installer.AfterInstall.
Class OcuDocket.Ops.AfterInstall Extends %RegisteredObject
{

/// The seconds the install-time commands wait for their outcome, each.
Parameter CommandWait = 600;

/// The seconds the install waits for every candidate to be listed, unless the caller names another time.
Parameter ListedWait = 600;

/// The seconds, counted by the clock, that the install waits for the job of an item it starts to run. A refused production update
/// is tried again inside them. A fresh start's worst case is these seconds, one second, and the production update in flight when
/// they end: up to 30 seconds for the configuration lock of the director's check for a needed update, 30 for the runtime lock, 10
/// for the active production's lock and 10 for the stop of a busy job, so about 141 seconds when those locks are contended. With
/// no lock contended that update takes at most the stop's 10 seconds: about 71 seconds in all. Both are within the 280 seconds
/// that install.sh counts for each start (2 x (ChangesWait + UpdateWait)).
Parameter ChangesWait = 60;

/// The seconds install.sh counts for one production update that a start waits on: up to 30 for the configuration lock of the
/// director's check for a needed update, 30 for the runtime lock, and the update's timeout (10 seconds unless the production sets
/// another) for the active production's lock and again for the stop of a busy job. The installer sets no wait of this name, and no
/// method reads it. A restart waits on two updates, so install.sh counts 2 x (ChangesWait + UpdateWait) for each start, and
/// ci/tests/install-sh.test.sh reads this value for that sum. A restart's updates make no check for a needed update (50 seconds
/// each at most for an item of one job, and 10 more for each further job of the item), while the weather item's stop update has
/// WeatherStopWait as its timeout (up to 30 + 2 x WeatherStopWait seconds): install.sh counts that update as the restart's
/// UpdateWait, which holds the 30 seconds of the runtime lock, and 2 x WeatherStopWait more. The production update of Run is not
/// one UpdateWait: it is tried up to 1 + ProductionUpdateRetries times, and install.sh counts (ProductionUpdateRetries + 1) x
/// (60 + 2 x ProductionUpdateTimeout) + ProductionUpdateRetries seconds for it, 302 seconds.
Parameter UpdateWait = 80;

/// The seconds that each try of the install's production update waits for a job to stop (the director's own wait is 10 seconds).
/// The director withdraws its stop request when the wait ends, so each try is a new chance for a job in a long call. A try waits
/// up to 30 seconds for the configuration lock of the director's check for a needed update, 30 for the runtime lock, and this
/// time for the active production's lock and again for the stop of each busy job, one after the other.
Parameter ProductionUpdateTimeout = 20;

/// The most times the install's production update is tried again when the production refuses it because a job did not stop
/// (UpdateProduction), so that it is tried at most 1 + ProductionUpdateRetries times, one second apart.
Parameter ProductionUpdateRetries = 2;

/// The seconds the production update waits for the weather item's job to go down when the item is restarted: at least one
/// attempt's worst case (about 225 seconds: the forecast, the station list and three observations, each tried twice), so a job
/// in the middle of an attempt is not cut short by the production's own update timeout (10 seconds unless it sets another).
Parameter WeatherStopWait = 240;

/// The stop message when the product's production does not run.
Parameter NotRunningMessage = "OcuDocket was not installed: the product's production is not running.";

/// The stop message when the change item does not start.
Parameter ChangesMessage = "OcuDocket was not installed: the change item {item} did not start.";

/// The stop message when the KPI reader item does not start.
Parameter KpiReaderMessage = "OcuDocket was not installed: the KPI reader item {item} did not start.";

/// The stop message when the analysis item does not start.
Parameter AnalysisMessage = "OcuDocket was not installed: the analysis item {item} did not start.";

/// The stop message when the reconciler item does not start.
Parameter ReconcilerMessage = "OcuDocket was not installed: the reconciler item {item} did not start.";

/// The stop message when the weather item does not start.
Parameter WeatherMessage = "OcuDocket was not installed: the weather item {item} did not start.";

/// The stop message when the production cannot be updated.
Parameter UpdateMessage = "OcuDocket was not installed: the production could not be updated.";

/// The stop message when an install-time command does not end applied.
Parameter CommandMessage = "OcuDocket was not installed: the install-time command {class} did not end applied.";

/// The stop message when a candidate failed while the install waited for the candidates to be listed.
Parameter FailedMessage = "OcuDocket was not installed: a candidate of {object} failed while the install waited for every candidate to be listed. Start again on a new volume.";

/// The stop message when the candidates of a head object cannot be read.
Parameter UnreadableMessage = "OcuDocket was not installed: the candidates of {object} could not be read.";

/// The stop message when a candidate was not listed in time.
Parameter NotListedMessage = "OcuDocket was not installed: a candidate of {object} was not listed within {seconds} seconds. Start again on a new volume.";

/// The detail that follows a stop message when the production's last answer to an item's start was an error. {cause} is that
/// answer and {seconds} the whole seconds since the start began.
Parameter StartFailedDetail = "The production's last answer was: {cause} ({seconds} s after the start began).";

/// The detail that follows a stop message when the production's last answer was OK and no job of the item ran, refused updates
/// before it included. {seconds} is as in StartFailedDetail.
Parameter NoJobDetail = "No job of the item ran within {seconds} s.";

/// The refusal inside a transaction.
Parameter InTransactionMessage = "The step after the install cannot run inside a transaction.";

/// The refusal before an install has ended.
Parameter NotEndedMessage = "The step after the install runs only after an install has ended.";

/// The step after the install, run once the package manager's transaction has ended: it starts the change item, the KPI reader
/// item, the analysis item and the reconciler item (the timer that queues the reconcile, so that it runs before the install-time
/// commands are sent and while WaitListed waits), applies the production's configuration (UpdateProduction), sends the
/// install-time commands, and
/// waits until every candidate of a head object written since the install started is listed (WaitListed), and then starts the
/// weather item when its declaration is loaded (StartWeather), so that no live reading is stored before the wait ends. It writes a STEP line
/// to the current
/// device for each thing it did, and records the outcome and the lines in ^OcuDocket.Config("afterInstall"), keyed to the
/// instant the install ended. It is refused inside a transaction, before an install has ended and while the product's production
/// does not run.
ClassMethod Run() As %Status
{
    Kill report
    Set report = 0, shown = 0
    If $TLevel > 0 Quit $$$ERROR($$$GeneralError, ..#InTransactionMessage)
    Set ended = ##class(OcuDocket.Core.Config).InstallEnded()
    If ended = "" Quit $$$ERROR($$$GeneralError, ..#NotEndedMessage)
    Set sc = $$$OK
    Try {
        If '##class(OcuDocket.Product.Production).IsRunning() {
            Set sc = $$$ERROR($$$GeneralError, ..#NotRunningMessage)
        }
        If $$$ISOK(sc) Set sc = ..StartChanges(.report)
        If $$$ISOK(sc) Set sc = ..StartKpiReader(.report)
        If $$$ISOK(sc) Set sc = ..StartAnalysis(.report)
        If $$$ISOK(sc) Set sc = ..StartReconciler(.report)
        If $$$ISOK(sc) Set sc = ..UpdateProduction(.report)
        Do ..Show(.report, .shown)
        If $$$ISOK(sc) Set sc = ..SendInstallCommands(.report)
        Do ..Show(.report, .shown)
        If $$$ISOK(sc) Set sc = ..WaitListed(..#ListedWait, .report)
        If $$$ISOK(sc) Set sc = ..StartWeather(.report)
        Do ..Show(.report, .shown)
    } Catch exception {
        Set sc = exception.AsStatus()
    }
    Do ..RecordAfterInstall(ended, sc, .report)
    Quit sc
}

/// Writes the report lines that are not shown yet to the current device. shown is the number already written.
ClassMethod Show(ByRef report, ByRef shown) [ Private ]
{
    For i = shown + 1:1:+$Get(report) {
        Write !, report(i)
    }
    Set shown = +$Get(report)
}

/// Adds a line to the report.
ClassMethod Say(ByRef report, line As %String) [ Private ]
{
    Set report = +$Get(report) + 1
    Set report(report) = line
}

/// Records the outcome of AfterInstall and its lines, keyed to the instant the install ended. Nothing is recorded when the
/// install has not ended.
ClassMethod RecordAfterInstall(ended As %String, sc As %Status, ByRef report) [ Private ]
{
    If (ended = "") || (##class(OcuDocket.Core.Config).InstallEnded() '= ended) Quit
    Kill ^OcuDocket.Config("afterInstall")
    Set ^OcuDocket.Config("afterInstall") = $Select($$$ISOK(sc): "passed", 1: "failed")
    Set ^OcuDocket.Config("afterInstall", "for") = ended
    For i = 1:1:+$Get(report) {
        Set ^OcuDocket.Config("afterInstall", "line", i) = report(i)
    }
}

/// Starts the change item and waits up to ChangesWait seconds for its job. The item is enabled, or, when it is enabled already,
/// the production is updated; a change item that runs already is restarted (see StartItem).
ClassMethod StartChanges(ByRef report) As %Status
{
    Quit ..StartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"), "changes", .report, ..#ChangesMessage)
}

/// Starts the KPI reader item and waits up to ChangesWait seconds for its job, as StartChanges does for the change item.
ClassMethod StartKpiReader(ByRef report) As %Status
{
    Quit ..StartItem($Parameter("OcuDocket.Ops.KpiReaderItem", "ItemName"), "kpi-reader", .report, ..#KpiReaderMessage)
}

/// Starts the analysis item and waits up to ChangesWait seconds for its job, as StartChanges does for the change item.
ClassMethod StartAnalysis(ByRef report) As %Status
{
    Quit ..StartItem($Parameter("OcuDocket.Ops.AnalysisItem", "ItemName"), "analysis", .report, ..#AnalysisMessage)
}

/// Starts the reconciler item and waits up to ChangesWait seconds for its job, as StartChanges does for the change item.
ClassMethod StartReconciler(ByRef report) As %Status
{
    Quit ..StartItem($Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName"), "reconciler", .report, ..#ReconcilerMessage)
}

/// Starts the weather item, when its declaration (OcuDocket.Ops.WeatherItem) is loaded, and waits for its job as StartChanges does
/// for the change item; a weather item that runs already is restarted with WeatherStopWait as the wait of the production update
/// that stops its job, which may be in the middle of an attempt. Nothing is started and nothing is reported when the declaration
/// is not loaded.
ClassMethod StartWeather(ByRef report) As %Status
{
    Set declaration = "OcuDocket.Ops.WeatherItem"
    Set loaded = 0
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.ProductionItemDeclaration")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = declaration Set loaded = 1
    }
    If 'loaded Quit $$$OK
    Quit ..StartItem($Parameter(declaration, "ItemName"), "weather", .report, ..#WeatherMessage, ..#WeatherStopWait)
}

/// Applies the production's configuration to the running production when it needs it (a setting of an item that was already
/// running, such as the product's Queue Issue Analysis, changed). Each try waits ProductionUpdateTimeout seconds for a job to stop.
/// A try that the production refuses only because a job did not stop (every error of its status is the stop error of the
/// director, <Ens>ErrJobNotStopped) is tried again, one second later, at most ProductionUpdateRetries times, and the report gets
/// "STEP production-update tried again (<k> of <ProductionUpdateRetries>): <cause>" for each, on one line (the stop errors of
/// several jobs are joined by "; "). Any other error ends the update at once. The report gets "STEP production updated" or
/// "STEP production up to date" for the try that passed. When no try passes, the stop is UpdateMessage and the cause of the last
/// try. When one job has to stop and no lock of the director is contended the update ends within 3 x ProductionUpdateTimeout + 2
/// seconds (62); with every lock contended on every try, within 3 x (30 + 30 + 2 x ProductionUpdateTimeout) + 2 seconds (302),
/// which install.sh counts. The director waits ProductionUpdateTimeout for each job that has to stop, one after the other, so each
/// further such job adds that many seconds to a try. The update of Run has at most one job to stop: the one running item whose
/// settings the install changes is the product's Queue Issue Analysis (OcuDocket.Ops.QueueIssueAnalysisItem), which has one job.
ClassMethod UpdateProduction(ByRef report) As %Status
{
    Set retries = 0
    For {
        Set sc = ..TryUpdate(.updated)
        If $$$ISOK(sc) Quit
        If (retries >= ..#ProductionUpdateRetries) || '..JobNotStopped(sc) Quit
        Set retries = retries + 1
        Do ..Say(.report, "STEP production-update tried again (" _ retries _ " of " _ ..#ProductionUpdateRetries _ "): " _ $Replace(..Cause(sc), $Char(13, 10), "; "))
        Hang 1
    }
    If $$$ISERR(sc) {
        Quit $$$ERROR($$$GeneralError, ..#UpdateMessage _ " " _ ..Cause(sc))
    }
    Do ..Say(.report, "STEP production " _ $Select(updated: "updated", 1: "up to date"))
    Quit $$$OK
}

/// One try of the production update: the production's configuration is applied when it needs it, waiting ProductionUpdateTimeout
/// seconds for a job to stop. updated says whether it was applied.
ClassMethod TryUpdate(Output updated As %Boolean) As %Status [ Private ]
{
    Quit ##class(OcuDocket.Product.Production).UpdateIfNeeded(.updated, ..#ProductionUpdateTimeout)
}

/// Whether the status is an error and every error in it is the director's stop error, <Ens>ErrJobNotStopped: a job did not stop
/// within the update's wait. A status that holds any other error, alone or together with it, is not.
ClassMethod JobNotStopped(sc As %Status) As %Boolean
{
    If $$$ISOK(sc) Quit 0
    Do $System.Status.DecomposeStatus(sc, .errors)
    Set only = +$Get(errors) > 0
    For i = 1:1:+$Get(errors) {
        If errors(i, "code") '= "<Ens>ErrJobNotStopped" Set only = 0 Quit
    }
    Quit only
}

/// The text of an error status without its leading "ERROR #<n>: ".
ClassMethod Cause(sc As %Status) As %String
{
    Set cause = $System.Status.GetErrorText(sc)
    If $Extract(cause, 1, 7) = "ERROR #" Set cause = $Piece(cause, ": ", 2, *)
    Quit cause
}

/// The stop of an item that did not start: the message with {item} filled, a space, and the detail. The detail is
/// StartFailedDetail with the cause of the error status sc, or NoJobDetail when sc is OK. seconds is the whole seconds since the
/// start began.
ClassMethod NotStarted(message As %String, item As %String, sc As %Status, seconds As %Integer) As %Status
{
    Set detail = $Select($$$ISOK(sc): ..#NoJobDetail, 1: $Replace(..#StartFailedDetail, "{cause}", ..Cause(sc)))
    Quit $$$ERROR($$$GeneralError, $Replace(message, "{item}", item) _ " " _ $Replace(detail, "{seconds}", seconds))
}

/// Starts the item and waits up to ChangesWait seconds (counted by the clock) for its job. The item is enabled, or, when it is
/// enabled already, the production is updated. A production update that the production refuses (a busy job of another item that
/// does not stop within the update's wait) is tried again, one second apart, inside the same ChangesWait seconds: the wait is not
/// longer. An item that runs already is restarted (Production.RestartItem): the production's update waits for the old job to go
/// down (its own update timeout, or stopUpdate seconds when stopUpdate is a number), then the restart polls up to ChangesWait
/// seconds for the stop and as long again for the new job. A job keeps the Python files it loaded, so the change item and the
/// weather item, whose jobs call the bridge, run the files an install over a running instance copied only in a new job. The
/// report gets "STEP <label> started", or "STEP <label> restarted" when it ran already, and "STEP <label> waited <s> s: the
/// production refused <n> update(s): <cause>" before "started" when updates were refused. The stop is NotStarted with the message:
/// when no job appears in time, when a running item does not stop or does not run again, or when the configuration holds no such
/// item (which is not tried again). It names the production's last answer when that was an error, and says that no job ran when
/// it was OK.
ClassMethod StartItem(item As %String, label As %String, ByRef report, message As %String, stopUpdate As %Integer = "") As %Status [ Private ]
{
    Set started = ##class(OcuDocket.Core.Clock).Ticks()
    If ##class(OcuDocket.Product.Production).IsItemRunning(item) {
        Set sc = ##class(OcuDocket.Product.Production).RestartItem(item, ..#ChangesWait, stopUpdate)
        If $$$ISERR(sc) Quit ..NotStarted(message, item, sc, (##class(OcuDocket.Core.Clock).Ticks() - started) \ 1)
        Do ..Say(.report, "STEP " _ label _ " restarted")
        Quit $$$OK
    }
    Set last = ##class(OcuDocket.Product.Production).StartItem(item), refused = 0, refusal = last
    If $$$ISERR(last) {
        If '##class(OcuDocket.Product.Production).HasItem(item) Quit ..NotStarted(message, item, last, (##class(OcuDocket.Core.Clock).Ticks() - started) \ 1)
        Set refused = 1
    }
    Set running = 0
    For {
        Set running = ##class(OcuDocket.Product.Production).IsItemRunning(item)
        If running Quit
        If (##class(OcuDocket.Core.Clock).Ticks() - started) >= ..#ChangesWait Quit
        Hang 1
        Set last = ##class(OcuDocket.Product.Production).UpdateIfNeeded(.updated)
        If $$$ISERR(last) Set refusal = last, refused = refused + 1
    }
    Set seconds = (##class(OcuDocket.Core.Clock).Ticks() - started) \ 1
    If 'running Quit ..NotStarted(message, item, last, seconds)
    If refused Do ..Say(.report, "STEP " _ label _ " waited " _ seconds _ " s: the production refused " _ refused _ " update(s): " _ ..Cause(refusal))
    Do ..Say(.report, "STEP " _ label _ " started")
    Quit $$$OK
}

/// The class names of the loaded commands marked for the install (InstallOrder 1 or more): ascending by InstallOrder, then by
/// class name.
ClassMethod InstallCommands() As %DynamicArray
{
    Kill byOrder
    Set names = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Flow.Command")
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        Set order = +$Parameter(name, "InstallOrder")
        If order >= 1 Set byOrder(order, name) = ""
    }
    Set result = []
    Set order = ""
    For {
        Set order = $Order(byOrder(order))
        Quit:order=""
        Set name = ""
        For {
            Set name = $Order(byOrder(order, name))
            Quit:name=""
            Do result.%Push(name)
        }
    }
    Quit result
}

/// Sends each command of the list, in order, through the gate, and stops at the first that does not end applied, naming it. The
/// list is an array of class names; the default is InstallCommands(). An empty list passes at once, and says so.
ClassMethod SendInstallCommands(ByRef report, commands As %DynamicArray = "") As %Status
{
    If '$IsObject(commands) Set commands = ..InstallCommands()
    If commands.%Size() = 0 {
        Do ..Say(.report, "STEP install-commands none declared")
        Quit $$$OK
    }
    Set sc = $$$OK
    Set iterator = commands.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .class) {
        Set sent = ##class(OcuDocket.Flow.Gate).Send($ClassMethod(class, "%New"), .outcome, ..#CommandWait)
        If $$$ISERR(sent) || '$IsObject(outcome) || (outcome.Outcome '= "applied") {
            Set sc = $$$ERROR($$$GeneralError, $Replace(..#CommandMessage, "{class}", class))
        } Else {
            Do ..Say(.report, "STEP install-commands sent " _ class _ " applied")
        }
    }
    Quit sc
}

/// The names of the loaded custom objects that carry the head of a candidate list (CarriesHead), sorted by class name.
ClassMethod HeadObjects() As %DynamicArray
{
    Set result = []
    Set names = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Core.Declaration")
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If +$Parameter(name, "CarriesHead") && ($Parameter(name, "ObjectName") '= "") Do result.%Push($Parameter(name, "ObjectName"))
    }
    Quit result
}

/// Polls every 5 seconds, up to timeout seconds (the default is ListedWait), until no row of any head object is waiting to be
/// listed (Reconcile.WaitingCondition: the state open or confirmed and an empty listedAt). A row in the state failed, or the time
/// running out, stops with a plain message that names the object and says to start again on a new volume. A table that cannot be
/// read stops at once, naming the object. The list is an array of object names; the default is HeadObjects(). An empty list
/// passes at once, and says so. The time is counted in polls, with no clock read. Only rows written since the install started
/// count: a row whose product write time (lastUpdatedTime) is at or after since, or has none. since is an instant, ISO 8601 UTC,
/// and defaults to the instant the install recorded (Config.InstallStarted()); an empty since counts every row.
ClassMethod WaitListed(timeout As %Integer = {..#ListedWait}, ByRef report, objects As %DynamicArray = "", since As %String = {##class(OcuDocket.Core.Config).InstallStarted()}) As %Status
{
    If '$IsObject(objects) Set objects = ..HeadObjects()
    If objects.%Size() = 0 {
        Do ..Say(.report, "STEP listed none declared")
        Quit $$$OK
    }
    Set sc = $$$OK, done = 0, waiting = ""
    For poll = 0:1:(timeout \ 5) {
        Set waiting = ""
        Set iterator = objects.%GetIterator()
        While $$$ISOK(sc) && iterator.%GetNext(.index, .object) {
            Set failed = ..CountRows(object, "state = 'failed'", since)
            If failed < 0 {
                Set sc = $$$ERROR($$$GeneralError, $Replace(..#UnreadableMessage, "{object}", object))
            } ElseIf failed > 0 {
                Set sc = $$$ERROR($$$GeneralError, $Replace(..#FailedMessage, "{object}", object))
            } Else {
                Set open = ..CountRows(object, ##class(OcuDocket.Flow.Reconcile).WaitingCondition(), since)
                If open < 0 {
                    Set sc = $$$ERROR($$$GeneralError, $Replace(..#UnreadableMessage, "{object}", object))
                } ElseIf (open > 0) && (waiting = "") {
                    Set waiting = object
                }
            }
        }
        If $$$ISERR(sc) Quit
        If waiting = "" Set done = 1 Quit
        If poll < (timeout \ 5) Hang 5
    }
    If $$$ISERR(sc) Quit sc
    If 'done Quit $$$ERROR($$$GeneralError, $Replace($Replace(..#NotListedMessage, "{object}", waiting), "{seconds}", timeout))
    Do ..Say(.report, "STEP listed every candidate is listed")
    Quit $$$OK
}

/// How many rows of the head object's table meet the condition, or -1 when they cannot be counted. When since (an instant, ISO 8601
/// UTC) is not empty, only rows written at or after it count, and a row with no write time counts too.
ClassMethod CountRows(object As %String, condition As %String, since As %String = "") As %Integer
{
    Set count = -1
    Try {
        Set statement = ##class(%SQL.Statement).%New()
        Set sc = statement.%Prepare("SELECT COUNT(*) FROM SC_Data." _ object _ " WHERE " _ condition _ $Select(since '= "": " AND (lastUpdatedTime IS NULL OR lastUpdatedTime >= ?)", 1: ""))
        If $$$ISOK(sc) {
            Set result = $Select(since '= "": statement.%Execute($Translate(since, "TZ", " ")), 1: statement.%Execute())
            If (result.%SQLCODE >= 0) && result.%Next() Set count = +result.%GetData(1)
        }
    } Catch {
        Set count = -1
    }
    Quit count
}

}
