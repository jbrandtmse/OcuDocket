/// Pins the whole path of a step 3 plan that marks a shipment chased and carries a pack list, on an installed instance of a stack
/// (tier 2): a test-only plan that sets the attribute ocuChasedTime of a supply shipment to @now is applied through the executor,
/// the entry is built by OcuDocket.Flow.Action EntryOf (which renders the pack list once) and written by OcuDocket.Store.DecisionLog,
/// GET /v1/log serves the entry with the rendered pack list, and the shipment reads back the instant of the entry through the data
/// API, through SQL and through OcuDocket.Flow.Lists TableRows (DW-426: every write to a product object is read back). Sample() is
/// the sample for ci/tier2/pack-list.test.sh: it returns {ids, uid, at, record, error}, where record is what the pack list is
/// rendered to. The test puts the shipment's chased time back to null and removes its entry.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes a shipment and a log entry. The install's step list is set to "0 1 2a 3" and put
/// back after each test.
Class OcuDocket.Test.Flow.PackListEntryTest Extends %UnitTest.TestCase
{

/// The sample the running test made and has not cleaned; an empty object (what "" becomes in this property) when there is none.
Property Made As %DynamicObject;

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSteps
    If $Data(^OcuDocket.Config("steps")) Set ^||OcuDocketSteps = ^OcuDocket.Config("steps")
    Set ^OcuDocket.Config("steps") = "0 1 2a 3"
    Set ..Made = ""
    Quit $$$OK
}

/// Cleans what a test that ended early left, and puts the step list back; a put-back that fails is this test's error.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If $IsObject(..Made) && ..Made.%IsDefined("ids") Set sc = ..Clean(..Made)
    If $Data(^||OcuDocketSteps) {
        Set ^OcuDocket.Config("steps") = ^||OcuDocketSteps
    } Else {
        Kill ^OcuDocket.Config("steps")
    }
    Kill ^||OcuDocketSteps
    Quit sc
}

/// The test-only plan: set the attribute of the supply shipment to the instant of the entry.
ClassMethod PlanOf(uid As %String) As %DynamicObject
{
    Set values = {}
    Do values.%Set($Parameter("OcuDocket.Ops.ChasedTimeAttribute", "AttributeName"), "@now", "string")
    Quit {"operations": [{"op": "set", "object": "SupplyShipment", "uid": (uid), "values": (values)}]}
}

