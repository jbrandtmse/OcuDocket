/// A test helper, not a test: the issue KPI of the tests of the issue chain. Load saves the install's record
/// (^OcuDocket.Config), switches step 1 on, compiles a catalog and the declaration of the test kind zz-test-warning (an issue KPI
/// over the head object OcuHumidPeriod), and runs the declarations, so that the product holds the KPI OcuZzTestWarning and the
/// head cube exists. Unload takes it all away again, in the order that leaves no orphaned analysis: the KPI definition, its
/// issues (a waiting issue closed first, then the options and the analyses, then the issues: ClearIssues), and then its records. STACK ONLY, NEVER A DEVELOPMENT SLOT: it deletes product issues.
Class OcuDocket.Test.Product.IssueKpiFixture Extends %RegisteredObject
{

/// The kind of the test warning, its KPI and its catalog prefix.
Parameter Kind = "zz-test-warning";

Parameter KpiName = "OcuZzTestWarning";

/// The head object of the kind, and the table name of its records.
Parameter Object = "OcuHumidPeriod";

Parameter Catalog = "OcuDocket.Test.Product.ZzWarningCatalog";

Parameter Declaration = "OcuDocket.Test.Product.ZzWarningKpi";

/// The steps the fixture switches on, and the step of the catalog and the declaration it compiles. A fixture of another kind
/// overrides them, with its own Kind, KpiName, Object, Catalog, Declaration and Uid, its own XData CatalogSource and
/// DeclarationSource, and, when its records differ, Record.
Parameter Steps = "0 1";

Parameter Step = "1";

/// The uid of the test warning the tests write, and its subject.
Parameter Uid = "zz-test-warning__zz-test_20261211T0900Z";

XData CatalogSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Text.Catalog
    {
    Parameter Prefix = "zz-test-warning";
    Parameter Step = "@STEP@";
    XData Entries [ MimeType = application/json ]
    {
    {
        "zz-test-warning.issue.name": "Test humid periods: the open or confirmed humid periods of the test kind, counted for one issue each, under a name that is longer than the 128 characters of a product label.",
        "zz-test-warning.issue.counted": "A humid period of the test kind is open or confirmed, so the product holds one issue for it until the period is withdrawn, settled or failed, and this title is longer than the 128 characters of a product title.",
        "zz-test-warning.issue.text": "The humid period {subject} starts {start}. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp. Keep the soft goods dry and check the stored lots for damp.",
        "zz-test-warning.warning.title": "Test warning: high humidity for {length}, up to {highest}.",
        "zz-test-warning.warning.assumption": "Test assumption: the readings of the test source hold for the whole period.",
        "zz-test-warning.start.name": "Start of the test period",
        "zz-test-warning.length.name": "Length of the test period",
        "zz-test-warning.length.one": "hour",
        "zz-test-warning.length.many": "hours",
        "zz-test-warning.highest.name": "Highest test humidity",
        "zz-test-warning.highest.note": "A test note: the highest reading of the period."
    }
    }
    }
}

XData DeclarationSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.IssueKpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KindId = "zz-test-warning";
    Parameter HeadObject = "OcuDocket.Ops.OcuHumidPeriodObject";
    }
}

/// The first part of Load: saves the install's record (^OcuDocket.Config), switches the steps of the fixture (Steps) on and runs
/// every declaration, so that the head objects exist, then applies the configuration to the running production when the
/// declarations changed it (a production item that step 1 declares, such as OcuDocket Weather, is added disabled), so that the
/// production matches its configuration as it did before. Last, it brings the instance to the state a step 1 install leaves
/// (ListRecorded): the recorded storm warning listed, with its issue (QuietKinds runs before it). It loads no other issue KPI. UnloadHeads puts the record back.
ClassMethod LoadHeads() As %Status
{
    Kill ^||OcuDocketIssueKpiConfig
    Merge ^||OcuDocketIssueKpiConfig = ^OcuDocket.Config
    Set ^||OcuDocketIssueKpiSaved = 1
    Set ^OcuDocket.Config("steps") = ..#Steps
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Production).UpdateIfNeeded()
    If $$$ISOK(sc) Set sc = ..QuietKinds()
    If $$$ISOK(sc) Set sc = ..ListRecorded()
    Quit sc
}

