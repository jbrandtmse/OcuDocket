/// The base of the tier 2 tests that raise the order short parts decision (OrderShortPartsListTest, OrderShortPartsLateTest), not a
/// test: the raise, wait and clean helpers they share, so that a fix lands once. It extends OcuDocket.Test.Flow.StepThreeCase with
/// the kind set to order short parts and the steps 0, 1, 2a and 3 on. OnBeforeAllTests notes whether the product holds the kind's
/// issue KPI, runs ShippingRuleCase's preparation, calls Prepared (a subclass notes what it needs before any test writes) and runs the
/// declarations with the steps on, so that the kind's issue KPI exists; Restore removes that KPI only when the product did not hold
/// it before the class ran, and Clean removes the issues of the KPI. Raise writes the record of the kind and its issue (Pass: one
/// recompute, the reconcile it queued, reconciles every 3 seconds until the record holds an issueUid, at most IssuePolls checks, then
/// AwaitTask, at most TaskPolls checks 3 seconds apart, until the issue waits on its workflow task, so that no analysis is left
/// waiting when the class ends), then lists the record, as the reconciler does when the issue's analysis is ready. Listed reads the
/// served list. The helpers Pass, AwaitTask, StateOf, IssueOf, Waits, Figures and Records are StepThreeCase's, which also keeps the
/// other step 3 decisions and jobs quiet. The subclass names the other decisions it keeps quiet (a withdrawn record of each,
/// QuietFixture) in its own OnBeforeOneTest and the records Clean removes in RealUids. It holds no test method.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps on and writes records.
Class OcuDocket.Test.Flow.OrderShortPartsCase Extends OcuDocket.Test.Flow.StepThreeCase
{

Parameter Kind = "order-short-parts";

/// The one subject of the kind and the uid of its record.
Parameter OrderUid = "order-short-parts__all";

/// The real decisions that the same recompute raises, kept quiet by each test.
Parameter OtherKind = "shipping-rule";

Parameter OtherUid = "shipping-rule__all";

Parameter ShortKind = "short-today";

/// Notes whether the product holds the kind's issue KPI, then ShippingRuleCase's preparation, then Prepared, then runs the
/// declarations with the steps on, so that the kind's issue KPI exists.
Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketOrderShortPartsKpi
    If ##class(OcuDocket.Core.Config).InstallEnded() '= "" {
        Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.OrderShortPartsKpi).KpiNameOf())
        If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||OcuDocketOrderShortPartsKpi = 1
    }
    Set sc = ##super()
    If $$$ISOK(sc) && ..Ready Set sc = ..Prepared()
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Quit sc
}

/// Called once the preparation is done and before the declarations run: a subclass notes here what it needs before any test writes.
Method Prepared() As %Status
{
    Quit $$$OK
}

/// Removes the kind's issue KPI only when the product did not hold it before the class ran, then ShippingRuleCase's restore.
ClassMethod Restore()
{
    If $Get(^||OcuDocketOrderShortPartsKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.OrderShortPartsKpi).KpiNameOf())
    Kill ^||OcuDocketOrderShortPartsKpi
    Do ##super()
}

/// ShippingRuleCase's clean, and the issues of the kind's KPI.
ClassMethod Clean()
{
    Do ##super()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.OrderShortPartsKpi).KpiNameOf())
}

/// Writes the record of the kind and its issue (Pass), then lists the record, as the reconciler does when the issue's analysis is
/// ready.
ClassMethod Raise() As %Status
{
    Set sc = ..Pass(..#OrderUid)
    If $$$ISOK(sc) Set sc = ..ListNow(..#OrderUid)
    Quit sc
}

/// Whether the served list holds the decision with the uid.
ClassMethod Listed(uid As %String) As %Boolean
{
    Set found = 0
    Set list = ..Get("/v1/decisions", .status).data
    Set groups = list.groups.%GetIterator()
    While groups.%GetNext(.index, .group) {
        Set rows = group.decisions.%GetIterator()
        While rows.%GetNext(.place, .each) {
            If each.uid = uid Set found = 1
        }
    }
    Quit found
}

}