/// Applies the plan to the first supply shipment through the executor and writes the entry of a job with the pack list of
/// OcuDocket.Test.Text.PackListTest Input(). It returns {ids, uid, at, record, error}: the ids of the entries written, the shipment's
/// uid, the instant the executor was given, the pack list's record as Text.PackList renders it, and the text of a failure (empty
/// when there is none). The shipment and the entry stay for the caller to put back (Clean).
ClassMethod Sample() As %DynamicObject
{
    Set sample = {"ids": [], "uid": "", "at": "", "record": "", "error": ""}
    Try {
        If ##class(OcuDocket.Core.Config).InstallEnded() = "" {
            Do sample.%Set("error", "No install has ended on this instance: the sample is written only on a stack.")
        } Else {
            Set uid = ##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).First()
            If uid = "" Throw ##class(%Exception.General).%New("OcuDocket.Test.Flow.PackListEntryTest", 5001, , "The dataset holds no supply shipment.")
            Set at = ##class(OcuDocket.Core.Clock).Now()
            Do sample.%Set("uid", uid, "string")
            Do sample.%Set("at", at, "string")
            Set sc = ##class(OcuDocket.Flow.Executor).Apply(..PlanOf(uid), at, .result, .cause)
            If $$$ISERR(sc) || (result '= "done") Throw ##class(%Exception.General).%New("OcuDocket.Test.Flow.PackListEntryTest", 5001, , "The plan was not applied: " _ result _ " " _ cause)
            Set record = ##class(OcuDocket.Test.Text.PackListTest).Input()
            Do sample.%Set("record", ##class(OcuDocket.Text.PackList).Rendered(record))
            Set press = ##class(OcuDocket.Store.Press).%New()
            Set press.Who = "Zz Pack Sam", press.Channel = "screen"
            Set entry = ##class(OcuDocket.Flow.Action).EntryOf(press, at, "done", "", "Pack the short shipments", "Ship what is in stock", "Two lines ship and one waits.", [], "", record)
            $$$ThrowOnError(##class(OcuDocket.Store.DecisionLog).Write(entry, ##class(OcuDocket.Test.Flow.ShapeTest).Context(), .id, .cause))
            Do sample.ids.%Push(id)
        }
    } Catch exception {
        Do sample.%Set("error", $System.Status.GetErrorText(exception.AsStatus()))
    }
    Quit sample
}

/// Puts the shipment's chased time back to null and deletes the entries of the sample. Returns the status of the put-back.
ClassMethod Clean(sample As %DynamicObject) As %Status
{
    Set sc = $$$OK
    If sample.uid '= "" {
        Set changes = {}
        Do changes.%Set($Parameter("OcuDocket.Ops.ChasedTimeAttribute", "AttributeName"), "", "null")
        Set sc = ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"), sample.uid, changes)
    }
    Set iterator = sample.ids.%GetIterator()
    While iterator.%GetNext(.index, .id) {
        Do ##class(OcuDocket.Test.Store.DecisionLogTest).Remove(id)
    }
    Quit sc
}

/// The chased time of the shipment as TableRows gives it, or (no row).
ClassMethod TableChased(uid As %String) As %String
{
    Set rows = {}.%FromJSON(##class(OcuDocket.Flow.Lists).TableRows("SC_Data.SupplyShipment"))
    Set found = "(no row)"
    Set iterator = rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If row.uid = uid Set found = row.%Get($Parameter("OcuDocket.Ops.ChasedTimeAttribute", "AttributeName"))
    }
    Quit found
}

Method TestAPlanThatMarksAShipmentChasedAndCarriesAPackListIsServedAndReadBack()
{
    If '$$$AssertTrue(##class(OcuDocket.Core.Config).InstallEnded() '= "", "an install has ended on this instance") Quit
    Set ..Made = ..Sample()
    Set sample = ..Made
    If '$$$AssertEquals(sample.error, "", "the sample was written") Quit
    Set name = $Parameter("OcuDocket.Ops.ChasedTimeAttribute", "AttributeName")
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/log", "GET", .httpStatus, .contentType)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", "GET /v1/log answers 200: " _ httpStatus)
    Set answer = {}.%FromJSON(body)
    Set served = ""
    Set iterator = answer.data.%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        If entry.id = sample.ids.%Get(0) Set served = entry
    }
    If '$$$AssertTrue($IsObject(served), "the log serves the entry") Quit
    Do $$$AssertEquals(served.record.%ToJSON(), sample.record.%ToJSON(), "its record is the rendered pack list")
    Do $$$AssertEquals(served.record.%ToJSON(), ##class(OcuDocket.Test.Text.PackListTest).Expected(), "which is the record of the contract example's shape and figures")
    Do $$$AssertEquals(served.record.packList.groups.ship.count.value, 2, "the ship group counts two lines")
    Do $$$AssertEquals(served.at, sample.at, "the entry's instant is the one the executor was given")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"), sample.uid, .record), "the shipment is read through the data API")
    Do $$$AssertEquals(record.%Get(name), sample.at, "it holds the instant of the entry")
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).SqlChased(sample.uid), sample.at, "SQL reads the same instant")
    Do $$$AssertEquals(..TableChased(sample.uid), sample.at, "and so does TableRows")
    Do $$$AssertStatusOK(..Clean(sample), "the shipment's chased time is put back")
    Set ..Made = ""
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).SqlChased(sample.uid), "", "and SQL reads it as NULL again")
}

}
