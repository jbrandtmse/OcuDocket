/// Pins what the decision list, the strip, one decision and a job's rows do with a listed record whose detail is not JSON
/// (OcuDocket.Flow.Lists.Listed, DW-443): the record is left out of every read, so its uid is not found and the list and the count
/// do not hold it, every other record is served as usual, the read answers 200 and not internal, and one warning of the event log
/// (source OcuDocket.Flow.Lists, method Listed) names the record's uid for each read of a list. Spoil writes the bad detail through
/// the data API and reads it back, so every test starts from a record whose detail is read back as written. STACK ONLY, NEVER A
/// DEVELOPMENT SLOT: it switches steps 1 and 2a on, writes test records and writes warnings to the event log.
Class OcuDocket.Test.Api.ListedDetailTest Extends OcuDocket.Test.Api.ListsCase
{

/// The detail the tests write: the start of an object that never ends.
Parameter Spoiled = "{not json";

/// Writes the detail of the test record with the uid through the data API, as ListNow writes listedAt (the uid UTF-8 encoded), and
/// reads it back. An error status says that the record does not hold the detail, so no test goes on from a record that is whole.
ClassMethod Spoil(uid As %String, detail As %String = {..#Spoiled}) As %Status
{
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(..#Object)
    Set sent = ##class(OcuDocket.Product.Client).Send("PATCH", ##class(OcuDocket.Product.DataApi).#Root _ path _ "/" _ ..Encoded(uid), {"detail": (detail)}, .reply)
    If $$$ISERR(sent) Quit sent
    If ..DetailOf(uid) '= detail Quit $$$ERROR($$$GeneralError, "The detail of " _ uid _ " is not the text written")
    Quit $$$OK
}

/// The detail of the record with the uid as the listing reads it back, or the text <none> when no record of a recorded feature has
/// the uid.
ClassMethod DetailOf(uid As %String) As %String
{
    Set found = "<none>"
    Set read = ##class(OcuDocket.Flow.CandidateWriter).Records(..#Object, ##class(OcuDocket.Rules.Bridge).Features(), .rows)
    If $$$ISERR(read) Quit "<unread>"
    Set iterator = rows.%GetIterator()
    While iterator.%GetNext(.index, .row) {
        If row.%Get("uid") = uid Set found = row.%Get("detail")
    }
    Quit found
}

/// The last ID of the event log, 0 when it is empty: the mark the warnings of a test are counted after.
ClassMethod LogMark() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) AS m FROM Ens_Util.Log")
    Do result.%Next()
    Quit +result.%Get("m")
}

/// The warnings of Listed in the event log after the mark that name the uid.
ClassMethod Warnings(mark As %Integer, uid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND SourceClass = ? AND SourceMethod = ? AND Text [ ?", mark, "OcuDocket.Flow.Lists", "Listed", uid)
    Do result.%Next()
    Quit +result.%Get("n")
}

/// The warnings of Listed after the mark, whatever uid they name.
ClassMethod AnyWarnings(mark As %Integer) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND SourceClass = ? AND SourceMethod = ?", mark, "OcuDocket.Flow.Lists", "Listed")
    Do result.%Next()
    Quit +result.%Get("n")
}

Method TestTheSpoiledDetailIsReadBackAsWrittenAndAnotherRecordKeepsItsOwn()
{
    If '..Guard() Quit
    Set spoiled = ..Put("spoiled")
    Set whole = ..Put("whole")
    Do $$$AssertEquals(..DetailOf(spoiled) '= ..#Spoiled, 1, "a record written whole does not hold the spoiled text")
    Do $$$AssertStatusOK(..Spoil(spoiled), "the detail is written")
    Do $$$AssertEquals(..DetailOf(spoiled), ..#Spoiled, "and read back as written")
    Do $$$AssertTrue(..DetailOf(whole) '= ..#Spoiled, "the other record keeps its detail")
}

Method TestADecisionWhoseDetailIsNotJsonIsLeftOutOfTheListTheCountAndTheStripAndOthersAreServed()
{
    If '..Guard() Quit
    Set kept = ..Put("kept")
    Set spoiled = ..Put("spoiled")
    Set job = ..PutJob("job")
    If '$$$AssertStatusOK(..Spoil(spoiled), "the detail is spoiled") Quit
    Set mark = ..LogMark()
    Set answer = ..Get("/v1/decisions", .status)
    Do $$$AssertEquals(status, "200", "the list is served, not an internal error")
    Set json = answer.data.%ToJSON()
    Do $$$AssertTrue(json [ kept, "the whole decision is listed")
    Do $$$AssertTrue(json '[ spoiled, "the spoiled one is not")
    Do $$$AssertEquals(answer.data.count.text _ "|" _ answer.data.count.value, "1 decision|1", "and it is not counted")
    Do $$$AssertEquals(..Warnings(mark, spoiled), 1, "one warning of Listed names its uid for the read")
    Do $$$AssertEquals(..AnyWarnings(mark), 1, "and no other warning of Listed is written")
    Set strip = ..Get("/v1/strip", .status)
    Do $$$AssertEquals(status, "200", "the strip is served")
    Do $$$AssertTrue(strip.data.%ToJSON() [ job, "with the whole job")
    Do $$$AssertEquals(..Warnings(mark, spoiled), 2, "the read of the strip adds one warning for the record")
    Set again = ..Get("/v1/decisions", .status)
    Do $$$AssertEquals(..Warnings(mark, spoiled), 3, "and so does the next read of the list")
    Do $$$AssertEquals(again.data.count.value, 1, "which serves the same decision")
}

Method TestADecisionWhoseDetailIsNotJsonIsNotFoundByItsUidAndItsRowsAndAnotherIsServed()
{
    If '..Guard() Quit
    Set kept = ..Put("kept")
    Set spoiled = ..Put("spoiled")
    If '$$$AssertStatusOK(..Spoil(spoiled), "the detail is spoiled") Quit
    Set answer = ..Get("/v1/decisions/" _ spoiled, .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "the decision is not found")
    Set answer = ..Get("/v1/decisions/" _ spoiled _ "/rows", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "nor are its rows")
    Set answer = ..Get("/v1/decisions/" _ kept, .status)
    Do $$$AssertEquals(status _ "|" _ answer.data.uid, "200|" _ kept, "the other decision is served")
}

Method TestAJobWhoseDetailIsNotJsonIsLeftOutOfTheStripAndItsRowsAreNotFound()
{
    If '..Guard() Quit
    Set job = ..PutJob("job")
    Set other = ..Put("other")
    If '$$$AssertStatusOK(..Spoil(job), "the detail is spoiled") Quit
    Set mark = ..LogMark()
    Set strip = ..Get("/v1/strip", .status)
    Do $$$AssertEquals(status, "200", "the strip is served")
    Do $$$AssertEquals(strip.data.jobs.%Size(), 0, "without the job")
    Do $$$AssertEquals(..Warnings(mark, job), 1, "and one warning names the job")
    Set answer = ..Get("/v1/strip/" _ job _ "/rows", .status)
    Do $$$AssertEquals(status _ "|" _ answer.code, "404|not-found", "its rows are not found")
    Do $$$AssertEquals(..Get("/v1/decisions/" _ other, .status).data.uid, other, "the decisions are served as usual")
}

}
