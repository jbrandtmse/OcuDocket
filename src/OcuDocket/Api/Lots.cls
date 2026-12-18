Include Ensemble

/// The next-expiring-lot area (contract/lots.json). GET /v1/lots/next-expiring answers the part's next lot to expire that can
/// ship, or the reason none does, with the lots left out and a sentence. The figures come from the engine through
/// ocudocket_io.next_expiring and Rules.Bridge, and the sentence is rendered from the Lots catalog. GET
/// /v1/lots/next-expiring/task-check answers task 2's check: one row, the README's example answered now beside the README's
/// answer, marked by OcuDocket.Api.Marks.
Class OcuDocket.Api.Lots Extends OcuDocket.Api.Area
{

Parameter Prefix = "lots/next-expiring";

Parameter Step = "1";

/// The task that this area's check answers (the contract's getNextExpiringTaskCheck).
Parameter Task = 2;

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="GetNextExpiring"/>
  <Route Url="/task-check" Method="GET" Call="GetTaskCheck"/>
</Routes>
}

/// The call: reads the part, the as-of date and the minimum days from the query (an absent value is empty) and replies in the
/// envelope with the answer.
ClassMethod GetNextExpiring() As %Status
{
    Set part = %request.Get(..Named("calls.next-expiring.part"))
    Set asOf = %request.Get(..Named("calls.next-expiring.as-of"))
    Set minimumDays = %request.Get(..Named("calls.next-expiring.minimum-days"))
    Quit ..Reply(..Answer(part, asOf, minimumDays, ..Context()))
}

/// The task check: task 2's one row, replied in the envelope.
ClassMethod GetTaskCheck() As %Status
{
    Quit ..Reply(..TaskCheck(..Context()))
}

/// The TaskCheck of task 2 for the context. Its one row asks what the next-expiring lot of the README's part is now, and on a
/// context that compares (Marks.Compared) it carries the README's lot beside it. The README's part and lot come from the
/// expected/ files only, read on the default dataset and as-of date whatever the context is, so that on other data the row
/// still answers the README's example. A part that the context's data does not hold, or a part with no qualifying lot, answers
/// the row's no-lot text. Any other failure is thrown as it came.
ClassMethod TaskCheck(context As OcuDocket.Core.Context) As %DynamicObject
{
    Set readme = ##class(OcuDocket.Core.Context).%New()
    Set readme.Dataset = ##class(OcuDocket.Core.Config).#DefaultDataset
    Set readme.AsOf = ##class(OcuDocket.Core.Config).#DefaultAsOf
    Set found = ##class(OcuDocket.Api.Marks).Expected(["step-1-engine"], readme).%Get("step-1-engine")
    If '$IsObject(found) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    For key = "found.part", "found.uid", "found.units", "found.expiry" {
        If 'found.%IsDefined("next-expiring." _ key) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    }
    Set now = ..NowOf(found.%Get("next-expiring.found.part"), context)
    Set row = {"checked":(..Named("lots.task.checked")), "now":(now)}
    If ##class(OcuDocket.Api.Marks).Compared(context) {
        Do row.%Set("expected", ..LotFigure(found.%Get("next-expiring.found.units"), found.%Get("next-expiring.found.expiry"), found.%Get("next-expiring.found.uid") _ ""))
    }
    Quit ##class(OcuDocket.Api.Marks).Check(..#Task, [(row)], context)
}

/// The figure of the part's next-expiring lot on the context's data, the way the row shows it (the lot's units and expiry as
/// the text, its uid as the value). A part that no product has, and a part with no qualifying lot, give the no-lot text and an
/// empty value. Any other failure is thrown as it came.
ClassMethod NowOf(part As %String, context As OcuDocket.Core.Context) As %DynamicObject
{
    Set unknown = 0
    Try {
        Set data = ..Answer(part, "", "", context)
    } Catch exception {
        If exception.%IsA("OcuDocket.Api.CodedError") && (exception.Code = "unknown-part") {
            Set unknown = 1
        } Else {
            Throw exception
        }
    }
    If 'unknown && (data.%GetTypeOf("lot") = "object") Quit ..LotFigure(data.lot.units, data.lot.expiry, data.lot.uid)
    Quit ##class(OcuDocket.Text.Formatter).Figure(..Named("lots.task.no-lot"), "")
}

/// The figure of a lot: its units and its expiry as the catalog writes them, and its uid as the value.
ClassMethod LotFigure(units As %String, expiry As %String, uid As %String) As %DynamicObject [ Private ]
{
    Set params = {}
    Do params.%Set("units", ##class(OcuDocket.Text.Formatter).Count(units, ..Named("lots.next-expiring.unit"), ..Named("lots.next-expiring.units")), "string")
    Do params.%Set("expiry", ##class(OcuDocket.Text.Formatter).Date(expiry), "string")
    Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Renderer).Render("lots.task.lot", params), uid)
}