/// Called by LoadHeads after the declarations ran and before the first recompute: a fixture that loads a step on which a real kind
/// raises a decision of its own overrides it to keep that kind quiet. This one does nothing.
ClassMethod QuietKinds() As %Status
{
    Quit $$$OK
}

/// The kind, head object, source and issue KPI declaration of the recorded storm warning, and the polls (5 seconds apart) a
/// listing may take: 30, 150 seconds. RecordedObject is the storm warning's own head object, so a fixture of another kind that
/// overrides Object still finds the recorded warning.
Parameter RecordedKind = "storm-warning";

Parameter RecordedObject = "OcuHumidPeriod";

Parameter RecordedSource = "recorded-sample";

Parameter RecordedKpi = "OcuDocket.Ops.StormWarningKpi";

Parameter ListPolls = 30;

Parameter ListPause = 5;

/// Brings the instance to the state a step 1 install leaves for the recorded storm warning: its record open, with the issue the
/// product raised and a listedAt. It does nothing (OK) when the storm warning's issue KPI declaration is not loaded or no row of
/// the recorded sample is stored. When the record does not exist or is open without a listedAt it sends one
/// OcuDocket.Flow.Recompute through the gate and waits for it to apply, then sends one OcuDocket.Flow.Reconcile every
/// ListPause seconds, counted in ListPolls polls, until the record has a listedAt. A record that is listed already returns at
/// once. The answer is an error that names the record when it is withdrawn, settled or failed, when a command is not applied, or when it
/// is not listed in time. The reconciler's timer may run meanwhile: its reconciles go through the same change item, one at a time.
ClassMethod ListRecorded() As %Status
{
    Set loaded = 0
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration")
    Set iterator = declarations.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If class = ..#RecordedKpi Set loaded = 1
    }
    If 'loaded Quit $$$OK
    Set count = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = ?", ..#RecordedSource)
    If (count.%SQLCODE < 0) || 'count.%Next() Quit $$$ERROR($$$GeneralError, "The recorded sample's rows cannot be counted: SQLCODE " _ count.%SQLCODE)
    If +count.n = 0 Quit $$$OK
    Set state = ..RecordedState(.uid, .listedAt)
    If state = "listed" Quit $$$OK
    If (state = "withdrawn") || (state = "failed") || (state = "settled") Quit ..NotListed(uid, state)
    If (state = "") || (state = "open") {
        Set sc = ..SendCommand(##class(OcuDocket.Flow.Recompute).%New())
        If $$$ISERR(sc) Quit sc
    }
    For poll = 1:1:..#ListPolls {
        Set sc = ..SendCommand(##class(OcuDocket.Flow.Reconcile).%New())
        If $$$ISERR(sc) Quit
        Set state = ..RecordedState(.uid, .listedAt)
        If state = "listed" Set sc = $$$OK Quit
        If (state = "withdrawn") || (state = "failed") || (state = "settled") Set sc = ..NotListed(uid, state) Quit
        Set sc = ..NotListed(uid, "not listed after " _ (..#ListPolls * ..#ListPause) _ " seconds")
        Hang ..#ListPause
    }
    Quit sc
}

/// The state of the recorded storm warning's record: listed (open or confirmed, with a listedAt), open (open or confirmed with no
/// listedAt), withdrawn, failed or settled, or empty when there is no record. uid is the record's uid. A record that is listed or
/// open is preferred to another that is not, so an earlier withdrawn record never hides the live one.
ClassMethod RecordedState(Output uid As %String, Output listedAt As %String) As %String
{
    Set uid = "", listedAt = ""
    Set found = ""
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, state, listedAt FROM SC_Data." _ ..#RecordedObject _ " WHERE kind = ? AND source = ? ORDER BY uid", ..#RecordedKind, ..#RecordedSource)
    While result.%Next() {
        Set state = result.%Get("state")
        Set listed = result.%Get("listedAt")
        If (state = "open") || (state = "confirmed") {
            Set mine = $Select((listed = "") || (listed = $Char(0)): "open", 1: "listed")
        } Else {
            Set mine = state
        }
        If (found = "") || ((found '= "listed") && ((mine = "listed") || ((mine = "open") && (found '= "open")))) {
            Set found = mine, uid = result.%Get("uid"), listedAt = listed
        }
    }
    Quit found
}

