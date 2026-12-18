/// The KPI gate: the adapterless service item OcuDocket Kpi Gate, through which code outside the production asks the KPI reader
/// item (OcuDocket.Ops.KpiReaderItem) for raw values and waits for them. It only reads.
Class OcuDocket.Product.KpiGate Extends Ens.BusinessService
{

/// The seconds Read waits for the reader when the caller names none.
Parameter DefaultTimeout = 30;

/// The refusal of a reader that sent no reply.
Parameter NoReplyMessage = "The KPI reader sent no reply.";

/// Sends the reads (an array of {name, dimension}, as OcuDocket.Product.Kpis.Read takes them) to the reader item and waits up to
/// timeout seconds for its values (the object that Kpis.Read gives). An error status means that the values could not be read:
/// the item or the production is not available, the reader failed or no reply came in time. A call with no reads answers an empty
/// object and sends nothing: the reader refuses an empty list.
ClassMethod Read(reads As %DynamicArray, Output values As %DynamicObject, timeout As %Numeric = {..#DefaultTimeout}) As %Status
{
    Set values = ""
    If reads.%Size() = 0 {
        Set values = {}
        Quit $$$OK
    }
    Set request = ##class(OcuDocket.Product.KpiReadRequest).%New()
    Set request.Reads = reads.%ToJSON()
    Set hint("timeout") = timeout
    Set sc = ##class(OcuDocket.Product.Production).CreateService($Parameter("OcuDocket.Ops.KpiGateItem", "ItemName"), .service)
    If $$$ISOK(sc) Set sc = service.ProcessInput(request, .output, .hint)
    If $$$ISERR(sc) Quit sc
    If '$IsObject($Get(output)) Quit $$$ERROR($$$GeneralError, ..#NoReplyMessage)
    Set values = {}.%FromJSON(output.Values)
    Quit $$$OK
}

Method OnProcessInput(pInput As OcuDocket.Product.KpiReadRequest, Output pOutput As OcuDocket.Product.KpiReadReply, ByRef pHint As %String) As %Status
{
    Set pOutput = ""
    Set target = $Parameter("OcuDocket.Ops.KpiReaderItem", "ItemName")
    Set sc = ..SendRequestSync(target, pInput, .response, +$Get(pHint("timeout"), ..#DefaultTimeout))
    If $$$ISOK(sc) Set pOutput = response
    Quit sc
}

}
