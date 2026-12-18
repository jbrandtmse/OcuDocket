/// A test helper, not a test: the executor's comparison of a set's before-state with its re-read (Differs), made public for
/// ExecutorTest.
Class OcuDocket.Test.Flow.ExecutorCompare Extends OcuDocket.Flow.Executor
{

/// Whether any of the fields differs between the two records.
ClassMethod DifferenceOf(before As %DynamicObject, now As %DynamicObject, fields As %DynamicArray) As %Boolean
{
    Quit ..Differs(before, now, fields)
}

}