/// The recorded storm warning in one line, "uid|issueUid|listedAt|issues|open|analyses": its record (as RecordedState finds it),
/// the product's issues of that record (by impactedObjectId), how many of them are not closed, and their analyses. A class that
/// must leave the recorded warning alone takes the line before its work and compares it after.
ClassMethod RecordedLine() As %String
{
    Do ..RecordedState(.uid, .listedAt)
    Set issueUid = ""
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT issueUid FROM SC_Data." _ ..#RecordedObject _ " WHERE uid = ?", uid)
    If result.%Next() Set issueUid = result.%Get("issueUid")
    Set issues = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n, SUM(CASE WHEN status = 'closed' THEN 0 ELSE 1 END) AS o FROM SC_Data.Issue WHERE impactedObjectId = ?", uid)
    Do issues.%Next()
    Set analyses = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE impactedObjectId = ?)", uid)
    Do analyses.%Next()
    Quit uid _ "|" _ issueUid _ "|" _ listedAt _ "|" _ +issues.n _ "|" _ +issues.o _ "|" _ +analyses.n
}

/// The error that names the record and what is wrong with it: the sentence, then the record's diagnosis (Diagnosis), so that the
/// log of a red names the state, the cause, the issue and its latest analysis. The status is an error whatever the diagnosis reads.
ClassMethod NotListed(uid As %String, why As %String) As %Status
{
    Quit $$$ERROR($$$GeneralError, "The recorded storm warning " _ $Select(uid = "": "(no record)", 1: uid) _ " is " _ why _ ", so the instance is not in the state of a step 1 install. " _ ..Diagnosis(uid))
}

/// What the instance holds for the head record of the uid, in one line: "Record: state <state>, cause <cause or none>; issue <uid>
/// <status> or no issue; latest analysis <sequence> <status> or no analysis." The issue is the record's issueUid, whose status
/// reads "not held" when the product holds no issue of that uid (Issues.Held), or else, when the record names none, the last issue
/// whose impactedObjectId is the uid. With an empty or unknown uid it says "Record: none.". A thrown error, or a query of the
/// record or the issue that fails to run, says the diagnosis could not be read and never raises; the analysis is read by
/// LatestAnalysis, which answers no analysis when its query fails. The head object's table is written out in the constant SQL
/// text, matching RecordedObject, and is never Object (a subclass may override Object).
ClassMethod Diagnosis(uid As %String) As %String
{
    Set text = "Record: none."
    Try {
        If uid '= "" {
            Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT state, cause, issueUid FROM SC_Data.OcuHumidPeriod WHERE uid = ?", uid)
            If result.%SQLCODE < 0 Throw ##class(%Exception.General).%New("Diagnosis", 5001, , "the record query failed")
            If result.%Next() {
                Set state = result.%Get("state"), cause = result.%Get("cause"), issueUid = result.%Get("issueUid"), status = ""
                If cause = $Char(0) Set cause = ""
                If issueUid = $Char(0) Set issueUid = ""
                If issueUid '= "" {
                    Set issue = ##class(%SQL.Statement).%ExecDirect(, "SELECT status FROM SC_Data.Issue WHERE uid = ?", issueUid)
                    If issue.%SQLCODE < 0 Throw ##class(%Exception.General).%New("Diagnosis", 5001, , "the issue query failed")
                    If issue.%Next() {
                        Set status = issue.%Get("status")
                    } Else {
                        Set status = "not held"
                    }
                }
                If issueUid = "" {
                    Set issue = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid, status FROM SC_Data.Issue WHERE impactedObjectId = ? ORDER BY %ID DESC", uid)
                    If issue.%SQLCODE < 0 Throw ##class(%Exception.General).%New("Diagnosis", 5001, , "the issue query failed")
                    If issue.%Next() Set issueUid = issue.%Get("uid"), status = issue.%Get("status")
                }
                Set text = "Record: state " _ state _ ", cause " _ $Select(cause = "": "none", 1: cause) _ "; "
                If issueUid = "" {
                    Set text = text _ "no issue; no analysis."
                } Else {
                    Set analysis = ..LatestAnalysis(issueUid)
                    Set text = text _ "issue " _ issueUid _ " " _ status _ "; " _ $Select(analysis.found: "latest analysis " _ analysis.sequence _ " " _ analysis.status, 1: "no analysis") _ "."
                }
            }
        }
    } Catch {
        Set text = "Record: the diagnosis could not be read."
    }
    Quit text
}

