/// The shared base of the tier 2 classes of the job chase-overdue-shipments (step 3: python/ocudocket/jobs/chase_overdue_shipments.py,
/// OcuDocket.Text.ChaseOverdueShipments and OcuDocket.Ops.ChaseOverdueShipmentsKpi), over the supplied dataset as of the as-of date
/// ListsCase sets (Friday, December 11, 2026), with the steps 0, 1, 2a and 3 on (the declarations run after them, so that the job's
/// issue KPI exists). It holds the parameters (the kind, its uid, the quiet decisions, the chased attribute and the mark a
/// test writes), the preparation and clean-up (the job's KPI is removed only when the product did not hold it before; every
/// chased mark is put back to null and read back; the shipping rule decision is kept quiet by a withdrawn record, QuietUids) and
/// the helpers: the chased time of a shipment as the data API and as SQL read it, the write of a mark with its read-back, one
/// recompute (PassJob), the raise of the job's issue and its listing (Raise), and the reads of the strip and of the job's rows. It
/// extends StepThreeCase, which holds the figures, the record and its issue helpers and keeps the other step 3 decisions quiet.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: a class that extends it switches steps on and writes records and the chased time of shipments.
Class OcuDocket.Test.Flow.ChaseOverdueShipmentsCase Extends OcuDocket.Test.Flow.StepThreeCase [ Abstract ]
{

Parameter Kind = "chase-overdue-shipments";

Parameter KindUid = "chase-overdue-shipments__all";

/// The records of the real step 2a and step 3 decisions and of this job, which a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 order-short-parts__all move-suppliers__all chase-overdue-shipments__all";

/// The uids of the other decisions that the same recompute raises, each kept quiet by every test (a QuietFixture record, its kind
/// being the part of the uid before the two underscores). The step 3 decisions are StepThreeCase's.
Parameter QuietUids = "shipping-rule__all";

/// The attribute that marks a shipment as chased, and the instant the class writes to it (UTC, as the executor writes @now).
Parameter Attribute = "ocuChasedTime";

Parameter Mark = "2026-12-12T09:30:00Z";

/// Notes whether the product holds the job's issue KPI, then ShippingRuleCase's preparation, then runs the declarations with the
/// steps on, so that the job's issue KPI exists.
Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketChaseOverdueKpi
    If ##class(OcuDocket.Core.Config).InstallEnded() '= "" {
        Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.ChaseOverdueShipmentsKpi).KpiNameOf())
        If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||OcuDocketChaseOverdueKpi = 1
    }
    Set sc = ##super()
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    Quit sc
}

/// StepThreeCase's preparation of the test, no chased mark, then a withdrawn record of each other decision of QuietUids
/// (QuietFixture), so that the reconciles of a test raise no issue for them and start no analysis that Clean would leave waiting.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Set sc = ##super(testname)
    If $$$ISERR(sc) || '..Ready Quit sc
    Do ..ClearChased()
    For place = 1:1:$Length(..#QuietUids, " ") {
        Set uid = $Piece(..#QuietUids, " ", place)
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(uid, $Piece(uid, "__", 1))
    }
    Quit sc
}

/// Takes away the job's issue and record once its analysis stopped waiting (ClearKind), puts every chased mark back, then
/// ShippingRuleCase's own clean. The status is an error when the clearing gave up or a mark could not be put back.
Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ..Ready {
        Set sc = ##class(OcuDocket.Test.Api.ShippingRuleCase).ClearKind("OcuDocket.Ops.ChaseOverdueShipmentsKpi")
        Do ..ClearChased()
        If ..ChasedCount() '= 0 Set sc = $$$ADDSC(sc, $$$ERROR($$$GeneralError, "A shipment still holds a chased time after the test."))
    }
    Quit $$$ADDSC(sc, ##super(testname))
}

/// Removes the job's issue KPI only when the product did not hold it before the class ran, then ShippingRuleCase's restore, with
/// every chased mark put back first.
ClassMethod Restore()
{
    Do ..ClearChased()
    If $Get(^||OcuDocketChaseOverdueKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.ChaseOverdueShipmentsKpi).KpiNameOf())
    Kill ^||OcuDocketChaseOverdueKpi
    Do ##super()
}

/// ShippingRuleCase's clean, and the issues of the job's KPI.
ClassMethod Clean()
{
    Do ##super()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.ChaseOverdueShipmentsKpi).KpiNameOf())
}

