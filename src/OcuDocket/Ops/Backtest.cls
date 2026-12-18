/// The command of the back-test of the arrival estimates (docs/readme/70-back-test.md): it runs the tool
/// ocudocket_tools.backtest through OcuDocket.Rules.Bridge.Tool over the verified CSV files of the installed dataset and prints
/// the shipment count and the mean absolute error of each estimate. The tool owns the measure and its figures
/// (expected/supplied/<snapshot date>/backtest.json); this class only calls it and prints its answer.
Class OcuDocket.Ops.Backtest Extends %RegisteredObject
{

/// The first line of the output; {count} is the number of delivered shipments, written with a thousands comma.
Parameter HeaderLine = "Back-test over {count} delivered shipments, mean absolute error in days:";

/// The one line of the output when the back-test cannot run; the plain error text follows it.
Parameter FailureLine = "The back-test could not run: ";

/// The tool's answer for a dataset (default: the installed one): {shipments, estimates: [{figure, label, error}]}, the tool
/// being given the dataset's manifest folder and the folder of its verified files. An error of the tool is the error status.
ClassMethod Result(dataset As %String = "", Output result) As %Status
{
    Set result = ""
    If dataset = "" Set dataset = ##class(OcuDocket.Core.Config).Dataset()
    Set args = []
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(dataset))
    Do args.%Push(##class(OcuDocket.Product.Dataset).FilesFolder(dataset))
    Quit ##class(OcuDocket.Rules.Bridge).Tool("backtest", args, .result)
}

/// Prints the four lines of the back-test: HeaderLine, then "<label>: <error>" for each estimate in the tool's order. When it
/// cannot run it prints the one line FailureLine and the plain error text, and throws nothing.
ClassMethod Run(dataset As %String = "")
{
    Set sc = ..Result(dataset, .result)
    If $$$ISERR(sc) {
        Write ..#FailureLine, $SYSTEM.Status.GetOneStatusText(sc), !
    } Else {
        Write $Replace(..#HeaderLine, "{count}", $FNumber(result.shipments, ",")), !
        Set iterator = result.estimates.%GetIterator()
        While iterator.%GetNext(.index, .estimate) {
            Write estimate.label, ": ", estimate.error, !
        }
    }
}

}
