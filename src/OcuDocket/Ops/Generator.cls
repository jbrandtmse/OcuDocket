/// The command of the dataset generator: it runs the tool ocudocket_tools.generator through OcuDocket.Rules.Bridge.Tool and prints
/// the folder it wrote and the row count of each file. The tool owns the dataset and its manifest; this class only names the
/// folder, calls the tool and prints its answer. The default folder is in the container's /tmp, never in the instance's durable
/// folder, so it goes with the container; the host copies it out with docker compose cp.
Class OcuDocket.Ops.Generator Extends %RegisteredObject
{

/// The first line of the output; {seed}, {date} and {folder} are the seed, the snapshot date and the folder written.
Parameter HeaderLine = "The generated dataset for seed {seed} and snapshot date {date} is in {folder}";

/// The one line of the output when the generator cannot run; the plain error text follows it.
Parameter FailureLine = "The generator could not run: ";

/// The folder of the container that a run without a folder writes to: /tmp/ocudocket-generated/<seed>-<snapshot date>/,
/// normalized. The seed and the date are not checked here: the tool checks them before it touches any folder.
ClassMethod Folder(seed As %String, snapshotDate As %String) As %String
{
    Quit ##class(%File).NormalizeDirectory("/tmp/ocudocket-generated/" _ seed _ "-" _ snapshotDate)
}

/// The tool's answer for the seed and the snapshot date (both text), written into folder (default: Folder(seed, snapshotDate);
/// a relative folder is taken from the process's current directory and normalized):
/// {name, snapshotDate, horizon, folder, files: [{file, table, rows}]}. An error of the tool is the error status.
ClassMethod Result(seed As %String = "", snapshotDate As %String = "", folder As %String = "", Output result) As %Status
{
    Set result = ""
    If folder = "" Set folder = ..Folder(seed, snapshotDate)
    Set folder = ##class(%File).NormalizeDirectory(folder)
    Set args = []
    Do args.%Push(seed, "string")
    Do args.%Push(snapshotDate, "string")
    Do args.%Push(folder, "string")
    Quit ##class(OcuDocket.Rules.Bridge).Tool("generator", args, .result)
}

/// Prints HeaderLine, then "<file>: <rows> rows" for each file in the tool's order. When the generator cannot run it prints the
/// one line FailureLine and the plain error text, and throws nothing.
ClassMethod Run(seed As %String = "", snapshotDate As %String = "", folder As %String = "")
{
    Set sc = ..Result(seed, snapshotDate, folder, .result)
    If $$$ISERR(sc) {
        Write ..#FailureLine, $SYSTEM.Status.GetOneStatusText(sc), !
    } Else {
        Set line = $Replace(..#HeaderLine, "{seed}", seed)
        Set line = $Replace(line, "{date}", snapshotDate)
        Write $Replace(line, "{folder}", result.folder), !
        Set iterator = result.files.%GetIterator()
        While iterator.%GetNext(.index, .entry) {
            Write entry.file, ": ", entry.rows, " rows", !
        }
    }
}

}