/// The uids of the shipments the kind's file lists, in its order.
ClassMethod Listed() As %List
{
    Quit $ListFromString(..Figures(..#Kind).%Get("listed.order"), " ")
}

/// The path of the supplier shipments in the data API.
ClassMethod ShipmentPath() As %String
{
    Quit ##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment")
}

/// The chased time of the shipment as the data API reads it: the text, empty when it holds none (null or not there), or (no row).
ClassMethod ChasedOf(uid As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(..ShipmentPath(), uid, .record)
    If $$$ISERR(sc) Quit "(no row)"
    Quit $Select($Case(record.%GetTypeOf(..#Attribute), "null": 1, "unassigned": 1, : 0): "", 1: record.%Get(..#Attribute))
}

/// The chased time of the shipment as SQL reads it, or an empty string when it holds none.
ClassMethod ChasedSql(uid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT ocuChasedTime FROM SC_Data.SupplyShipment WHERE uid = ?", uid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit "(no row)"
    Set value = result.%GetData(1)
    Quit $Select(value = $Char(0): "", 1: value)
}

/// The number of shipments that hold a chased time, as SQL reads them.
ClassMethod ChasedCount() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL")
    Do result.%Next()
    Quit result.%GetData(1)
}

/// Marks the shipment as chased through the data API and reads it back by GET and by SQL. The status is the write's, or an error
/// naming what the shipment reads after the write.
ClassMethod MarkChased(uid As %String) As %Status
{
    Set changes = {}
    Do changes.%Set(..#Attribute, ..#Mark, "string")
    Set sc = ##class(OcuDocket.Product.DataApi).Update(..ShipmentPath(), uid, changes)
    If $$$ISERR(sc) Quit sc
    If (..ChasedOf(uid) '= ..#Mark) || (..ChasedSql(uid) '= ..#Mark) Quit $$$ERROR($$$GeneralError, "The shipment " _ uid _ " reads " _ ..ChasedOf(uid) _ " (data API) and " _ ..ChasedSql(uid) _ " (SQL) after it was marked chased at " _ ..#Mark _ ".")
    Quit $$$OK
}

/// Puts the chased time of every shipment that holds one back to null through the data API.
ClassMethod ClearChased()
{
    Set uids = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL")
    While result.%Next() {
        Do uids.%Push(result.%GetData(1))
    }
    Set iterator = uids.%GetIterator()
    While iterator.%GetNext(.index, .uid) {
        Set changes = {}
        Do changes.%Set(..#Attribute, "", "null")
        Do ##class(OcuDocket.Product.DataApi).Update(..ShipmentPath(), uid, changes)
    }
}

/// The name of the part as the product holds it, or an empty string.
ClassMethod PartNameOf(part As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT name FROM SC_Data.Product WHERE uid = ?", part)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// One recompute, with the reconcile that it queued let finish, and no wait for an issue (StepThreeCase.Pass(uid) waits for the
/// workflow task that a decision's issue has and a job's has not). The status is the recompute's or the settle's.
ClassMethod PassJob() As %Status
{
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set sc = ..Recompute()
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark)
    Quit sc
}

/// One recompute (PassJob), then reconciles sent through the gate every 3 seconds until the job's record holds an issueUid, at most
/// IssuePolls checks, then lists the record at ListedAt, as the reconciler does once the issue's analysis is ready. The status is an
/// error when a step fails or the record has no issue after the last check.
ClassMethod Raise() As %Status
{
    Set sc = ..PassJob()
    For poll = 1:1:..#IssuePolls {
        If $$$ISERR(sc) || (..IssueOf(..#KindUid) '= "") Quit
        Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand(##class(OcuDocket.Flow.Reconcile).%New())
        If $$$ISOK(sc) && (..IssueOf(..#KindUid) = "") Hang 3
    }
    If $$$ISOK(sc) && (..IssueOf(..#KindUid) = "") Set sc = $$$ERROR($$$GeneralError, "The record " _ ..#KindUid _ " holds no issue after " _ ..#IssuePolls _ " checks.")
    If $$$ISOK(sc) Set sc = ..ListNow(..#KindUid)
    Quit sc
}

/// The item of the job in the strip, or an empty string when the strip does not serve it. With expected 1 (the default) the strip
/// serving the job is asserted here.
Method Served(expected As %Boolean = 1) As %DynamicObject
{
    Set answer = ..Get("/v1/strip", .status)
    Do $$$AssertEquals(status, "200", "the strip is served")
    If status '= "200" Quit ""
    Set found = ""
    Set iterator = answer.data.jobs.%GetIterator()
    While iterator.%GetNext(.index, .job) {
        If job.uid = ..#KindUid Set found = job
    }
    If expected Do $$$AssertTrue($IsObject(found), "the strip serves the job")
    Quit found
}

/// The rows the strip serves for the job.
Method Rows() As %DynamicObject
{
    Set answer = ..Get("/v1/strip/" _ ..#KindUid _ "/rows", .status)
    Do $$$AssertEquals(status, "200", "the rows are served")
    Quit answer.data
}

/// The figures line the catalog writes for the counts, as the strip serves it.
ClassMethod FiguresLine(shipments As %Integer, units As %Integer, value As %String) As %String
{
    Set formatter = "OcuDocket.Text.Formatter", renderer = "OcuDocket.Text.Renderer"
    Set params = {}
    Do params.%Set("shipments", $ClassMethod(formatter, "Count", shipments, $ClassMethod(renderer, "Render", ..#Kind _ ".shipment.one"), $ClassMethod(renderer, "Render", ..#Kind _ ".shipment.many")), "string")
    Do params.%Set("units", ..UnitsText(units), "string")
    Do params.%Set("value", $ClassMethod(formatter, "Money", value), "string")
    Quit $ClassMethod(renderer, "Render", ..#Kind _ ".job.figures", params)
}

/// The text of a count of units as the strip serves it: the number with the catalog's unit words.
ClassMethod UnitsText(units As %Integer) As %String
{
    Quit ##class(OcuDocket.Text.Formatter).Count(units, ##class(OcuDocket.Text.Renderer).Render(..#Kind _ ".unit.one"), ##class(OcuDocket.Text.Renderer).Render(..#Kind _ ".unit.many"))
}

/// The number of rows of the served rows whose short part cell names a part.
ClassMethod FlaggedRows(rows As %DynamicObject) As %Integer
{
    Set found = 0
    For place = 1:1:rows.rows.%Size() - 1 {
        If rows.rows.%Get(place).cells.%Get(1).value '= "" Set found = found + 1
    }
    Quit found
}

}