/// Sends the command through the gate and waits for it: an error status when it cannot be sent or is not applied.
ClassMethod SendCommand(command As OcuDocket.Flow.Command) As %Status
{
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome)
    If $$$ISERR(sc) Quit sc
    If '$IsObject(outcome) || (outcome.Outcome '= "applied") {
        Quit $$$ERROR($$$GeneralError, "The command " _ $ClassName(command) _ " was not applied: " _ $Select($IsObject(outcome): outcome.Outcome _ " " _ outcome.Code, 1: "no outcome") _ ".")
    }
    Quit $$$OK
}

/// Puts the install's record back, as LoadHeads saved it. Nothing happens when LoadHeads did not run.
ClassMethod UnloadHeads()
{
    If '$Get(^||OcuDocketIssueKpiSaved) Quit
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketIssueKpiConfig
    Kill ^||OcuDocketIssueKpiConfig, ^||OcuDocketIssueKpiSaved
}

/// Whether LoadHeads holds a saved install's record that UnloadHeads has not yet put back.
ClassMethod HeadsLoaded() As %Boolean
{
    Quit +$Get(^||OcuDocketIssueKpiSaved)
}

/// Stops the reconciler item for a test class that writes open records with no listedAt, and waits up to 60 seconds until no
/// message header of the timer (source OcuDocket Reconciler) is created, queued or delivered, so that no timer reconcile is in
/// flight. Pauses nest: only the first remembers whether the item ran, and only the last ResumeReconciler starts it again.
ClassMethod PauseReconciler() As %Status
{
    Set item = $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
    Set sc = $$$OK
    If +$Get(^||OcuDocketReconcilerPaused) = 0 {
        Set ^||OcuDocketReconcilerPaused("was") = ##class(OcuDocket.Product.Production).IsItemRunning(item)
        If ^||OcuDocketReconcilerPaused("was") Set sc = ##class(OcuDocket.Product.Production).StopItem(item)
    }
    If $$$ISERR(sc) Quit sc
    Set ^||OcuDocketReconcilerPaused = +$Get(^||OcuDocketReconcilerPaused) + 1
    Set sc = $$$ERROR($$$GeneralError, "A message header of the timer " _ item _ " is still in flight after 60 seconds.")
    For tries = 1:1:60 {
        If ..TimerInFlight() = 0 Set sc = $$$OK Quit
        Hang 1
    }
    Quit sc
}

/// How many message headers of the timer (source OcuDocket Reconciler) are created, queued or delivered (statuses 1, 2 and 3).
ClassMethod TimerInFlight() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE SourceConfigName = ? AND Status IN (1, 2, 3)", $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName"))
    Do result.%Next()
    Quit +result.n
}

/// How many pauses of the reconciler are open in this process (0 when none). A class that wrote open records while the timer ran
/// would hold none.
ClassMethod Paused() As %Integer
{
    Quit +$Get(^||OcuDocketReconcilerPaused)
}

