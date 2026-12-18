/// The recompute: the one step that follows every command that can change what a plug-in detects. Apply makes one bridge call
/// (ocudocket_io.recompute:run: the plug-in scan, then detect of every plug-in that is on), builds OcuDocket's own cubes, and
/// hands the result to the one candidate writer (OcuDocket.Flow.CandidateWriter), also when that build failed. When the writer
/// wrote or withdrew a record it queues one OcuDocket.Flow.Reconcile (AD-7), also when a later write failed, and it answers
/// changed 1 for any record it wrote or withdrew, also when a later write or the build failed, so the change item moves the state
/// version (KeepsWrites). An error of the bridge call, its restart refusal included, is an error of the command: nothing is built,
/// written or queued after it. A failed build and a failed write are errors of the command too, answered once the writes are done
/// and their reconcile is queued. Every command that recomputes calls Apply and keeps no copy of it.
/// The command itself is sent once after every install (InstallOrder 1), first.
Class OcuDocket.Flow.Recompute Extends OcuDocket.Flow.Command
{

Parameter Step = "0";

Parameter InstallOrder As INTEGER = 1;

/// A build or write error after some writes is the command's error, and what was written stays: the version moves for it.
Parameter KeepsWrites As BOOLEAN = 1;

/// The class of the custom object that holds the stored readings.
Parameter ReadingsClass = "OcuDocket.Ops.OcuHumidityReadingObject";

Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
{
    Quit ..Apply(context, .changed)
}

/// The recompute, as the header of this class says. changed is 1 when a candidate record was written or withdrawn, also when a
/// later write or the build of the own cubes failed. A failed build does not stop the writes, and a write error after some writes
/// does not stop the reconcile of those writes: the error is answered after both (the build's first when both failed). The
/// state version moves for those writes only when the class of the command that called Apply sets KeepsWrites to 1. queued is 1
/// only when the reconcile was queued (QueueReconcile answered OK): a write whose queue failed answers changed 1 and queued 0, with
/// the queue's error, so the caller can queue the reconcile itself.
ClassMethod Apply(context As OcuDocket.Core.Context, Output changed As %Boolean, Output queued As %Boolean) As %Status
{
    Set changed = 0, queued = 0
    Set args = ..Arguments(context)
    Set sc = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:run", args, .result)
    If $$$ISERR(sc) Quit sc
    Set built = ..BuildOwnCubes()
    Set sc = ##class(OcuDocket.Flow.CandidateWriter).Write(result, .written)
    Set changed = written
    If written {
        Set queue = ..QueueReconcile()
        Set queued = $$$ISOK(queue)
        If $$$ISOK(sc) Set sc = queue
    }
    Quit $$$ADDSC(built, sc)
}

/// Queues one reconcile (AD-7) through the gate. A test subclass of this class overrides it to fail the queue.
ClassMethod QueueReconcile() As %Status
{
    Quit ##class(OcuDocket.Flow.Gate).Queue(##class(OcuDocket.Flow.Reconcile).%New())
}

/// The first four arguments of the Python calls that read the tables and run the plug-ins (ocudocket_io.recompute:run and
/// :rows): the dataset's folder, the steps that are on, the plain context, and the readings (Readings) or JSON null.
ClassMethod Arguments(context As OcuDocket.Core.Context) As %DynamicArray
{
    Set args = []
    Do args.%Push(##class(OcuDocket.Product.Dataset).Folder(context.Dataset))
    Do args.%Push(##class(OcuDocket.Core.Config).StepList())
    Do args.%Push(context.Plain())
    Set readings = ..Readings()
    If $IsObject(readings) {
        Do args.%Push(readings)
    } Else {
        Do args.%Push("", "null")
    }
    Quit args
}

/// The stored readings the plug-ins get, {table, columns}, when the readings object is loaded, else empty: its table and its
/// declared attributes.
ClassMethod Readings() As %DynamicObject
{
    Set loaded = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CustomObjectDeclaration")
    Set found = 0
    Set iterator = loaded.%GetIterator()
    While iterator.%GetNext(.index, .class) {
        If class = ..#ReadingsClass Set found = 1
    }
    If 'found Quit ""
    Set columns = []
    Set declared = $ClassMethod(..#ReadingsClass, "Attributes")
    Set iterator = declared.%GetIterator()
    While iterator.%GetNext(.index, .attribute) {
        Do columns.%Push(attribute.name)
    }
    Quit {"table": ("SC_Data." _ $Parameter(..#ReadingsClass, "ObjectName")), "columns": (columns)}
}

/// Builds this command's own cubes: every loaded cube declaration whose OverCandidates is 0 (BuildCubes).
ClassMethod BuildOwnCubes() As %Status
{
    Quit ..BuildCubes(0)
}

/// Builds every loaded cube declaration whose OverCandidates equals over (0 for the recompute's own cubes, 1 for the cubes over
/// the candidate records, which only the reconcile builds), in class order, each by OcuDocket.BI.BuildCubes.Build, the one
/// lock-retry loop (a build that lost a lock, ERROR #20005, is tried up to 5 times, 2 seconds apart). The first error stops the
/// builds.
ClassMethod BuildCubes(over As %Boolean) As %Status
{
    Set sc = $$$OK
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.CubeDeclaration")
    Set iterator = declarations.%GetIterator()
    While $$$ISOK(sc) && iterator.%GetNext(.index, .declaration) {
        If +$Parameter(declaration, "OverCandidates") '= +over Continue
        Set cubeName = $ClassMethod($Parameter(declaration, "CubeClass"), "%GetCubeName")
        Set sc = ##class(OcuDocket.BI.BuildCubes).Build(cubeName)
    }
    Quit sc
}

}
