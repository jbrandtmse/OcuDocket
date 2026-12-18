/// The gate: the adapterless service item OcuDocket Gate, through which code outside the production sends a command to the
/// change item (OcuDocket.Ops.ChangesItem). Send waits for the outcome and Queue does not. They are the only senders outside
/// the production.
Class OcuDocket.Flow.Gate Extends Ens.BusinessService
{

/// The seconds Send waits for an outcome when the caller names none.
Parameter DefaultTimeout = 120;

/// Sends the command to the change item and waits up to timeout seconds for its outcome. An error status means the command
/// could not be sent: the item or the production is not available. When the wait ends first, the status is OK and outcome is
/// empty.
ClassMethod Send(command As OcuDocket.Flow.Command, Output outcome As OcuDocket.Flow.Outcome, timeout As %Numeric = {..#DefaultTimeout}) As %Status
{
    Set outcome = ""
    Set hint("mode") = "send", hint("timeout") = timeout
    Quit ..Dispatch(command, .outcome, .hint)
}

/// Sends the command to the change item and returns at once; the command runs when its turn in the queue comes.
ClassMethod Queue(command As OcuDocket.Flow.Command) As %Status
{
    Set hint("mode") = "queue"
    Quit ..Dispatch(command, .outcome, .hint)
}

/// Makes the service object and hands the command to it.
ClassMethod Dispatch(command As OcuDocket.Flow.Command, Output outcome As OcuDocket.Flow.Outcome, ByRef hint As %String) As %Status [ Private ]
{
    Set outcome = ""
    Set sc = ##class(OcuDocket.Product.Production).CreateService($Parameter("OcuDocket.Ops.GateItem", "ItemName"), .service)
    If $$$ISOK(sc) Set sc = service.ProcessInput(command, .output, .hint)
    If $$$ISOK(sc) && $IsObject($Get(output)) Set outcome = output
    Quit sc
}

Method OnProcessInput(pInput As OcuDocket.Flow.Command, Output pOutput As OcuDocket.Flow.Outcome, ByRef pHint As %String) As %Status
{
    Set pOutput = ""
    Set target = $Parameter("OcuDocket.Ops.ChangesItem", "ItemName")
    If $Get(pHint("mode")) = "queue" Quit ..SendRequestAsync(target, pInput)
    Set sc = ..SendRequestSync(target, pInput, .response, +$Get(pHint("timeout"), ..#DefaultTimeout))
    If $$$ISOK(sc) Set pOutput = response
    Quit sc
}

}
