/// The product's issue calls (OcuDocket.Product.Issues) with the two writes of Reraise taken out, so that a test reaches the wait
/// that reads the issue back after the start (ReraiseTest): the status write and the start each answer OK and change nothing in
/// the product, so the issue never holds a new analysis. It is never used in a production and is never saved.
Class OcuDocket.Test.Flow.ReraiseIssuesProbe Extends OcuDocket.Product.Issues
{

/// The status write, answered OK with nothing written.
ClassMethod SetStatus(issueUid As %String, status As %String) As %Status
{
    Quit $$$OK
}

/// The start of the analysis, answered OK with nothing started.
ClassMethod Analyze(issueUid As %String) As %Status
{
    Quit $$$OK
}

}