/// Ends one pause. The last one starts the item again when it ran before the first pause, and waits up to 30 seconds for its
/// job; an error status when it does not run. Nothing happens when no pause is open.
ClassMethod ResumeReconciler() As %Status
{
    Set paused = +$Get(^||OcuDocketReconcilerPaused)
    If paused = 0 Quit $$$OK
    If paused > 1 {
        Set ^||OcuDocketReconcilerPaused = paused - 1
        Quit $$$OK
    }
    Set was = +$Get(^||OcuDocketReconcilerPaused("was"))
    Kill ^||OcuDocketReconcilerPaused
    If 'was Quit $$$OK
    Set item = $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
    Set sc = ##class(OcuDocket.Product.Production).StartItem(item)
    If $$$ISERR(sc) Quit sc
    For tries = 1:1:30 {
        If ##class(OcuDocket.Product.Production).IsItemRunning(item) Quit
        Hang 1
    }
    If '##class(OcuDocket.Product.Production).IsItemRunning(item) Quit $$$ERROR($$$GeneralError, "The item " _ item _ " did not run again within 30 seconds.")
    Quit $$$OK
}

/// Pauses the reconciler, then saves the install's record, switches the steps of the fixture (Steps) on, compiles the catalog and
/// the declaration (Attach), and runs every declaration. A failure puts everything back before it answers.
ClassMethod Load() As %Status
{
    Set sc = ..PauseReconciler()
    If $$$ISERR(sc) {
        Do ..ResumeReconciler()
        Quit sc
    }
    Set sc = ..LoadHeads()
    If $$$ISOK(sc) Set sc = ..Attach()
    If $$$ISERR(sc) Do ..Unload()
    Quit sc
}

/// The second part of Load, for a test class that has loaded another fixture already (so the install's record is saved and the
/// reconciler is paused): compiles the catalog and the declaration of the kind and runs every declaration. Detach is its other half.
ClassMethod Attach() As %Status
{
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#Catalog, $ClassMethod(fixture, "Source", $ClassName(), "CatalogSource", ..#Catalog, "", ..#Step))
    If $$$ISOK(sc) Set sc = $ClassMethod(fixture, "Create", ..#Declaration, $ClassMethod(fixture, "Source", $ClassName(), "DeclarationSource", ..#Declaration, "", ..#Step))
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Quit sc
}

/// Takes away the KPI definition, then its issues with their options and analyses (ClearIssues), then the test records (and builds
/// the head cube again without them), then the classes of the kind. It leaves the install's record and the reconciler as they are.
ClassMethod Detach()
{
    Do ##class(OcuDocket.Product.Kpis).Remove(..#KpiName)
    Do ..PurgeIssues()
    Do ..PurgeRecords()
    Try {
        Do ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
    } Catch {
    }
    For name = ..#Declaration, ..#Catalog {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    }
}

/// Detach, then puts the install's record back and resumes the reconciler. Nothing fails when a part is not there.
ClassMethod Unload()
{
    If '$Get(^||OcuDocketIssueKpiSaved) {
        Do ..ResumeReconciler()
        Quit
    }
    Do ..Detach()
    Do ..UnloadHeads()
    Do ..ResumeReconciler()
}