/// The answer for one request, as the data of the envelope: the engine's answer for the part in the shape of the contract, and
/// the sentence. asOf and minimumDays are the request's texts, empty when absent. It throws the coded error unknown-part for an
/// empty part or one that no product has (the uid is compared exactly), invalid-date or invalid-minimum-days for a value the
/// adapter refuses (an as-of date before 1841-01-01 included), and internal for any other failure. On a bridge error the plain
/// text of the error is written to the event log first (the answer to the caller stays the catalog's message for internal).
ClassMethod Answer(part As %String, asOf As %String, minimumDays As %String, context As OcuDocket.Core.Context) As %DynamicObject
{
    If (part = "") || ('..IsProduct(part)) Throw ##class(OcuDocket.Api.CodedError).%New("unknown-part")
    Set args = []
    Do args.%Push(..InventoryRows())
    Do args.%Push(part, "string")
    Do args.%Push(asOf, "string")
    Do args.%Push(minimumDays, "string")
    Do args.%Push(context.Plain())
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.next_expiring:instance_answer", args, .answer)
    If $$$ISERR(sc) || '$IsObject(answer) {
        Set text = $Select($$$ISERR(sc): $System.Status.GetErrorText(sc), 1: "the call gave no answer")
        If $Extract(text, 1, 7) = "ERROR #" Set text = $Piece(text, ": ", 2, *)
        $$$LOGERROR("The next-expiring call failed: " _ text)
        Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    }
    If answer.%IsDefined("code") Throw ##class(OcuDocket.Api.CodedError).%New(answer.%Get("code"))
    Set data = answer.data
    Do data.%Set(..Named("calls.next-expiring.sentence"), ..Sentence(data), "string")
    Quit data
}

/// The sentence of an answer's data, from the Lots catalog.
ClassMethod Sentence(data As %DynamicObject) As %String [ Private ]
{
    Set params = {}
    If data.%GetTypeOf("lot") = "object" {
        Set lot = data.lot
        Do params.%Set("units", ##class(OcuDocket.Text.Formatter).Count(lot.units, ..Named("lots.next-expiring.unit"), ..Named("lots.next-expiring.units")), "string")
        Do params.%Set("expiry", ##class(OcuDocket.Text.Formatter).Date(lot.expiry), "string")
        Do params.%Set("asOf", ##class(OcuDocket.Text.Formatter).Date(data.asOf), "string")
        Do params.%Set("minimumDays", ##class(OcuDocket.Text.Formatter).Number(data.minimumDays), "string")
        Quit ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.found", params)
    }
    Set skipped = data.skipped
    Do params.%Set("expired", ##class(OcuDocket.Text.Formatter).Number(skipped.expired), "string")
    Do params.%Set("tooSoon", ##class(OcuDocket.Text.Formatter).Number(skipped.tooSoon), "string")
    Do params.%Set("empty", ##class(OcuDocket.Text.Formatter).Number(skipped.empty), "string")
    Quit ##class(OcuDocket.Text.Renderer).Render("lots.next-expiring.none", params)
}

/// The text of a catalog entry that holds no placeholder.
ClassMethod Named(key As %String) As %String [ Private ]
{
    Quit ##class(OcuDocket.Text.Renderer).Render(key)
}

/// Whether a product of the dataset has exactly this uid (letter case counts). The API account holds the read of the data but no
/// SQL privilege on the table, so the statement skips the privilege check, as Core.Context.ReadSettings does.
ClassMethod IsProduct(part As %String) As %Boolean [ Private ]
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT COUNT(*) AS n FROM SC_Data.Product WHERE %EXACT(uid) = ?", part)
    If result.%SQLCODE < 0 Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set found = 0
    If result.%Next() Set found = (result.%Get("n") > 0)
    If result.%SQLCODE < 0 Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Quit found
}

/// Every row of the inventory table as an object of the instance's column name to its text (ODBC select mode; a NULL is JSON
/// null), in the instance's order. Only the four columns the adapter reads are selected, as Flow.Lists reads them.
ClassMethod InventoryRows() As %DynamicArray [ Private ]
{
    Set statement = ##class(%SQL.Statement).%New(1)
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(.statement, "SELECT uid, productId, quantity, expirationDate FROM SC_Data.ProductInventory")
    If result.%SQLCODE < 0 Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Quit ##class(OcuDocket.Flow.Lists).ResultRows(result)
}

}
