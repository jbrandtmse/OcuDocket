/// Pins the record of a settled decision's read (OcuDocket.Flow.Lists Decision): GET /v1/decisions/<uid> of a settled decision
/// whose log entry has a record serves it under the key record, unchanged, and one whose entry has none serves no such key. The
/// record is the pack list of OcuDocket.Test.Text.PackListTest Input() as OcuDocket.Text.PackList renders it, with the steps
/// "0 1 2a 3" while the test runs. Sample() makes the same settled decision for ci/tier2/pack-list.test.sh and returns
/// {uid, id, record, error}; Unsample() removes it and puts back the plug-in features, the steps and the as-of date Sample replaced
/// (kept under ^IRIS.Temp.OcuDocketSettledRecord because a session ends before the script's last step). The fixtures Sample loads
/// keep their own saves (the install's record, the reconciler's pause) in process-private globals, so the session that runs Unsample
/// cannot put those back: the caller restores the stack after Unsample, as the script does on exit. STACK ONLY, NEVER A DEVELOPMENT
/// SLOT: it switches steps on and writes test records and log entries.
Class OcuDocket.Test.Api.SettledRecordTest Extends OcuDocket.Test.Api.ListsCase
{

/// Writes the settled decision of the name with a log entry that holds the record (none when it is empty) and returns
/// {uid, id}. The decision is written as the executor leaves it: its entry first, then its settled state. The id of the entry is
/// kept in ^IRIS.Temp.OcuDocketSettledRecord("id") as soon as it is written, so Unsample and OnAfterOneTest find it on every path.
ClassMethod Settle(name As %String, record As %DynamicObject = "") As %DynamicObject
{
    Set uid = ..Put(name)
    Set entry = ##class(OcuDocket.Test.Store.DecisionLogTest).Base()
    Do entry.%Set("title", "Pack the short shipments")
    Do entry.%Set("choice", "Ship what is in stock")
    Do entry.%Set("effect", "Two lines ship and one waits.")
    Do entry.%Set("decision", uid)
    Do entry.%Set("chosenOption", "cancel")
    If $IsObject(record) Do entry.%Set("record", record)
    $$$ThrowOnError(##class(OcuDocket.Store.DecisionLog).Write(entry, $ClassMethod(..#Shapes, "Context"), .id, .cause))
    Set ^IRIS.Temp.OcuDocketSettledRecord("id") = id
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordSettled(..#Object, uid, .written))
    Quit {"uid": (uid), "id": (id)}
}

/// The record of a pack list as the log entry holds it.
ClassMethod PackRecord() As %DynamicObject
{
    Quit ##class(OcuDocket.Text.PackList).Rendered(##class(OcuDocket.Test.Text.PackListTest).Input())
}

/// Saves the configuration nodes the sample changes, unless a sample not yet taken away already saved them. The root node holds 1
/// once they are saved; the subnode "id" alone, which Settle writes in a test, is no save.
ClassMethod Save() [ Private ]
{
    If $Data(^IRIS.Temp.OcuDocketSettledRecord)#2 Quit
    Set ^IRIS.Temp.OcuDocketSettledRecord = 1
    For name = "pluginFeatures", "steps", "asOf" {
        If $Data(^OcuDocket.Config(name)) Set ^IRIS.Temp.OcuDocketSettledRecord("config", name) = ^OcuDocket.Config(name)
    }
}

/// Not a test: the settled decision of a pack list's entry for the tier 2 script, with its record. It switches the steps
/// "0 1 2a 3" and the as-of date 2026-12-11 on, loads the fixtures (which stop the reconciler until the stack is restored) and
/// records the test kinds as the features. A failure is the text in error; Unsample takes the sample away on every path.
ClassMethod Sample() As %DynamicObject
{
    Set sample = {"uid": "", "id": "", "record": "", "error": ""}
    Try {
        If ##class(OcuDocket.Core.Config).InstallEnded() = "" {
            Do sample.%Set("error", "No install has ended on this instance: the sample is written only on a stack.")
        } Else {
            Do ..Save()
            Set ^OcuDocket.Config("asOf") = ..#AsOf
            $$$ThrowOnError(##class(OcuDocket.Test.Product.IssueKpiFixture).Load())
            $$$ThrowOnError($ClassMethod(..#Candidates, "Attach"))
            Do ..Clean()
            Do ..Features(1)
            Set ^OcuDocket.Config("steps") = "0 1 2a 3"
            Set record = ..PackRecord()
            If record.%GetTypeOf("packList") '= "object" Throw ##class(%Exception.General).%New("OcuDocket.Test.Api.SettledRecordTest", 5001, , "The pack list was not rendered: " _ record.%ToJSON())
            Set made = ..Settle("record", record)
            Do sample.%Set("uid", made.uid, "string")
            Do sample.%Set("id", made.id, "string")
            Do sample.%Set("record", record)
        }
    } Catch exception {
        Do sample.%Set("error", $System.Status.GetErrorText(exception.AsStatus()))
    }
    Quit sample
}

/// Not a test: removes the entry and the test records Sample made, takes the candidate fixture away, and puts back the plug-in
/// features, the steps and the as-of date it replaced; the configuration is put back only when Sample saved it. In a session other
/// than Sample's, IssueKpiFixture's Unload does nothing, because its saves belong to Sample's session: the test warning kind it
/// attached, the install's record it saved and the reconciler it stopped stay as they are, so the caller restores the stack
/// afterward. Nothing the fixtures run writes the demo setting, so that node is not saved.
ClassMethod Unsample()
{
    If '$Data(^IRIS.Temp.OcuDocketSettledRecord) Quit
    Try {
        If $Get(^IRIS.Temp.OcuDocketSettledRecord("id")) '= "" Do ##class(OcuDocket.Test.Store.DecisionLogTest).Remove(^IRIS.Temp.OcuDocketSettledRecord("id"))
        Do ..Clean()
    } Catch exception {
    }
    If $Data(^IRIS.Temp.OcuDocketSettledRecord)#2 {
        Do $ClassMethod(..#Candidates, "Detach")
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
        For name = "pluginFeatures", "steps", "asOf" {
            If $Data(^IRIS.Temp.OcuDocketSettledRecord("config", name)) {
                Set ^OcuDocket.Config(name) = ^IRIS.Temp.OcuDocketSettledRecord("config", name)
            } Else {
                Kill ^OcuDocket.Config(name)
            }
        }
    }
    Kill ^IRIS.Temp.OcuDocketSettledRecord
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||SettledRecordSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||SettledRecordSteps = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = "0 1 2a 3"
    Quit ##super(testname)
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = ##super(testname)
    If '($Data(^IRIS.Temp.OcuDocketSettledRecord)#2) {
        If $Get(^IRIS.Temp.OcuDocketSettledRecord("id")) '= "" Do ##class(OcuDocket.Test.Store.DecisionLogTest).Remove(^IRIS.Temp.OcuDocketSettledRecord("id"))
        Kill ^IRIS.Temp.OcuDocketSettledRecord
    }
    If $Data(^||SettledRecordSteps) {
        Set ^OcuDocket.Config("steps") = ^||SettledRecordSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||SettledRecordSteps
    Quit sc
}

Method TestASettledDecisionServesItsEntrysRecord()
{
    If '..Guard() Quit
    Set record = ..PackRecord()
    Set made = ..Settle("record", record)
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(made.uid, .copy, .stored), "the log holds the copy and the record of the entry")
    Do $$$AssertEquals(stored.%ToJSON(), record.%ToJSON(), "the log keeps the record as it came in")
    Set answer = ..Get("/v1/decisions/" _ made.uid, .status)
    Do $$$AssertEquals(status, "200", "the settled decision is served")
    Do $$$AssertEquals(answer.data.state _ "|" _ answer.data.logEntry, "settled|" _ made.id, "settled, with its log entry")
    Set has = answer.data.%IsDefined("record")
    Set served = $Select(has: answer.data.record.%ToJSON(), 1: "")
    Do ##class(OcuDocket.Test.Store.DecisionLogTest).Remove(made.id)
    Do $$$AssertTrue(has, "it serves the record")
    Do $$$AssertEquals(served, ..Captured(record.%ToJSON()), "and the record is the entry's")
}

Method TestASettledDecisionWithNoRecordServesNoRecordKey()
{
    If '..Guard() Quit
    Set made = ..Settle("norecord")
    Set answer = ..Get("/v1/decisions/" _ made.uid, .status)
    Do $$$AssertEquals(status, "200", "the settled decision is served")
    Do $$$AssertEquals(answer.data.state, "settled", "settled")
    Do $$$AssertNotTrue(answer.data.%IsDefined("record"), "and has no record key")
    Do ##class(OcuDocket.Test.Store.DecisionLogTest).Remove(made.id)
}

}