/// Gives the KPI and the test records a clean start without unloading the classes: the KPI definition goes first, then its issues
/// with their options and analyses (ClearIssues) and the records, then the head cube is built again without the records, and then the
/// declaration applies again, so the product holds the KPI definition anew over a cube that counts nothing. The product's own
/// minute task raises and analyzes the issues of the KPI from the cube, so a cube left holding an earlier test's records would
/// let it raise an issue for a record the next test has not written yet.
ClassMethod Reset() As %Status
{
    Do ##class(OcuDocket.Product.Kpis).Remove(..#KpiName)
    Do ..PurgeIssues()
    Do ..PurgeRecords()
    Set sc = ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
    If $$$ISERR(sc) Quit sc
    Quit $ClassMethod(..#Declaration, "Apply")
}

/// Sets the state of the record with the uid and clears its listedAt, by SQL, so that a test can list the record again.
ClassMethod Unlist(uid As %String, state As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Data." _ ..#Object _ " SET state = ?, listedAt = NULL WHERE uid = ?", state, uid)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The record " _ uid _ " cannot be changed: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

/// Sets the state of the record with the uid and keeps its listedAt (Unlist clears it), by SQL, so that a listed decision can be
/// kept from its KPI and made open again.
ClassMethod SetState(uid As %String, state As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Data." _ ..#Object _ " SET state = ? WHERE uid = ?", state, uid)
    If (result.%SQLCODE < 0) || (result.%ROWCOUNT '= 1) Quit $$$ERROR($$$GeneralError, "The record " _ uid _ " cannot be changed: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

/// Makes the record with the uid hold the issue (its issueUid), by SQL, so that a test can name an issue the product holds no task
/// for. The record keeps everything else it has.
ClassMethod SetRecordIssue(uid As %String, issueUid As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Data." _ ..#Object _ " SET issueUid = ? WHERE uid = ?", issueUid, uid)
    If (result.%SQLCODE < 0) || (result.%ROWCOUNT '= 1) Quit $$$ERROR($$$GeneralError, "The record " _ uid _ " cannot be changed: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

/// Sets the listedAt of the record with the uid to the empty string (not NULL), by SQL, for the tests of the waiting rule.
ClassMethod EmptyListed(uid As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Data." _ ..#Object _ " SET listedAt = '' WHERE uid = ?", uid)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The record " _ uid _ " cannot be changed: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

/// The state and the listedAt of the record with the uid as the table holds them (a NULL reads as the empty string), by SQL.
ClassMethod StoredRule(uid As %String, Output state As %String, Output listedAt As %String)
{
    Set state = "", listedAt = ""
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT state, listedAt FROM SC_Data." _ ..#Object _ " WHERE uid = ?", uid)
    If result.%Next() Set state = result.%Get("state"), listedAt = result.%Get("listedAt")
}

/// Changes the impacted type of the issue with the uid, to test the analysis item's refusal of a type that is no head object.
ClassMethod SetImpactedType(issueUid As %String, type As %String) As %Status
{
    Quit ..SetIssueColumn(issueUid, "impactedObjectType", type)
}

/// Changes the id of the impacted record of the issue with the uid, to test the analysis item's refusal of a record that cannot
/// be read.
ClassMethod SetImpactedRecord(issueUid As %String, recordId As %String) As %Status
{
    Quit ..SetIssueColumn(issueUid, "impactedObjectId", recordId)
}

/// Sets one column of the issue with the uid. The column name is one of the callers' own.
ClassMethod SetIssueColumn(issueUid As %String, column As %String, value As %String) As %Status [ Private ]
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Data.Issue SET " _ column _ " = ? WHERE uid = ?", value, issueUid)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The issue " _ issueUid _ " cannot be changed: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

/// Sets the resolution type of the issue with the uid, by SQL, to test how the reconcile tells the product's own close
/// (noLongerValid) from ours (manual) and a decision's (bpl).
ClassMethod SetResolution(issueUid As %String, type As %String) As %Status
{
    Quit ..SetIssueColumn(issueUid, "resolutionType", type)
}

/// Sets the status of the issue with the uid, by SQL, to test how the reconcile reads an issue that moved to a workflow status.
ClassMethod SetIssueStatus(issueUid As %String, status As %String) As %Status
{
    Quit ..SetIssueColumn(issueUid, "status", status)
}

/// Sets the status of the latest analysis (the highest run sequence) of the issue with the uid, to test the reconcile's failure of
/// a record whose analysis ended other than completed. For tests only: the product sets the status itself.
ClassMethod SetAnalysisStatus(issueUid As %String, status As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 %ID FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId = (SELECT %ID FROM SC_Data.Issue WHERE uid = ?) ORDER BY runSequence DESC", issueUid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit $$$ERROR($$$GeneralError, "The issue " _ issueUid _ " has no analysis.")
    Set update = ##class(%SQL.Statement).%ExecDirect(, "UPDATE SC_Core_Data_Internal.IssueAnalysis SET status = ? WHERE %ID = ?", status, result.%GetData(1))
    If update.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The analysis of the issue " _ issueUid _ " cannot be changed: SQLCODE " _ update.%SQLCODE)
    Quit $$$OK
}

/// Makes an issue of the trigger for the record, by SQL, for the tests of how the reconcile reads the product's issues. Its
/// impacted type is the head object. With a trigger no KPI has, the product's minute task leaves it alone; with the test KPI's
/// name (ReconcileTest.SqlIssue) it is the record's issue for the product too. Remove the first with RemoveIssues; Reset takes
/// the second away with the KPI's issues.
ClassMethod AddIssue(trigger As %String, uid As %String, recordUid As %String, status As %String) As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "INSERT INTO SC_Data.Issue (uid, description, triggerType, triggerObjectId, impactedObjectType, impactedObjectId, status) VALUES (?, 'zz test issue', 'KPI', ?, ?, ?, ?)", uid, trigger, ..#Object, recordUid, status)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The issue " _ uid _ " cannot be made: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

/// Gives the issue with the uid one analysis of the run sequence and the status, by SQL, for the tests of how the reconcile reads
/// the latest analysis, and the id of a workflow task (workflowId) when task is given (no process or task waits for it). RemoveIssues
/// takes it away with its issue.
ClassMethod AddAnalysis(issueUid As %String, runSequence As %Integer, status As %String, task As %String = "") As %Status
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "INSERT INTO SC_Core_Data_Internal.IssueAnalysis (issueId, runSequence, status, workflowId) SELECT %ID, ?, ?, ? FROM SC_Data.Issue WHERE uid = ?", runSequence, status, task, issueUid)
    If (result.%SQLCODE < 0) || (result.%ROWCOUNT '= 1) Quit $$$ERROR($$$GeneralError, "The analysis of the issue " _ issueUid _ " cannot be made: SQLCODE " _ result.%SQLCODE)
    Quit $$$OK
}

/// Deletes the issues AddIssue made for the trigger, with their analyses (and the options of those, and a waiting issue is closed
/// first: ClearIssues).
ClassMethod RemoveIssues(trigger As %String)
{
    Do ..ClearIssues(trigger)
}

/// Deletes the analyses of the KPI's issues, then the issues (ClearIssues).
ClassMethod PurgeIssues()
{
    Do ..ClearIssues(..#KpiName)
}

/// Deletes the issues of the trigger in the order that leaves nothing waiting in the product: each issue that waits on its
/// workflow task (one an analysis holds a task for) is closed first (Issues.CloseOne, which cleans the task and the waiting process), then the options (the
/// ActionScenario records) of its analyses, then the analyses, then the issues. An analysis that is deleted after its issue, or
/// while its process waits, blocks the later analyses of the product.
ClassMethod ClearIssues(trigger As %String)
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.Issue WHERE triggerObjectId = ?", trigger)
    Set count = 0
    While result.%Next() {
        Set count = count + 1, uids(count) = result.%Get("uid")
    }
    For position = 1:1:count {
        If ##class(OcuDocket.Product.Issues).WaitsOnWorkflow(uids(position)) && ..HoldsTask(uids(position)) Do ##class(OcuDocket.Product.Issues).CloseOne(uids(position))
    }
    Do ..DeleteScenarios(trigger)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE triggerObjectId = ?)", trigger)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM SC_Data.Issue WHERE triggerObjectId = ?", trigger)
}

/// The issue's latest analysis (the highest run sequence) with its options, for the tests of a decision's analysis:
/// {found, sequence, status, recommendation, rootCause, severity, workflowId, scenarios: [{number, name, description, recommended}]}.
/// found is 0 when the issue has no analysis.
ClassMethod LatestAnalysis(issueUid As %String) As %DynamicObject
{
    Set found = {"found": 0, "scenarios": []}
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 %ID AS id FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId = (SELECT %ID FROM SC_Data.Issue WHERE uid = ?) ORDER BY runSequence DESC", issueUid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit found
    Set analysis = ##class(SC.Core.Data.Internal.IssueAnalysis).%OpenId(result.%Get("id"))
    If '$IsObject(analysis) Quit found
    Set found.found = 1
    Set found.sequence = analysis.runSequence, found.status = analysis.status, found.recommendation = analysis.recommendation
    Set found.rootCause = analysis.rootCauseAnalysis, found.severity = analysis.severity, found.workflowId = analysis.workflowId
    For place = 1:1:analysis.scenarios.Count() {
        Set scenario = analysis.scenarios.GetAt(place)
        Do found.scenarios.%Push({"number":(scenario.optionNumber), "name":(scenario.optionName), "description":(scenario.description), "recommended":(+scenario.recommended)})
    }
    Quit found
}

/// Whether an analysis of the issue holds a workflow task: the product writes its id (workflowId) when the task waits. An issue
/// that AddIssue and AddAnalysis made holds one only when AddAnalysis was given a task, and no process or task waits for it.
ClassMethod HoldsTask(issueUid As %String) As %Boolean
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Core_Data_Internal.IssueAnalysis WHERE workflowId IS NOT NULL AND workflowId <> '' AND issueId = (SELECT %ID FROM SC_Data.Issue WHERE uid = ?)", issueUid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit 0
    Quit result.n > 0
}

/// Deletes the options (ActionScenario records) that the analyses of the trigger's issues hold. The analyses are read as objects,
/// because the list of options is one column of the analysis.
ClassMethod DeleteScenarios(trigger As %String)
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID AS id FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE triggerObjectId = ?)", trigger)
    Set count = 0
    While result.%Next() {
        Set count = count + 1, analyses(count) = result.%Get("id")
    }
    For position = 1:1:count {
        Set analysis = ##class(SC.Core.Data.Internal.IssueAnalysis).%OpenId(analyses(position))
        If '$IsObject(analysis) Continue
        For place = 1:1:analysis.scenarios.Count() {
            Set scenario = analysis.scenarios.GetAt(place)
            If $IsObject(scenario) Set scenarios(scenario.%Id()) = ""
        }
        Set analysis = "", scenario = ""
    }
    Set id = ""
    For {
        Set id = $Order(scenarios(id))
        Quit:id=""
        Do ##class(SC.Core.Data.Internal.ActionScenario).%DeleteId(id)
    }
}

/// Deletes the zz-test records of the head object through the data API.
ClassMethod PurgeRecords()
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data." _ ..#Object _ " WHERE uid LIKE 'zz-test-%'")
    While result.%Next() {
        Set uids(result.%Get("uid")) = ""
    }
    Set uid = ""
    For {
        Set uid = $Order(uids(uid))
        Quit:uid=""
        Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(..#Object), uid)
    }
}

/// Writes a record of the kind through the data API, with the state (open unless another is given), the source (zz-test unless
/// another is given) and the highest humidity (93 unless another decimal is given). The subject is the part of the uid after its
/// two underscores.
ClassMethod Record(uid As %String, kind As %String = {..#Kind}, state As %String = "open", source As %String = "zz-test", highest As %String = 93) As %Status
{
    Set subject = $Piece(uid, "__", 2)
    Set record = {"uid": (uid), "kind": (kind), "subject": (subject), "state": (state), "source": (source), "start": "2026-12-11T09:00:00Z", "hours": 12, "highest": (+highest), "dataTime": "2026-12-11T05:30:00Z"}
    Quit ##class(OcuDocket.Product.DataApi).Create(##class(OcuDocket.Product.DataApi).PathOf(..#Object), record, .reply)
}

}
