/// A test helper, not a test: the candidate writer with a fault seam. While ^OcuDocket.Test("writer","fail") is set, RecordSettled
/// and RecordConfirmed write nothing and answer an error, as a store does that refuses the write after the action was applied;
/// otherwise they are the writer's own. The command classes of the tests name it in their Writer parameter, and the tests that use
/// it kill the node.
Class OcuDocket.Test.Flow.WriterFixture Extends OcuDocket.Flow.CandidateWriter
{

/// The writer's RecordSettled, which is refused while the switch fail is set.
ClassMethod RecordSettled(objectName As %String, uid As %String, Output written As %Boolean) As %Status
{
    If $Data(^OcuDocket.Test("writer", "fail")) {
        Set written = 0
        Quit $$$ERROR($$$GeneralError, "The settle of " _ uid _ " is made to fail.")
    }
    Quit ##super(objectName, uid, .written)
}

/// The writer's RecordConfirmed, which is refused while the switch fail is set.
ClassMethod RecordConfirmed(objectName As %String, uid As %String, Output written As %Boolean) As %Status
{
    If $Data(^OcuDocket.Test("writer", "fail")) {
        Set written = 0
        Quit $$$ERROR($$$GeneralError, "The confirm of " _ uid _ " is made to fail.")
    }
    Quit ##super(objectName, uid, .written)
}

}
